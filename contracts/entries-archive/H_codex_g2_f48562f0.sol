// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g2_f48562f0 is HookpitBase {
    uint256 private constant C1800 = 1800;
    uint256 private constant C600 = 600;
    uint256 private constant C8 = C4 * C2;
    uint256 private constant C120 = 120;
    uint256 private constant C0 = 0;
    uint256 private constant C180 = 180;
    uint256 private constant C30 = 30;
    uint256 private constant C5 = 5;
    uint256 private constant C3 = 3;
    uint256 private constant C2 = 2;
    uint256 private constant C1 = 1;
    uint256 private constant C4 = 4;
    uint256 private constant C96 = 96;
    uint256 private constant C16 = 16;
    uint256 private constant C20 = 20;
    uint256 private constant C100 = 100;

    int256 private averageTick;
    int256 private fastTick;
    uint256 private lastBlock;
    uint256 private observedAt;
    bool private initialized;
    bool private launchDirection;
    int256 private netFlow;
    int256 private totalFlow;
    uint256 private constant FLOW_WINDOW = C120;

    struct Trader {
        uint64 at;
        bool seen;
        bool direction;
        uint32 count;
    }
    mapping(address => Trader) private traders;
    int256 private constant SCALE = 1_000_000;
    uint24 private constant HIGH = 100_000;
    uint24 private constant LOW = 3_000;
    uint24 private constant TARGET = 9_000;
    uint24 private constant BASE = 12_000;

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
    // Pending executions are provisionally ordinary. Mature favorable trader
    // markouts remove their fee expenditure from these three allowances.
    int256 private countBudget;
    int256 private token0Budget;
    int256 private token1Budget;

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
        int256 momentum = price - averageTick;
        if (params.zeroForOne) momentum = -momentum;
        uint256 age = block.timestamp - launchTime;
        uint256 impact = _impact(key, params, sqrtPrice);
        bool solvent = countBudget >= int256(C0) && token0Budget >= int256(C0) && token1Budget >= int256(C0);
        uint24 f = solvent ? BASE : LOW;
        int256 directionalFlow = params.zeroForOne ? -netFlow : netFlow;
        Trader memory trader = traders[tx.origin];
        bool protect = age <= C600 && params.zeroForOne == launchDirection;
        protect = protect || (age > C120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= 3600 && impact > 800);
        protect = protect || (age <= C1800 && impact > C30 && directionalFlow * int256(C5) > totalFlow * int256(C2));
        protect = protect || (age > C180 && momentum < -1000 * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        bool strong = prediction > int256(uint256(TARGET));
        if ((protect && prediction > int256(uint256(HIGH) / C20)) || (solvent && prediction > int256(uint256(HIGH) / C20)) || strong) f = HIGH;
        if (!protect && !strong) f = _capFee(params, sqrtPrice, f);
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(C0, f)
            tstore(C1, preTick)
            tstore(C2, impact)
        }
        return f;
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address) internal override {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - observedAt;
        _updateFlow(params.zeroForOne, dt);
        int256 price = int256(tick) * SCALE;
        averageTick += (price - averageTick) * int256(dt) / int256(C180 + dt);
        fastTick += (price - fastTick) * int256(dt) / int256(C30 + dt);
        observedAt = block.timestamp;
        lastBlock = block.number;
        Trader storage tr = traders[tx.origin];
        tr.at = uint64(block.timestamp);
        tr.seen = true;
        tr.direction = params.zeroForOne;
        if (tr.count < type(uint32).max) ++tr.count;
        uint24 fee;
        int256 preTick;
        assembly ("memory-safe") {
            fee := tload(C0)
            preTick := tload(C1)
        }
        _updateHistory(preTick, tick, dt);
        _account(params, delta, fee, preTick, tick);
    }

    function _updateFlow(bool direction, uint256 dt) private {
        int256 impact;
        assembly ("memory-safe") { impact := tload(C2) }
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
        uint256 head = first;
        uint256 tail = next;
        // Bound settlement work independently of the number of earlier swaps.
        // Use the current pre-swap tick so this execution cannot mark its own history.
        for (uint256 i; i < C4 && head < tail; ++i) {
            Observation memory old = observations[head];
            if (block.timestamp < uint256(old.at) + 300) break;
            int256 move = tick - old.entryTick;
            if (old.direction) move = -move;
            if (move > int256(C0)) {
                int256 credit = int256(uint256(TARGET)) - int256(uint256(old.fee));
                c -= credit;
                b0 -= credit * int256(uint256(old.amount0));
                b1 -= credit * int256(uint256(old.amount1));
            }
            delete observations[head];
            ++head;
        }
        countBudget = c;
        token0Budget = b0;
        token1Budget = b1;
        first = head;
    }

    function _account(SwapParams calldata params, BalanceDelta delta, uint24 fee, int256 preTick, int24 postTick)
        private
    {
        // At the target fee no allowance changes, so no settlement record is needed.
        if (fee == TARGET) return;
        uint256 tail = next;
        int256 a0 = delta.amount0();
        int256 a1 = delta.amount1();
        if (a0 < int256(C0)) a0 = -a0;
        if (a1 < int256(C0)) a1 = -a1;
        observations[tail] = Observation(
            uint64(block.timestamp),
            int24((preTick + postTick) / int256(C2)),
            params.zeroForOne,
            fee,
            uint128(uint256(a0)),
            uint128(uint256(a1))
        );
        int256 allowance = int256(uint256(TARGET)) - int256(uint256(fee));
        countBudget += allowance;
        token0Budget += allowance * a0;
        token1Budget += allowance * a1;
        next = tail + C1;
    }

    function _impact(PoolKey calldata key, SwapParams calldata params, uint160 sqrtPrice)
        private
        view
        returns (uint256)
    {
        uint256 liquidity = _liquidity(key);
        if (liquidity == C0 || sqrtPrice == C0) return C0;
        int256 specified = params.amountSpecified;
        uint256 amount = specified < int256(C0) ? uint256(-(specified + int256(C1))) + C1 : uint256(specified);
        uint256 q = C1 << C96;
        uint256 normalized;
        if (params.zeroForOne == (specified < int256(C0))) {
            if (amount > type(uint256).max / sqrtPrice) return HIGH;
            normalized = amount * sqrtPrice / q;
        } else {
            if (amount > type(uint256).max / q) return HIGH;
            normalized = amount * q / sqrtPrice;
        }
        // Saturate before scaling, including for unusually large specified amounts.
        if (normalized > liquidity * C5) return HIGH;
        return normalized * 20_000 / liquidity;
    }

    uint256 private constant C24 = C16 + C8;
    struct History { int64 middle; int64 slow; uint64 volatility; uint64 activity; }
    struct Range { int24 initial; int24 high; int24 low; int24 last; bool ready; }
    History private history;
    Range private range;
    enum Feature { Age, Impact, Mom, Fast, Buy, Flow, Gap, Seen, Reversal, TraderGap, Unused, Count, LaunchMom, LaunchFast, LinearImpact, Block, Middle, Slow, LaunchReturn, Drawdown, Recovery, Volatility, RelativeImpact, Activity }

    function _prediction(bool direction, int24 tick, uint256 impact, uint256 age) private view returns (int256 score) {
        int256[C16] memory x;
        int256 mom = int256(tick) * SCALE - averageTick;
        int256 fast = int256(tick) * SCALE - fastTick;
        if (direction) { mom = -mom; fast = -fast; }
        bool buy = direction == launchDirection;
        Trader memory tr = traders[tx.origin];
        x[uint256(Feature.Age)] = _log(age);
        x[uint256(Feature.Impact)] = _log(impact);
        x[uint256(Feature.Mom)] = _clamp(mom / (int256(C20) * SCALE));
        x[uint256(Feature.Fast)] = _clamp(fast / (int256(C5) * SCALE));
        x[uint256(Feature.Buy)] = buy ? int256(C100) : int256(C0);
        if (totalFlow > int256(C0)) x[uint256(Feature.Flow)] = (direction ? -netFlow : netFlow) * int256(C100) / totalFlow;
        x[uint256(Feature.Gap)] = _log(block.timestamp - observedAt);
        x[uint256(Feature.Seen)] = tr.seen ? int256(C100) : int256(C0);
        x[uint256(Feature.Reversal)] = tr.seen && tr.direction != direction ? int256(C100) : int256(C0);
        x[uint256(Feature.TraderGap)] = _log(tr.seen ? block.timestamp - tr.at : HIGH);
        x[uint256(Feature.Count)] = _log(tr.count);
        x[uint256(Feature.LaunchMom)] = _clamp((buy ? mom : -mom) / (int256(C20) * SCALE));
        x[uint256(Feature.LaunchFast)] = _clamp((buy ? fast : -fast) / (int256(C5) * SCALE));
        x[uint256(Feature.LinearImpact)] = _clamp(int256(impact) / int256(C20 / C2));
        x[uint256(Feature.Block)] = lastBlock == block.number ? int256(C100) : int256(C0);
        _historyFeatures(x, direction, tick, impact);
        score += _tree(0x00000000002ee02ee7ed501c50017fd127d127e82c001ac56055513fce6ed521, x);
        score += _tree(0x00000000002ee02ee7f4081aafd5bff3bfd127f22c001ac5aa05513fce5ad601, x);
        score += _tree(0x00000000002ee02ee7f08813a7d28818bfd127f374001b041d04b8bfce2ed481, x);
        score += _tree(0x000000000003e82ee00a47eee7d127d1201ecfd12442e0090b6940bfccc47736, x);
        score += _tree(0x00000000002ee02ee7f6401c67fd87d86fd127f8ac0013055c54b8bfce2ed481, x);
        score += _tree(0x00000000002ee02ee7d12005dfe4a8025fd127fbec001ea6c225513fce5ad0ce, x);
        score += _tree(0x0000000007f9d02ee00d77f3bfd1202ee02207d12442e009740ba03fcd585dd6, x);
        score += _tree(0x0000000007ed482ee7f6b011cfd76ff97fd1200f2de5d885a800a83fce26d3c1, x);
        score += _tree(0x0000000007f6302ee008cff3b7d1202ee01907dc4c42e0095e0920bfccb073f6, x);
        score += _tree(0x000000000002d81ebff5f7d127dc3ffad7d127f81e75144baa03315b061ad3c1, x);
        score += _tree(0x0000000007dfe02ee7dd08016fe04fd12011cfde9dd5de27096900bfccfc7376, x);
        score += _tree(0x0000000007f4302e4ff7f80e07f45fd7afd127f5fc42db054772c1bfce16d3c1, x);
        score += _tree(0x00000000002ee00567f2302b67d2282ee0240fe026994261740d605b05745176, x);
        score += _tree(0x0000000007df482ee00dd7f967fe97de0fd127ff3338a009585cba7b0206d241, x);
        score += _tree(0x0000000007fb1015302ee7f2e7dbb02ee0177fd122689cc7760ba06751a45eb6, x);
        score += _tree(0x0000000007ffc82ee7fd0fd1200237e2afd127f33de02e81585d2a401206d241, x);
        score += _tree(0x0000000007d1200d97fe4819affc9fddbfd1d7f0c585f141011d2a77c2303096, x);
        score += _tree(0x000000000000582ee7fd67d127f757dc3fd327fadde02e80913cea401206d241, x);
        score += _tree(0x0000000007ef301757ff48163ff1d7da0ff6c0215988a145db60984bb7c416c1, x);
        score += _tree(0x0000000007d127ed1001702ee7d12008580d97fa9b9cff41617802338bbe1ec0, x);
        score += _tree(0x0000000007ff202ee7f2580427d68801a7e0800f6ea52305974a596e977c1096, x);
        score += _tree(0x0000000007dc9815302e100257e4a82ee015f7d124003345760ba077c1a45eb6, x);
        score += _tree(0x0000000007ee882ee7e77001a00f87e98fd62ffc3d14a9cd685d2a6f1606d181, x);
        score += _tree(0x0000000007f18813dff9c010fff8902ee7e1b7d12188a02b600d704bb544b6c1, x);
        score += _tree(0x0000000007d127f2782ee00f07efb82ee7db5004bb9ce75d677f613bc6c8bbc0, x);
        score += _tree(0x000000000000202ee7fe7fd127d4ffeff82757e515e02e81a809cbc0134a9001, x);
        score += _tree(0x0000000007ed582ee02ee00237d607f1382547e785e82ea3a80a0bc60b4a9001, x);
        score += _tree(0x0000000007db27fff818dfd7a81ecfd1202ee010bc6c1ca08d32f16b83ba49d1, x);
        score += _tree(0x0000000007db681be7d127ee97f17018201247f957d4a0acef16d8e147781df0, x);
        score += _tree(0x0000000007fc28257809d7d1200a682ee7f8bfd125e83ee9972d701c42bee991, x);
        score += _tree(0x0000000007de68162fd127ef57eb880f180487f01fd4a0ad015fba61460c7df0, x);
        score += _tree(0x0000000007d127fcf02ee00f8006e82ee7d127e14fcb2c99940a4b5d02e80982, x);
    }

    function _tree(uint256 packed, int256[C24] memory x) private pure returns (int256) {
        uint256 node;
        for (uint256 depth; depth < C3; ++depth) {
            uint256 v = (packed >> (node * (C8 + C5))) & (uint256(type(uint16).max) >> C3);
            node = node * C2 + C1 + (x[v & (C16 * C2 - C1)] > int256(v >> C5) - int256((uint256(type(uint8).max) + C1) / C2) ? C1 : C0);
        }
        return int256(int16(uint16(packed >> ((C8 - C1) * (C8 + C5) + (node - (C8 - C1)) * C16))));
    }

    function _historyFeatures(int256[C24] memory x, bool direction, int24 tick, uint256 impact) private view {
        History memory h = history;
        Range memory r = range;
        int256 p = int256(tick) * SCALE;
        if (r.ready) {
            x[uint256(Feature.Middle)] = _clamp((direction ? int256(h.middle) - p : p - int256(h.middle)) / int256(C20 * C2) / SCALE);
            x[uint256(Feature.Slow)] = _clamp((direction ? int256(h.slow) - p : p - int256(h.slow)) / int256(C100) / SCALE);
            int256 sign = launchDirection ? -int256(C1) : int256(C1);
            x[uint256(Feature.LaunchReturn)] = _clamp((int256(tick) - r.initial) * sign / int256(C100));
            x[uint256(Feature.Drawdown)] = _clamp((int256(tick) - r.high) * sign / int256(C20 * C2));
            x[uint256(Feature.Recovery)] = _clamp((int256(tick) - r.low) * sign / int256(C20 * C2));
        }
        x[uint256(Feature.Volatility)] = _clamp(int256(uint256(h.volatility)) / int256(C20 / C2) / SCALE);
        uint256 vol = h.volatility;
        if (vol < uint256(SCALE)) vol = uint256(SCALE);
        x[uint256(Feature.RelativeImpact)] = _clamp(int256(impact * uint256(SCALE) * (C20 / C2) / vol));
        x[uint256(Feature.Activity)] = _logValue(h.activity, uint256(SCALE));
    }

    function _updateHistory(int256 preTick, int24 tick, uint256 dt) private {
        History memory h = history;
        Range memory r = range;
        if (!r.ready) {
            h.middle = int64(preTick * SCALE);
            h.slow = h.middle;
            r.initial = r.high = r.low = r.last = int24(preTick);
            r.ready = true;
        }
        int256 p = int256(tick) * SCALE;
        h.middle = int64(int256(h.middle) + (p - h.middle) * int256(dt) / int256(C600 + dt));
        h.slow = int64(int256(h.slow) + (p - h.slow) * int256(dt) / int256(C1800 + dt));
        int256 movement = (preTick - r.last) * SCALE;
        if (movement < int256(C0)) movement = -movement;
        uint256 elapsed = dt > C0 ? dt : C1;
        h.volatility = uint64(uint256(int256(uint256(h.volatility)) + (movement - int256(uint256(h.volatility))) * int256(elapsed) / int256(C120 + elapsed)));
        h.activity = uint64(uint256(h.activity) * C120 / (C120 + dt) + uint256(SCALE));
        int24 high = tick > preTick ? tick : int24(preTick);
        int24 low = tick < preTick ? tick : int24(preTick);
        if (launchDirection) { if (low < r.high) r.high = low; if (high > r.low) r.low = high; }
        else { if (high > r.high) r.high = high; if (low < r.low) r.low = low; }
        r.last = tick;
        history = h;
        range = r;
    }

    function _capFee(SwapParams calldata params, uint160 sp, uint24 fee) private view returns (uint24) {
        if (fee <= LOW || sp == C0) return fee;
        int256 specified = params.amountSpecified;
        uint256 amount = specified < int256(C0) ? uint256(-(specified + int256(C1))) + C1 : uint256(specified);
        uint256 q = C1 << C96;
        uint256 a0;
        uint256 a1;
        uint256 normalized;
        if (params.zeroForOne == (specified < int256(C0))) {
            if (amount > type(uint256).max / sp) return LOW;
            normalized = amount * sp / q;
            if (normalized > type(uint256).max / sp) return LOW;
            a0 = amount;
            a1 = normalized * sp / q;
        } else {
            if (amount > type(uint256).max / q) return LOW;
            normalized = amount * q / sp;
            if (normalized > type(uint256).max / q) return LOW;
            a1 = amount;
            a0 = normalized * q / sp;
        }
        if (a0 > uint256(type(int256).max) || a1 > uint256(type(int256).max)) return LOW;
        int256 allowance = countBudget;
        if (a0 > C0 && token0Budget / int256(a0) < allowance) allowance = token0Budget / int256(a0);
        if (a1 > C0 && token1Budget / int256(a1) < allowance) allowance = token1Budget / int256(a1);
        int256 limit = int256(uint256(TARGET)) + allowance;
        if (limit < int256(uint256(LOW))) return LOW;
        if (limit < int256(uint256(fee))) return uint24(uint256(limit));
        return fee;
    }

    function _clamp(int256 x) private pure returns (int256) {
        int256 limit = type(int8).max;
        if (x > limit) return limit;
        if (x < -limit) return -limit;
        return x;
    }

    function _log(uint256 x) private pure returns (int256) {
        return _logValue(x, C1);
    }

    function _logValue(uint256 x, uint256 unit) private pure returns (int256) {
        if (x >= ((C1 << C16) - C1) * unit) return type(int8).max;
        x += unit;
        uint256 y = x / unit;
        uint256 m;
        while (y > C1) { y >>= C1; ++m; }
        uint256 q = C1 << C96;
        y = x * q / unit >> m;
        uint256 result = m * C8;
        for (uint256 j; j < C3; ++j) {
            y = y * y / q;
            if (y >= q * C2) { y /= C2; result += C4 >> j; }
        }
        return int256(result);
    }
}
