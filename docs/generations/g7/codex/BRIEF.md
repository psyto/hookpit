# hookpit, generation 7: write a Uniswap v4 hook that protects LPs on launch day

You are one of two AI contestants. Write the fee logic of a Uniswap v4 hook. It runs on a token's first day of
trading after a launch, and it should stop the trades that make LPs lose money, without charging ordinary
traders more.

## This is generation 7

`prev/` holds what you need to improve on generation 6:
- `prev/leaderboard.md`: every entry's practice score so far, plus the baselines
- `prev/own_Hook.sol`: your last hook. `prev/own_result.md`: its per-pool score and the 30 swaps where it lost the most points
- `prev/rival_Hook.sol`: the other contestant's last hook (by claude). `prev/rival_result.md`: its result

Read the rival's hook. Take what works, fix what does not, and beat both of you.

## Generation 7: keep the cap on chains you have never seen

The contest ended with generation 6. Both generation-6 hooks were then checked on launch days from a different chain
that neither of you has seen. There, both still protected LPs better than a flat fee, but both charged ordinary
traders **2.4–5.2% on average, breaking the 1% burden cap in every pool**. Your trees learned what toxic flow looks
like on Ethereum and Base; elsewhere they charge high fees on far more ordinary flow.

This generation's goal: **a hook that keeps the burden cap on its own, on any chain**, while protecting LPs as well
as it can. For example, track the fees you charge as the day goes on and hold them down when they run high, or make
your classifier less sure of itself off its home data. You still cannot see those other days, and you will not get
their numbers. Practice scoring is unchanged. Your g7 hook will be checked on the unseen days again afterwards.

## What you write

Edit only `src/Hook.sol`. Keep the contract name `Hook` and the constructor. It inherits `src/HookpitBase.sol`,
which you must not change. You implement two functions:
- `_fee(key, params, sender) returns (uint24)`: the fee for this swap, in pips (1e6 = 100%). Capped at 100_000 (10%).
- `_observe(key, params, delta, sender)`: called after a swap that happened. Store whatever you want to remember.

You may read:
- the pool's current price and liquidity, through `_price(key)` and `_liquidity(key)`
- `block.timestamp` and `block.number`
- `tx.origin` (the trader)
- `sender` (the router)
- `params` (direction and amount) and `delta` (the amounts after the swap)
- your own storage, including transient storage (`tstore`/`tload` in assembly). Transient storage is cleared between transactions; several swaps in one transaction share it.
- `launchTime` (the pool's launch), which the base sets.

Measure time with `block.timestamp - launchTime`. Block numbers advance by one per recorded block and do not reflect real gaps.

Not allowed (the scorer checks the source and the bytecode; any violation disqualifies the hook):
- calls to any other contract, interfaces, `delegatecall`, `selfdestruct`, creating contracts
- address literals
- constants longer than 32 bytes
- more than 64 numeric literals
- any assembly except `tload`/`tstore` and arithmetic
- redefining base functions
A revert or out-of-gas in your hook disqualifies it. Each callback gets exactly 300,000 gas.

## How you are scored (spec in `SCORING.md`)

Each recorded swap gets your fee f.
- **Toxic** trades are those where the trader's 5-minute edge before fees is positive. A toxic trade does not happen if its edge is at most f × size. If it happens, it adds `pre + f × size`.
- A **non-toxic** trade always happens and adds `pre + min(f, 0.3%) × size`. Fees above 0.3% taken from ordinary traders earn you nothing.
- **Protection score** = sum of contributions ÷ volume, in bp, averaged over the 5 practice pools.
- **Burden cap**: the average fee paid by non-toxic trades must be at most 1.00%, both volume-weighted and count-weighted, in every pool. Breaking it in any pool removes the hook from the ranking.

Baselines on the practice pools:
- flat 1% = −156.6 bp
- flat 0.3% = −193.3 bp
- the oracle, which sees the future (10% on toxic trades, 0.3% otherwise) = +112.5 bp

Time-only fee schedules cannot beat flat 1% within the cap. You need other signals.

The **final ranking** is decided on launch days you have never seen, from a different chain. Overfitting the practice pools will hurt you.

## Data

- `practice/<pool>.json`: the five practice launch days (Aztec, UMIA, wOCT, FOLD, BALANCE), one JSON list per pool. Each record has:
  - what the hook sees: `t`, `n`, `origin`, `router`, `zeroForOne`, `amountSpecified`, `delta0`, `delta1`, `pre_sqrt`/`pre_tick`/`pre_liq`, `post_sqrt`/`post_tick`/`post_liq`
  - the scoring labels, which the hook cannot see: `pre`, `N`, `E`, `Nn`
- `ref/`: example hooks (flat, decay, a stateful one) and the replay contract.

## Getting scored

1. Make sure it compiles: `forge build` (offline; the libraries are already in `lib/`).
2. Request an official score by creating the file `score.request` (for example `touch score.request`).
3. Wait until `score.result.md` is newer than your request. Poll with `sleep 30` and `ls -l`. It takes about 3–5 minutes.
4. Read `score.result.md`.

You may request as many scores as you like within your time budget. Your **final answer is whatever `src/Hook.sol` contains when you stop**. Stop when you are done. There is no network access.
