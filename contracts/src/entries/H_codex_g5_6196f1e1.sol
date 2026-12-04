// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g5_6196f1e1 is HookpitBase {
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
            initialLiquidity = _liquidity(key);
            averageLiquidity = initialLiquidity;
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
        bool protect = age <= C180 && params.zeroForOne == launchDirection;
        protect = protect || (age > C120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= (C180 * C10) && impact > (C20 * C40));
        protect = protect || (age <= (C180 * C20) && directionalFlow * int256(C10) > totalFlow * int256(C2 + C1));
        protect = protect || (age > C180 && momentum < -int256(C100 * C15) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (prediction > -int256(C10000)) f = uint24(C10000 - C100 * C5);
        if (prediction > -int256(C10000 / C2)) f = uint24(C10000 * (C2 + C1) + C10000 / C2);
        if (prediction > int256(C10000 * (C2 + C1) / C5)) f = HIGH;
        if (!solvent && prediction < int256(C10000 / C5)) f = LOW;
        if (protect && prediction > int256(C10000 / C4)) f = HIGH;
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
        for (uint256 i; i < C4 && head < tail; ++i) {
            Observation memory old = observations[head];
            if (block.timestamp < uint256(old.at) + (C100 * (C2 + C1))) break;
            int256 move = tick - old.entryTick;
            if (old.direction) move = -move;
            int256 toxic = move > int256(C20 + C10) ? SCALE : int256(C0);
            recentToxic = int32(int256(recentToxic) + (toxic - recentToxic) / int256(C20));
            recentDirection = int32(int256(recentDirection) + ((old.direction ? -toxic : toxic) - recentDirection) / int256(C20));
            if (move > int256(C20 + C10)) {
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
        score += _tree(0x6cb91ea3e88047da0b0ca0c80a46de7b80ea7ac0cd8ab2d7a6631db85294180e, 0x000f8c22716177eafffa1f75e1918d236bb800935d807c56994f774c800df39a, x);
        score += _tree(0xb7456f3653cd8800800b80a33800800cd28121db804763800d39ac0815901a01, 0x000e4f11ff9f888888fc8151ab1173bc837dc5804adabc18008008008008006d, x);
        score += _tree(0xb9e6c800a2cd88008008004c2800800cd26921db804e38800d39ac0815901a01, 0x000f88894e1f888888fb815b25f164bb837800800804b8080080080080080075, x);
        score += _tree(0x4a328046db8009c56e6a957ad800800b80f9a61b8143d28005a3d79815901ac1, 0x000f9c4bf1bf888888f52f35fb21678b515c2695b672cf9800800800800a9880, x);
        score += _tree(0x0cf8bffe978001db800c79cc5800800cd2804a950a2912804d39fb78158c19c1, 0x000b61b4fa7f88f6881c8274db347a81888b7f785d2aabf80080080080080063, x);
        score += _tree(0x9db26f380025b8008003d25d2df8b80d12912b3c8009bf663d395ccb41801941, 0x000811fe61b91747ea1c87293b4781788886266b2421c38a62804cb96a680086, x);
        score += _tree(0xb8d56d2f83800800800f407b8800800c92ab225b8004aa804d79462815801901, 0x00027589fb5e88f6882a828e64871787888b38d5b6b77728008008008008006d, x);
        score += _tree(0x0d80bc0582800800ac9b66b79692b01b80c79b80d7294d4056b09d8b41801829, 0x000ec5b7a2f377dc31848b894f51888b848800423bf8ac3ddbd003d645d6f580, x);
        score += _tree(0x037debaf83800bd87b389a8759734588006b01db804745804dd2719c6ad798c1, 0x00018d6f8c52e1991717888276883987f5766465a800863c3fbffb80fa380080, x);
        score += _tree(0x0857800a95e1c800800cf9f3a4615e680071b91ba1ab92bc6afca187e8d79881, 0x000d31cd5c868d87178788852785b83e8686dc626b95985800800b3280080080, x);
        score += _tree(0x5c7a042ce6800b3ba0b698b224b8d80a3f9e6762b9aab247e89f823863c27ac1, 0x0007f481a386ec18fb36aa56f598e68828b91f800a7ad38cb87d23f8c78936a4, x);
        score += _tree(0x0800c40800800800800a729a16f30dba55aaf800804b80ccc91b9fff429d8801, 0x0009861d5af3fa1d81c57987827b8887868800b4a719b33a33edee9c3a2d2380, x);
        score += _tree(0x29f2941c7acfae1e80007e8339e6bd2d7ac7a6b372629a4594f8418d8095ba23, 0x00018a8fb3a4f91267fc18ff2167c81f938a7a8008dbb15b95973a81acc952bd, x);
        score += _tree(0x977240d8003b679bcc0bbae67750bbaaff4b8442f6975b89b17ee587f67c5bda, 0x000379f1598bf587e61299ee6f9c8bf5d3d982a22856800a4e8003f0f98d40db, x);
        score += _tree(0x99b6823bbab3a458370f1b9e6719d78cb9738bd8cc0cf99a1c80bffb80804e30, 0x000176fc416c958a8af8e17bf1efb1f8319e1898581a83981d800800a33d40b2, x);
        score += _tree(0x479abba800f79800800f1bd1b8699a3b796a2f27305bdaddb43774c942626911, 0x0004f1819e6fcb828b817c1f54a6861c888ab0792b5565a8a3800c41f2980480, x);
        score += _tree(0x18008008b3d40800800ede7c5ba096d077800cf8800933345212a40a233a08bc, 0x00017d43af571b9e527d717e888f7d7388697241806c6786e689743e9b8f219d, x);
        score += _tree(0x0800800800a5e800800912fb6a40b3880080ac05800b05c27461593dc3bc67e8, 0x00058fa1949d86173e77888b8a868168888800db1a95c3afa2ab2c72ce980080, x);
        score += _tree(0x09ed8008008008bb800f3a8635e0526a9559b800775a86ab291bc727e8c1a801, 0x00038b348a868c8617878987388c88876884d96e3d7869b800800d3880080080, x);
        score += _tree(0x18007e4cd8cc09566f3826b972da7b3a55b316f3e3ab80a7fb1cc1ebffbff804, 0x00018aba8ba9ff9c75de67498469617b7fa2b88b88009d56e6705b814d81e56b, x);
        score += _tree(0x2da5a0c6b3cb9ccc800c7aa38823c38d1876de1e3d2f3eede59b559d79d8069b, 0x0007116953a3dea4ae68f719f48e61781b8438981b01aa32597cdee72dc7e663, x);
        score += _tree(0x0f1af69800a588008004f8f4c21b763800db8b589cd671898c356f60573d2685, 0x000798de848f9d658b83886f3968857b8e88128335a0d24d5ee5880080080080, x);
        score += _tree(0xc69aaba63276d9f33d2c7a8dc8008002daa5c59b519612800d80d8023795ba9d, 0x0002ac688ac188888873df5a3f796f5c62e960a7c800cc9800800800800a1169, x);
        score += _tree(0xa633bd23d8a5582b800a95800719d5bf3a4592a5a4075d9a1d803a0b8095bf42, 0x00082968888a968daa86f3ca35f8d2a7c47a728218008008008009898002daa7, x);
        score += _tree(0x2832c794d89e6b3f4f88005d694d800cc0d58cc0f1a98540c8f27b2810b559b5, 0x00088891568278ef8884d4a3c4c83c2fa5b800800bc9800c385f3800800d5b38, x);
        score += _tree(0x22599a0e18be3412559c80b1c519cfa83d7e3c8a9bfaffe5ec79f67b95b956f3, 0x000f52c18c46eb1817db6193c7fa35c3a6d4987639f920db3fc8c4d8b587c33f, x);
        score += _tree(0x0800cda8008008008008000708e841280091bfba873fb5803d5ea5a9d5c1a801, 0x000588887d5687f496e8888783778c8787880080069bb79800cd87197b680080, x);
        score += _tree(0x0833f1a3597b7961585ec0fb780080074583297ba861a3bb9b929556e6b78b60, 0x000a2c678e91888788829a883b49f9876f7de2bc58003f880080080080091e80, x);
        score += _tree(0xf577610951626ba76f35e33eb782d796166187e6a05c9eb9a421d78c69a89808, 0x00059c8f978588c8c6ba78549f738c6e8a76a469735a8008127ca67ec409adaf, x);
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


    // Two words encode each depth-five tree without external model data.
    function _tree(uint256 lo, uint256 hi, int256[(C4 * C4 * C4)] memory x) private pure returns (int256) {
        unchecked {
            uint256 node;
            node = node * C2 + C1 + (_branch(lo, hi, node, x) ? C1 : C0);
            node = node * C2 + C1 + (_branch(lo, hi, node, x) ? C1 : C0);
            node = node * C2 + C1 + (_branch(lo, hi, node, x) ? C1 : C0);
            node = node * C2 + C1 + (_branch(lo, hi, node, x) ? C1 : C0);
            node = node * C2 + C1 + (_branch(lo, hi, node, x) ? C1 : C0);
            return (int256((hi >> ((C120 - C4) + (node - ((C1 << C5) - C1)) * C4)) & C15) - int256(C4 * C2)) * int256(C100 * C5);
        }
    }
    function _branch(uint256 lo, uint256 hi, uint256 node, int256[(C4 * C4 * C4)] memory x) private pure returns (bool) {
        unchecked {
            uint256 shift = node * (C10 + C2);
            uint256 word = C1 << (C4 << C1);
            uint256 v;
            if (shift < word) v = (lo >> shift) | (hi << (word - shift));
            else v = hi >> (shift - word);
            v &= (C1 << (C10 + C2)) - C1;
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
