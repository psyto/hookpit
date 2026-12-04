// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g5_078dac9a is HookpitBase {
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


    // Tick EMAs keep six decimal places. Related values share storage slots.
    int64 private microTick;
    int128 private slowNet;
    int128 private slowTotal;
    int128 private countNet;
    int128 private countTotal;
    int128 private slowCountNet;
    int128 private slowCountTotal;
    uint128 private initialLiquidity;
    uint128 private averageLiquidity;
    uint64 private peakAt;
    uint64 private troughAt;
    int64 private averageTick;
    int64 private fastTick;
    int64 private slowerTick;
    int24 private lastPost;
    int24 private lastMove;
    int24 private initialTick;
    int24 private peakTick;
    int24 private troughTick;
    int64 private volatility;
    int64 private averageImpact;
    int32 private recentToxic;
    int32 private recentDirection;
    uint64 private observedAt;
    uint64 private lastBlock;
    bool private initialized;
    bool private launchDirection;
    int128 private netFlow;
    int128 private totalFlow;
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
    uint24 private constant TARGET = uint24(C10000 - C10000 / C10);
    uint24 private constant BASE = LOW;

    struct Observation {
        uint32 at;
        int24 entryTick;
        bool direction;
        uint24 fee;
        address trader;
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
        int256 momentum = price - averageTick;
        if (params.zeroForOne) momentum = -momentum;
        uint256 age = block.timestamp - launchTime;
        uint256 impact = _impact(key, params, sqrtPrice);
        uint256 liq = _liquidity(key);
        assembly ("memory-safe") { tstore(add(C2, C2), liq) }
        bool solvent = countBudget >= int256(C0) && token0Budget >= int256(C0) && token1Budget >= int256(C0);
        int256 directionalFlow = params.zeroForOne ? -netFlow : netFlow;
        Trader memory trader = traders[tx.origin];
        bool protect = age <= (C120 * C5) && params.zeroForOne == launchDirection;
        protect = protect || (age > C120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= (C180 * C20) && impact > (C20 * C40));
        protect = protect || (age <= (C180 * C20) && directionalFlow * int256(C10) > totalFlow * int256(C4 * C2));
        protect = protect || (age > C180 && momentum < -int256((C2 + C1) * C10000 / C10) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (prediction > -int256(C10000)) f = uint24(C10000);
        if (prediction > -int256(C10000 / C4)) f = uint24(C10000 * C5);
        if (prediction > int256(C10000 / C2)) f = HIGH;
        if (!solvent && prediction < int256(C10000 * (C2 + C1) / C10)) f = LOW;
        if (protect && prediction > int256(C0)) f = HIGH;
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
        if (initialLiquidity == C0) {
            uint256 liq;
            assembly ("memory-safe") { liq := tload(add(C2, C2)) }
            initialLiquidity = uint128(liq);
            averageLiquidity = uint128(liq);
        }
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
            if (block.timestamp < uint256(old.at) + (C100 * (C2 + C1))) break;
            int256 move = tick - old.entryTick;
            if (old.direction) move = -move;
            int256 toxic = move > int256(C120 / C2) ? SCALE : int256(C0);
            recentToxic = int32(int256(recentToxic) + (toxic - recentToxic) / int256(C20));
            recentDirection = int32(int256(recentDirection) + ((old.direction ? -toxic : toxic) - recentDirection) / int256(C20));
            if (move > int256(C120 / C2)) {
                int256 credit = int256(uint256(TARGET)) - int256(uint256(old.fee));
                c -= credit;
                b0 -= credit * int256(uint256(old.amount0));
                b1 -= credit * int256(uint256(old.amount1));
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
        countBudget = c;
        token0Budget = b0;
        token1Budget = b1;
        first = head;
    }

    function _account(SwapParams calldata params, BalanceDelta delta, uint24 fee, int256 preTick, int24 postTick)
        private
    {
        uint256 tail = next;
        int256 a0 = delta.amount0();
        int256 a1 = delta.amount1();
        if (a0 < int256(C0)) a0 = -a0;
        if (a1 < int256(C0)) a1 = -a1;
        observations[tail] = Observation(
            uint32(block.timestamp),
            int24((preTick + postTick) / int256(C2)),
            params.zeroForOne,
            fee,
            tx.origin,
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
        score += _tree(0x000f551a1df146e81b1d60c80d27e27d40c79ba8bb2ab2d7a6e35b68529c1ac1, x);
        score += _tree(0x000c47ef88f1c17a4faa7284c800800ac0ac0e187dd763800901cd88151dba01, x);
        score += _tree(0x00049178fb618f517d3d807c5b78e1e6db9e61db804c80f29d40ac0912901a01, x);
        score += _tree(0x0009f81ff62a1281678b3fce7800800c12912998800e38804d3914d815801941, x);
        score += _tree(0x000f88f194f1671f83c800800d78abed9bfb769a492800b5e901afadc51dbb41, x);
        score += _tree(0x0001198fe9f736f1dd4805800800412804d00b80bfa8e3c666d2582b92829b41, x);
        score += _tree(0x000f71e6ff9b3a4176aa727664c29e6cd2c5e44d84ce39d7ac39b9ab92801829, x);
        score += _tree(0x000518da8fff8381615cc0d408008396f3abf060881f42f58cccf98b80b80804, x);
        score += _tree(0x0001d16c1b68817c839d80c38478d808006f580065297347e9af9e6963d398c1, x);
        score += _tree(0x0005f187bdef9c188bf7e35594ea800ee788d8007f7b9581587e81df3a6f6412, x);
        score += _tree(0x00018d6a1fe926b7f5aeceb7a633800d369f3f806f54c280f471d32a79c1a9c1, x);
        score += _tree(0x000f98169f94f38fb968009f2f7a3174d9730bb9817c26390b5bd73b60c1a84e, x);
        score += _tree(0x0007fcf7e5188729888418af8c39b78800e38800800b80b80b1f80080468c801, x);
        score += _tree(0x000176fa18f3f954916b9bb584b8ede4dbc78810881bc0d79bfff98bf8b80804, x);
        score += _tree(0x000f29f5f513cf83d16a8561c8a18059bf633c38cc0d5bfa3478e18458d806b3, x);
        score += _tree(0x000a44af572f8874e415196598986ac800800e245766b3626800b55057e385c5, x);
        score += _tree(0x000f91d9294b791f41cfa7b80faa405800ede6333e1c40e1baf53b1b954986b3, x);
        score += _tree(0x0006836af9871c8d181800065e78800cc0800b790db6d981ab79d4cd80ec2fa1, x);
        score += _tree(0x000288f4bf7e6811ff2a30e2282d7e6f1afa23d2d80b80d40b804186e4a8c69b, x);
        score += _tree(0x000a627a79f1bb77ae5cd8806d5e9e581c6f233088e991666a66da768291ff40, x);
        score += _tree(0x0005cf66da873699888bf861232a80486f892800800812f14d00800b059d8801, x);
        score += _tree(0x000b2f8927a7379b878822c27cf983282fa95800800cf8936d00cb29669d8801, x);
        score += _tree(0x000913db16e29961efad40c3f82fef9abfbd8b794c5d3aea7a23cd6559459973, x);
        score += _tree(0x000f5e519b15d1969a185c418376a7aaf8c407f2d80db9c7ad5834ccc0b95973, x);
        score += _tree(0x0001769a1f98fa2191ffbeb386dccf9832b793d86738dbaffbfa3d2dc08cc69b, x);
        score += _tree(0x00072e5e9a7f8b776785b68119f395b80080080880044298e8119559b5b29333, x);
        score += _tree(0x0008ee7b3a39fb484d6b80bc0c39db9719ca7b7b645263e586e2ec06b39a9b9e, x);
        score += _tree(0x00016b368e9eaa886f7cc0cf9800e647b58006458b3dd8bd56a36dcb80ddb936, x);
        score += _tree(0x000a22a9f79d888168879c785efad39800800a5e800cf9b458bc653a12bc67e8, x);
        score += _tree(0x000175e82e7299f4f921a3c962dc866a23aff61bc785e4a92cfad80c9a69bb60, x);
        score += _tree(0x00028e861987f389748bffbff93b800759f098bcec01be4e87258037e8929ce7, x);
        score += _tree(0x00093583ce4287daf98d80e2a320c408007b6805800c11d006b2c40592d393d2, x);
        score += _tree(0x000a5f838f7b937b9828db800cd4f54800e54a21cf86774d9be67e889cbe0a46, x);
        score += _tree(0x00062f6e8a27f6d8f1965891cc3ab9507ec794f881a76d71ad40cfacfaaff77e, x);
        score += _tree(0x000194c689d28c8e69799ef40800b336ac800b7968389bb95b79f8cc7af82a26, x);
        score += _tree(0x000197c6d3bf74bf82891bcfabffa3fd582a3affc7aaffc39d79cfad40bff77e, x);
        score += _tree(0x000e869487af6a5a748778edac794f816b8188bc5ab6d9b9576282097380ece7, x);
        score += _tree(0x00028b6b4e67179b6e5b7a9f2c9c70c5d8b607f3e58abf92aab2578a55671cd7, x);
        score += _tree(0x000395d9d79b6838f8aa7e995a865b3b41852a984a19c1ba6a3cd72811a469e6, x);
        score += _tree(0x0002892b7d792f81b94800498f274f2cfaa51da7bd8bfc81261b5a38e4d8053e, x);
        score += _tree(0x000d85d93a7f77e6b1a7b4823578d5e6f2c396a19f9d00affd79d40b95aff75b, x);
        score += _tree(0x000b8386df8498ef7169667a26a48967cc965aa9bcebe7b38605bea995b95685, x);
        score += _tree(0x00097714e5b8f2cfa6f80ab36f1b45955826395ccc0438d00773d79d404b875b, x);
        score += _tree(0x0009d49a55d8888a8ae59b812ee96d2800800800bcdcf9cf9800da57c592209b, x);
        score += _tree(0x00069a6a57a487b98f9621d9af8d925800e79800bf9da7c776b2c58b54d393d2, x);
        score += _tree(0x0008d8d3a7d7d3a691b71be187e3d383f65457b26ccd79b79b79bfacb9ede596, x);
        score += _tree(0x0009d8894e658888a48838800a8bac2800800ce7dba914a55800881a72f75d97, x);
        score += _tree(0x0002a3b394e83a8f9687b2d58cb9805bb48009f2b22f9a4d8612ea2804a50bd1, x);
        score += _tree(0x00029a99769b8882788a9e5b27f37f3800800a01800561578800117b86c067e8, x);
        score += _tree(0x000717ff62b854a6c6fd39bf069cc39d7aa4d8b3cf9cc0cc0692612c584f891b, x);
        score += _tree(0x000f8812ab439c7a368ea777837039877ecb980598285cf5c832b95db9d98973, x);
        score += _tree(0x00072982b9f188cc795ef9800805e8999b98cd80e4091e8e3d80ba4c9a53ec12, x);
        score += _tree(0x0004af98379f75c5a1a7a28008838735d95d075ba18b15c81a3f436c75b95645, x);
        score += _tree(0x000d95b848f748d7d39b8da9c8636a2d408a2c8e823cc06d809b91c97fcc08f2, x);
        score += _tree(0x0004bfa8be8b559d8b3ee789bade398770670790e79b232dcd2a5059f305750d, x);
        score += _tree(0x00039c67b78b888925d36294589c86380080021c21b812a61800420c21dea1cc, x);
        score += _tree(0x000a57da479646d8e93dcc86b21cd39e79ef977e7eb7d07c5c1a666ace776c5e, x);
        score += _tree(0x0004b97e9883a5cfa492b82d64218004c5659a9a59bbff4669bfdb92234f86f3, x);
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
        while (y > C1) { y >>= C1; ++m; }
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
