// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g3_689fae49 is HookpitBase {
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
    uint24 private constant TARGET = 9_500;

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
        uint24 f = solvent ? TARGET : LOW;
        int256 directionalFlow = params.zeroForOne ? -netFlow : netFlow;
        Trader memory trader = traders[tx.origin];
        bool protect = age <= C180 && params.zeroForOne == launchDirection;
        protect = protect || (age > C120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= 3600 && impact > 800);
        protect = protect || (age <= 1800 && impact > C30 && directionalFlow * int256(C5) > totalFlow * int256(C3));
        protect = protect || (age > C180 && momentum < -1500 * SCALE && directionalFlow * int256(C2) > -totalFlow);
        int256 prediction = _prediction(params.zeroForOne, tick, impact, age);
        if ((protect && prediction > -int256(uint256(HIGH) / (C20 / C2))) || (solvent && prediction > int256(uint256(HIGH) / C20))) f = HIGH;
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
            if (move > int256(C30)) {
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

    enum Feature { Age, Impact, Mom, Fast, Buy, Flow, Gap, Seen, Reversal, TraderGap, Unused, Count, LaunchMom, LaunchFast, LinearImpact, Block }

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
        score += _tree(0x00000000000fc9f04db05dc0163fa24fe6bfa24fe116c2cce622ae0d70941a91, x);
        score += _tree(0x00000000000ff4b057e015305dcfa450000fa24fa244d2d6c622c50c50961b01, x);
        score += _tree(0x00000000000fd9e01ce018b05dcfa24fccffa24ff0d792c2cd70ae0c50921a41, x);
        score += _tree(0x0000000000005dc012ffce30242fa24fca0fa24fdf0d35582de0b508ce921a41, x);
        score += _tree(0x00000000000009d05dcff14fa24fa54fe26fa24fe2abc0ba0d40b50804921a31, x);
        score += _tree(0x0000000000005dc00ecfcf9013ffa24fe42fa24ffbad855f2d50ae0b618c19e1, x);
        score += _tree(0x00000000000fda20445004704bffab90015fa24ffc161280fc70ae0d708c19e1, x);
        score += _tree(0x00000000000006105dcff24fa24fae1fed5fa24ffc6bc0ba0d50ae08048c19e1, x);
        score += _tree(0x0000000000005a205dcfe0d020ffce60117fa88fa24800802552801d8592186e, x);
        score += _tree(0x00000000000fb2505dc03f0fffbfb61feedff61fa24682d2eda0fe3f608c19e1, x);
        score += _tree(0x00000000000004205dcff24fa24fae8fea9fa24ffe7ba0ba0d6022d804801961, x);
        score += _tree(0x00000000000fbaa05dc05dc002ffae0fdebfa24ffe9672e15de022df60801941, x);
        score += _tree(0x0000000000004c2fe3eff0103adfe72fa24fa2400a8d0588c3f5b508028c1b01, x);
        score += _tree(0x00000000000fecd05dc04aafa24fb34fea1fa24ff90bd0ba0de03824c2801921, x);
        score += _tree(0x0000000000000effe8205dcfc22fb77fec2fa24ff96804800df066c1d5801921, x);
        score += _tree(0x00000000000fd86040400b6038ffdda00b5fa24fff5312d7069238297d801b61, x);
        score += _tree(0x00000000000fda7fa72ff7f05dc00060307ff42fac8fd0fd080f5156728cef60, x);
        score += _tree(0x000000000000017fb5c05dcfc4efa8d0053006dfc9635580067caf51d5df0901, x);
        score += _tree(0x0000000000005dcfca6fdc800a6fc20ffbbfa70003b8338c2de0432e258018c1, x);
        score += _tree(0x00000000000fde9fab6ffb905dcfcb405dc0262ff6ffb0fd0bd08046729a2f60, x);
        score += _tree(0x0000000000004b40561fe4f00c9fe2004fefa9f00668008c2ae066cde5801a41, x);
        score += _tree(0x00000000000006bfd7a008005dc05dcfee5fa2400b190b96b833f624e2b25de0, x);
        score += _tree(0x0000000000000d5fef6fc7405dcfe5c058dfb330110804e69bc066c1d5fe3881, x);
        score += _tree(0x00000000000ff08fba1ff1405dc00f1ff3005dcfb4bfd0fd08048086b21d5f60, x);
        score += _tree(0x00000000000ff4305dc03adfa24faf2ff720100ffc2ba0ba0c208004c2432801, x);
        score += _tree(0x00000000000fa24ff290154ff3cfea6048cfb2c00c4c006f3b00432f42801a91, x);
        score += _tree(0x00000000000fa24ff8a05dc0327005505dcfa24fbc3f9cb2cc90ae0ba0ba04c2, x);
        score += _tree(0x00000000000055cfca0fd2e002ffb18fe92023efdb0803a76d40515de5662801, x);
        score += _tree(0x00000000000fa24ffca05dc042b029a05dcfa24fd28f92b25ce0800b30ba0012, x);
        score += _tree(0x00000000000fbd301d4fd9305dcfeb8050d01dafa5b982905bd0bc0d606b298b, x);
        score += _tree(0x00000000000ffd7044f0084fbe505d400000132fb7e01288b800fe04958081d5, x);
        score += _tree(0x00000000000fd43009f0276fedbff5104c7fcf4fa8db0e563042e5087c515b61, x);
    }

    function _tree(uint256 packed, int256[16] memory x) private pure returns (int256) {
        uint256 node;
        for (uint256 depth; depth < C3; ++depth) {
            uint256 v = (packed >> (node * (C8 + C4))) & (uint256(type(uint16).max) >> C4);
            node = node * C2 + C1 + (x[v & (C16 - C1)] > int256(v >> C4) - int256((uint256(type(uint8).max) + C1) / C2) ? C1 : C0);
        }
        return int256(int16(uint16(packed >> ((C8 - C1) * (C8 + C4) + (node - (C8 - C1)) * C16))));
    }

    function _clamp(int256 x) private pure returns (int256) {
        int256 limit = type(int8).max;
        if (x > limit) return limit;
        if (x < -limit) return -limit;
        return x;
    }

    function _log(uint256 x) private pure returns (int256) {
        if (x >= (C1 << C16) - C1) return type(int8).max;
        ++x;
        uint256 y = x;
        uint256 m;
        while (y > C1) { y >>= C1; ++m; }
        uint256 q = C1 << C96;
        y = x * q >> m;
        uint256 result = m * C8;
        for (uint256 j; j < C3; ++j) {
            y = y * y / q;
            if (y >= q * C2) { y /= C2; result += C4 >> j; }
        }
        return int256(result);
    }
}
