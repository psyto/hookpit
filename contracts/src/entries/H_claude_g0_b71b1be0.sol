// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-day LP protection.
///  Raw fee: 10% in the first minute, 3% in the first 30 minutes, 10% for trades that go against a
///  large (>~20%) price move of the last ~5 minutes (reversion trades), else 0.5%.
///  A budget guard then clamps the fee so the running average fee over swaps that happened
///  (volume-weighted in token0 and token1, and count-weighted) stays at or under TARGET.
contract H_claude_g0_b71b1be0 is HookpitBase {
    uint256 internal constant TARGET = 13_000; // running-average budget (pips)
    uint256 internal constant BASE = 5_000;
    uint256 internal constant FLOOR = 3_000;
    uint256 internal constant HI = 100_000;
    uint256 internal constant MID = 30_000;
    uint256 internal constant T1 = 60;
    uint256 internal constant T2 = 1800;
    uint256 internal constant LAG = 5; // minutes
    int256 internal constant MOVE = 2000; // ticks
    uint256 internal constant Q = 2 ** 96;
    uint256 internal constant BIG = 2 ** 128;
    uint256 internal constant SAFE = 2 ** 120;
    bytes32 internal constant FSLOT = keccak256("hook.fee");

    mapping(uint256 => int256) internal minTick; // minute -> last post-swap tick
    mapping(uint256 => bool) internal hasMin;
    uint256 internal v0;
    uint256 internal s0;
    uint256 internal v1;
    uint256 internal s1;
    uint256 internal cnt;
    uint256 internal sf;

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _mulDiv(uint256 a, uint256 b, uint256 d) internal pure returns (uint256) {
        if (a == 0 || b == 0) return 0;
        if (a <= type(uint256).max / b) return (a * b) / d;
        uint256 hi = a / d;
        if (hi >= SAFE || b >= SAFE) return BIG;
        return hi * b + ((a % d) * b) / d;
    }

    function _cap(uint256 x) internal pure returns (uint256) {
        return x > BIG ? BIG : x;
    }

    function _lim(uint256 v, uint256 s, uint256 x) internal pure returns (uint256) {
        if (x == 0) return HI;
        uint256 allow = TARGET * (v + x);
        if (allow <= s) return 0;
        return (allow - s) / x;
    }

    function _fee(PoolKey calldata key, SwapParams calldata params, address) internal override returns (uint24) {
        uint256 dt = block.timestamp - launchTime;
        (uint160 sp, int24 tk) = _price(key);
        int256 tick = int256(tk);
        int256 sgn = params.zeroForOne ? -1 : int256(1);

        uint256 f = BASE;
        if (dt < T1) {
            f = HI;
        } else {
            if (dt < T2) f = MID;
            uint256 cm = dt / 60;
            if (cm >= LAG) {
                uint256 m = cm - LAG;
                for (uint256 i = 0; i < 5; i++) {
                    if (hasMin[m]) {
                        if (sgn * (tick - minTick[m]) < -MOVE) f = HI;
                        break;
                    }
                    if (m == 0) break;
                    m--;
                }
            }
        }
        uint256 raw = f;

        if (dt >= T1) {
            int256 as_ = params.amountSpecified;
            uint256 a = _cap(as_ < 0 ? uint256(-as_) : uint256(as_));
            bool specIs0 = params.zeroForOne == (as_ < 0);
            uint256 a0;
            uint256 a1;
            uint256 p = uint256(sp);
            if (p == 0) p = Q;
            if (specIs0) {
                a0 = a;
                a1 = _cap(_mulDiv(_mulDiv(a, p, Q), p, Q));
            } else {
                a1 = a;
                a0 = _cap(_mulDiv(_mulDiv(a, Q, p), Q, p));
            }
            uint256 l = _lim(v0, s0, a0);
            if (l < f) f = l;
            l = _lim(v1, s1, a1);
            if (l < f) f = l;
            l = _lim(cnt, sf, 1);
            if (l < f) f = l;
        }
        uint256 fl = raw < FLOOR ? raw : FLOOR;
        if (f < fl) f = fl;
        if (f > HI) f = HI;

        bytes32 slot = FSLOT;
        assembly ("memory-safe") {
            tstore(slot, f)
        }
        return uint24(f);
    }

    function _observe(PoolKey calldata key, SwapParams calldata, BalanceDelta delta, address) internal override {
        (, int24 tk) = _price(key);
        uint256 cm = (block.timestamp - launchTime) / 60;
        minTick[cm] = int256(tk);
        hasMin[cm] = true;

        uint256 f;
        bytes32 slot = FSLOT;
        assembly ("memory-safe") {
            f := tload(slot)
        }
        int256 d0 = int256(delta.amount0());
        int256 d1 = int256(delta.amount1());
        uint256 a0 = _cap(d0 < 0 ? uint256(-d0) : uint256(d0));
        uint256 a1 = _cap(d1 < 0 ? uint256(-d1) : uint256(d1));
        v0 += a0;
        s0 += f * a0;
        v1 += a1;
        s1 += f * a1;
        cnt += 1;
        sf += f;
    }
}
