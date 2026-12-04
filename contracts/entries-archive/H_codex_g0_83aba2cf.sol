// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

contract H_codex_g0_83aba2cf is HookpitBase {
    int256 private averageTick;
    uint256 private observedAt;
    bool private initialized;
    struct Trader { bool seen; bool direction; }
    mapping(address => Trader) private traders;

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata key, SwapParams calldata params, address)
        internal override returns (uint24)
    {
        (, int24 tick) = _price(key);
        if (!initialized) {
            initialized = true;
            averageTick = int256(tick) * 1_000_000;
            observedAt = block.timestamp;
        }
        int256 momentum = int256(tick) * 1_000_000 - averageTick;
        if (params.zeroForOne) momentum = -momentum;
        if (block.timestamp - launchTime <= 120 && momentum >= 0) return 100_000;
        Trader memory trader = traders[tx.origin];
        if (trader.seen && trader.direction != params.zeroForOne && _large(key, params)) return 100_000;
        return 6_000;
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta, address)
        internal override
    {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - observedAt;
        averageTick += (int256(tick) * 1_000_000 - averageTick) * int256(dt) / int256(300 + dt);
        observedAt = block.timestamp;
        traders[tx.origin] = Trader(true, params.zeroForOne);
    }

    function _large(PoolKey calldata key, SwapParams calldata params) private view returns (bool) {
        (uint160 sqrtPrice,) = _price(key);
        uint256 liquidity = _liquidity(key);
        if (liquidity == 0 || sqrtPrice == 0) return false;
        int256 specified = params.amountSpecified;
        uint256 amount = specified < 0 ? uint256(-(specified + 1)) + 1 : uint256(specified);
        uint256 q = 1 << 96;
        uint256 normalized;
        if (params.zeroForOne == (specified < 0)) {
            if (amount > type(uint256).max / sqrtPrice) return true;
            normalized = amount * sqrtPrice / q;
        } else {
            if (amount > type(uint256).max / q) return true;
            normalized = amount * q / sqrtPrice;
        }
        return normalized > liquidity / 25;
    }
}
