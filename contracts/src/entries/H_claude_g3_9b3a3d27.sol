// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-day LP protection.
///  1. Flow rules at 10%: launch discovery, large round trips, one-sided flow, sharp adverse momentum,
///     and (while the allowance is solvent) large trades against a dislocated price.
///  2. A logistic toxicity score over 22 generic flow features (age, launch side, momentum vs slow and
///     fast tick EMAs, price impact, gap, multi-swap transactions, returning/reversing traders,
///     directional flow share, last move, and EMAs of recently settled toxicity and its direction).
///     Medium score -> 10% while solvent; high score -> 10%.
///  3. Otherwise a base fee while a self-measured burden allowance is solvent, else 0.3%.
///  The allowance counts executed swaps as ordinary until their own 5-minute markout shows them toxic.
contract H_claude_g3_9b3a3d27 is HookpitBase {
    int256 private averageTick;
    int256 private fastTick;
    int256 private lastMove;
    uint256 private observedAt;
    bool private initialized;
    bool private launchDirection;
    int256 private netFlow;
    int256 private totalFlow;

    struct Trader {
        uint64 at;
        bool seen;
        bool direction;
    }

    mapping(address => Trader) private traders;

    struct Observation {
        uint64 at;
        int24 entryTick;
        bool direction;
        uint24 fee;
        uint128 amount0;
        uint128 amount1;
    }

    mapping(uint256 => Observation) private observations;
    uint256 private first;
    uint256 private next;
    int256 private countBudget;
    int256 private token0Budget;
    int256 private token1Budget;
    // EMAs of settled toxicity (x1000) and of its direction (+ for oneForZero toxic trades).
    int256 private recentToxic;
    int256 private recentDir;
    // Executed volume per token, to express the allowance as an average fee slack in pips.
    int256 private volume0;
    int256 private volume1;

    int256 private constant SCALE = 1_000_000;
    int256 private constant ONE = 1000;
    uint24 private constant HIGH = 100_000;
    uint24 private constant LOW = 3_000;
    uint24 private constant TARGET = 9_000;
    int256 private constant TH1 = 500_000;
    int256 private constant TH2 = 2_000_000;
    uint256 private constant FLOW_WINDOW = 120;
    uint256 private constant SLOW_T = 180;
    uint256 private constant FAST_T = 60;
    uint256 private constant LAG = 300;
    uint256 private constant REV_T = 3600;
    // 22 int16 weights (x1000), low to high, in the order of the features in _score.
    bytes32 private constant W_A = 0x00d80c5efa1008e600acff72004d040cff09007afb8a011bfa5affe3f7f8006b;
    bytes32 private constant W_B = 0x0000000000000000000000000000000000000000fcab009cfdceff5d03a200a2;
    uint256 private constant SH = 16;

    int256 private constant ZERO = 0;
    uint256 private constant UZERO = 0;
    uint256 private constant UONE = 1;
    uint256 private constant UTWO = 2;
    uint256 private constant UTHREE = 3;
    uint256 private constant LOOPS = 4;
    int256 private constant FIVE = 5;
    int256 private constant MARK = 30;
    uint256 private constant DISC_AGE = 180;
    uint256 private constant EARLY = 120;
    uint256 private constant MID = 900;
    uint256 private constant REV_IMP = 800;
    uint256 private constant DIS_AGE = 600;
    uint256 private constant DIS_IMP = 500;
    int256 private constant DIS_MOM = 1000;
    uint256 private constant FLOW_AGE = 1800;
    uint256 private constant FLOW_IMP = 30;
    int256 private constant MOM2 = 1500;
    int256 private constant C2000 = 2000;
    int256 private constant C500 = 500;
    int256 private constant C200 = 200;
    int256 private constant C150 = 150;
    int256 private constant D12 = 12;
    int256 private constant D16 = 16;
    int256 private constant D8 = 8;
    uint256 private constant Q96 = 2 ** 96;
    uint256 private constant IMPS = 20_000;
    int256 private constant ALPHA = 20;
    uint24 private constant MIDF = 30_000;
    uint256 private constant LATE = 14_400;
    int256 private constant HARD = 1000;
    int256 private constant TI = 800_000;
    uint24 private constant FI = 20_000;

    struct Ctx {
        uint256 age;
        uint256 impact;
        int256 momentum;
        int256 fast;
        int256 last;
        int256 dfr;
        bool zf;
        bool buy;
        bool seen;
        bool rev;
    }

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata key, SwapParams calldata params, address) internal override returns (uint24) {
        (uint160 sqrtPrice, int24 tick) = _price(key);
        _settle(int256(tick));
        int256 price = int256(tick) * SCALE;
        if (!initialized) {
            initialized = true;
            launchDirection = params.zeroForOne;
            averageTick = price;
            fastTick = price;
            observedAt = block.timestamp;
        }
        Ctx memory c;
        c.zf = params.zeroForOne;
        c.buy = c.zf == launchDirection;
        c.momentum = price - averageTick;
        c.fast = price - fastTick;
        c.last = lastMove * SCALE;
        if (c.zf) {
            c.momentum = -c.momentum;
            c.fast = -c.fast;
            c.last = -c.last;
        }
        c.age = block.timestamp - launchTime;
        c.impact = _impact(key, params, sqrtPrice);
        bool solvent = countBudget >= ZERO && token0Budget >= ZERO && token1Budget >= ZERO;
        int256 directionalFlow = c.zf ? -netFlow : netFlow;
        if (totalFlow > ZERO) c.dfr = directionalFlow * ONE / totalFlow;
        uint24 f = solvent ? TARGET : LOW;
        {
            Trader memory trader = traders[tx.origin];
            c.seen = trader.seen;
            c.rev = trader.seen && trader.direction != c.zf && block.timestamp - trader.at <= REV_T;
            bool discovery = c.age <= DISC_AGE && c.buy;
            bool reversal = c.age > EARLY && c.rev && c.impact > REV_IMP;
            bool dislocation = c.age > DIS_AGE && c.impact > DIS_IMP && c.momentum < -DIS_MOM * SCALE;
            if (discovery || reversal || (solvent && dislocation)) f = HIGH;
        }
        if (c.age <= FLOW_AGE && c.impact > FLOW_IMP && directionalFlow * FIVE > totalFlow * int256(UTHREE)) f = HIGH;
        if (c.age > DISC_AGE && c.momentum < -MOM2 * SCALE && directionalFlow * int256(UTWO) > -totalFlow) f = HIGH;
        int256 z = _score(c);
        if (!solvent && z > TI && f < FI) f = FI;
        if (solvent && z > ZERO && f < MIDF) f = MIDF;
        if ((z > TH1 && solvent) || z > TH2) f = HIGH;
        // Safety net: late in the day, never charge above the base fee while the measured burden is high.
        if (f > TARGET) {
            int256 sl = _slack();
            // Deep deficit after the first hour also falls back to the base fee.
            if ((c.age > LATE && sl < -HARD) || (c.age > REV_T && sl < -int256(uint256(LOW)))) f = LOW;
        }
        int256 preTick = int256(tick);
        uint256 impact = c.impact;
        assembly ("memory-safe") {
            tstore(UZERO, f)
            tstore(UONE, preTick)
            tstore(UTWO, impact)
        }
        return f;
    }

    /// Logistic score x1e6 (features x1000, weights x1000).
    function _score(Ctx memory c) private view returns (int256 z) {
        uint256 k;
        assembly ("memory-safe") {
            k := tload(UTHREE)
        }
        int256 e1 = c.age < EARLY ? ONE : ZERO;
        int256 e9 = c.age < MID ? ONE : ZERO;
        int256 b = c.buy ? ONE : ZERO;
        int256 m2 = _cl(c.momentum, C2000);
        int256 li = _lg(c.impact) / D12;
        uint256 p = uint256(W_A);
        (z, p) = _add(z, p, ONE);
        (z, p) = _add(z, p, _lg(c.age) / D16);
        (z, p) = _add(z, p, e1);
        (z, p) = _add(z, p, e9);
        (z, p) = _add(z, p, b);
        (z, p) = _add(z, p, m2);
        (z, p) = _add(z, p, _cl(c.fast, ONE));
        (z, p) = _add(z, p, c.buy ? m2 : -m2);
        (z, p) = _add(z, p, li);
        (z, p) = _add(z, p, _lg(block.timestamp - observedAt) / D8);
        (z, p) = _add(z, p, k > UZERO ? ONE : ZERO);
        (z, p) = _add(z, p, _cl(c.fast, C150));
        (z, p) = _add(z, p, e1 * _cl(c.momentum, C500) / ONE);
        (z, p) = _add(z, p, e9 * _cl(c.momentum, ONE) / ONE);
        (z, p) = _add(z, p, e9 * b / ONE);
        (z, p) = _add(z, p, c.seen ? ONE : ZERO);
        p = uint256(W_B);
        (z, p) = _add(z, p, c.rev ? ONE : ZERO);
        (z, p) = _add(z, p, c.dfr);
        (z, p) = _add(z, p, _cl(c.last, C200));
        (z, p) = _add(z, p, c.dfr * li / ONE);
        (z, p) = _add(z, p, recentToxic);
        (z, p) = _add(z, p, c.zf ? -recentDir : recentDir);
    }

    function _add(int256 z, uint256 p, int256 x) private pure returns (int256, uint256) {
        return (z + int256(int16(uint16(p))) * x, p >> SH);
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
        uint256 dt = block.timestamp - observedAt;
        _updateFlow(params.zeroForOne, dt);
        int256 price = int256(tick) * SCALE;
        fastTick += (price - fastTick) * int256(dt) / int256(FAST_T + dt);
        averageTick += (price - averageTick) * int256(dt) / int256(SLOW_T + dt);
        observedAt = block.timestamp;
        traders[tx.origin] = Trader(uint64(block.timestamp), true, params.zeroForOne);
        uint24 fee;
        int256 preTick;
        uint256 k;
        assembly ("memory-safe") {
            fee := tload(UZERO)
            preTick := tload(UONE)
            k := tload(UTHREE)
        }
        k += UONE;
        assembly ("memory-safe") {
            tstore(UTHREE, k)
        }
        lastMove = int256(tick) - preTick;
        _account(params, delta, fee, preTick, tick);
    }

    function _slack() private view returns (int256) {
        int256 v0 = volume0;
        int256 v1 = volume1;
        if (v0 == ZERO) v0 = int256(UONE);
        if (v1 == ZERO) v1 = int256(UONE);
        int256 s0 = token0Budget / v0;
        int256 s1 = token1Budget / v1;
        return s0 < s1 ? s0 : s1;
    }

    function _updateFlow(bool direction, uint256 dt) private {
        int256 impact;
        assembly ("memory-safe") {
            impact := tload(UTWO)
        }
        impact *= SCALE;
        int256 window = int256(FLOW_WINDOW);
        int256 denominator = int256(FLOW_WINDOW + dt);
        netFlow = netFlow * window / denominator + (direction ? -impact : impact);
        totalFlow = totalFlow * window / denominator + impact;
    }

    function _settle(int256 tick) private {
        int256 c = countBudget;
        int256 b0 = token0Budget;
        int256 b1 = token1Budget;
        int256 rt = recentToxic;
        int256 rd = recentDir;
        uint256 head = first;
        uint256 tail = next;
        for (uint256 i; i < LOOPS && head < tail; ++i) {
            Observation memory old = observations[head];
            if (block.timestamp < uint256(old.at) + LAG) break;
            int256 move = tick - old.entryTick;
            if (old.direction) move = -move;
            int256 tox = ZERO;
            if (move > MARK) {
                tox = ONE;
                int256 credit = int256(uint256(TARGET)) - int256(uint256(old.fee));
                c -= credit;
                b0 -= credit * int256(uint256(old.amount0));
                b1 -= credit * int256(uint256(old.amount1));
            }
            int256 sd = old.direction ? -tox : tox;
            rt += (tox - rt) / ALPHA;
            rd += (sd - rd) / ALPHA;
            delete observations[head];
            ++head;
        }
        countBudget = c;
        token0Budget = b0;
        token1Budget = b1;
        recentToxic = rt;
        recentDir = rd;
        first = head;
    }

    function _account(SwapParams calldata params, BalanceDelta delta, uint24 fee, int256 preTick, int24 postTick)
        private
    {
        uint256 tail = next;
        int256 a0 = delta.amount0();
        int256 a1 = delta.amount1();
        if (a0 < ZERO) a0 = -a0;
        if (a1 < ZERO) a1 = -a1;
        observations[tail] = Observation(
            uint64(block.timestamp),
            int24((preTick + postTick) / int256(UTWO)),
            params.zeroForOne,
            fee,
            uint128(uint256(a0)),
            uint128(uint256(a1))
        );
        int256 allowance = int256(uint256(TARGET)) - int256(uint256(fee));
        countBudget += allowance;
        volume0 += a0;
        volume1 += a1;
        token0Budget += allowance * a0;
        token1Budget += allowance * a1;
        next = tail + UONE;
    }

    function _impact(PoolKey calldata key, SwapParams calldata params, uint160 sqrtPrice)
        private
        view
        returns (uint256)
    {
        uint256 liquidity = _liquidity(key);
        if (liquidity == UZERO || sqrtPrice == UZERO) return UZERO;
        int256 specified = params.amountSpecified;
        uint256 amount = specified < ZERO ? uint256(-(specified + int256(UONE))) + UONE : uint256(specified);
        uint256 q = Q96;
        uint256 normalized;
        if (params.zeroForOne == (specified < ZERO)) {
            if (amount > type(uint256).max / sqrtPrice) return HIGH;
            normalized = amount * sqrtPrice / q;
        } else {
            if (amount > type(uint256).max / q) return HIGH;
            normalized = amount * q / sqrtPrice;
        }
        if (normalized > liquidity * uint256(FIVE)) return HIGH;
        return normalized * IMPS / liquidity;
    }
}
