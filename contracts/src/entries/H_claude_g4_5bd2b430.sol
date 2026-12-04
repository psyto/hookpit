// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_claude_g4_5bd2b430 is HookpitBase {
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
    }
    mapping(address => Trader) private traders;
    int256 private constant SCALE = int256(C10000 * C100);
    uint24 private constant HIGH = uint24(C10000 * C10);
    uint24 private constant LOW = uint24((C2 + C1) * C10000 / C10);
    uint24 private constant TARGET = uint24(C10000 - C10000 / C10);
    uint24 private constant BASE = uint24(C10000);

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
    // Fees and sizes of settled swaps that were not toxic by their own markout: a measured burden.
    struct Settled {
        uint128 f0;
        uint128 v0;
        uint128 f1;
        uint128 v1;
        uint128 fc;
        uint128 vc;
    }
    Settled private settled;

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
        protect = protect || (age <= (C180 * C20) && directionalFlow * int256(C10) > totalFlow * int256(C2 + C1));
        protect = protect || (age > C180 && momentum < -int256((C2 + C1) * C10000 / C10) * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        uint24 f = LOW;
        if (solvent || prediction >= int256(C10000 / C2)) {
            f = BASE;
            if (prediction > int256(C10000 / C10)) f = uint24(C10000 * C5);
            if (prediction > int256(C10000 * (C2 + C1) / C4)) f = HIGH;
        }
        if (protect && prediction > int256(C10000 * C2 / C5)) f = HIGH;
        // Backstop: if the measured burden of settled ordinary swaps is too high, fall back to the base fee.
        if (f > LOW) {
            Settled memory st = settled;
            if (st.vc > C1) {
                // Allowed measured burden tightens with age: 3% at one hour, 0.95% from about 3.2 hours.
                uint256 hard = C10000 * (C2 + C1) * (C180 * C20) / (age > C0 ? age : C1);
                if (hard < C10000 - C10000 / C20) hard = C10000 - C10000 / C20;
                if (uint256(st.fc) > hard * st.vc || uint256(st.f0) > hard * st.v0 || uint256(st.f1) > hard * st.v1) f = LOW;
            }
        }
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(C0, f)
            tstore(C1, preTick)
            tstore(C2, impact)
        }
        return f;
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address) internal override {
        // Warm the packed slots once so that later settlement only rewrites nonzero storage.
        if (settled.vc == C0) settled = Settled(uint128(C1), uint128(C1), uint128(C1), uint128(C1), uint128(C1), uint128(C1));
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
        Settled memory st = settled;
        bool changed;
        uint256 head = first;
        uint256 tail = next;
        // Bound settlement work independently of the number of earlier swaps.
        // Use the current pre-swap tick so this execution cannot mark its own history.
        for (uint256 i; i < C4 && head < tail; ++i) {
            Observation memory old = observations[head];
            if (block.timestamp < uint256(old.at) + (C100 * (C2 + C1))) break;
            int256 move = tick - old.entryTick;
            if (old.direction) move = -move;
            int256 toxic = move > int256(C50) ? SCALE : int256(C0);
            recentToxic = int32(int256(recentToxic) + (toxic - recentToxic) / int256(C20));
            recentDirection = int32(int256(recentDirection) + ((old.direction ? -toxic : toxic) - recentDirection) / int256(C20));
            if (move <= int256(C50)) {
                (st.f0, st.v0) = _accrue(st.f0, st.v0, old.fee, old.amount0);
                (st.f1, st.v1) = _accrue(st.f1, st.v1, old.fee, old.amount1);
                (st.fc, st.vc) = _accrue(st.fc, st.vc, old.fee, C1);
                changed = true;
            } else {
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
        if (changed) settled = st;
        first = head;
    }

    /// Adds fee x amount and amount to a packed pair; halves both instead of overflowing (keeps the ratio).
    function _accrue(uint128 f, uint128 v, uint256 fee, uint256 amount) private pure returns (uint128, uint128) {
        uint256 nf = uint256(f) + fee * amount;
        uint256 nv = uint256(v) + amount;
        while (nf > type(uint128).max || nv > type(uint128).max) {
            nf >>= C1;
            nv >>= C1;
        }
        return (uint128(nf), uint128(nv));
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
        score += _tree(0x000b3245dce2ec426a897cbb277cd3ebc0fba1db800819de00765338d2941a81, x);
        score += _tree(0x000482828ea2ed426a8bda800a66c01bc0f3aae08003b8f00622533852941a81, x);
        score += _tree(0x00048225baee2732977da05a375bd1ecd275b6d3800ca0de0d60ae0912921a21, x);
        score += _tree(0x00095e5e88e3ea2274d804be0800800ba0bc0b40cd84c28006221db9d5961b01, x);
        score += _tree(0x000c8628dee285c28d3800ca070c800995fcd1dbf62dc59d5037b40852921a21, x);
        score += _tree(0x000ee6b5eb2a2942888800856bc0ba0cf2804713800d255e2d40ac0b618c19e1, x);
        score += _tree(0x00085d2eee2b2942888804ba0800a45cf28041db8004c27f9d40ac09d58c19c1, x);
        score += _tree(0x000e87ac88e4ec527a88006c2800800bc0fbab40800d858000366d39d5921ae1, x);
        score += _tree(0x000592828c8b3954b28bda800a66804cf2804ba002d3b8f00d40fc38528c19c1, x);
        score += _tree(0x000ee7a6d82b36b5b2880086c042b75cf26b2ba01dbce5505d40fc3b618c19c1, x);
        score += _tree(0x0007db2dee239592788bc0b80800a45955ad50378004c27f9de0b409d58c19c1, x);
        score += _tree(0x000dd6a682738c5278880096d7b2639955ae525b800d25abede022db61801961, x);
        score += _tree(0x00072d838b838b527883b8800a66c01955ae525b8005b0f00de022d852801941, x);
        score += _tree(0x0007e8ed88e93b527883b0ca0800800d12ae525b8006f2800de022d8b5801921, x);
        score += _tree(0x0007d3ed88e83b52779390819800800d12b0525be403d2800de066c8b5801921, x);
        score += _tree(0x000478ac88e48a52779f806f280080077b80425be40ce9800d4066c8b5801921, x);
        score += _tree(0x000d88c278c84c62788800800d693d2b16ae5be0800800813de0382dc5801a21, x);
        score += _tree(0x00029ee7e227b7226d6ea2800302800a15b55e007c5bc0ba04c5bba804abeb01, x);
        score += _tree(0x0006e6e7e2349a627a5438ea21e280e68279bbc0de5d40b80d409f88048018c1, x);
        score += _tree(0x000e8a46982949627b5a58e40f60b86cd279bbc0de5bd57f3d40a18b528018c1, x);
        score += _tree(0x00049ec928b5bc637b5800800c4c3d2bc0e3abc0e05c5a813096a18e05801901, x);
        score += _tree(0x000488d8da46c6837c7bda0a2d60da0ab5732e007c5f1469bae5bba96dabeb01, x);
        score += _tree(0x000e862c829638894d6a58d20e05396897800834804bd57f366c719b52de0881, x);
        score += _tree(0x00028be7e326983b858f82bd5c40dbca95d1c800ca9bc0ba093be05804a18801, x);
        score += _tree(0x000389e8d486d69635ebc333b4e26daa555d2837d1ae3cdfaac5e00697a9eae1, x);
        score += _tree(0x00028be82246983b858f82bd54589e1a95d1c800ce9bc0b8093be05804a18801, x);
        score += _tree(0x00062d5ea98288d82d891184e537800e7e98c519800579cbed6041868269bf60, x);
        score += _tree(0x000c3c872c85b937e58f99e05ba6800a75ddcec070cbd235693bde57f3a18881, x);
        score += _tree(0x000848ae829d8888888ca078c800459800800800800852bd5800800345800252, x);
        score += _tree(0x00063d5ea98c5e72da8bd8b21537800ad89deb809ab5f9cbec5af62682b45f60, x);
        score += _tree(0x0008ce5e972d8888888b80bc09a1a71800800800800022bd5800800505800252, x);
        score += _tree(0x000b27874a69827a8d8c0cb5293bd458002a5800800813a18c666db8010337f3, x);
        score += _tree(0x0007ad87c748ba4b873876800522da0a15bd580083757ce3a505b75697a7e8ae, x);
        score += _tree(0x0006c8e9392c88888884389a2458dbc800800800800d40d40800800804800252, x);
        score += _tree(0x000a8729748887296ca800b8669ba18800da5ee928cc0c801c666b38333567f3, x);
        score += _tree(0x000e92848e8263e2885800f1a937800981dc0e7ebc0b25cb6f1ebbb459b22d5b, x);
        score += _tree(0x00084e98e58c8888885fa0cbec5af82800800800800682ba5800800f608003d0, x);
        score += _tree(0x000a8882878b72983c8800800800dbaebee1e498800800a41ca03f8c0c852833, x);
        score += _tree(0x0005888888a79ad784a800800800800ca18008c29d8800800b7ea7e8008aead0, x);
        score += _tree(0x00098882878825b9839800800800800d60d7b97b356800934c9a7f3bacb52853, x);
        score += _tree(0x000eaa8788882c68aa6a61800800800fc086ed60d6091180075969b804f80c55, x);
        score += _tree(0x0002689285e95e35be7a22800bdaefe67bb8099ce58be0d60542823e1adda8c2, x);
        score += _tree(0x00027b598ebe8882797cd669a800929800800b95807bdab15800bbbbc0ddb982, x);
        score += _tree(0x0002798a88858b88de75c580080080096273a322e78854800c5af5ab897f7853, x);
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
