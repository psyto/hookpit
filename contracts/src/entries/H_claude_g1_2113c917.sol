// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-day LP protection.
///  1. Rule signals (10%): early price discovery with the trend, early accumulation, a trader reversing
///     a recent trade with size, and large trades against a dislocated price.
///  2. A logistic toxicity score over generic flow features (time since launch, buy/sell vs the launch
///     direction, momentum vs 5-min and 1-min EMAs of the tick, price impact, time since last swap,
///     multi-swap transactions, returning traders). High score -> 10%, low score -> 0.3%.
///  3. Otherwise a base fee while a self-measured burden allowance is solvent, else 0.3%.
///  The allowance counts executed swaps as ordinary until their own 5-minute markout shows them
///  toxic, then refunds their fee from the allowance (volume in both tokens, and count).
contract H_claude_g1_2113c917 is HookpitBase {
    int256 private constant ZERO = 0;
    uint256 private constant UONE = 1;
    int256 private constant SCALE = 1_000_000;
    uint24 private constant HIGH = 100_000;
    uint24 private constant LOW = 3_000;
    uint24 private constant BASEF = 8_500;
    int256 private constant TARGET = 9_100;
    // 16 int16 coefficients (x1000), packed low to high, in the order of the features in _score.
    bytes32 private constant COEF = 0x00eb0b44fd5b082701a500fc02d2fdf6fe7cfdf0fbae0113fb5f01f4008d008b;
    uint256 private constant NCOEF = 16;
    int256 private constant ZHI = 1_735_000; // logit(0.85) x1e6
    int256 private constant ONE = 1000;
    uint256 private constant EARLY = 120;
    uint256 private constant ACC = 900;
    uint256 private constant ACCI = 50;
    int256 private constant ACCF = 300;
    uint256 private constant REVI = 800;
    uint256 private constant REVT = 1800;
    uint256 private constant DISI = 200;
    int256 private constant DISM = 500;
    uint256 private constant DISA = 600;
    uint256 private constant LAGT = 300; // markout horizon and slow EMA (s)
    uint256 private constant FASTT = 60; // fast EMA (s)
    int256 private constant MARK = 30;
    uint256 private constant SETTLE = 4;
    int256 private constant M2 = 2000;
    int256 private constant M1 = 1000;
    int256 private constant F15 = 150;
    int256 private constant E5 = 500;
    int256 private constant D12 = 12;
    int256 private constant D8 = 8;
    uint256 private constant IMPS = 20_000;
    uint256 private constant IMPM = 5;
    uint256 private constant Q96 = 2 ** 96;
    uint256 private constant TS_FEE = 10;
    uint256 private constant TS_TICK = 11;
    uint256 private constant TS_NTX = 12;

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

    struct Ctx {
        uint256 age;
        uint256 imp;
        uint256 gap;
        int256 mom;
        int256 fast;
        bool zf;
        bool buy;
        bool solvent;
    }

    int256 private avgTick;
    int256 private fastTick;
    uint256 private lastAt;
    bool private inited;
    bool private firstZf;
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
            firstZf = params.zeroForOne;
        }
        Ctx memory c;
        c.zf = params.zeroForOne;
        c.buy = c.zf == firstZf;
        c.gap = block.timestamp - lastAt;
        c.mom = price - avgTick;
        c.fast = price - fastTick;
        if (c.zf) {
            c.mom = -c.mom;
            c.fast = -c.fast;
        }
        c.age = block.timestamp - launchTime;
        c.imp = _impact(key, params, sp);
        c.solvent = cBud >= ZERO && b0Bud >= ZERO && b1Bud >= ZERO;
        uint24 f = _decide(c);
        int256 preTick = int256(tick);
        uint256 s1 = TS_FEE;
        uint256 s2 = TS_TICK;
        assembly ("memory-safe") {
            tstore(s1, f)
            tstore(s2, preTick)
        }
        return f;
    }

    function _decide(Ctx memory c) private view returns (uint24) {
        Trader memory tr = traders[tx.origin];
        bool discovery = c.age <= EARLY && c.mom >= ZERO;
        bool accum = c.age <= ACC && c.imp > ACCI && c.fast >= ZERO && c.fast < ACCF * SCALE && c.mom > ZERO;
        bool reversal =
            c.age > EARLY && tr.seen && tr.dir != c.zf && block.timestamp - tr.at <= REVT && c.imp > REVI;
        bool disloc = c.age > DISA && c.imp > DISI && c.mom < -DISM * SCALE && c.fast < ZERO;
        if (discovery || accum || (c.solvent && (reversal || disloc))) return HIGH;
        int256 z = _score(c, tr.seen);
        if (z > ZHI && c.solvent) return HIGH;
        if (z < ZERO) return LOW;
        return c.solvent ? BASEF : LOW;
    }

    /// Logistic score x1e6 (features x1000, coefficients x1000).
    function _score(Ctx memory c, bool seen) private view returns (int256 z) {
        uint256 ntx;
        uint256 s3 = TS_NTX;
        assembly ("memory-safe") {
            ntx := tload(s3)
        }
        int256 e1 = c.age < EARLY ? ONE : ZERO;
        int256 e9 = c.age < ACC ? ONE : ZERO;
        int256 b = c.buy ? ONE : ZERO;
        int256 m2 = _cl(c.mom, M2);
        uint256 p = uint256(COEF);
        (z, p) = _add(z, p, ONE);
        (z, p) = _add(z, p, _lg(c.age) / int256(NCOEF));
        (z, p) = _add(z, p, e1);
        (z, p) = _add(z, p, e9);
        (z, p) = _add(z, p, b);
        (z, p) = _add(z, p, m2);
        (z, p) = _add(z, p, _cl(c.fast, M1));
        (z, p) = _add(z, p, c.buy ? m2 : -m2);
        (z, p) = _add(z, p, _lg(c.imp) / D12);
        (z, p) = _add(z, p, _lg(c.gap) / D8);
        (z, p) = _add(z, p, ntx != 0 ? ONE : ZERO);
        (z, p) = _add(z, p, _cl(c.fast, F15));
        (z, p) = _add(z, p, e1 * _cl(c.mom, E5) / ONE);
        (z, p) = _add(z, p, e9 * _cl(c.mom, M1) / ONE);
        (z, p) = _add(z, p, e9 * b / ONE);
        (z, p) = _add(z, p, seen ? ONE : ZERO);
    }

    function _add(int256 z, uint256 p, int256 x) private pure returns (int256, uint256) {
        return (z + int256(int16(uint16(p))) * x, p >> NCOEF);
    }

    /// clamp(v / SCALE, -a, a) / a, x1000
    function _cl(int256 v, int256 a) private pure returns (int256) {
        int256 lim = a * SCALE;
        if (v > lim) v = lim;
        if (v < -lim) v = -lim;
        return v * ONE / lim;
    }

    /// piecewise-linear log2(1 + x), x1000
    function _lg(uint256 x) private pure returns (int256) {
        x += UONE;
        uint256 m;
        uint256 y = x;
        while (y > UONE) {
            y >>= UONE;
            ++m;
        }
        uint256 k = uint256(ONE);
        return int256(m * k + ((x - (UONE << m)) * k >> m));
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address)
        internal
        override
    {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - lastAt;
        int256 price = int256(tick) * SCALE;
        avgTick += (price - avgTick) * int256(dt) / int256(LAGT + dt);
        fastTick += (price - fastTick) * int256(dt) / int256(FASTT + dt);
        lastAt = block.timestamp;
        traders[tx.origin] = Trader(uint64(block.timestamp), true, params.zeroForOne);
        uint256 fee;
        int256 preTick;
        uint256 s1 = TS_FEE;
        uint256 s2 = TS_TICK;
        uint256 s3 = TS_NTX;
        uint256 one = UONE;
        assembly ("memory-safe") {
            fee := tload(s1)
            preTick := tload(s2)
            tstore(s3, one)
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
        for (uint256 i; i < SETTLE && h < tl; ++i) {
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
        if (a0 < ZERO) a0 = -a0;
        if (a1 < ZERO) a1 = -a1;
        obs[tl] = Obs(
            uint64(block.timestamp),
            int24((preTick + int256(postTick)) / int256(UONE + UONE)),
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
        tail = tl + UONE;
    }

    function _impact(PoolKey calldata key, SwapParams calldata params, uint160 sp) private view returns (uint256) {
        uint256 liq = _liquidity(key);
        if (liq == 0 || sp == 0) return HIGH;
        int256 s = params.amountSpecified;
        uint256 amt = s < ZERO ? uint256(-(s + int256(UONE))) + UONE : uint256(s);
        uint256 n;
        if (params.zeroForOne == (s < ZERO)) {
            if (amt > type(uint256).max / sp) return HIGH;
            n = amt * sp / Q96;
        } else {
            if (amt > type(uint256).max / Q96) return HIGH;
            n = amt * Q96 / sp;
        }
        if (n > liq * IMPM) return HIGH;
        return n * IMPS / liq;
    }
}
