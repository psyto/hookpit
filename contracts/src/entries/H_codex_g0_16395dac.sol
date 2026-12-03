// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

contract H_codex_g0_16395dac is HookpitBase {
    int256 private averageTick;
    int256 private fastTick;
    uint256 private observedAt;
    bool private initialized;
    struct Trader { bool seen; bool direction; }
    mapping(address => Trader) private traders;
    int256 private constant SCALE = 1_000_000;

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata key, SwapParams calldata params, address)
        internal override returns (uint24)
    {
        (uint160 sqrtPrice, int24 tick) = _price(key);
        int256 price = int256(tick) * SCALE;
        if (!initialized) {
            initialized = true;
            averageTick = price;
            fastTick = price;
            observedAt = block.timestamp;
        }
        int256 momentum = price - averageTick;
        int256 fast = price - fastTick;
        if (params.zeroForOne) { momentum = -momentum; fast = -fast; }
        uint256 age = block.timestamp - launchTime;
        if (age <= 120 && momentum >= 0) return 100_000;
        uint256 impact = _impact(key, params, sqrtPrice);
        Trader memory trader = traders[tx.origin];
        if (trader.seen && trader.direction != params.zeroForOne && impact > 800) return 100_000;
        if (age > 600 && impact > 500 && momentum < -1000 * SCALE) return 100_000;
        if (age <= 900 && impact > 50 && fast >= 0 && fast < 300 * SCALE && momentum > 0) return 100_000;
        return 4_000;
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta, address)
        internal override
    {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - observedAt;
        int256 price = int256(tick) * SCALE;
        averageTick += (price - averageTick) * int256(dt) / int256(300 + dt);
        fastTick += (price - fastTick) * int256(dt) / int256(60 + dt);
        observedAt = block.timestamp;
        traders[tx.origin] = Trader(true, params.zeroForOne);
    }

    function _impact(PoolKey calldata key, SwapParams calldata params, uint160 sqrtPrice)
        private view returns (uint256)
    {
        uint256 liquidity = _liquidity(key);
        if (liquidity == 0 || sqrtPrice == 0) return 0;
        int256 specified = params.amountSpecified;
        uint256 amount = specified < 0 ? uint256(-(specified + 1)) + 1 : uint256(specified);
        uint256 q = 1 << 96;
        uint256 normalized;
        if (params.zeroForOne == (specified < 0)) {
            if (amount > type(uint256).max / sqrtPrice) return 100_000;
            normalized = amount * sqrtPrice / q;
        } else {
            if (amount > type(uint256).max / q) return 100_000;
            normalized = amount * q / sqrtPrice;
        }
        if (normalized > liquidity * 5) return 100_000;
        return normalized * 20_000 / liquidity;
    }
}
