// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
contract H_codex_g1_4da6237f is HookpitBase {
    int256 private averageTick;
    int256 private fastTick;
    uint256 private observedAt;
    bool private initialized;
    struct Trader { uint64 at; bool seen; bool direction; }
    mapping(address => Trader) private traders;
    int256 private constant SCALE = 1_000_000;
    uint24 private constant HIGH = 100_000;
    uint24 private constant LOW = 3_000;
    uint24 private constant TARGET = 9_000;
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

    struct Signal { uint256 age; uint256 impact; int256 momentum; int256 fast; }

    function _fee(PoolKey calldata key, SwapParams calldata params, address)
        internal override returns (uint24)
    {
        (uint160 sqrtPrice, int24 tick) = _price(key);
        int256 price = int256(tick) * SCALE;
        if (!initialized) {
            initialized = true;
            averageTick = price;
            fastTick = price;
            observedAt = block.timestamp;
        }
        Signal memory signal;
        signal.momentum = price - averageTick;
        signal.fast = price - fastTick;
        if (params.zeroForOne) { signal.momentum = -signal.momentum; signal.fast = -signal.fast; }
        signal.age = block.timestamp - launchTime;
        signal.impact = _impact(key, params, sqrtPrice);
        uint24 f = countBudget >= 0 && token0Budget >= 0 && token1Budget >= 0 ? 8_500 : LOW;
        if (_protect(signal, params.zeroForOne)) f = HIGH;
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(0, f)
            tstore(1, preTick)
        }
        return f;
    }

    function _protect(Signal memory s, bool direction) private view returns (bool)
    {
        Trader memory trader = traders[tx.origin];
        if (s.age <= 120 && s.momentum >= 0) return true;
        if (s.age <= 900 && s.impact > 50 && s.fast >= 0 && s.fast < 300 * SCALE && s.momentum > 0) return true;
        if (s.age < 600 && trader.seen && trader.direction == direction
            && block.timestamp - trader.at <= 60 && s.impact > 200) return true;
        if (countBudget < 0 || token0Budget < 0 || token1Budget < 0) return false;
        if (s.age > 120 && trader.seen && trader.direction != direction
            && block.timestamp - trader.at <= 1800 && s.impact > 800) return true;
        return s.age > 600 && s.impact > 500 && s.momentum < -1000 * SCALE && s.fast < 0;
    }

    function _observe(PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, address)
        internal override
    {
        (, int24 tick) = _price(key);
        uint256 dt = block.timestamp - observedAt;
        int256 price = int256(tick) * SCALE;
        averageTick += (price - averageTick) * int256(dt) / int256(300 + dt);
        fastTick += (price - fastTick) * int256(dt) / int256(60 + dt);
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
