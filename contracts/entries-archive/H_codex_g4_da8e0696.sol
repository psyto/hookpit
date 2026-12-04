// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g4_da8e0696 is HookpitBase {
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
    uint24 private constant TARGET = uint24(C10000 - C20 * C100);
    uint24 private constant BASE = uint24(C10000 / C2);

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
        bool protect = age <= C180 && params.zeroForOne == launchDirection;
        protect = protect || (age > C120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= (C180 * C20) && impact > (C20 * C20));
        protect = protect || (age <= (C180 * C10) && directionalFlow * int256(C10) > totalFlow * int256(C2 + C1));
        protect = protect || (age > C180 && momentum < -int256(C5 * C100) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (solvent || prediction >= int256(C10000 / C2)) {
            f = BASE;
            if (prediction > -int256(C10000 / C2)) f = uint24(C10000 * (C2 + C1));
            if (prediction > int256(C10000 / C4)) f = HIGH;
        }
        if (protect && prediction > int256(C10000 / C2)) f = HIGH;
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(C0, f)
            tstore(C1, preTick)
            tstore(add(C1, C1), impact)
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
        assembly ("memory-safe") { entryTick := tload(C1) enteredImpact := tload(add(C1, C1)) }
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
        assembly ("memory-safe") { impact := tload(add(C1, C1)) }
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
        score += _tree(0x0000000001f91340b03764b7ddfde1344b1084e124426992275bcfede0892a81, x);
        score += _tree(0x000000000ee924129641717bf7a7e840428404284042840aa70cd8ede0832a21, x);
        score += _tree(0x0000000004cbd7f584de7bdea405210bcef284e127cd8784dc1abc05429d5ae1, x);
        score += _tree(0x0000000004da10156106d842a7bcd10a101461010842879c27a58f1ca0912a21, x);
        score += _tree(0x0000000007efa5f7a8246f2247b628421084210165c216fa5bc04e29d5b619c1, x);
        score += _tree(0x0000000003bb99ec05487b5e8492d10bd08884e80e12811cae1eba07a58159c1, x);
        score += _tree(0x000000000e219361ab98539e84a1058882489a2809ac83e10cfef006f28159e1, x);
        score += _tree(0x000000000f7a104f6b4842108421064e102f9c21421016843bc0825dc5921b01, x);
        score += _tree(0x000000000f7a1092cd772e1032450842108421030a1018842a66865d25b61961, x);
        score += _tree(0x000000000dc06f80a1e8661e8421248c8282e0a83d248420fbb28193d2815921, x);
        score += _tree(0x000000000489fd87a1ec79e680a026144b86a137d84682a09d40f8cb80804941, x);
        score += _tree(0x0000000007b6b4976286ba523bdb08421084210121ac19650da03a3ab8b61901, x);
        score += _tree(0x00000000077a0e58d46759b3f72288414d84042840ca840a57a598ec7ef408c1, x);
        score += _tree(0x000000000509fb87a1eb79e880a026a08a862127cc668320bd40f8cb808048c1, x);
        score += _tree(0x00000000062210f761e666e28ed50292108d21c291ed2ad2e9d54a3c5ae058c1, x);
        score += _tree(0x000000000f41d38425ecc171240c684210842105c0c51c083825dc5a9eb61801, x);
        score += _tree(0x0000000006c9a686a1c1cb135d14c80e0583e1542167735aaa22e1a5e3f60814, x);
        score += _tree(0x0000000001421de7a10ebe0220a10596108461088e1073610f8c438ba0804801, x);
        score += _tree(0x000000000a5df0f11b1841c4841be8394c4246984210841cfe40bb28193d2801, x);
        score += _tree(0x00000000080e14d7737f42914c2d08221e8320783a098360ab0e80ccf1ce5a81, x);
        score += _tree(0x000000000789fa87a1e9fa0880a027b0cb84611844aa83a0ed40e4cb80804801, x);
        score += _tree(0x00000000074219f7a127b3d2844516161085a106162a6aa0e9bb6b2c3ace5801, x);
        score += _tree(0x0000000005c1c85a0c97d270af21274119b434a41fd59db22b31a757655e3f60, x);
        score += _tree(0x000000000140ae642513ee0fec219841f084210840e684128995d8ece9813801, x);
        score += _tree(0x000000000f269187a1186f58842148422e84205840a68420dbe5cc12059feb01, x);
        score += _tree(0x000000000831d6f672749048a46fb2ad0984a0d7c19084274da0f9a4e27f3801, x);
        score += _tree(0x0000000005c61ef7209842102b465a2e14f79c2842108f85299675bd40d20a32, x);
        score += _tree(0x0000000006b64ca0dc48c2f083a0f21271ec4529ce6c825129dbbda942931853, x);
        score += _tree(0x0000000005961086a102785180a52d1e1087a104d9a96928ef1ebbbac2ddb7f7, x);
        score += _tree(0x000000000bb61012e10e42188c1a284210842108221381e0d98e7f3ce5813801, x);
        score += _tree(0x0000000004c230945de842f0689d79421084210a4270b3b755f8765e1c7f73d0, x);
        score += _tree(0x0000000002c3ada5e8b64eec7e1eb84270ce6107c21039e10d6069b96dc01a5e, x);
        score += _tree(0x00000000038c5e73f9c8f9509c6109fba28c04d50ad275632b3556ce1ebc0865, x);
        score += _tree(0x000000000731f071a648c2f083a0f1236fbc9716e5738a155badbda942931853, x);
        score += _tree(0x0000000006424fec0f49f3b0342104b191942103d9b07c210c3a51931b9d5801, x);
        score += _tree(0x000000000ec20b2b21373dd67d68f640f07cf974a2de79e2c8bc765bd5c317f7, x);
        score += _tree(0x000000000643c7bfa10ed210842109c05928a101321084210b35438ba033a804, x);
        score += _tree(0x00000000043d8c7be129ee716d5959f9ea1722c83dcfbe63477992ea35f6097f, x);
        score += _tree(0x00000000083a0e81a07842178420e71453a4f2fa24bb7cde9f1edda982931853, x);
        score += _tree(0x0000000006c3a9e5210bfa10842109405713a1020a1084210b354382fab80804, x);
        score += _tree(0x0000000009418462efcb5230aaa308ae07d404c4456dbba0f823b25a46d8e807, x);
        score += _tree(0x00000000083630842104bd6c8460660d5086e0f8c9fc87604c40804b80f82ad0, x);
        score += _tree(0x0000000004d9aec2d56c7615ab2095c2c89bd1a84a5c7b5c2d58a55804d4097f, x);
        score += _tree(0x0000000007bab43b1c65921b7ce03842108c51083a13cdf0f4b9da099b8533d0, x);
        score += _tree(0x00000000083e0444610842178420f7da118261b8421c84204d40c40804b80f42, x);
        score += _tree(0x00000000064650e3dcc31a2683daad5a6e33a27a39fd9c210fd48dc4857f3057, x);
        score += _tree(0x0000000002c34eaee0674a30721478433884210b40ed84210885b551ccbeea5e, x);
        score += _tree(0x000000000842128519584170844b4b414891df4de2d271e7156c808d8eb09c6a, x);
        score += _tree(0x00000000093972842343accd843114bdd0841f064210842f0d005630377f3881, x);
        score += _tree(0x0000000003c230842108c210842108622c87a148267882a09c3ea35a9e8aead0, x);
        score += _tree(0x0000000003d5309c611935d1641f4841cc842108bf75841efd007039c18133d0, x);
        score += _tree(0x00000000056eb1f620a84210420a78ae90f71c2842108f93397687bd40d20a32, x);
        score += _tree(0x0000000001c210dc2d082fd59b5d36be10bf330743718993bce05a2c5ae0597f, x);
        score += _tree(0x000000000643cf84089841108438b2c1cc841f1e4355841f083ab7a3789023ea, x);
        score += _tree(0x0000000006caaf157dd8439484210b2972b30428408984210bb5fd8ba033a804, x);
        score += _tree(0x00000000083e10a1e5084219840e4842108421084214841dc97b853d067f3293, x);
        score += _tree(0x00000000073a1e8be1231a02596159bc7c7c20f667c9f14d480453cb555d8885, x);
        score += _tree(0x0000000009923a7d20287610832d08421086e718421080e10d20459b1ba75022, x);
        score += _tree(0x00000000034210d43108227b8f9ce94210dc2b0792d17dd3057b6a2c5ae0589f, x);
    }

    // Symmetric trees share each level's test, keeping the model compact.
    function _tree(uint256 packed, int256[(C4 * C4 * C2)] memory x) private pure returns (int256) {
        unchecked {
            uint256 node;
            uint256 v;
            v = packed & ((C1 << (C10 + C2)) - C1);
            node = node * C2 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
            packed >>= (C10 + C2);
            v = packed & ((C1 << (C10 + C2)) - C1);
            node = node * C2 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
            packed >>= (C10 + C2);
            v = packed & ((C1 << (C10 + C2)) - C1);
            node = node * C2 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
            packed >>= (C10 + C2);
            v = packed & ((C1 << (C10 + C2)) - C1);
            node = node * C2 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
            packed >>= (C10 + C2);
            v = packed & ((C1 << (C10 + C2)) - C1);
            node = node * C2 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
            packed >>= (C10 + C2);
            return (int256((packed >> (node * C5)) & ((C1 << C5) - C1)) - int256(C4 * C4)) * int256(C100 + C20 + C5);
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
