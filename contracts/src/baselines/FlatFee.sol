// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Baseline: one fee for every swap.
contract FlatFee is HookpitBase {
    uint24 public immutable FEE;

    constructor(IPoolManager pm, address authorized, uint24 fee_) HookpitBase(pm, authorized) {
        FEE = fee_;
    }

    function _fee(PoolKey calldata, SwapParams calldata, address) internal view override returns (uint24) {
        return FEE;
    }

    function _observe(PoolKey calldata, SwapParams calldata, BalanceDelta, address) internal override {}
}
