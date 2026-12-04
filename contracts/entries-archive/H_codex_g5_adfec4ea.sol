// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g5_adfec4ea is HookpitBase {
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
    uint24 private constant TARGET = uint24(C10000 - C100 * C15);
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
        protect = protect || (age <= (C180 * C20) && directionalFlow * int256(C10) > totalFlow * int256(C2 + C1));
        protect = protect || (age > C180 && momentum < -int256(C100 * C15) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (prediction > -int256(C10000)) f = uint24(C10000 - C100 * C5);
        if (prediction > -int256(C10000 / C2)) f = uint24(C10000 * C5);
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
            int256 toxic = move > int256(C0) ? SCALE : int256(C0);
            recentToxic = int32(int256(recentToxic) + (toxic - recentToxic) / int256(C20));
            recentDirection = int32(int256(recentDirection) + ((old.direction ? -toxic : toxic) - recentDirection) / int256(C20));
            if (move > int256(C0)) {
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
        x[uint256(Feature.Seen)] = (tr.seen ? int256(C50) : int256(C0)) / int256(C2);
        x[uint256(Feature.Reversal)] = (tr.seen && tr.direction != direction ? int256(C50) : int256(C0)) / int256(C2);
        x[uint256(Feature.TraderGap)] = (_log(tr.seen ? block.timestamp - tr.at : HIGH)) / int256(C2);
        x[uint256(Feature.Skill)] = (_clamp(int256(tr.skill) / int256(uint256(tr.settled) + C2 + C1) / int256(C20))) / int256(C2);
        x[uint256(Feature.SettledCount)] = (_log(tr.settled)) / int256(C2);
        x[uint256(Feature.Count)] = (_log(tr.count)) / int256(C2);
        x[uint256(Feature.LaunchMom)] = (_clamp((buy ? mom : -mom) / (int256(C40) * SCALE))) / int256(C2);
        x[uint256(Feature.LaunchFast)] = (_clamp((buy ? fast : -fast) / (int256(C10) * SCALE))) / int256(C2);
        x[uint256(Feature.LinearImpact)] = (_clamp(int256(impact) / int256(C20))) / int256(C2);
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
        score += _tree(0x000f54119cf1f91162dca0c80a46de7b80ea7ac0cd8ab2d7a6631db85294180e, x);
        score += _tree(0x000f51cf88fc11717d2d26a33800800cd28121db804763800d39ac0815901a01, x);
        score += _tree(0x000a63ff88f189417c38048198008006db8041db8043d2800d40ac0815901ac1, x);
        score += _tree(0x000f69e5ff6d25e18b4ab2a98b80f9ad127120a2804852523c39ac0b418c19c1, x);
        score += _tree(0x0007fd1ff51b1c51778b80b80800800cd29e625b8004c2804d395cc815801941, x);
        score += _tree(0x0008f6a19b4a2c417789d1863d38d38cd2ab225b800dc5804d79462b41801901, x);
        score += _tree(0x000fb678f71a2b57188800800b80b80cd2ab2b3c80084e804d7924de38801901, x);
        score += _tree(0x0002b8f79f7527d3fb4619fb98638ce8574387266f3682da76db912f40d799c1, x);
        score += _tree(0x00069b59fa484b617b46d27c56b76b3fb77f81639ffbda7b85e49d84aa8018c1, x);
        score += _tree(0x000b57178f96df11ea684e80a800cdea511dc259804fb9e24c1af42682985f40, x);
        score += _tree(0x0001a81af15cfd15f172d915bb55800745766b1881af4c804f1a726b40b7a4c2, x);
        score += _tree(0x0008dc41ef5728848e6117b95c40a3fdd2800812a1a5c58196b0a183d2d79881, x);
        score += _tree(0x00014c6f7a58f5828b6e6965aeda4a1912ba0c00c7289a7a3cc59d8745801c6a, x);
        score += _tree(0x00019f54f2df8d9e48507e833ede459800800b7963329a973f18eded80d5ba23, x);
        score += _tree(0x000c14ff98468ac1698d7a8669f934580066a8018007ade38461593c12bc67e8, x);
        score += _tree(0x0002c3efc968f65177bd80498914911892b1d84e263973ddb870a9d942f218fc, x);
        score += _tree(0x00091f73f416ed1fb280dbbc08a1805736e18745800302fa36dbd804584186b3, x);
        score += _tree(0x0008fc6e1f74bc56af6a40bd5eda835b8093ea1cb806856b26f5c793d26b0829, x);
        score += _tree(0x0003ba193942b6dfa7cd5bd7a498f674d2e1b4d2b09cf96f3478d94b92e1668a, x);
        score += _tree(0x000d4a83cc278ab1688c2695b5f3a4080066aba7800b22c634610e13a0bc67e8, x);
        score += _tree(0x0008871c5af3da2871c800b4a719f6ca33ede6973a2a729a16f30dbb80cccf42, x);
        score += _tree(0x000386d973b19c84c9f80080069bb387a68006b28059ffc27c40d39eb58593d2, x);
        score += _tree(0x0001df47c819f266ea2b80d79d40cc0d005325dbc114db804a55cbabffaff263, x);
        score += _tree(0x000f7a4c3f37d1c8f8dbdca5fe212dc75c85bd384589e6b9a47899babf832a23, x);
        score += _tree(0x0003d6a977b7983c868259d8069ba1f812b0b800775edea89affc72963c1a801, x);
        score += _tree(0x00047f94e954cf85a7dbd5b8175b763892823b0bb5eb06b3889b95fb95a45f3a, x);
        score += _tree(0x00091f7a8f9fba8a1b6b61f63c1c896a81800c4caffd9b915559c7ac38cfa31b, x);
        score += _tree(0x000685cd427f9a58c58b60d1b62684d66b9d18a553161cf8c7f395f0b790e460, x);
        score += _tree(0x000829db397d74a8fb3d399a169a9f37626e6937f27b40de3745b49f42cf932a, x);
        score += _tree(0x00082c89689b88827889223d9933832800800814800561a238071a1b86bc67e8, x);
        score += _tree(0x0002f95c6e16da348e62da9d1cf96e6af2ccccfad1a8db976619c1ed40cd8804, x);
        score += _tree(0x000b683c9786a8b3a4883b9e58bb8009559d8c12a23db9abaf408a625789fc8a, x);
        score += _tree(0x00082c86f612b718fa24d8cf98a1805cf9b18adad80d3afa3e24f674587196b3, x);
        score += _tree(0x0003bf82bac7b95e75a7e385c7453717597c5cc0cc0c58097f297f3cf9d39b52, x);
        score += _tree(0x00058b7a8818f4d6826a9cc18800b11f5c6328009417f2ca543883d2e3a55263, x);
        score += _tree(0x00048896894839ba5af800800e1bddacba7abede6768005f2660859d01d393d2, x);
        score += _tree(0x00086c627c6919f934acf9d94d40c3a6dc9dc6db7e03f7a4ecbe6050f7aff663, x);
        score += _tree(0x0004a1bc58cb8888872f79f67f4049880080080093b418b958fcd38973bc67e8, x);
        score += _tree(0x00068a7d8c594d5e8c4c58c18b29966f2031b80081c832cb9057cb95225f31cd, x);
        score += _tree(0x0003a849d46b5386af63b01dc19b800c007d2da4b95bd5a40cfea114607e3775, x);
        score += _tree(0x00058e449d5488b6aeaeb54858be79c6b27abc7980dac04596608595f2d393d2, x);
        score += _tree(0x00059c7286b5ba389d7c7a929652b41b15863b54817952a61b019d5cb1ac6add, x);
        score += _tree(0x000817bd77249c66aeac7ac38d40d7a79ca7ac4080dd79aff57785969bd393d2, x);
        score += _tree(0x000814b7862f868d53cc0091280062319a800b792e2b798bb39cede0dbbfa370, x);
        score += _tree(0x00039a8c4593cf9e548636800805d40b8011b69ab9bd1e91ab42b82e9ae5cb31, x);
        score += _tree(0x00068f9b8954ab6896a800ac1800d3945290ed79438aabc2659769b9f2b22ea2, x);
        score += _tree(0x0008a28d839812719b8d7a5a309b2b7cc03dac407a669bbc0852b955427f3578, x);
        score += _tree(0x0009e2a718a6e4bea68d3a763519cfa09b84d521800c80e5e9bfd80b953d86f3, x);
        score += _tree(0x000b5174b6d6af895a7ae5a7fb79e40ab3438361e5ccf9abfb9a808a129f3f56, x);
        score += _tree(0x000628895a638a67d68b188005b83cd800ad8c56be0642b91a4eb7d875f7dcca, x);
        score += _tree(0x000784ac56f749787a8ace77e91ba867598d1cba800ba7759a49719915d79801, x);
        score += _tree(0x000597b39b729987b95b5acc9b1576dc9a6c3c56b168ab602c12abfb09981cca, x);
        score += _tree(0x00095c5c5186e9587f7d39b71b807328a69b25783987a3b4c76d21c7a6a31b03, x);
        score += _tree(0x0007b39b64c977d17d7d79bb8b3cf1e6f384aa0171bcb9ddb55884cc7a4987f6, x);
        score += _tree(0x0009e686a898f855bc68d28007d0d39c6687389e585b49ace9c5b78e38861995, x);
        score += _tree(0x0007e492a7bb757b47ba8389ba9177dc80a5c7ef498d1eb15b956b37b37b2e79, x);
        score += _tree(0x00068e97c4893d7a689800ac17b2705deb9e64f84f8aab670d4095b9f2dc3ea2, x);
        score += _tree(0x00048888b298ea1f93a800800d39c7a09b7f3c80c1e800cc0d00adccc1cc0932, x);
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
