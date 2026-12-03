// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Not a contestant. The reference for the bytecode check (tools/check_hook.py): a hook that uses
///         every read the base allows (_price and _liquidity) in both callbacks.
contract RefReads is HookpitBase {
    uint256 public s;

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata key, SwapParams calldata, address) internal override returns (uint24) {
        (uint160 sp,) = _price(key);
        s = sp + _liquidity(key);
        return 3000;
    }

    function _observe(PoolKey calldata key, SwapParams calldata, BalanceDelta, address) internal override {
        (uint160 sp,) = _price(key);
        s = sp + _liquidity(key);
    }
}
