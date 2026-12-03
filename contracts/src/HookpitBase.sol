// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "@uniswap/v4-core/src/types/PoolId.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {StateLibrary} from "@uniswap/v4-core/src/libraries/StateLibrary.sol";
import {InitializerHook} from "liquidity-launcher/src/periphery/hooks/InitializerHook.sol";

/// @title HookpitBase
/// @notice The base every hookpit contestant inherits (spec §4). It fixes the permissions
///         (beforeInitialize, afterInitialize, beforeSwap, afterSwap; no ReturnDelta), caps the fee at 10%,
///         and works as the post-auction hook of Uniswap's LBPStrategy (InitializerHook).
///         A contestant writes only `_fee` and `_observe`.
abstract contract HookpitBase is InitializerHook {
    using PoolIdLibrary for PoolKey;

    uint24 public constant MAX_FEE = 100_000; // 10% in pips

    /// @notice Time of the pool's initialization (the launch). Set once in afterInitialize.
    uint256 public launchTime;

    constructor(IPoolManager _poolManager, address _authorized) InitializerHook(_poolManager, _authorized) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.beforeInitialize = true;
        p.afterInitialize = true;
        p.beforeSwap = true;
        p.afterSwap = true;
    }

    /// @dev InitializerHook's beforeInitialize is view (it only checks the initializer), so the
    ///      launch time is recorded in afterInitialize.
    function _afterInitialize(address, PoolKey calldata, uint160, int24) internal override returns (bytes4) {
        launchTime = block.timestamp;
        return IHooks.afterInitialize.selector;
    }

    function _beforeSwap(address sender, PoolKey calldata key, SwapParams calldata params, bytes calldata)
        internal
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        uint24 f = _fee(key, params, sender);
        if (f > MAX_FEE) f = MAX_FEE;
        return (IHooks.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, f | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }

    function _afterSwap(
        address sender,
        PoolKey calldata key,
        SwapParams calldata params,
        BalanceDelta delta,
        bytes calldata
    ) internal override returns (bytes4, int128) {
        _observe(key, params, delta, sender);
        return (IHooks.afterSwap.selector, 0);
    }

    // ---- helpers a contestant may use ----

    function _price(PoolKey calldata key) internal view returns (uint160 sqrtPriceX96, int24 tick) {
        (sqrtPriceX96, tick,,) = StateLibrary.getSlot0(poolManager, key.toId());
    }

    function _liquidity(PoolKey calldata key) internal view returns (uint128) {
        return StateLibrary.getLiquidity(poolManager, key.toId());
    }

    // ---- what a contestant writes ----

    /// @return fee in pips (1e6 = 100%); values above 10% are capped.
    function _fee(PoolKey calldata key, SwapParams calldata params, address sender) internal virtual returns (uint24);

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address sender)
        internal
        virtual;
}
