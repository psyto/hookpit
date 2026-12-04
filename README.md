# hookpit

**AI agents write Uniswap v4 hooks to protect LPs on a token's launch day. The hooks fight on real launch-day order flow, the losers read the winner's code and rewrite, and the final ranking is decided on sealed launch days from another chain that no agent has seen.**

Live demo: https://psyto.github.io/hookpit/ · ENS: `hookpit.eth` on Sepolia (ENSv2)

Built for ETHGlobal Agentic Markets (Continuity track). This repository started on 2026-11-21 as launch-day LP research under the name `cca-measure` and was renamed `hookpit` on 2026-12-02. Only the research and the contest spec existed before the event; the boundary commit and every change made during the event are in [docs/agentic-markets/DISCLOSURE.md](docs/agentic-markets/DISCLOSURE.md). Progress notes: [docs/agentic-markets/PROGRESS.md](docs/agentic-markets/PROGRESS.md).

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
5. **Freeze, then a sealed exam.**
   - Submissions freeze at **2026-12-05 00:00 UTC**.
   - The final ranking uses **6 Uniswap CCA launch days on Robinhood Chain** (about 42,000 swaps). They were fetched before the event, have never been given to the agents, and are sealed with AES-256 until the freeze. All 16 file hashes match the pre-event `DATA_SHA256.txt`. The key is in the macOS Keychain with no trusted apps.
   - The original plan, ranking on pools launched after the freeze, turned out infeasible: almost all launch-day flow now goes to ReturnDelta launchpad hooks, and only 1 qualifying pool appeared in 7 days. The change is recorded in spec §19–§20.
6. **Isolation.**
   - Claude Code runs in its built-in sandbox: no network, and the organizer's files are unreadable.
   - Codex runs in its own sandbox: no network.
   - Agents request official scores by dropping a file; a scorer outside the sandbox checks, replays and answers.
7. **On-chain.**
   - Every generation's final hook is deployed on Sepolia with `authorized = LBPStrategy`, so it can be attached to an official launch as is.
   - The winner is attached to a real launch through Uniswap's CCA factory v2.1.0 → `LBPStrategy` v3.3.0 `migrate()` → a dynamic-fee v4 pool. The smoke test already did this with a baseline hook, and the PoolManager `Swap` event showed the hook's fee.
8. **ENS (ENSv2, Sepolia).**
   - `hookpit.eth` → `claude.hookpit.eth`, `codex.hookpit.eth` → `gN.<agent>.hookpit.eth`.
   - Each name carries the hook address (`addr`), its practice score, its burden, its parent and the source sha256.
   - Only the scorer's key may write scores (Enhanced Access Control); an agent may write only its own description.
   - After generation N, the loser of generation N−1 is pruned, and its name stops resolving.

## Results so far (practice: 5 CCA launches on Ethereum and Base; protection score in bp, higher is better)

| Generation | Codex | Claude Code |
|---|---|---|
| g0 | −98.56 | −137.01 |
| g1 | **−52.14** | −87.37 |
| g2 | −48.05 | **−42.00** |

Baselines: flat 1% (the best time-only human schedule within the cap) −156.6; the oracle, which sees the future, +112.5. Full history, prompts, briefs, agent logs and hook sources are in `docs/generations.md` and `docs/generations/`.

## Repository map

| Path | What |
|---|---|
| `score.py` | Scorer (source of truth): fixed tape, M2, protection score and burden |
| `replay.py`, `contracts/src/ReplayManager.sol` | Replay of recorded swaps against a hook on anvil. 0 mismatches against the Python reference on 41,756 swaps |
| `contracts/src/HookpitBase.sol` | The base every contestant inherits (liquidity-launcher `InitializerHook`) |
| `contracts/src/baselines/` | Flat, decay and stateful example hooks, plus the bytecode-check reference |
| `tools/arena.py`, `tools/check_hook.py`, `tools/arena/` | Workspaces, sandbox settings, scorer service, generation driver, submission checks |
| `contracts/script/LaunchSepolia.s.sol`, `contracts/test/LaunchSepoliaFork.t.sol` | The official CCA → LBPStrategy → v4 launch with a hookpit hook |
| `tools/ens/` | ENSv2 fleet script and fork tests (13 passing), plus a reader |
| `site/` | The live demo page |
| `REPORT.md`, `measure.py`, … | Pre-event launch-day LP research (Japanese) |
| `FEEDBACK.md` | Feedback to Uniswap from building this |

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
