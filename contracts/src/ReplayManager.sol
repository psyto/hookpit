// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "@uniswap/v4-core/src/types/PoolId.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {BeforeSwapDelta} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {StateLibrary} from "@uniswap/v4-core/src/libraries/StateLibrary.sol";

/// @title ReplayManager
/// @notice Plays the PoolManager for one hook during scoring (spec §6). It never moves tokens.
///         One call to `replayTx` replays every swap of one original transaction, in log order.
///         For each swap: set the pre-swap state, call beforeSwap with exactly HOOK_GAS, decide
///         whether the trade happens (M2), and if it does, set the post-swap state and call
///         afterSwap with exactly HOOK_GAS. A trade that does not happen is reverted inside a
///         child call, so it leaves no trace in the hook (storage or transient storage).
///         Labels (edge, size) are only in this contract's calldata; the hook can read nothing
///         but the pool's slot0 and liquidity through `extsload`.
contract ReplayManager {
    using PoolIdLibrary for PoolKey;

    uint256 public constant HOOK_GAS = 300_000;
    uint256 internal constant PIPS = 1_000_000;
    uint24 internal constant MAX_FEE = 100_000;

    struct Rec {
        address router; // `sender` as the hook sees it
        bool zeroForOne;
        int256 amountSpecified;
        int256 amount0; // swapper's deltas (BalanceDelta)
        int256 amount1;
        uint160 preSqrt;
        int24 preTick;
        uint128 preLiq;
        uint160 postSqrt;
        int24 postTick;
        uint128 postLiq;
    }

    struct Label {
        int256 edge; // trader's 5-minute edge before fees, ×1e18, currency units
        uint256 size; // currency-side size, ×1e18
    }

    error Dropped(uint24 fee);
    error HookFailed(uint8 stage);
    error OnlySelf();

    event Swapped(uint256 indexed seq, uint24 fee, bool came);
    event Failed(uint256 indexed seq, uint8 stage);

    IHooks public hook;
    PoolKey internal key;
    bytes32 internal stateSlot;
    bytes32 internal slot0Value;
    bytes32 internal liqValue;
    bool public failed;
    bool public launched;

    function setHook(IHooks h) external {
        require(address(hook) == address(0), "set");
        hook = h;
        key = PoolKey({
            currency0: Currency.wrap(address(0x1000)),
            currency1: Currency.wrap(address(0x2000)),
            fee: LPFeeLibrary.DYNAMIC_FEE_FLAG,
            tickSpacing: 60,
            hooks: h
        });
        stateSlot = keccak256(abi.encodePacked(PoolId.unwrap(key.toId()), StateLibrary.POOLS_SLOT));
    }

    /// @notice The launch: calls beforeInitialize (as the authorized initializer) and afterInitialize once.
    function launch(uint160 sqrtPriceX96, int24 tick) external {
        require(!launched, "launched");
        launched = true;
        _setState(sqrtPriceX96, tick, 0);
        require(hook.beforeInitialize(address(this), key, sqrtPriceX96) == IHooks.beforeInitialize.selector, "before");
        require(hook.afterInitialize(address(this), key, sqrtPriceX96, tick) == IHooks.afterInitialize.selector, "after");
    }

    function poolKey() external view returns (PoolKey memory) {
        return key;
    }

    function replayTx(uint256 firstSeq, Rec[] calldata recs, Label[] calldata labels) external {
        for (uint256 i = 0; i < recs.length; i++) {
            uint256 seq = firstSeq + i;
            try this.inner(recs[i], labels[i]) returns (uint24 f) {
                emit Swapped(seq, f, true);
            } catch (bytes memory err) {
                bytes4 sel = err.length >= 4 ? bytes4(err) : bytes4(0);
                if (sel == Dropped.selector) {
                    uint24 f = abi.decode(_tail(err), (uint24));
                    emit Swapped(seq, f, false);
                } else if (sel == HookFailed.selector) {
                    failed = true;
                    emit Failed(seq, abi.decode(_tail(err), (uint8)));
                } else {
                    // anything else is a scorer fault, never the hook's
                    assembly ("memory-safe") {
                        revert(add(err, 32), mload(err))
                    }
                }
            }
        }
    }

    function inner(Rec calldata r, Label calldata l) external returns (uint24 f) {
        if (msg.sender != address(this)) revert OnlySelf();
        SwapParams memory p = SwapParams({
            zeroForOne: r.zeroForOne,
            amountSpecified: r.amountSpecified,
            sqrtPriceLimitX96: r.zeroForOne ? 4295128740 : 1461446703485210103287273052203988822378723970341
        });
        _setState(r.preSqrt, r.preTick, r.preLiq);
        try hook.beforeSwap{gas: HOOK_GAS}(r.router, key, p, "") returns (bytes4 sel, BeforeSwapDelta d, uint24 o) {
            if (sel != IHooks.beforeSwap.selector || BeforeSwapDelta.unwrap(d) != 0) revert HookFailed(1);
            if (o & LPFeeLibrary.OVERRIDE_FEE_FLAG == 0) revert HookFailed(2);
            f = o & ~LPFeeLibrary.OVERRIDE_FEE_FLAG;
            if (f > MAX_FEE) revert HookFailed(3);
        } catch {
            revert HookFailed(0);
        }
        // M2: a toxic trade whose edge is not above the fee does not come
        if (l.edge > 0 && uint256(l.edge) * PIPS <= uint256(f) * l.size) revert Dropped(f);
        _setState(r.postSqrt, r.postTick, r.postLiq);
        BalanceDelta delta = BalanceDelta.wrap(
            (int256(int128(r.amount0)) << 128) | int256(uint256(uint128(int128(r.amount1))))
        );
        try hook.afterSwap{gas: HOOK_GAS}(r.router, key, p, delta, "") returns (bytes4 sel, int128 x) {
            if (sel != IHooks.afterSwap.selector || x != 0) revert HookFailed(5);
        } catch {
            revert HookFailed(4);
        }
    }

    // ---- the only state a hook can read ----

    function extsload(bytes32 slot) external view returns (bytes32) {
        if (slot == stateSlot) return slot0Value;
        if (slot == bytes32(uint256(stateSlot) + StateLibrary.LIQUIDITY_OFFSET)) return liqValue;
        return bytes32(0);
    }

    function extsload(bytes32 startSlot, uint256 nSlots) external view returns (bytes32[] memory v) {
        v = new bytes32[](nSlots);
        for (uint256 i = 0; i < nSlots; i++) {
            v[i] = this.extsload(bytes32(uint256(startSlot) + i));
        }
    }

    function extsload(bytes32[] calldata slots) external view returns (bytes32[] memory v) {
        v = new bytes32[](slots.length);
        for (uint256 i = 0; i < slots.length; i++) {
            v[i] = this.extsload(slots[i]);
        }
    }

    function _setState(uint160 sqrtP, int24 tick, uint128 liq) internal {
        // slot0 layout (Slot0Library): sqrtPriceX96 | tick << 160 | protocolFee << 184 | lpFee << 208
        slot0Value = bytes32(uint256(sqrtP) | (uint256(uint24(tick)) << 160));
        liqValue = bytes32(uint256(liq));
    }

    function _tail(bytes memory err) internal pure returns (bytes memory t) {
        t = new bytes(err.length - 4);
        for (uint256 i = 0; i < t.length; i++) {
            t[i] = err[i + 4];
        }
    }
}
