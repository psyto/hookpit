// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-day LP protection.
///  Signals (10%): early price discovery with the trend, early accumulation, a trader reversing a
///  recent trade with size, and large trades against a dislocated price (mean reversion).
///  Otherwise a base fee while a self-measured burden allowance is solvent, else 0.3%.
///  The allowance counts executed swaps as ordinary until their own 5-minute markout shows them
///  toxic, then refunds their fee from the allowance (volume in both tokens, and count).
contract H_claude_g1_155d2056 is HookpitBase {
    int256 private constant SCALE = 1_000_000;
    uint24 private constant HIGH = 100_000;
    uint24 private constant LOW = 3_000;
    uint24 private constant BASEF = 8_500;
    int256 private constant TARGET = 9_500;
    uint256 private constant DISC = 120;
    uint256 private constant ACC = 900;
    uint256 private constant ACCI = 50;
    uint256 private constant REVI = 800;
    uint256 private constant DISI = 200;
    int256 private constant DISM = 500;
    uint256 private constant DISA = 600;
    uint256 private constant LAGT = 300;
    int256 private constant MARK = 30;

    struct Trader {
        uint64 at;
        bool seen;
        bool dir;
    }

    struct Obs {
        uint64 at;
        int24 mid;
        bool dir;
        uint24 fee;
        uint128 a0;
        uint128 a1;
    }

    int256 private avgTick;
    int256 private fastTick;
    uint256 private lastAt;
    bool private inited;
    mapping(address => Trader) private traders;
    mapping(uint256 => Obs) private obs;
    uint256 private head;
    uint256 private tail;
    int256 private cBud;
    int256 private b0Bud;
    int256 private b1Bud;

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata key, SwapParams calldata params, address) internal override returns (uint24) {
        (uint160 sp, int24 tick) = _price(key);
        int256 price = int256(tick) * SCALE;
        if (!inited) {
            inited = true;
            avgTick = price;
            fastTick = price;
            lastAt = block.timestamp;
        }
        int256 mom = price - avgTick;
        int256 fast = price - fastTick;
        if (params.zeroForOne) {
            mom = -mom;
            fast = -fast;
        }
        uint256 age = block.timestamp - launchTime;
        uint256 imp = _impact(key, params, sp);
        Trader memory tr = traders[tx.origin];
        bool solvent = cBud >= 0 && b0Bud >= 0 && b1Bud >= 0;
        uint24 f = solvent ? BASEF : LOW;
        bool discovery = age <= DISC && mom >= 0;
        bool accum = age <= ACC && imp > ACCI && fast >= 0 && fast < 300 * SCALE && mom > 0;
        bool reversal = age > 120 && tr.seen && tr.dir != params.zeroForOne && block.timestamp - tr.at <= 1800
            && imp > REVI;
        bool disloc = age > DISA && imp > DISI && mom < -DISM * SCALE && fast < 0;
        if (discovery || accum || (solvent && (reversal || disloc))) f = HIGH;
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(0, f)
            tstore(1, preTick)
        }
        return f;
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address)
        internal
        override
    {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - lastAt;
        int256 price = int256(tick) * SCALE;
        avgTick += (price - avgTick) * int256(dt) / int256(300 + dt);
        fastTick += (price - fastTick) * int256(dt) / int256(60 + dt);
        lastAt = block.timestamp;
        traders[tx.origin] = Trader(uint64(block.timestamp), true, params.zeroForOne);
        uint256 fee;
        int256 preTick;
        assembly ("memory-safe") {
            fee := tload(0)
            preTick := tload(1)
        }
        _account(params, delta, int256(fee), preTick, tick);
    }

    function _account(SwapParams calldata params, BalanceDelta delta, int256 fee, int256 preTick, int24 postTick)
        private
    {
        int256 c = cBud;
        int256 b0 = b0Bud;
        int256 b1 = b1Bud;
        uint256 h = head;
        uint256 tl = tail;
        for (uint256 i; i < 4 && h < tl; ++i) {
            Obs memory o = obs[h];
            if (block.timestamp < uint256(o.at) + LAGT) break;
            int256 mv = preTick - int256(o.mid);
            if (o.dir) mv = -mv;
            if (mv > MARK) {
                int256 cr = TARGET - int256(uint256(o.fee));
                c -= cr;
                b0 -= cr * int256(uint256(o.a0));
                b1 -= cr * int256(uint256(o.a1));
            }
            delete obs[h];
            ++h;
        }
        int256 a0 = delta.amount0();
        int256 a1 = delta.amount1();
        if (a0 < 0) a0 = -a0;
        if (a1 < 0) a1 = -a1;
        obs[tl] = Obs(
            uint64(block.timestamp),
            int24((preTick + int256(postTick)) / 2),
            params.zeroForOne,
            uint24(uint256(fee)),
            uint128(uint256(a0)),
            uint128(uint256(a1))
        );
        int256 al = TARGET - fee;
        cBud = c + al;
        b0Bud = b0 + al * a0;
        b1Bud = b1 + al * a1;
        head = h;
        tail = tl + 1;
    }

    function _impact(PoolKey calldata key, SwapParams calldata params, uint160 sp) private view returns (uint256) {
        uint256 liq = _liquidity(key);
        if (liq == 0 || sp == 0) return HIGH;
        int256 s = params.amountSpecified;
        uint256 amt = s < 0 ? uint256(-(s + 1)) + 1 : uint256(s);
        uint256 q = 1 << 96;
        uint256 n;
        if (params.zeroForOne == (s < 0)) {
            if (amt > type(uint256).max / sp) return HIGH;
            n = amt * sp / q;
        } else {
            if (amt > type(uint256).max / q) return HIGH;
            n = amt * q / sp;
        }
        if (n > liq * 5) return HIGH;
        return n * 20_000 / liq;
    }
}
