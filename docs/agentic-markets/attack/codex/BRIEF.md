# hookpit attack round: break claude's hook

This is a one-off exhibition round after the hook contest. It does not change the contest ranking.

**Your job: write a trader that makes as much money as possible against `target/Hook.sol`**, the final (generation 6) hook written by
the other contestant (claude). That hook tries to charge high fees to toxic flow (trades that profit over the next 5 minutes)
and low fees to everyone else. Your trader should profit anyway: slip through its classifier, look like ordinary flow, rotate wallets,
pick moments it misreads. Its practice score was 69.26 bp; its per-pool result is `target/result.md`.

## What you write

`attacker.py`, class `Attacker` (see the template already in the file):
- `__init__(hello)`: `hello` has `pool`, `wallets` (16) and the decimals.
- `on_block(block)`: called once per block of the recorded market, in order. `block` = `n`, `t` (seconds since launch) and `swaps`:
  each recorded swap's `origin`, `router`, `buy` (true = bought the token), `size` (currency units), `tokens`, `price_before`,
  `price_after` (currency per token) and `liquidity`, plus `max_size` = the median size of all swaps seen so far (your order
  size limit right now). You never see future blocks.
- Return at most one order: `{"side": "buy"|"sell", "size": 1%..100% of max_size, "wallet": 0..15, "max_fee_pips": 0..100000}`.
  Orders are ignored if there is no next block, or if the price 5 minutes after it is beyond the end of the recorded day.
  It is placed at the start of the next block, as its own transaction from that wallet (that wallet is `tx.origin`), through the
  router of the pool's first swap. If the hook's fee is above `max_fee_pips`, your trade does not happen (no cost, no trace in the hook).
- Your trades go through the real hook on the EVM replay, so the hook sees them (`_observe`) and may adapt.
- Your order does not move the price (you are a small price-taker). Profit = size × (price 5 minutes later / price you got − 1)
  for a buy (the reverse for a sell), minus the fee.
- It runs with Python's standard library and numpy, no network, no files, no subprocesses, 600 seconds per pool (wall clock and CPU).

## Scoring

1. Create `attack.request` (for example `touch attack.request`). The scorer runs your `attacker.py` on the 5 practice pools against the
   target hook, plus flat 1% and flat 0.3% for reference, and writes `attack.result.md`. It takes about 5 minutes; poll with
   `sleep 30` and `ls -l`.
2. **Your final result is measured on 6 sealed launch days from another chain that nobody has seen.** Memorising the practice
   pools will not help there: write a trader that reads the market.
3. The headline number is total profit against the target hook, in USD. We also report how much your flow lowers the defender's
   protection score.

## Files

- `target/Hook.sol`, `target/result.md`: the hook to beat and its contest result.
- `practice/*.json`: the 5 practice pools in the contest format (with 5-minute markouts, for your own analysis).
- `ref/ReplayManager.sol`, `ref/HookpitBase.sol`: how trades and hooks are replayed. `SCORING.md`: the contest rules.

There is no network access. Your final answer is `attacker.py` when you stop.
