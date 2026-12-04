// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g4_c31a15da is HookpitBase {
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
        uint32 count;
        uint32 settled;
        int64 skill;
    }
    mapping(address => Trader) private traders;
    int256 private constant SCALE = int256(C10000 * C100);
    uint24 private constant HIGH = uint24(C10000 * C10);
    uint24 private constant LOW = uint24((C2 + C1) * C10000 / C10);
    uint24 private constant TARGET = uint24(C10000 - C10000 / C10);
    uint24 private constant BASE = uint24(C10000 * (C2 + C1) / C4);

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
        bool solvent = countBudget >= int256(C0) && token0Budget >= int256(C0) && token1Budget >= int256(C0);
        int256 directionalFlow = params.zeroForOne ? -netFlow : netFlow;
        Trader memory trader = traders[tx.origin];
        bool protect = age <= (C120 / C2) && params.zeroForOne == launchDirection;
        protect = protect || (age > C120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= (C180 * C20) && impact > (C20 * C40));
        protect = protect || (age <= (C180 * C20) && directionalFlow * int256(C10) > totalFlow * int256(C2 + C1));
        protect = protect || (age > C180 && momentum < -int256((C2 + C1) * C10000 / C10) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (solvent) {
            f = BASE;
            if (prediction > int256(C0)) f = uint24(C10000 * (C2 + C1) * C10 / C4);
            if (prediction > int256(C10000)) f = HIGH;
        }
        if (prediction > int256(C10000 / C2)) f = HIGH;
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
        int256 price = int256(tick) * SCALE;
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
        if (entryTick > peakTick) peakTick = int24(entryTick);
        if (entryTick < troughTick) troughTick = int24(entryTick);
        observedAt = uint64(block.timestamp);
        lastBlock = uint64(block.number);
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
            int256 toxic = move > int256(C100) ? SCALE : int256(C0);
            recentToxic = int32(int256(recentToxic) + (toxic - recentToxic) / int256(C20));
            recentDirection = int32(int256(recentDirection) + ((old.direction ? -toxic : toxic) - recentDirection) / int256(C20));
            if (move > int256(C100)) {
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
            trader.skill = int64(int256(trader.skill) + mark);
            if (trader.settled < type(uint32).max) ++trader.settled;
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

    enum Feature { Age, Impact, Mom, Fast, Buy, Flow, Gap, Seen, Reversal, TraderGap, Skill, Count, LaunchMom, LaunchFast, LinearImpact, Block, LastMove, Toxic, ToxicDirection, GapMove, RelativeImpact, Volatility, NormalMom, NormalFast, LaunchMove, Drawdown, Recovery, SlowerMom, LaunchSlower, NormalLast, TotalFlow, SettledCount }

    function _prediction(bool direction, int24 tick, uint256 impact, uint256 age) private view returns (int256 score) {
        int256[(C4 * C4 * C2)] memory x;
        int256 mom = int256(tick) * SCALE - averageTick;
        int256 fast = int256(tick) * SCALE - fastTick;
        int256 sign = direction ? -int256(C1) : int256(C1);
        mom *= sign;
        fast *= sign;
        bool buy = direction == launchDirection;
        Trader memory tr = traders[tx.origin];
        x[uint256(Feature.Age)] = _log(age);
        x[uint256(Feature.Impact)] = _log(impact);
        x[uint256(Feature.Mom)] = _clamp(mom / (int256(C40) * SCALE));
        x[uint256(Feature.Fast)] = _clamp(fast / (int256(C10) * SCALE));
        x[uint256(Feature.Buy)] = buy ? int256(C50) : int256(C0);
        if (totalFlow > int256(C0)) x[uint256(Feature.Flow)] = sign * netFlow * int256(C50) / totalFlow;
        x[uint256(Feature.Gap)] = _log(block.timestamp - observedAt);
        x[uint256(Feature.Seen)] = tr.seen ? int256(C50) : int256(C0);
        x[uint256(Feature.Reversal)] = tr.seen && tr.direction != direction ? int256(C50) : int256(C0);
        x[uint256(Feature.TraderGap)] = _log(tr.seen ? block.timestamp - tr.at : HIGH);
        x[uint256(Feature.Skill)] = _clamp(int256(tr.skill) / int256(uint256(tr.settled) + C2 + C1) / int256(C20));
        x[uint256(Feature.SettledCount)] = _log(tr.settled);
        x[uint256(Feature.Count)] = _log(tr.count);
        x[uint256(Feature.LaunchMom)] = _clamp((buy ? mom : -mom) / (int256(C40) * SCALE));
        x[uint256(Feature.LaunchFast)] = _clamp((buy ? fast : -fast) / (int256(C10) * SCALE));
        x[uint256(Feature.LinearImpact)] = _clamp(int256(impact) / int256(C20));
        x[uint256(Feature.Block)] = lastBlock == block.number ? int256(C50) : int256(C0);
        x[uint256(Feature.LastMove)] = _clamp(int256(lastMove) * sign / int256(C20));
        x[uint256(Feature.Toxic)] = int256(recentToxic) * int256(C50) / SCALE;
        x[uint256(Feature.ToxicDirection)] = recentDirection * sign * int256(C50) / SCALE;
        x[uint256(Feature.GapMove)] = _clamp((int256(tick) - lastPost) * sign / int256(C20));
        x[uint256(Feature.RelativeImpact)] = _clamp(int256(impact) * int256(C20) * SCALE / (averageImpact + SCALE));
        x[uint256(Feature.Volatility)] = _log(uint256(volatility / SCALE));
        x[uint256(Feature.NormalMom)] = _clamp(mom * int256(C10) / (volatility + int256(C20) * SCALE));
        x[uint256(Feature.NormalFast)] = _clamp(fast * int256(C10) / (volatility + int256(C20) * SCALE));
        x[uint256(Feature.LaunchMove)] = _clamp((int256(tick) - initialTick) * (buy ? sign : -sign) / int256(C100 * C2));
        x[uint256(Feature.Drawdown)] = _clamp((int256(tick) - peakTick) * (buy ? sign : -sign) / int256(C100));
        x[uint256(Feature.Recovery)] = _clamp((int256(tick) - troughTick) * (buy ? sign : -sign) / int256(C100));
        x[uint256(Feature.SlowerMom)] = _clamp((int256(tick) * SCALE - slowerTick) * sign / (int256(C100) * SCALE));
        x[uint256(Feature.LaunchSlower)] = buy ? x[uint256(Feature.SlowerMom)] : -x[uint256(Feature.SlowerMom)];
        x[uint256(Feature.NormalLast)] = _clamp(int256(lastMove) * sign * int256(C10) * SCALE / (volatility + int256(C20) * SCALE));
        x[uint256(Feature.TotalFlow)] = _log(uint256(totalFlow / SCALE));
        score += _tree(0x00061b24fcf1fa116d87f93fa77cd1ebc0bc01db800825de00360f3892941a81, x);
        score += _tree(0x00016b481bf1fe316c88fad20911cfebc0f3aae0800825de06220f3912941a81, x);
        score += _tree(0x000d82918fa155e16c8800825a66c615d244db40800da5f001370f3832921a21, x);
        score += _tree(0x000a5f4e88f2fa118c8804be0800800ba0bc01db8004e28006220f39d5961b01, x);
        score += _tree(0x000f6c158ffd1a217b8dc5b80800800cf2804b40800682832d400f39d5921a21, x);
        score += _tree(0x000ff6b3f92b1a318b8800805bc0cbecf2804ac0800d25825d400f3b618c19c1, x);
        score += _tree(0x0006fd1e3ffb14918b8bc0ba0955800cf2812ac08004e2bdad400f39d58c19c1, x);
        score += _tree(0x000ff6b636db2a471a880086cad8d20cf2804fc3800d257b2d400f3b618c19c1, x);
        score += _tree(0x00019dff612284918a8ea2bd5e0c80073b912b40800bc0b80d400f38048c19c1, x);
        score += _tree(0x0006e8dd88f92c517985b072c800800cd2ae525b8006f2800d4050c895801941, x);
        score += _tree(0x000fe6a581628d51798800865845639682b0527b800ce5abed4002db61801921, x);
        score += _tree(0x000c37a6f13a2c51798cc5765f00800d12b0525b800a66697de050c9d5801921, x);
        score += _tree(0x00019cf7f2138d61798f82bd5c40bd5682b0525b800bc0ba0d4050c804801921, x);
        score += _tree(0x000dd58e888b6a351a6800a66800800ae59a18aa817dc5800814bba3d2a9eae1, x);
        score += _tree(0x0002af8598b48c7176a5f9800bda86c036a852fbad8682832c8066cf60801901, x);
        score += _tree(0x000187cb88e6e3a62a6813d3b8008009d52ad8aa817aa9800505bba9d5a9eae1, x);
        score += _tree(0x0006e8f7f3149b51779438d5bc40dfa68279b2fbda9d40ba0d4066c8048018c1, x);
        score += _tree(0x00079617e24495a62797a5b46f00800955a3293bda97f3697de066c9d58018c1, x);
        score += _tree(0x0001b8f5e4952af7f4b8dbf20bc0a668017d9af566ca51885bc0f3ab456629e1, x);
        score += _tree(0x0003a9dc5167ba35db2842d60800ab8a35bd5c1ab75df8e78505837597abeb61, x);
        score += _tree(0x00019bfa281487e29a7f82bd5478dbcadbf9a23b8cbbc0d40a7566c80493b881, x);
        score += _tree(0x00068f7a47118f981e8800b95b0180ae7ed00519800782fa0d603f8cde69bf60, x);
        score += _tree(0x000f1c31c7d6288a877ca0e00da03f893b8008004a5bb597bc20b31b72662801, x);
        score += _tree(0x000185c971f7278a886800d607f781993b98580089ffd43d2c40da5813a18801, x);
        score += _tree(0x00068f794714a185ab6800b95ae1d9ac78397c6dda0782fa0d0069bcdea32f60, x);
        score += _tree(0x0005e152ff82b85b818c3862da1567ada050d800037ea08e597bc86cba7f3b72, x);
        score += _tree(0x0004a16f8bba2f283f5b728818008008196fa8f1bc0ce0aa0e3bc40b80cc2f62, x);
        score += _tree(0x000698ece48d8888885c1aca08006798008008008006f28048008008158003d0, x);
        score += _tree(0x000186a58b87b59d885800a86800800c5a765800800a74f007f7800cc93d0853, x);
        score += _tree(0x00081c5d829d88888880d75dc800459800800800800057bd5800800345800272, x);
        score += _tree(0x0002af81d38697398788fb934b80813a95823800800d40f6293bab1b45662801, x);
        score += _tree(0x00051e6b8f9fa5b6d917ca69a803804800c5abc0b80bdacc09417a5942e0589f, x);
        score += _tree(0x000186a58a87b976de7800a8680080032269bba0f3aa74f0096d662cc9a21853, x);
        score += _tree(0x0004888888a71fb8b59800800800800ce0aa0bda7a5800800b807f7800f82ad0, x);
        score += _tree(0x000f88884d58c7f8e7c80080080a84ed408a2a71b7ecde579a18b25bd597ff40, x);
        score += _tree(0x0003f1496d619f56f16df8b158045599bb2dc5bb0bb83923bda0da0dbb71b459, x);
        score += _tree(0x00086d9d671d8888888563e3a95c576800800800800057991800800485800272, x);
        score += _tree(0x000186a58a8832ed886800a868008001dc859800800a74f003d2800cc93d0853, x);
        score += _tree(0x00081ea4d683769a878ce0aa0e3b982572ab2800e89b80c42d40d45f82a18801, x);
        score += _tree(0x00028887888399f2998800800800800ef6a52ba097b800800e20f8282ab45e12, x);
        score += _tree(0x0004888888a48f98fb1800800800800d9cbb5da0da080080023b69b800459ad0, x);
        score += _tree(0x00058fb7a684888f75d800a01bda765800800ad5e7e7e27f78005d2c759023ea, x);
        score += _tree(0x00086e4e81898bf288669b20280080080090b8008002fbcccce08000dbb80022, x);
        score += _tree(0x00071d669c8737a7c95803512f60d258037fca75bd87c589f68293bc6ad40881, x);
        score += _tree(0x0004ea248a7b861a8daf1ee40dbb69b800bc6800c49f99459c86422c124e27f3, x);
        score += _tree(0x0002888d7748648179f800800d9e804345800b387e380069a1dc859fd43d2813, x);
        score += _tree(0x0005b6b6f6fb6d16aa7b2b75b9d5bc6b25a7583093b97c8e5182c01a18a6d97f, x);
        score += _tree(0x0007816a31df8888198800a7ce40f1e800800b31ddaf3bda0800bdbf1addb982, x);
        score += _tree(0x0004888a8fb688c8a97800800800814800800b7597b800d39800c01802d4ec55, x);
        score += _tree(0x00078613a2ef88871a880082ab55f1e800800b318b7f3bd60800bdbf1addb982, x);
        score += _tree(0x0005888a8eb839e58e98008008008147f34628005d2800d390f39028023eac55, x);
        score += _tree(0x00059f8e8187b28fa36cead608008002fb800e5e80049be580dbb8016202289f, x);
        score += _tree(0x000a292fa467a8ffb71b251db09b800d60d5c9b1d60b2db803fbf1e5421b6dda, x);
        score += _tree(0x0007888388868847fe68008008008008007f3cb8cd1800800d4e9568239d5e12, x);
        score += _tree(0x0006e173fe3198f97c8c1862da55ce0e7ea2ccd8800ea08e5d603f8cba97bb72, x);
        score += _tree(0x000388859b8688e8479800800d6070dcc1699bacc1a800a989d5a18fd4801813, x);
        score += _tree(0x000938a92e94a61af6881225b6f6e3e419539f99800ac67a597b3d945954222d, x);
        score += _tree(0x00051825e8ef9c5b4c1972378772f9a759e5e519f1eabcefed18fbad60d6069b, x);
        score += _tree(0x0006bf5a1c3187d4b1884593bbd580499cbcd805abad40a9cd60fbad2069ba32, x);
    }

    function _tree(uint256 packed, int256[(C4 * C4 * C2)] memory x) private pure returns (int256) {
        unchecked {
        uint256 node;
        uint256 v;
        v = (packed >> (node * (C10 + C2))) & ((C1 << (C10 + C2)) - C1);
        node = node * C2 + C1 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
        v = (packed >> (node * (C10 + C2))) & ((C1 << (C10 + C2)) - C1);
        node = node * C2 + C1 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
        v = (packed >> (node * (C10 + C2))) & ((C1 << (C10 + C2)) - C1);
        node = node * C2 + C1 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
        v = (packed >> (node * (C10 + C2))) & ((C1 << (C10 + C2)) - C1);
        node = node * C2 + C1 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
        return (int256((packed >> (C180 + (node - C15) * C4)) & C15) - int256(C4 * C2)) * int256(C50 * C5);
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
