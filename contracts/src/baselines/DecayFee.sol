// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Baseline: f0 at launch, halving every `halfLife` seconds, never below `floor`.
///         (Integer halving so Python can reproduce it exactly.)
contract DecayFee is HookpitBase {
    uint24 public immutable F0;
    uint24 public immutable FLOOR;
    uint256 public immutable HALF_LIFE;

    constructor(IPoolManager pm, address authorized, uint24 f0, uint256 halfLife, uint24 floor_)
        HookpitBase(pm, authorized)
    {
        F0 = f0;
        HALF_LIFE = halfLife;
        FLOOR = floor_;
    }

    function _fee(PoolKey calldata, SwapParams calldata, address) internal view override returns (uint24) {
        uint256 halvings = (block.timestamp - launchTime) / HALF_LIFE;
        uint256 f = halvings >= 24 ? 0 : uint256(F0) >> halvings;
        return f < FLOOR ? FLOOR : uint24(f);
    }

    function _observe(PoolKey calldata, SwapParams calldata, BalanceDelta, address) internal override {}
}
