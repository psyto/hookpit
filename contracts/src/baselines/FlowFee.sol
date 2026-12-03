// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Stateful sample used to check the replay (spec §6.4):
///  (1) remembers the price after each swap that happened, and charges HI when the price moved
///      more than 1% since the previous swap that happened, else LO;
///  (2) charges +EXTRA for the 2nd and later swap in the same transaction (transient storage).
contract FlowFee is HookpitBase {
    uint24 public constant LO = 3_000;
    uint24 public constant HI = 20_000;
    uint24 public constant EXTRA = 5_000;
    uint160 public lastSqrt;
    bytes32 constant TSLOT = keccak256("hookpit.flowfee.count");

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata key, SwapParams calldata, address) internal override returns (uint24 f) {
        (uint160 sp,) = _price(key);
        f = LO;
        if (lastSqrt != 0) {
            uint256 a = sp > lastSqrt ? sp - lastSqrt : lastSqrt - sp;
            // |Δ sqrtPrice| / sqrtPrice > 0.5%  (about 1% in price)
            if (a * 200 > lastSqrt) f = HI;
        }
        bytes32 s = TSLOT;
        uint256 n;
        assembly ("memory-safe") {
            n := tload(s)
            tstore(s, add(n, 1))
        }
        if (n > 0) f += EXTRA;
    }

    function _observe(PoolKey calldata key, SwapParams calldata, BalanceDelta, address) internal override {
        (lastSqrt,) = _price(key);
    }
}
