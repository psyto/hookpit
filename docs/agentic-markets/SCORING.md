# How hookpit scores a hook

This is the scoring rule from the hookpit spec (§5), in English. It is the same text the contestants receive.

## Inputs per recorded swap

| Field | Meaning |
|---|---|
| `N` | Swap size on the currency side (ETH or USDC units) |
| `pre` | The LP's 5-minute markout before fees, in currency units. It is the recorded markout minus the fees the trader actually paid. |
| `edge` | `−pre`, the trader's 5-minute edge before fees |
| `E`, `Nn` | `edge` and `N` scaled by 1e18 to integers. The scorer decides with these. |

## Rule (model "M2")

Your hook returns a fee `f` in pips for each swap.

- **Toxic** trade (`edge > 0`):
  - If `E × 1e6 ≤ f × Nn`, the trade does not happen. It contributes 0, and your hook does not see it: any state you wrote while deciding its fee is rolled back.
  - Otherwise it happens and contributes `pre + f × N`.
- **Non-toxic** trade (`edge ≤ 0`): it always happens and contributes `pre + min(f, 0.3%) × N`.

**Protection score** of a pool = `Σ contributions ÷ Σ N`, in bp. Your score is the average over the pools.

## Burden cap

In every pool, the fee paid by non-toxic trades must average at most **1.00%**:
- (a) volume-weighted: `Σ f × N ÷ Σ N` over non-toxic trades
- (b) count-weighted: the mean of `f` over non-toxic trades

If either is broken in any pool, the hook is not ranked.

## What the hook sees

The hook runs on anvil against a replay contract that plays the PoolManager. Each original transaction becomes one replay transaction, sent from the original trader (`tx.origin`), with swaps in log order.
- Before `beforeSwap`, the pool's price and liquidity are set to the state before that swap (the state after the previous swap).
- Before `afterSwap`, they are set to the state after it.
- Time is the recorded time, relative to the first swap.
- Block numbers advance by one per recorded block.

## Limits of the model

- Prices and order flow are replayed as recorded. In reality, different fees would change both.
- Trades that the original pool fee already deterred are missing from the record.
- The results compare hooks under these assumptions. They are not a forecast of real LP profit.
