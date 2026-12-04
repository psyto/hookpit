// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden; unused budget buys a mild fee on borderline swaps.
contract H_claude_g5_1ba82850 is HookpitBase {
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
    uint24 private constant TARGET = uint24(C10000 - C100 * C5);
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
    // Executed swaps and their summed token amounts, to measure unused budget per swap.
    int256 private executedCount;
    int256 private token0Total;
    int256 private token1Total;
    // When the measured fee budget has this much unused room per swap (pips), mildly suspicious swaps pay MILD.
    int256 private constant RICH = int256(C100 * C15);
    int256 private constant RICH_CUT = -int256(C10000 * (C2 + C1) + C10000 / C2);
    uint24 private constant MILD = uint24(C100 * C15 * C10);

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
        bool protect = age <= (C120 * C5) && params.zeroForOne == launchDirection;
        protect = protect || (age > C120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= (C180 * C20) && impact > (C100 * C15));
        protect = protect || (age <= (C180 * C20) && directionalFlow * int256(C10) > totalFlow * int256(C2 + C1));
        protect = protect || (age > C180 && momentum < -int256((C2 + C1) * C10000 / C10) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (prediction > RICH_CUT && countBudget > RICH * executedCount && token0Budget > RICH * token0Total
            && token1Budget > RICH * token1Total) f = MILD;
        if (prediction > int256(C10000 / C4)) f = uint24(C10000 - C100 * C5);
        if (prediction > -int256(C10000 / C2)) f = uint24(C10000 * (C2 + C1) + C10000 / C2);
        if (prediction > int256(C10000 / C2)) f = HIGH;
        if (!solvent && prediction < int256(C10000 / C5)) f = LOW;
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
        executedCount += int256(C1);
        token0Total += a0;
        token1Total += a1;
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
        score += _tree(0xe0f68045d3804efe800da03d775bcfebc0f3aae0cd8ca0de06221db912941a81, 0x000143b133817f9fb9f127f4f9118c263c899bcda8548006b9c01ac5fba632ef, x);
        score += _tree(0xba5c69b3d0cd89a9af8bdae2268ce2ecd28121db8043b8f00d60b40892921a21, 0x000156f48111a8fff9eca1417d3184bbb43a2257b800c5157952580070cb5677, x);
        score += _tree(0x5c806e51db80423b800e0586c800800ba0bc0ae054c7128005e2801895941b01, 0x000f86ff64ef888888f41f58f9117c41788800390ccca86800800800800ab882, x);
        score += _tree(0x29a2dbc800037800800804ca0800800cf28048d39236d2800d40ac08158c19c1, 0x0007f61b78ff888888f8c186f918815a868bc0b8096e7e58008008008007dc49, x);
        score += _tree(0xb942c4081370d800800bc0ba0800800cf28046628044c2800d40b408158c19c1, 0x00017f1f961f888888f8b276f295149b848f8c804c3afd88008008008009f873, x);
        score += _tree(0x3a58672800558800800912205804f3acd2ae5853800d25642de056cb61801961, 0x00078af19f45b51f5f5a8828e4878178888800f60813800d40d4009be5880081, x);
        score += _tree(0xc7f9dfe853800800800779d58b80da0cd2b0525b800bda458de056c804801921, 0x0001f2a91e87f31619898288d4871888888bc0c6373a6c51a2fd8c9180080068, x);
        score += _tree(0xb95b80668c800800800f42804ca6800bf281425b800815373de058c7f38018c1, 0x0001e59ef62a861c8888838b79417888888b80a66800800800c2680080080077, x);
        score += _tree(0x5d40c3ead5a7fb34bba8db92b813800ac5d20c1a9569321e55b2837d25abeae1, 0x00028c898cf1783f8855ea582e5a48d9617800800800f809f1345800800a55bd, x);
        score += _tree(0x78008008001fb800800bb59d84cccc6813800fc3804ce07f368ca58b72de0881, 0x0003f3a169858e6a818786278889848d868c588a26dd800ce36c5800513d9a8d, x);
        score += _tree(0x08008138008008008d84389a2458dbcbb8a8cfa081bd40d4095b804804a18801, 0x00083f43df57d1be2d16798787278b87876de0da0efa5fbde0b15519a25c7880, x);
        score += _tree(0x8d3abbaba0efa8326bbf1ed8096e8138047194928a2f99ce5cde7ecc12ee0a21, 0x00046f88315af7e828c7da5b52a59d64bd6894ebe3987e2f40c09c063d2cf8cf, x);
        score += _tree(0x0800c71800800800800ce0d806c299f800c46800800f99f60ce6302bd23737f3, 0x0005e28c471829f9d8ba88868719888b888d7ca9b418986fa0fc0d60a1580080, x);
        score += _tree(0x0aa3f7a800800800800f82f78c40f3e6aa95bea09b8ba0b80d40804804a18801, 0x000718e88af83f363162778798678b87868ce041880090bd40a75d4d8c17f080, x);
        score += _tree(0x080090a8008008008008c28dafb4318a95d1c800898bdae5895b90b703a18801, 0x0004df8e79237af73e876988873a8888868bc097b6e26385773824b8800ca080, x);
        score += _tree(0x0779b35ba0ba0a95b95800800800772e8ef40942837a31af8c3ea7efd8b61ad0, 0x00058881888c888729856c84d7f5e82c693800800800800800800cb0800800f0, x);
        score += _tree(0x08005b38008008008008006320dbb80800c26800800bc5022ce6302ad03737f3, 0x000988916a88cd1e716a88878269888b888800800be9800b80ccce3eac080080, x);
        score += _tree(0x08008008008008008008008005fc89fd80800800800712c4a336800e8eca01b0, 0x000288cb88871e69397eba8a888888888858008008008004d88ae1c2c0142c80, x);
        score += _tree(0x0c51800800800800800d603f862281f8005b380080069bbd5ce62e23d03737f3, 0x000286d83f398bfb855988872689888b888e7eefe559b3580056580080080080, x);
        score += _tree(0x1b0cd8069cead800022df8a45899804c712dc5bb6bbd20ddcda0da0dbba9b459, 0x00028f98817c1f85aa5d8168fd193bff819e38d82800f1ae585d9cb8cd88009a, x);
        score += _tree(0x093b799fbc0361db7a5e38e5e237804519e5e4b2ca0adca52b1c559d20d207f2, 0x0003f6f3d69b15c5d9171e84fa79f5e718eb96d805bb779a9f639ba3e3ce1880, x);
        score += _tree(0xa80080080080080080099bee08dc60a93b800800797a417f7c40a7a853c1a801, 0x000887368c8588a86e879378888a888787880090a911b26d60f608bcfd49ccc5, x);
        score += _tree(0x080094504d8bbb5590153837bba0d6080095bf1e80475bf1eef4b80bbabf5836, 0x000496117851a7ae7f76888587ef6b8ac16779808941bb573289ba7ad0080080, x);
        score += _tree(0x0800800c408048cbd5e7f2b7a800804552800ba0f54f1ebf58b460aba0d9b8a2, 0x00071985be858889f58e8b8a8888ed3eaa6aff800a5599a800800b8080080080, x);
        score += _tree(0xc85cbd5a553d9f18800800800800800803b4e4d92797768127257fbe29245cc1, 0x000888928886888d8888d7dafd895b772988008008008008008008008009d564, x);
        score += _tree(0x06976b9a21b17bc01fba1e800ce0b3556397ebc59964d95f89d5ab5cda8d1c32, 0x000167878886e8536a88c6ae676e7297e4b7fd800800800d7ce238458005a3d0, x);
        score += _tree(0x08008001ed5ba823572bda872b852dc914800b318077ad4b9e5bc9bda0ddb942, 0x000925f51d46e937fb2d8a8a8886a18a8868aacb8e40bf8912d00b0cd8080080, x);
        score += _tree(0x0d5e93c4cafd809bd60bc0378dfe59bd1e652ba0f3a46c93b3baf1e22ddc0542, 0x00048c4f85849c717b4fc98385ef983f781ec280487a8007d07faa145194f880, x);
        score += _tree(0x5800800800915b5bcc0c5abc0afa358dd8800b157a2542897c60d8069c8193d2, 0x000489f9f728f6ad45d8817c888b849b6f8c114dbad8f98cfaa72b824fb80072, x);
    }

    // Two words encode each depth-five tree without external model data.
    function _tree(uint256 lo, uint256 hi, int256[(C4 * C4 * C2)] memory x) private pure returns (int256) {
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
    function _branch(uint256 lo, uint256 hi, uint256 node, int256[(C4 * C4 * C2)] memory x) private pure returns (bool) {
        unchecked {
            uint256 shift = node * (C10 + C2);
            uint256 word = C1 << (C4 << C1);
            uint256 v;
            if (shift < word) v = (lo >> shift) | (hi << (word - shift));
            else v = hi >> (shift - word);
            v &= (C1 << (C10 + C2)) - C1;
            return x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1));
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
