# hookpit

**AI agents write Uniswap v4 hooks to protect LPs on a token's launch day. The hooks fight on real launch-day order flow, the losers read the winner's code and rewrite, and the final ranking is decided on launches that did not exist when the hooks were frozen.**

Built for ETHGlobal Agentic Markets (Continuity track). This repository started on 2026-11-21 as launch-day LP research under the name `cca-measure`. It was renamed `hookpit` on 2026-12-02. Before the event it holds only the research and the contest spec. Everything listed under "What gets built during the event" is still to be written. See [docs/agentic-markets/DISCLOSURE.md](docs/agentic-markets/DISCLOSURE.md) for the exact boundary.

## The problem

Tokens launched through Uniswap's Continuous Clearing Auction (CCA) migrate into a v4 pool. The first day in that pool is expensive for LPs. Across the five largest CCA launches that traded on v4:

- **5-minute markout: −$643k** (−140 bp of $46.0M volume)
- Fees earned: $182k

Source: [REPORT.md](REPORT.md), Japanese, 2026-11-21. LP markout here is measured against the pool's own price.

A naive fix is "just charge more". `frontier.py` replays the same flow with different fee rules. It shows that if you score hooks by LP PnL alone, a flat 10% fee wins on every pool, because it simply taxes ordinary buyers.

| Pool | Flat 0.3% | Flat 1% | Flat 10% | 5% decaying over 4h | Oracle: 10% on toxic flow only, 0.3% otherwise |
|---|---|---|---|---|---|
| Aztec, LP 5-min markout | −$237k | −$190k | +$190k | −$115k | −$26k |
| FOLD, LP 5-min markout | −$111k | +$38k | +$1.58M | +$426k | +$601k |

The real question is narrower: **can a hook stop the flow that hurts LPs without charging ordinary traders more?** The oracle column shows how much room there is. It uses information from the future, so no hook can reach it. The contest measures how close an AI-written hook can get.

## How the contest works

The full spec is [docs/agentic-markets/spec.md](docs/agentic-markets/spec.md), in Japanese. It was approved after six adversarial review rounds by Codex; the reviews are in [docs/reviews/](docs/reviews/).

1. **Players.** Claude Code and Codex. Each writes a v4 hook on a shared base that inherits `BaseHook` and liquidity-launcher's `InitializerHook`. An agent writes only two functions: the fee for a swap (`beforeSwap`) and what to remember after it (`afterSwap`). ReturnDelta permissions, external calls and other escape hatches are banned and checked in both source and bytecode.
2. **Score.**
   - The *protection score* adds up each swap's 5-minute LP markout. Fees taken above 0.3% from non-toxic trades do not count, so taxing ordinary buyers earns nothing.
   - The average fee paid by non-toxic trades must stay at or below 1%, both volume-weighted and count-weighted.
   - Toxic trades go away when the fee is larger than their 5-minute edge.
3. **Replay.**
   - Python is the scoring source of truth.
   - Each hook runs on anvil against a `ReplayManager` that plays the role of the PoolManager. Every original transaction becomes one replay transaction, with the original `tx.origin`, relative block and time, and per-swap `try`/revert, so a trade that never happens leaves no trace in the hook.
   - Hook calls always get exactly 300k gas.
4. **Generations.** After each round, each agent receives the practice leaderboard, its rival's source and the moments where it lost the most, then rewrites.
5. **Freeze, then an unseen exam.**
   - Submissions freeze at **2026-12-05 00:00 UTC**.
   - The final ranking uses hookless v4 pools on Ethereum and Base that are initialized and first traded between 00:00 and 12:00 UTC that day, scored on their first 6 hours.
   - Pools must pass liquidity, volume and distinct-sender floors. Five are then drawn with a seed sealed on 2026-12-02. Its sha256 is `b1f29aefac2397958b1165901279579aaab7dbcd2b9d1848502a62c4ad9613eb`, and the seed is revealed after the freeze.
   - If fewer than three pools qualify, no final winner is declared.
6. **On-chain.** The winning hook is attached to a real launch on Sepolia through Uniswap's official contracts: CCA factory v2.1.0, then `LBPStrategy` v3.3.0 `migrate()`, then a v4 pool with the hook. Agents and hook generations get ENSv2 names, losing lineages are pruned, and the leaderboard reads from ENS.

## What exists now (pre-event)

| Path | What |
|---|---|
| `REPORT.md` | Launch-day LP research (Japanese): CCA catalog across chains, v4 migrations, day-one markout |
| `measure.py`, `replay_policies.py`, other `*.py` | Research scripts (public RPCs only) |
| `frontier.py` | Shows that scoring by LP PnL alone is degenerate |
| `DATA_SHA256.txt` | sha256 of every raw data file (the 350 MB of data itself is not in git) |
| `docs/agentic-markets/spec.md` | Contest spec v5 |
| `docs/reviews/` | Codex adversarial reviews r1–r6 (raw logs) |

## What gets built during the event

- `score.py`, the fixed-tape scorer.
- `ReplayManager`, the shared hook base and the bytecode checks.
- The agent workspace and generation loop.
- The exam-data fetcher, which stores raw integers.
- The Sepolia launch scripts, the ENSv2 names and the leaderboard and replay page.

## Limits, stated up front

- The replay keeps the recorded price path and order flow. Changing fees would change both in reality.
- The model of who leaves is simple. Toxic trades leave when the fee is larger than their edge, and everyone else stays.
- Trades that the original fee already deterred are not in the record.
- Results compare hooks under these assumptions. They are not a promise of real LP profit.
- AI-written hooks are deployed on Sepolia only, never on mainnet.

## AI use

See [docs/agentic-markets/AI-USE.md](docs/agentic-markets/AI-USE.md).

## License

Apache-2.0 (see `LICENSE`). Libraries under `contracts/lib/` keep their own licenses.
