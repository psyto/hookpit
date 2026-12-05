// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g7_07e909a1 is HookpitBase {
    uint256 private constant C120 = C15 << (C1 | C2);
    uint256 private constant C0 = 0;
    uint256 private constant C180 = (C1 << (C5 | C2)) | (C1 << C5) | (C4 << C2) | C4;
    uint256 private constant C5 = C4 | C1;
    uint256 private constant C2 = 2;
    uint256 private constant C10000 = 10000;
    uint256 private constant C1 = 1;
    uint256 private constant C4 = C2 << C1;
    uint256 private constant C100 = 100;
    uint256 private constant C20 = C10 << C1;
    uint256 private constant C96 = C100 ^ C4;
    uint256 private constant C40 = C20 << C1;
    uint256 private constant C10 = C5 << C1;
    uint256 private constant C50 = C100 >> C1;
    uint256 private constant C15 = C10 | C5;
    uint256 private constant C63 = ~(type(uint256).max << (C4 | C2));


    // Related counters share slots to keep the first callback under its gas cap.
    int128 private slowNet;
    int128 private slowTotal;
    int128 private countNet;
    int128 private countTotal;
    int128 private slowCountNet;
    int128 private slowCountTotal;
    uint128 private initialLiquidity;
    uint128 private averageLiquidity;
    int128 private netFlow;
    int128 private totalFlow;
    int128 private countBudget;
    int64 private microTick;
    int64 private averageTick;
    int64 private fastTick;
    int64 private slowerTick;
    int64 private volatility;
    int64 private averageImpact;
    uint64 private peakAt;
    uint64 private troughAt;
    uint64 private observedAt;
    uint64 private lastBlock;
    int24 private lastPost;
    int24 private lastMove;
    int24 private initialTick;
    int24 private peakTick;
    int24 private troughTick;
    int32 private recentToxic;
    int32 private recentDirection;
    bool private initialized;
    bool private launchDirection;
    // Moving average of the classifier's offers on matured ordinary flow, in pips x 100.
    uint24 private ordinaryOffer;
    uint256 private constant FLOW_WINDOW = C120;

    struct Trader {
        uint64 at;
        bool seen;
        bool direction;
        uint24 count;
        uint24 settled;
        int48 skill;
        int24 entry;
        uint32 impact;
        uint16 repeats;
    }
    mapping(address => Trader) private traders;
    int256 private constant SCALE = int256(C10000 * C100);
    uint24 private constant HIGH = uint24(C10000 * C10);
    uint24 private constant LOW = uint24((C2 + C1) * C10000 / C10);
    uint24 private constant TARGET = uint24(((((((C5 + C1) + C1) + C1) * C10 + C5) * C10) * C10));
    uint24 private constant BASE = LOW;

    struct Observation {
        uint32 at;
        int24 entryTick;
        bool direction;
        uint24 fee;
        address trader;
        uint8 fraction;
        uint128 amount0;
        uint128 amount1;
    }
    mapping(uint256 => Observation) private observations;
    uint64 private first;
    uint64 private next;
    int128 private pendingCount;
    // Pending executions are provisionally ordinary. Mature favorable trader
    // markouts remove their fee expenditure from these three allowances.
    int256 private pending0;
    int256 private pending1;
    int256 private token0Budget;
    int256 private token1Budget;

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata key, SwapParams calldata params, address) internal override returns (uint24) {
        (uint160 sqrtPrice, int24 tick) = _price(key);
        _settle(int256(tick));
        int256 price = int256(tick) * SCALE;
        if (!initialized) {
            initialized = true;
            uint128 liq0 = _liquidity(key);
            initialLiquidity = liq0;
            averageLiquidity = liq0;
            launchDirection = params.zeroForOne;
            microTick = int64(price);
            peakAt = uint64(block.timestamp);
            troughAt = uint64(block.timestamp);
            averageTick = int64(price);
            fastTick = int64(price);
            slowerTick = int64(price);
            initialTick = tick;
            peakTick = tick;
            troughTick = tick;
            lastPost = tick;
            observedAt = uint64(block.timestamp);
        }
        uint256 age = block.timestamp - launchTime;
        uint256 impact = _impact(key, params, sqrtPrice);
        uint256 liq = _liquidity(key);
        assembly ("memory-safe") { tstore(add(C2, C2), liq) }
        uint24 f = _limit(_desired(params.zeroForOne, tick, impact, age), sqrtPrice, age);
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(C0, f)
            tstore(C1, preTick)
            tstore(C2, impact)
        }
        return f;
    }

    function _desired(bool direction, int24 tick, uint256 impact, uint256 age) private returns (uint24 f) {
        int256 momentum = int256(tick) * SCALE - averageTick;
        if (direction) momentum = -momentum;
        f = LOW;
        bool solvent = countBudget >= int256(C0) && token0Budget >= int256(C0) && token1Budget >= int256(C0);
        int256 directionalFlow = direction ? -netFlow : netFlow;
        Trader memory trader = traders[tx.origin];
        bool protect = (age <= (((C5 + C1) * C10) * C10) && direction == launchDirection) ||
            (age > C120 && trader.seen && trader.direction != direction && block.timestamp - trader.at <= C180 * C5 && impact > C100) ||
            (age <= ((((C2 + C1) * C10 + (C5 + C1)) * C10) * C10) && directionalFlow * int256(C100) > totalFlow * int256(((C2 + C1) * C10))) ||
            (age > C180 && momentum < -int256(((C15 * C10) * C10)) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(direction, tick, impact, age);
        if (prediction > -int256(C10000 * C5 / C2) && _rich()) f = uint24(C100 * C15 * C10);
        if (prediction > int256(C0)) f = uint24((((((((C5 + C1) + C1) + C1) + C1) * C10 + C5) * C10) * C10));
        if (prediction > -int256(C10000)) f = uint24((((((C2 + C1) * C10 + C5) * C10) * C10) * C10));
        if (prediction > int256(((((C5 + C1) * C10) * C10) * C10))) f = HIGH;
        if (!solvent && prediction < -int256((((C2 * C10 + C5) * C10) * C10))) f = LOW;
        if (protect && prediction > int256(C0)) f = HIGH;
        // Reserve some of every pending fee, even before its outcome matures.
        uint256 fraction = age <= C1 ? C100 : (prediction > int256(C10000 * C2) ? C100 - C1 : C100 - C5);
        assembly ("memory-safe") { tstore(add(C2, add(C2, C1)), fraction) tstore(add(C1, C2), f) }
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address) internal override {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - observedAt;
        _updateFlow(params.zeroForOne, dt);
        _updateExtra(params.zeroForOne, dt, _liquidity(key));
        int256 price = int256(tick) * SCALE;
        microTick = int64(int256(microTick) + (price - microTick) / int256(C4 * C2));
        averageTick = int64(int256(averageTick) + (price - averageTick) * int256(dt) / int256(C180 + dt));
        fastTick = int64(int256(fastTick) + (price - fastTick) * int256(dt) / int256((C20 + C10) + dt));
        slowerTick = int64(int256(slowerTick) + (price - slowerTick) * int256(dt) / int256((C180 * C5) + dt));
        int256 entryTick;
        int256 enteredImpact;
        assembly ("memory-safe") { entryTick := tload(C1) enteredImpact := tload(C2) }
        volatility = int64(int256(volatility) + ((_abs(entryTick - lastPost) + _abs(int256(tick) - entryTick)) * SCALE - volatility) * int256(dt) / int256(C120 + dt));
        averageImpact = int64(int256(averageImpact) + (enteredImpact * SCALE - averageImpact) * int256(dt) / int256(C120 + dt));
        lastPost = tick;
        lastMove = int24(int256(tick) - entryTick);
        if (entryTick > peakTick) { peakTick = int24(entryTick); peakAt = uint64(block.timestamp); }
        if (entryTick < troughTick) { troughTick = int24(entryTick); troughAt = uint64(block.timestamp); }
        observedAt = uint64(block.timestamp);
        lastBlock = uint64(block.number);
        Trader storage tr = traders[tx.origin];
        tr.entry = int24((entryTick + tick) / int256(C2));
        tr.impact = uint32(uint256(int256(uint256(tr.impact)) + (enteredImpact - int256(uint256(tr.impact))) / int256(C4)));
        if (tr.seen && tr.direction == params.zeroForOne) {
            if (tr.repeats < type(uint16).max) ++tr.repeats;
        } else tr.repeats = uint16(C0);
        tr.at = uint64(block.timestamp);
        tr.seen = true;
        tr.direction = params.zeroForOne;
        if (tr.count < type(uint24).max) ++tr.count;
        uint24 fee;
        int256 preTick;
        assembly ("memory-safe") {
            fee := tload(C0)
            preTick := tload(C1)
        }
        _account(params, delta, fee, preTick, tick);
    }

    function _updateFlow(bool direction, uint256 dt) private {
        int256 impact;
        assembly ("memory-safe") { impact := tload(C2) }
        impact *= SCALE;
        int256 window = int256(FLOW_WINDOW);
        int256 denominator = int256(FLOW_WINDOW + dt);
        netFlow = int128(int256(netFlow) * window / denominator + (direction ? -impact : impact));
        totalFlow = int128(int256(totalFlow) * window / denominator + impact);
    }

    function _updateExtra(bool direction, uint256 dt, uint128 liq) private {
        int256 impact;
        assembly ("memory-safe") { impact := tload(C2) }
        int256 sign = direction ? -int256(C1) : int256(C1);
        int256 w = int256(C180 * C5);
        int256 d = w + int256(dt);
        slowNet = int128(int256(slowNet) * w / d + sign * impact * SCALE);
        slowTotal = int128(int256(slowTotal) * w / d + impact * SCALE);
        slowCountNet = int128(int256(slowCountNet) * w / d + sign * SCALE);
        slowCountTotal = int128(int256(slowCountTotal) * w / d + SCALE);
        w = int256(C120);
        d = w + int256(dt);
        countNet = int128(int256(countNet) * w / d + sign * SCALE);
        countTotal = int128(int256(countTotal) * w / d + SCALE);
        averageLiquidity = uint128(uint256(int256(uint256(averageLiquidity)) + (int256(uint256(liq)) - int256(uint256(averageLiquidity))) * int256(dt) / int256(C180 + dt)));
    }

    function _settle(int256 tick) private {
        int256 c = countBudget;
        int256 b0 = token0Budget;
        int256 b1 = token1Budget;
        uint256 head = first;
        uint256 tail = next;
        // Bound settlement work independently of the number of earlier swaps.
        // Use the current pre-swap tick so this execution cannot mark its own history.
        for (uint256 i; i < (C2 + C1) && head < tail; ++i) {
            Observation memory old = observations[head];
            uint24 paid = old.fee & uint24((C1 << C20) - C1);
            if (block.timestamp < uint256(old.at) + (C100 * (C2 + C1))) break;
            if (paid > TARGET) {
                int256 cost = int256(uint256(paid - TARGET)) * int256(uint256(old.fraction)) / int256(C100);
                pendingCount = int128(int256(pendingCount) - cost);
                pending0 -= cost * int256(uint256(old.amount0));
                pending1 -= cost * int256(uint256(old.amount1));
            }
            int256 move = tick - old.entryTick;
            if (old.direction) move = -move;
            int256 toxic = move > int256(C100) ? SCALE : int256(C0);
            recentToxic = int32(int256(recentToxic) + (toxic - recentToxic) / int256(C20));
            recentDirection = int32(int256(recentDirection) + ((old.direction ? -toxic : toxic) - recentDirection) / int256(C20));
            if (move > int256(C0)) {
                int256 credit = int256(uint256(TARGET)) - int256(uint256(paid));
                c -= credit;
                b0 -= credit * int256(uint256(old.amount0));
                b1 -= credit * int256(uint256(old.amount1));
            }
            if (move <= int256(C0)) {
                uint256 tier = uint256(old.fee) >> C20;
                uint256 proposed = tier == C0 ? LOW : (tier == C1 ? C100 * C15 * C10 : (tier == C2 ? (C20 + C15) * C100 * C10 : HIGH));
                ordinaryOffer = uint24(uint256(int256(uint256(ordinaryOffer))
                    + (int256(proposed * C100) - int256(uint256(ordinaryOffer))) / int256(C100 * (C2 + C1))));
            }
            Trader storage trader = traders[old.trader];
            int256 mark = move;
            int256 limit = int256((C2 + C1) * C10000 / C10);
            if (mark > limit) mark = limit;
            if (mark < -limit) mark = -limit;
            trader.skill = int48(int256(trader.skill) + mark);
            if (trader.settled < type(uint24).max) ++trader.settled;
            delete observations[head];
            ++head;
        }
        countBudget = int128(c);
        token0Budget = b0;
        token1Budget = b1;
        first = uint64(head);
    }

    function _account(SwapParams calldata params, BalanceDelta delta, uint24 fee, int256 preTick, int24 postTick)
        private
    {
        uint256 tail = next;
        int256 a0 = delta.amount0();
        int256 a1 = delta.amount1();
        if (a0 < int256(C0)) a0 = -a0;
        if (a1 < int256(C0)) a1 = -a1;
        uint256 fraction;
        uint256 proposed;
        assembly ("memory-safe") { fraction := tload(add(C2, add(C2, C1))) proposed := tload(add(C1, C2)) }
        uint256 tier = proposed > (C20 + C15) * C100 * C10 ? C2 + C1 : (proposed > C100 * C15 * C10 ? C2 : (proposed > LOW ? C1 : C0));
        observations[tail] = Observation(
            uint32(block.timestamp),
            int24((preTick + postTick) / int256(C2)),
            params.zeroForOne,
            uint24(uint256(fee) | (tier << C20)),
            tx.origin,
            uint8(fraction),
            uint128(uint256(a0)),
            uint128(uint256(a1))
        );
        if (fee > TARGET) {
            int256 cost = int256(uint256(fee - TARGET)) * int256(fraction) / int256(C100);
            pendingCount = int128(int256(pendingCount) + cost);
            pending0 += cost * a0;
            pending1 += cost * a1;
        }
        int256 allowance = int256(uint256(TARGET)) - int256(uint256(fee));
        countBudget = int128(int256(countBudget) + allowance);
        token0Budget += allowance * a0;
        token1Budget += allowance * a1;
        next = uint64(tail + C1);
    }

    // A small liquidity-denominated opening allowance decays throughout the day.
    // The three ledgers cover trade count and both possible currency numeraires.
    function _limit(uint24 wanted, uint160 sqrtPrice, uint256 age) private view returns (uint24) {
        // If observed ordinary flow contradicts the classifier, stop lending
        // against predictions and repay the outstanding fee expenditure first.
        if (ordinaryOffer > C10000 * C100) {
            if (countBudget < int256(C0) || token0Budget < int256(C0) || token1Budget < int256(C0)) return uint24(C0);
            return wanted > C10000 ? uint24(C10000) : wanted;
        }
        if (wanted <= TARGET) return wanted;
        if (sqrtPrice == C0) return LOW;
        uint256 liquidity;
        assembly ("memory-safe") { liquidity := tload(add(C2, C2)) }
        uint256 q = C1 << C96;
        uint256 window = C100 * (C2 + C1);
        uint256 v0 = liquidity * q / sqrtPrice;
        uint256 v1 = liquidity * (uint256(sqrtPrice) >> (C1 << C5)) / (q >> (C1 << C5));
        int256 r0 = int256(v0 * LOW * window / (window + age));
        int256 r1 = int256(v1 * LOW * window / (window + age));
        int256 rc = SCALE * int256(window) / int256(window + age);
        if (int256(countBudget) + pendingCount + rc < int256(C0)
            || token0Budget + pending0 + r0 < int256(C0)
            || token1Budget + pending1 + r1 < int256(C0)) return LOW;
        return wanted;
    }

    function _rich() private view returns (bool) {
        int256 room = int256(C100 * C15);
        return countBudget > room * int256(uint256(next)) && token0Budget > int256(C0)
            && token1Budget > int256(C0);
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
        return normalized * (C10000 * C2) / liquidity;
    }

    enum Feature { Age, Impact, Mom, Fast, Buy, Flow, Gap, Seen, Reversal, TraderGap, Skill, Count, LaunchMom, LaunchFast, LinearImpact, Block, LastMove, Toxic, ToxicDirection, GapMove, RelativeImpact, Volatility, NormalMom, NormalFast, LaunchMove, Drawdown, Recovery, SlowerMom, LaunchSlower, NormalLast, TotalFlow, SettledCount,
        Micro, NormalMicro, LaunchMicro, Acceleration, LaunchNormalMom, LaunchNormalFast, SlowFlow, SlowTotal,
        NormalGap, ImpactVol, TraderMove, TraderProfit, NormalTraderMove, LiquidityLaunch, LiquidityLast, LiquidityMean,
        DecayMom, DecayFast, CountFlow, SlowCountFlow, LaunchLast, ImpactDifference, ImpactMom, ImpactFast,
        RangePosition, PeakAge, TroughAge, Repeats, TraderImpact, ReversalMove, NormalSlow, CountTotal }

    function _prediction(bool direction, int24 tick, uint256 impact, uint256 age) private view returns (int256 score) {
        int256[(C4 * C4 * C4)] memory x;
        int256 mom = int256(tick) * SCALE - averageTick;
        int256 fast = int256(tick) * SCALE - fastTick;
        int256 sign = direction ? -int256(C1) : int256(C1);
        mom *= sign;
        fast *= sign;
        bool buy = direction == launchDirection;
        Trader memory tr = traders[tx.origin];
        x[uint256(Feature.Age)] = (_log(age)) / int256(C2);
        x[uint256(Feature.Impact)] = (_log(impact)) / int256(C2);
        x[uint256(Feature.Mom)] = (_clamp(mom / (int256(C40) * SCALE))) / int256(C2);
        x[uint256(Feature.Fast)] = (_clamp(fast / (int256(C10) * SCALE))) / int256(C2);
        x[uint256(Feature.Buy)] = (buy ? int256(C50) : int256(C0)) / int256(C2);
        if (totalFlow > int256(C0)) x[uint256(Feature.Flow)] = (sign * netFlow * int256(C50) / totalFlow) / int256(C2);
        x[uint256(Feature.Gap)] = (_log(block.timestamp - observedAt)) / int256(C2);
        x[uint256(Feature.Reversal)] = (tr.seen && tr.direction != direction ? int256(C50) : int256(C0)) / int256(C2);
        x[uint256(Feature.TraderGap)] = (_log(tr.seen ? block.timestamp - tr.at : HIGH)) / int256(C2);
        x[uint256(Feature.Skill)] = (_clamp(int256(tr.skill) / int256(uint256(tr.settled) + C2 + C1) / int256(C20))) / int256(C2);
        x[uint256(Feature.SettledCount)] = (_log(tr.settled)) / int256(C2);
        x[uint256(Feature.Count)] = (_log(tr.count)) / int256(C2);
        x[uint256(Feature.LaunchMom)] = (_clamp((buy ? mom : -mom) / (int256(C40) * SCALE))) / int256(C2);
        x[uint256(Feature.LaunchFast)] = (_clamp((buy ? fast : -fast) / (int256(C10) * SCALE))) / int256(C2);
        x[uint256(Feature.LinearImpact)] = (_clamp(int256(impact) / int256(C20))) / int256(C2);
        x[uint256(Feature.Block)] = (lastBlock == block.number ? int256(C50) : int256(C0)) / int256(C2);
        x[uint256(Feature.LastMove)] = (_clamp(int256(lastMove) * sign / int256(C20))) / int256(C2);
        x[uint256(Feature.Toxic)] = (int256(recentToxic) * int256(C50) / SCALE) / int256(C2);
        x[uint256(Feature.ToxicDirection)] = (recentDirection * sign * int256(C50) / SCALE) / int256(C2);
        x[uint256(Feature.GapMove)] = (_clamp((int256(tick) - lastPost) * sign / int256(C20))) / int256(C2);
        x[uint256(Feature.RelativeImpact)] = (_clamp(int256(impact) * int256(C20) * SCALE / (averageImpact + SCALE))) / int256(C2);
        x[uint256(Feature.Volatility)] = (_log(uint256(volatility / SCALE))) / int256(C2);
        x[uint256(Feature.NormalMom)] = (_clamp(mom * int256(C10) / (volatility + int256(C20) * SCALE))) / int256(C2);
        x[uint256(Feature.NormalFast)] = (_clamp(fast * int256(C10) / (volatility + int256(C20) * SCALE))) / int256(C2);
        x[uint256(Feature.LaunchMove)] = (_clamp((int256(tick) - initialTick) * (buy ? sign : -sign) / int256(C100 * C2))) / int256(C2);
        x[uint256(Feature.Drawdown)] = (_clamp((int256(tick) - peakTick) * (buy ? sign : -sign) / int256(C100))) / int256(C2);
        x[uint256(Feature.Recovery)] = (_clamp((int256(tick) - troughTick) * (buy ? sign : -sign) / int256(C100))) / int256(C2);
        x[uint256(Feature.SlowerMom)] = (_clamp((int256(tick) * SCALE - slowerTick) * sign / (int256(C100) * SCALE))) / int256(C2);
        x[uint256(Feature.LaunchSlower)] = buy ? x[uint256(Feature.SlowerMom)] : -x[uint256(Feature.SlowerMom)];
        x[uint256(Feature.NormalLast)] = (_clamp(int256(lastMove) * sign * int256(C10) * SCALE / (volatility + int256(C20) * SCALE))) / int256(C2);
        x[uint256(Feature.TotalFlow)] = (_log(uint256(totalFlow / SCALE))) / int256(C2);
        _extraFeatures(x, direction, tick, impact);
        score += _tree(0x000f3faf1ff311ac691dc5804b96800d19062804ede66380f9c19c1ab96e3ac1, x);
        score += _tree(0x00016faf2ff1461f84cb78f67933800d9b83069a49259bde7ca7afad401db88e, x);
        score += _tree(0x000612113cfaf9170f53989015f24f7b80b80b2f9e69c1785804cf9c80941852, x);
        score += _tree(0x0004f7350c25d1da1f477e773cc5929c587856269c1b955d9cb9de7d27912dfa, x);
        score += _tree(0x000121f38f9d17d4cb1ac1ad1f40117cd261b81291bedaab96db6f3d5bd79a01, x);
        score += _tree(0x000179f3fd1bfa1889fa33a51b80b80bd788d8007f79ff58285b874b41776412, x);
        score += _tree(0x0004f1ccf98159f4e1aa18113c6480099bc38adaa33e79814d8077676691bb92, x);
        score += _tree(0x000518d98fa711df2a1cc0d40800735458d9ea55b79f42f58cc0bbab80302804, x);
        score += _tree(0x000f226d3b6416aaa66658db84b8d80881c39ab3d4dab247e1db804863b80901, x);
        score += _tree(0x000a18fd372f73a88f9a72bf8b80d807a5737800941d80acc7e681d91b6f6412, x);
        score += _tree(0x000c41a969ffb3f718dd7877082dcf3938c1a91bc39991e2498ea23682bc5f40, x);
        score += _tree(0x00058fdfa36a27f36f5e64800b55800801f006f0804815485c1a6f5117c729c1, x);
        score += _tree(0x00048a6c1f894f75c28a46631998bc183bc404181599d8852735c1e3608f280e, x);
        score += _tree(0x000918f1efaf4f4f719ca14599217b5bd8e58c5c076f42bd5bbacfab80bff804, x);
        score += _tree(0x000c2f44e8d1a91f9183d9c40773cbab20ede633800e5af6771bd80b954186b3, x);
        score += _tree(0x000f6f67f7b7827b86886261293c32a8005f0800800812dd1b5f9bfb059d8801, x);
        score += _tree(0x0004c26f21b4f1c1c96f409012dcf67b0561bc79685578418f3ab95dc0982973, x);
        score += _tree(0x000e5f5fa796888f888ea1b00805ca48008008008003b0cd2800800bb8808212, x);
        score += _tree(0x0003895289ff2bf0a1ab9a91189e98cbcd8ead393d2963c125dbc78d40d8069b, x);
        score += _tree(0x000f6b48f28f583e6a59f2b92b42a9dae9a7b7d7ba7a45e9bc727e2e039d8c27, x);
        score += _tree(0x00049f6e7e5f8b82878f5c359800bea800800800800042e387b5ac164521b259, x);
        score += _tree(0x00069e47f4971d73ffac5839af800a3ede994b79ac17b2cc5a15cd66b39b3459, x);
        score += _tree(0x0004d6e7a957873a868c40a868327f3800b4b800800c38bd8c2f9ffa459d8801, x);
        score += _tree(0x0004bf791c8c1f8f839bdeb3ed0096685cc3a8004189d1d97cfa97b9e69737d8, x);
        score += _tree(0x000588f3ab1287e9f98963aff5e3e5e8007b6805800d40f9a6b2a3969bd393d2, x);
        score += _tree(0x000586fc2f7499f629cbffcc0fb984eb79823b987f50a3a8643774c5e66a6911, x);
        score += _tree(0x000d83b9258d888617885cfa7d588f3800800d38800cc0b958001a1973c067e8, x);
        score += _tree(0x000b5e7b77eadb3914dc11804c79065cf9812e58be32da831ce7b189b5afa52a, x);
        score += _tree(0x0001aca7b4cf9376f692b8697c987c2722cb8d7999cb80a98a55e3ebffbff826, x);
        score += _tree(0x000748fc88f8d922ee4c79a55b55a12cb9f983d2745bc0d80bfa4188e4b6471b, x);
        score += _tree(0x00098917ea698788837973cf8719c058008008005d27e8b69de7a2fade8148c1, x);
        score += _tree(0x0007d3ae848a1fae647cea7f57627d96f38697ebf27c26b4ea78d9bb22c8c697, x);
        score += _tree(0x00058e8a95ef95d3a8fbf84968d76766ca6577f36973ea79c5856529b58b36dc, x);
        score += _tree(0x0008a2c6c919515f8a877ec80761b667b7969800800412d1a08c9945726e6658, x);
        score += _tree(0x00091a572f67a47f9b4259cc0d39a9c1c2d797e688a9e6cc07258336f229a89f, x);
        score += _tree(0x0005888888771985aa38008008008006e67c5afc93b800800b60f9a8004f2f75, x);
        score += _tree(0x0004da28e49498f6f27f5ab95b32a72f7ed1b59b0f069a9f3d80d80a9b69b5d9, x);
        score += _tree(0x000488748f92b8f196b800800f426f3762df981ac798003f775be29f75db9671, x);
        score += _tree(0x0007f83f6a78db195d876dc39d40aff736ec0bb2fa9f398d2676521863d9aa3f, x);
        score += _tree(0x000488cf738c78498afe5edb9bd625b84e726800676a11d8083c80553ed393d2, x);
        score += _tree(0x000c2844d2af93d8e5abda0f7c3fb80affcf96a1b15e9ec396b3f29d4055975b, x);
        score += _tree(0x0006d9792c594a6e9a8ec080f624492b91e18abf800ae16d2da94c53e5065237, x);
        score += _tree(0x000487ec39d597bf76faffe18ea1b802a3ef9632cc0d40259e67d79c794f877e, x);
        score += _tree(0x000826da8b29888a8ae7e89c6800bb2800800800bca9d59358009e140596209b, x);
        score += _tree(0x0004dd8a1c4a5a47f2977ee67d9e1dccc0e797d2e29d1e8fb972f29cfa6b253e, x);
        score += _tree(0x00089945bf758887f5d832e184c2cba8008008e23a30f755277852374caf16dc, x);
        score += _tree(0x00058878cc478a879478008009d56568008005e35d2800ce7c18ee7f7595b881, x);
        score += _tree(0x00088717a8348c79f97800950a217aaa54abc40cd5ebcc76629af29acefbd850, x);
        score += _tree(0x000f8885a9c48875ac880080032c6f1800800558e0e88eb24800b229f2f75fa2, x);
        score += _tree(0x0007ba6f7487ff6987629a39acc0b38b57b91800a5183291b523b58bd87736dc, x);
        score += _tree(0x000d46b85692a6ac63a324b80cc0acc61b4984983b78207b2aff7259a6763a18, x);
        score += _tree(0x000b827936e8b5b937e8003779a38e3773ddbd39b79eb9edab09c389e96f3b92, x);
        score += _tree(0x0008a1b7d7ef8b2a983459836452b3706bbfa7f2fa2c007d9edebc0b79b790e3, x);
        score += _tree(0x0005e8381b6afb6d573c5a11bac5b02cb93f89f2559b92926ede5d9658b79470, x);
        score += _tree(0x000b39784378fb83bc7b155d6cf98a151bc786330619fb805d793609f8aff59b, x);
        score += _tree(0x000788de89468987498ace71aa81761a95800d568000a365670575c995ea78c1, x);
        score += _tree(0x000b5f7377a3c9d9d49b114e3d40dc070cfbad5ac7a7e3affa95cfab95ef979b, x);
        score += _tree(0x0003688b8489888a8bca01800d9e9db8008008002b7e188668007e2f1b92209b, x);
    }

    function _extraFeatures(int256[(C4 * C4 * C4)] memory x, bool direction, int24 tick, uint256 impact) private view {
        int256 sign = direction ? -int256(C1) : int256(C1);
        int256 launchSign = launchDirection ? -int256(C1) : int256(C1);
        int256 mom = (int256(tick) * SCALE - averageTick) * sign;
        int256 fast = (int256(tick) * SCALE - fastTick) * sign;
        int256 micro = (int256(tick) * SCALE - microTick) * sign;
        int256 v = int256(volatility) + int256(C20) * SCALE;
        _traderFeatures(x, direction, tick);
        _liquidityFeatures(x);
        x[uint256(Feature.Micro)] = (_clamp(micro / (int256(C10) * SCALE))) / int256(C2);
        x[uint256(Feature.NormalMicro)] = (_clamp(micro * int256(C10) / v)) / int256(C2);
        x[uint256(Feature.LaunchMicro)] = (_clamp(micro * sign * launchSign / (int256(C10) * SCALE))) / int256(C2);
        x[uint256(Feature.Acceleration)] = (_clamp((int256(fastTick) - averageTick) * sign / (int256(C20) * SCALE))) / int256(C2);
        x[uint256(Feature.LaunchNormalMom)] = (_clamp(mom * sign * launchSign * int256(C10) / v)) / int256(C2);
        x[uint256(Feature.LaunchNormalFast)] = (_clamp(fast * sign * launchSign * int256(C10) / v)) / int256(C2);
        if (slowTotal > int256(C0)) x[uint256(Feature.SlowFlow)] = (sign * slowNet * int256(C50) / slowTotal) / int256(C2);
        x[uint256(Feature.SlowTotal)] = (_log(uint256(slowTotal / SCALE))) / int256(C2);
        x[uint256(Feature.NormalGap)] = (_clamp((int256(tick) - lastPost) * sign * int256(C10) * SCALE / v)) / int256(C2);
        x[uint256(Feature.ImpactVol)] = (_clamp(int256(impact) * int256(C20) * SCALE / v)) / int256(C2);
        uint256 dt = block.timestamp - observedAt;
        x[uint256(Feature.DecayMom)] = (_clamp(mom * int256(C20 + C10) / int256(C20 + C10 + dt) / (int256(C40) * SCALE))) / int256(C2);
        x[uint256(Feature.DecayFast)] = (_clamp(fast * int256(C20 + C10) / int256(C20 + C10 + dt) / (int256(C10) * SCALE))) / int256(C2);
        if (countTotal > int256(C0)) x[uint256(Feature.CountFlow)] = (sign * countNet * int256(C50) / countTotal) / int256(C2);
        if (slowCountTotal > int256(C0)) x[uint256(Feature.SlowCountFlow)] = (sign * slowCountNet * int256(C50) / slowCountTotal) / int256(C2);
        x[uint256(Feature.LaunchLast)] = (_clamp(int256(lastMove) * launchSign / int256(C20))) / int256(C2);
        x[uint256(Feature.ImpactDifference)] = (_clamp((int256(impact) * SCALE - averageImpact) / (int256(C20) * SCALE))) / int256(C2);
        x[uint256(Feature.ImpactMom)] = (_clamp((mom - int256(impact) * SCALE / int256(C2)) / (int256(C40) * SCALE))) / int256(C2);
        x[uint256(Feature.ImpactFast)] = (_clamp((fast - int256(impact) * SCALE / int256(C2)) / (int256(C10) * SCALE))) / int256(C2);
        x[uint256(Feature.RangePosition)] = (_clamp((int256(tick) - troughTick) * int256(C100) / (int256(peakTick) - troughTick + int256(C1)) - int256(C50))) / int256(C2);
        x[uint256(Feature.PeakAge)] = (_log(block.timestamp - peakAt)) / int256(C2);
        x[uint256(Feature.TroughAge)] = (_log(block.timestamp - troughAt)) / int256(C2);
        x[uint256(Feature.NormalSlow)] = (_clamp((int256(tick) * SCALE - slowerTick) * sign * int256(C10) / v)) / int256(C2);
        x[uint256(Feature.CountTotal)] = (_log(uint256(countTotal / SCALE))) / int256(C2);
    }

    function _traderFeatures(int256[(C4 * C4 * C4)] memory x, bool direction, int24 tick) private view {
        Trader memory tr = traders[tx.origin];
        int256 sign = direction ? -int256(C1) : int256(C1);
        int256 v = int256(volatility) + int256(C20) * SCALE;
        if (tr.seen) {
            int256 move = int256(tick) - tr.entry;
            x[uint256(Feature.TraderMove)] = (_clamp(move * sign / int256(C40))) / int256(C2);
            x[uint256(Feature.TraderProfit)] = (_clamp(move * (tr.direction ? -int256(C1) : int256(C1)) / int256(C40))) / int256(C2);
            x[uint256(Feature.NormalTraderMove)] = (_clamp(move * sign * int256(C10) * SCALE / v)) / int256(C2);
            if (tr.direction != direction) x[uint256(Feature.ReversalMove)] = (_clamp(move * sign / int256(C20))) / int256(C2);
        }
        x[uint256(Feature.Repeats)] = (_log(tr.repeats)) / int256(C2);
        x[uint256(Feature.TraderImpact)] = (_log(tr.impact)) / int256(C2);
    }
    function _liquidityFeatures(int256[(C4 * C4 * C4)] memory x) private view {
        int256 liq;
        assembly ("memory-safe") { liq := tload(add(C2, C2)) }
        if (initialLiquidity > C0) x[uint256(Feature.LiquidityLaunch)] = (_clamp((liq - int256(uint256(initialLiquidity))) * int256(C20) / int256(uint256(initialLiquidity)))) / int256(C2);
        if (averageLiquidity > C0) x[uint256(Feature.LiquidityMean)] = (_clamp((liq - int256(uint256(averageLiquidity))) * int256(C20) / int256(uint256(averageLiquidity)))) / int256(C2);
    }


    // Each word holds a depth-four classifier and its signed leaf values.
    function _tree(uint256 packed, int256[(C4 * C4 * C4)] memory x) private pure returns (int256) {
        unchecked {
            uint256 node;
            node = node * C2 + C1 + (_branch(packed, node, x) ? C1 : C0);
            node = node * C2 + C1 + (_branch(packed, node, x) ? C1 : C0);
            node = node * C2 + C1 + (_branch(packed, node, x) ? C1 : C0);
            node = node * C2 + C1 + (_branch(packed, node, x) ? C1 : C0);
            return (int256((packed >> (C180 + (node - C15) * C4)) & C15) - int256(C4 * C2)) * int256(C100 * C5);
        }
    }
    function _branch(uint256 packed, uint256 node, int256[(C4 * C4 * C4)] memory x) private pure returns (bool) {
        unchecked {
            uint256 v = (packed >> (node * (C10 + C2))) & ((C1 << (C10 + C2)) - C1);
            return x[v & C63] > int256(v >> (C5 + C1)) - int256(C1 << C5);
        }
    }
    function _clamp(int256 x) private pure returns (int256) {
        int256 limit = int256(C63);
        if (x > limit) return limit;
        if (x < -limit) return -limit;
        return x;
    }
    function _abs(int256 x) private pure returns (int256) { return x < int256(C0) ? -x : x; }
    function _log(uint256 x) private pure returns (int256) {
        if (x >= (C1 << (C4 * C4)) - C1) return int256(C63);
        ++x;
        uint256 y = x;
        uint256 m;
        if (y >= (C1 << (C4 * C2))) { y >>= C4 * C2; m += C4 * C2; }
        if (y >= (C1 << C4)) { y >>= C4; m += C4; }
        if (y >= (C1 << C2)) { y >>= C2; m += C2; }
        if (y >= (C1 << C1)) { ++m; }
        uint256 q = C1 << C96;
        y = x * q >> m;
        uint256 result = m * C4;
        for (uint256 j; j < C2; ++j) {
            y = y * y / q;
            if (y >= q * C2) { y /= C2; result += C2 >> j; }
        }
        return int256(result);
    }
}
