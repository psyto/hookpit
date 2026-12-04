// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "../HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Launch-flow fees with delayed, pool-local feedback on fee burden.
///  Base 0.85% while the burden allowance is solvent (0.3% otherwise); 10% for:
///  discovery (first 3 min, trading with the move), early accumulation, large round trips by the
///  same trader within 30 min, and (with allowance) large trades against a sharp move.
///  The allowance tracks fees paid by executions that, five minutes later, did not move in the
///  trader's favour by more than about half their fee (i.e. that look ordinary), against a 0.93%
///  target in count and in both token volumes. Trades charged 10% without allowance must be no
///  larger than all volume so far, and allowance-gated ones at most 5% of it, so one large trade
///  cannot break the burden cap on its own.
contract H_claude_g1_94ab3a1c is HookpitBase {
    int256 private averageTick;
    int256 private fastTick;
    uint256 private observedAt;
    bool private initialized;
    struct Trader { uint64 at; bool seen; bool direction; }
    mapping(address => Trader) private traders;
    int256 private constant SCALE = 1_000_000;
    uint24 private constant HIGH = 100_000;
    uint24 private constant LOW = 3_000;
    uint24 private constant TARGET = 9_300;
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
    // Cumulative executed volume per token, used to keep any single budget-gated trade small.
    uint256 private volume0;
    uint256 private volume1;

    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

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
        int256 momentum = price - averageTick;
        int256 fast = price - fastTick;
        if (params.zeroForOne) { momentum = -momentum; fast = -fast; }
        uint256 age = block.timestamp - launchTime;
        uint256 impact = _impact(key, params, sqrtPrice);
        bool solvent = countBudget >= 0 && token0Budget >= 0 && token1Budget >= 0;
        uint24 f = solvent ? 8_500 : LOW;
        // Discovery is charged unconditionally. Accumulation and round trips are charged without
        // allowance, but only for trades no larger than all volume executed so far.
        bool high = (age <= 180 && momentum >= 0)
            || (age <= 900 && impact > 50 && fast >= 0 && fast < 300 * SCALE && momentum > 0
                && _small(params, sqrtPrice, 1))
            || (age > 120 && impact > 800 && _reverses(params.zeroForOne) && _small(params, sqrtPrice, 1));
        // Dislocations need allowance and must be small (<= 5%) against past volume.
        if (!high && solvent && age > 600 && impact > 250 && momentum < -500 * SCALE && fast < 0) {
            high = _small(params, sqrtPrice, 20);
        }
        if (high) f = HIGH;
        int256 preTick = int256(tick);
        assembly ("memory-safe") {
            tstore(0, f)
            tstore(1, preTick)
        }
        return f;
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
            // An executed trade that paid fee f can only be toxic if its edge exceeded f,
            // so require a favorable move comparable to the fee before crediting it back.
            if (move > 30 && move > int256(uint256(old.fee)) / 200) {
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
        volume0 += uint256(a0);
        volume1 += uint256(a1);
        first = head;
        next = tail + 1;
    }

    /// @dev The same trader traded the other way within the last 30 minutes.
    function _reverses(bool zeroForOne) private view returns (bool) {
        Trader memory trader = traders[tx.origin];
        return trader.seen && trader.direction != zeroForOne && block.timestamp - trader.at <= 1800;
    }

    /// @dev True when the swap is at most 1/parts of the volume executed so far in both tokens,
    ///      so one large trade cannot spend far more than the accumulated allowance.
    function _small(SwapParams calldata params, uint160 sqrtPrice, uint256 parts) private view returns (bool) {
        if (sqrtPrice == 0) return false;
        int256 specified = params.amountSpecified;
        uint256 amount = specified < 0 ? uint256(-(specified + 1)) + 1 : uint256(specified);
        uint256 q = 1 << 96;
        uint256 a0;
        uint256 a1;
        if (params.zeroForOne == (specified < 0)) {
            a0 = amount;
            a1 = _mulDivSat(_mulDivSat(amount, sqrtPrice, q), sqrtPrice, q);
        } else {
            a1 = amount;
            a0 = _mulDivSat(_mulDivSat(amount, q, sqrtPrice), q, sqrtPrice);
        }
        return a0 <= volume0 / parts && a1 <= volume1 / parts;
    }

    function _mulDivSat(uint256 a, uint256 b, uint256 d) private pure returns (uint256) {
        if (a == 0 || b == 0) return 0;
        if (a > type(uint256).max / b) return type(uint256).max;
        return a * b / d;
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
