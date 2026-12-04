// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g1_382ede12 is HookpitBase {
    int256 private averageTick;
    int256 private fastTick;
    uint256 private observedAt;
    bool private initialized;
    bool private launchDirection;
    int256 private netFlow;
    int256 private totalFlow;
    uint256 private constant FLOW_WINDOW = 60;
    struct Trader { uint64 at; bool seen; bool direction; }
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

    function _fee(PoolKey calldata key, SwapParams calldata params, address)
        internal override returns (uint24)
    {
        (uint160 sqrtPrice, int24 tick) = _price(key);
        int256 price = int256(tick) * SCALE;
        if (!initialized) {
            initialized = true;
            launchDirection = params.zeroForOne;
            averageTick = price;
            fastTick = price;
            observedAt = block.timestamp;
        }
        int256 momentum = price - averageTick;
        int256 fast = price - fastTick;
        if (params.zeroForOne) { momentum = -momentum; fast = -fast; }
        uint256 age = block.timestamp - launchTime;
        uint256 impact = _impact(key, params, sqrtPrice);
        bool solvent = countBudget >= 0 && token0Budget >= 0 && token1Budget >= 0;
        uint24 f = solvent ? 8_500 : LOW;
        // Protect the launch's opening side and large round trips. Persistent
        // one-sided flow and sharp mean reversion receive separate protection.
        {
        Trader memory trader = traders[tx.origin];
        bool discovery = age <= 180 && params.zeroForOne == launchDirection;
        bool reversal = age > 120 && trader.seen && trader.direction != params.zeroForOne
            && block.timestamp - trader.at <= 3600 && impact > 1000;
        bool dislocation = age > 600 && impact > 500 && momentum < -1000 * SCALE && fast < 0;
        if (discovery || reversal || (solvent && dislocation)) f = HIGH;
        }
        if (age <= 1800 && impact > 30 && (params.zeroForOne ? -netFlow : netFlow) * 5 > totalFlow * 4) f = HIGH;
        if (age > 180 && momentum < -2000 * SCALE && fast < -600 * SCALE) f = HIGH;
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(0, f)
            tstore(1, preTick)
            tstore(2, impact)
        }
        return f;
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address)
        internal override
    {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - observedAt;
        _updateFlow(params.zeroForOne, dt);
        int256 price = int256(tick) * SCALE;
        averageTick += (price - averageTick) * int256(dt) / int256(300 + dt);
        fastTick += (price - fastTick) * int256(dt) / int256(FLOW_WINDOW + dt);
        observedAt = block.timestamp;
        traders[tx.origin] = Trader(uint64(block.timestamp), true, params.zeroForOne);
        uint24 fee;
        int256 preTick;
        assembly ("memory-safe") {
            fee := tload(0)
            preTick := tload(1)
        }
        _account(params, delta, fee, preTick, tick);
    }

    function _updateFlow(bool direction, uint256 dt) private {
        int256 impact;
        assembly ("memory-safe") { impact := tload(2) }
        impact *= SCALE;
        int256 window = int256(FLOW_WINDOW);
        int256 denominator = int256(FLOW_WINDOW + dt);
        netFlow = netFlow * window / denominator + (direction ? -impact : impact);
        totalFlow = totalFlow * window / denominator + impact;
    }

    function _account(SwapParams calldata params, BalanceDelta delta, uint24 fee, int256 preTick, int24 postTick)
        private
    {
        int256 c = countBudget;
        int256 b0 = token0Budget;
        int256 b1 = token1Budget;
        uint256 head = first;
        uint256 tail = next;
        // Bound settlement work independently of the number of earlier swaps.
        // Use the current pre-swap tick so this execution cannot mark its own history.
        for (uint256 i; i < 4 && head < tail; ++i) {
            Observation memory old = observations[head];
            if (block.timestamp < uint256(old.at) + 300) break;
            int256 move = preTick - old.entryTick;
            if (old.direction) move = -move;
            if (move > 30) {
                int256 credit = int256(uint256(TARGET)) - int256(uint256(old.fee));
                c -= credit;
                b0 -= credit * int256(uint256(old.amount0));
                b1 -= credit * int256(uint256(old.amount1));
            }
            delete observations[head];
            ++head;
        }
        int256 a0 = delta.amount0();
        int256 a1 = delta.amount1();
        if (a0 < 0) a0 = -a0;
        if (a1 < 0) a1 = -a1;
        observations[tail] = Observation(uint64(block.timestamp), int24((preTick + postTick) / 2),
            params.zeroForOne, fee, uint128(uint256(a0)), uint128(uint256(a1)));
        int256 allowance = int256(uint256(TARGET)) - int256(uint256(fee));
        countBudget = c + allowance;
        token0Budget = b0 + allowance * a0;
        token1Budget = b1 + allowance * a1;
        first = head;
        next = tail + 1;
    }

    function _impact(PoolKey calldata key, SwapParams calldata params, uint160 sqrtPrice)
        private view returns (uint256)
    {
        uint256 liquidity = _liquidity(key);
        if (liquidity == 0 || sqrtPrice == 0) return 0;
        int256 specified = params.amountSpecified;
        uint256 amount = specified < 0 ? uint256(-(specified + 1)) + 1 : uint256(specified);
        uint256 q = 1 << 96;
        uint256 normalized;
        if (params.zeroForOne == (specified < 0)) {
            if (amount > type(uint256).max / sqrtPrice) return HIGH;
            normalized = amount * sqrtPrice / q;
        } else {
            if (amount > type(uint256).max / q) return HIGH;
            normalized = amount * q / sqrtPrice;
        }
        // Saturate before scaling, including for unusually large specified amounts.
        if (normalized > liquidity * 5) return HIGH;
        return normalized * 20_000 / liquidity;
    }
}
