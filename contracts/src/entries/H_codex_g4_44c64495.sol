// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g4_44c64495 is HookpitBase {
    uint256 private constant C120 = 120;
    uint256 private constant C0 = 0;
    uint256 private constant C180 = 180;
    uint256 private constant C5 = 5;
    uint256 private constant C2 = 2;
    uint256 private constant C10000 = 10000;
    uint256 private constant C1 = 1;
    uint256 private constant C4 = 4;
    uint256 private constant C100 = 100;
    uint256 private constant C20 = 20;
    uint256 private constant C96 = 96;
    uint256 private constant C40 = 40;
    uint256 private constant C10 = 10;
    uint256 private constant C50 = 50;
    uint256 private constant C15 = 15;
    uint256 private constant C63 = 63;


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
    uint24 private constant BASE = uint24(C10000 - C100 * C5);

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
            && block.timestamp - trader.at <= (C180 * C20) && impact > (C20 * C40));
        protect = protect || (age <= (C180 * C20) && directionalFlow * int256(C10) > totalFlow * int256(C2 + C1));
        protect = protect || (age > C180 && momentum < -int256((C2 + C1) * C10000 / C10) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (solvent) {
            f = BASE;
            if (prediction > int256(C0)) f = uint24(C10000 * C5);
            if (prediction > int256(C10000 / C4)) f = HIGH;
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
        score += _tree(0x00061b34fcf1fd316b87f93fa77cddebc0fba1db800825de00360f3892941a81, x);
        score += _tree(0x00015b44cbf175c17b88fad2075bd1e99544dae0800825de02370f3912921a21, x);
        score += _tree(0x00017b41af91fa118aa97a43aa66804ba0bc01db71b825a586220f3912961b01, x);
        score += _tree(0x00084e4ef97169217b8804be080080077b804b408004e284ed400f39d5921a21, x);
        score += _tree(0x000f6c2d88f2fd517b8d65bc0800800bc0fbaae08006a28000360f39d5921a81, x);
        score += _tree(0x000b3b518e9b1a417a8ce5d9ea66c01cd2804b40800825f00d400f38328c19c1, x);
        score += _tree(0x000ef6b636db24917a8800805ab8d20cf2812b40800c25792d400f3b618c19e1, x);
        score += _tree(0x0006eb458dfb2a471a8bc0cbe800800cd2804fc3800765f00d400f39d58c19c1, x);
        score += _tree(0x000958c5a813be618a8b2c832765cd8be0f3ab4080096d5055820f3b618c19c1, x);
        score += _tree(0x00019dff61392c51798ea2b55e0c800cd2b052fb800bc0b80d406d3804801961, x);
        score += _tree(0x000e88e7e2fa2c5179880080095e819c52ae52fb8008003d2de050cdc58019c1, x);
        score += _tree(0x0006a9d581628c51798bdad60845639682b0568c80086cabed4050cb61801921, x);
        score += _tree(0x0006e7f7f1338b61798438dbbc40800682b052fb800d40ba0d4002d804801921, x);
        score += _tree(0x000dd6a682738b517988008ac7b2639955ae568c800c05abede050cb61801921, x);
        score += _tree(0x0003af87a7f82c8a4b85f98007a580fc15800f3a9fa6a29d5bc070df60662901, x);
        score += _tree(0x000fd48848e49a61798800800336ca068279b2fb800b3e6f2d4008de058018c1, x);
        score += _tree(0x000c88d7ad85f5862a7800800bd4800a556f28aa9858003d2ae5bbad25a9eae1, x);
        score += _tree(0x00019cfe714587d827af82b75d8c800abbb98ddca78bc0b80a7566c80493b881, x);
        score += _tree(0x000288897c85a7e62978008007f7800037ca093b81f8003d25d266c813801a21, x);
        score += _tree(0x000e8888581286d5f81800800fc080ae7eefe5bbbd88008f1d60da0bd569bf40, x);
        score += _tree(0x000f6c3691688288888b96e00f60b3e800662800800bb57f3bb5800b72502801, x);
        score += _tree(0x00069a868ee7b945b92ace800800800a35bd5c1ab5557cf60505837c3ea9eb61, x);
        score += _tree(0x0008639ce85e888888669b579800a05800800800800a5e8048008008158003d0, x);
        score += _tree(0x0005b1858f9386988888c5397c239bbc20ce9800800d0072ca18800a32502801, x);
        score += _tree(0x000b2f96f4969379878f3aabebc0a66a95a1880067bc5a86593bb31dc5662801, x);
        score += _tree(0x000698dce58d8888886c1aca08008de8008008008006f28048008008158003d0, x);
        score += _tree(0x00018879888a837a19d8007ed80080097fa18c26442934800801293cc97f3853, x);
        score += _tree(0x00048c97ef5d8888888b2373a542e58800800800800c5af5a8008007f78002d2, x);
        score += _tree(0x00017f71688838f2fa48da97c8818008f17f2619da0c98397c4097bce07cca32, x);
        score += _tree(0x0001a7ef88b288f8ff1a71f40800800e1ed03c408048fb800bc0ba0c60885b45, x);
        score += _tree(0x000188798887b6ed8868007ed800800d603f880080093480069b800cc9430853, x);
        score += _tree(0x00052c49cb7eb5b6c9180a6ac8bcd78800c5abc0b80bda803a54765942d2589f, x);
        score += _tree(0x000b888816a19e9f628800800b667228e5800b9bbbb800ad4b80b2299bd3b813, x);
        score += _tree(0x0003997a828af6868887c589f8000377d8800800800c6ac462dc8007f345b4ec, x);
        score += _tree(0x000186b7ac8637a67c7800a3823bb6e8037fc905804e748ac662ab2813d40881, x);
        score += _tree(0x0001d948f91fa5d51197658f1c788047b93f8c986a2e7ed00d18d20d60d6069b, x);
        score += _tree(0x0005888f888386ce78180080080080097cefee5efba800800d60d607c269bc75, x);
        score += _tree(0x0008816e88a5f72f82a8008c1800800e3bb18f8ca6cce08006fab80b80cc2f62, x);
        score += _tree(0x0006a164f484a5898284f9801f1e800800853800037d80638ad0c26cda7f3c12, x);
        score += _tree(0x00083d8f946797398880dbc0d82d800a9582380080002269793ba919d5662801, x);
        score += _tree(0x0007816d88a6f73398b800901800800e3bb18bda58ace08006fa982b80ce2f82, x);
        score += _tree(0x0005888e88886d8d729800800800800563e3a7cc43980080005780a7c23a5c75, x);
        score += _tree(0x00069162e8e97839828f9a801a55efe69b465800037d808e58f1c26cda7f3c12, x);
        score += _tree(0x000277b31b8c8f858288dc779c1a80097f800f40800fd846c3f840c598b55865, x);
        score += _tree(0x0005971818c8afb519bfd8b917d9302459901a558004180b6c4081c73bbc0845, x);
        score += _tree(0x0005888e8a8848f8a59800800800800fa0fc0bda765800a016c27037e2f60c55, x);
        score += _tree(0x00069184a5d39f76fe78008009f2f1eb2d07be1be78e9ed60542ba2f1addad03, x);
        score += _tree(0x000386a4998747967b7800e20f1adda8037fc925804fd4982682ab2813d40881, x);
    }

    function _tree(uint256 packed, int256[(C4 * C4 * C2)] memory x) private pure returns (int256) {
        unchecked {
        uint256 node;
        for (uint256 depth; depth < C4; ++depth) {
            uint256 v = (packed >> (node * (C10 + C2))) & ((C1 << (C10 + C2)) - C1);
            node = node * C2 + C1 + (x[v & ((C1 << C5) - C1)] > int256(v >> C5) - int256(C1 << (C5 + C1)) ? C1 : C0);
        }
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
