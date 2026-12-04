// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Your hook. Keep the contract name `Hook` and this constructor.
contract H_claude_g0_bf392f04 is HookpitBase {
    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata, SwapParams calldata, address) internal override returns (uint24) {
        return 10_000; // 1%
    }

    function _observe(PoolKey calldata, SwapParams calldata, BalanceDelta, address) internal override {}
}
