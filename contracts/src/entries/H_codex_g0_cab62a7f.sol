// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

contract H_codex_g0_cab62a7f is HookpitBase {
    int256 private averageTick;
    uint256 private observedAt;
    bool private initialized;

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
        return 8_000;
    }

    function _observe(PoolKey calldata key, SwapParams calldata, BalanceDelta, address)
        internal override
    {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - observedAt;
        averageTick += (int256(tick) * 1_000_000 - averageTick) * int256(dt) / int256(300 + dt);
        observedAt = block.timestamp;
    }
}
