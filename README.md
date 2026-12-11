# hookpit

🏆 **ETHGlobal Agentic Markets: Uniswap Foundation "Build with Uniswap" prize, 2nd place (2026-12).**

**Two AI agents, Claude Code and Codex, write Uniswap v4 hooks that protect LPs on a token's launch day, then read each other's code and rewrite. Over 7 generations on real launch-day order flow, their hooks went from losing money for LPs to closing 84% of the gap between a flat fee and an oracle that sees the future, while keeping ordinary traders' fees within a 1% cap. On a chain they had never seen (a sealed exam), the hooks still beat a flat fee by about 120 bp, but only by overcharging ordinary traders 2.4–5.2%. Told that, with two possible remedies suggested, both agents picked the same one in generation 7, a fee budget inside the hook, which cut that overcharge by roughly half. Both hooks run on Sepolia test launches built with Uniswap's official launch contracts, each generation has an ENSv2 name, and each agent also wrote a trader to beat the other's hook.**

Live demo: https://psyto.github.io/hookpit/ · ENS: `hookpit.eth` on Sepolia (ENSv2) · Video script: [VIDEO.md](docs/agentic-markets/VIDEO.md) · Feedback to Uniswap: [FEEDBACK.md](FEEDBACK.md)

![Replay of one real launch day (Aztec): the pool price on top, and below it each hook's cumulative LP protection. The AI-written g6 hooks finish near the oracle; a flat 1% fee sinks to −221 bp.](docs/img/replay.png)

Built for ETHGlobal Agentic Markets (Continuity track). This repository started on 2026-11-21 as launch-day LP research under the name `cca-measure` and was renamed `hookpit` on 2026-12-02. Only the research and the contest spec existed before the event; the boundary commit and every change made during the event are in [docs/agentic-markets/DISCLOSURE.md](docs/agentic-markets/DISCLOSURE.md). Progress notes: [docs/agentic-markets/PROGRESS.md](docs/agentic-markets/PROGRESS.md). Submitted on 2026-12-06 (Continuity, Uniswap Foundation prize); the form answers are in [SUBMISSION.md](docs/agentic-markets/SUBMISSION.md).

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
   - Codex runs in its own sandbox: no network. It can read the disk, so what it actually read is counted from its logs ([DISCLOSURE A4](docs/agentic-markets/DISCLOSURE.md)).
   - Agents request official scores by dropping a file; a scorer outside the sandbox checks, replays and answers.
7. **On-chain.**
   - Every generation's final hook is deployed on Sepolia with `authorized = LBPStrategy`, so it can be attached to an official launch as is.
   - Both generation-6 hooks were attached to real launches through Uniswap's CCA factory v2.1.0 → `LBPStrategy` v3.3.0 `migrate()` → a dynamic-fee v4 pool (there was no exam winner; see Results). The PoolManager `Swap` event shows the fee each hook chose.
8. **ENS (ENSv2, Sepolia).**
   - `hookpit.eth` → `claude.hookpit.eth`, `codex.hookpit.eth` → `gN.<agent>.hookpit.eth`.
   - Each name carries the hook address (`addr`), its practice score, its burden, its parent and the source sha256.
   - Only the scorer's key may write scores (Enhanced Access Control); an agent may write only its own description.
   - After generation N, the loser of generation N−1 is pruned, and its name stops resolving.

## Results

### Practice: 7 generations (5 CCA launches on Ethereum and Base; protection score in bp, higher is better)

| Generation | Codex | Claude Code |
|---|---|---|
| g0 | **−98.56** | −137.01 |
| g1 | **−52.14** | −87.37 |
| g2 | −48.05 | **−42.00** |
| g3 | **−1.08** | −36.22 |
| g4 | **+53.83** | +1.65 |
| g5 | **+68.33** | +55.44 |
| g6 | **+69.32** | +69.26 |

- Baselines: flat 1% (the best of the time-only schedules we tried within the cap) −156.6; the oracle, which sees the future, +112.5. Generation 6 closes **84%** of that gap, with every pool inside the 1% burden cap.
- Generation 7 (after the exam, below) scores codex +54.64 and claude +27.89 on practice: the in-hook fee budget gives up some practice points to hold the cap on unseen chains.
- **The two lineages converged.** Codex invented a learned tree ensemble packed into 32-byte constants (g2–g3). Claude Code read it and adopted it in g5: its g5 hook is 98% the same as Codex's g4. The g6 hooks tied.
- Full history, prompts, briefs, agent logs and hook sources: `docs/generations.md` and `docs/generations/`.

![Codex's g4 hook (left) and Claude Code's g5 hook (right): the same packed tree constants, 98% the same lines.](docs/img/claude-took-codex-hook.png)

### The sealed exam: still beat a flat fee on an unseen chain, but over the cap

Six Uniswap CCA launch days on Robinhood Chain were sealed before the agents ran and opened after the freeze (2026-12-05 00:00 UTC). The key is in [`final_exam/KEY.txt`](docs/agentic-markets/final_exam/KEY.txt); its sha256 matches the value committed before the agents ran. No hook passed: both broke the cap, so neither is ranked. (Formally there is no winner for a second reason: one sealed pool has no migration record, and the spec rule, approved before the agents ran and before the seal was opened, says stop rather than guess. Details: [DISCLOSURE A6](docs/agentic-markets/DISCLOSURE.md).)

| Hook | Average protection, 5 sealed pools (bp) | Burden on ordinary traders (volume-weighted) | Within the 1% cap |
|---|---|---|---|
| oracle | +81.7 | – | – |
| codex-g6 | −183.6 | 2.5–5.2% | no, in all 5 |
| claude-g6 | −185.7 | 2.4–5.1% | no, in all 5 |
| flat 1% | −308.5 | 1.0% | yes |
| flat 0.3% | −349.8 | 0.3% | yes |

What the hooks learned does carry over: on launch days they had never seen, both protected LPs about 120 bp better than the best flat fee. But they did it by charging ordinary traders 2.4–5.2% on average, which breaks the cap that defines the contest. The trees learned what toxic flow looks like on Ethereum and Base; on Robinhood Chain they mistake far more ordinary flow for it. Practice scores could not show this, and the sealed exam did. [Full table](docs/agentic-markets/final_exam/final_exam_reference.md).

![The demo page after the unseal: the g6 hooks against the baselines on 5 sealed launch days, and the generation 7 preview with the burden on ordinary traders per pool.](docs/img/sealed-exam.png)

### Generation 7: the agents put a fee budget inside the hook (a next-season preview)

After the exam we ran one more generation (spec §22). The brief said that both g6 hooks had charged ordinary traders 2.4–5.2% on an unseen chain, and it suggested two directions: track the fees you charge and hold them down, or make the classifier less sure of itself off its home data ([brief](docs/generations/g7/codex/BRIEF.md)). It gave no pool names or per-pool data, and the exam data, results and git history were unreadable during the run. Because the brief used what the exam revealed, this is a preview of next season, not a contest result.

In separate runs, both agents took the first direction: **a burden ledger inside the hook.** The hook tracks the fee that executed trades actually paid. After a small opening allowance (Claude's: the first ten minutes), a fee above the base rate is charged only while that running burden has room under 1%, so the cap depends less on the classifier being right about a chain it has never seen. It does not guarantee the cap: see the table. Codex's version also stops "lending against predictions" when the flow it observes contradicts its classifier ([codex](docs/generations/g7/codex/Hook.sol), [claude](docs/generations/g7/claude/Hook.sol)).

| Hook | Practice (bp, within cap) | 5 sealed pools: average (bp) | Burden on ordinary traders | Pools within the cap |
|---|---|---|---|---|
| codex-g6 | +69.32 | −183.6 | 2.5–5.2% | 0 of 5 |
| claude-g6 | +69.26 | −185.7 | 2.4–5.1% | 0 of 5 |
| **codex-g7** | +54.64 | −301.1 | **0.5–3.3%** | **3 of 5** |
| **claude-g7** | +27.89 | −269.8 | **1.1–3.8%** | 0 of 5 |
| flat 1% | −156.6 | −308.5 | 1.0% | 5 of 5 |

The budget cut the overcharge by roughly half, and Codex's hook now keeps the cap on 3 of the 5 unseen launch days. The cap is checked both volume-weighted (the column above) and count-weighted; count-weighted, the worst pool is 6.5% for g6, and 4.8% (codex) and 5.4% (claude) for g7. It is not solved: the largest pool still pays 3.3–3.8%, and holding the line costs protection (on the sealed pools, about the same as a flat 1% fee). That is the next season's problem. [Preview table](docs/agentic-markets/final_exam/preview_g7_on_exam_pools.md).

### Attack round: each agent writes a trader to beat the other's hook

An exhibition after the contest (spec §21). Each agent had 60 minutes to write a Python trader that profits against the rival's g6 hook. The trader sees the market one block at a time and picks direction, size, one of 16 wallets and the highest fee it will accept. Its orders go through the real hook on the EVM replay. Frozen before the unseal, measured on the same 5 sealed pools. Details: [docs/agentic-markets/attack/](docs/agentic-markets/attack/).

| Trader → target | Practice: vs hook | vs flat 0.3% | Sealed (5 pools): vs hook | vs flat 0.3% |
|---|---|---|---|---|
| Claude Code → Codex g6 | −$28,336 | +$22,835 | +$6,606 | +$7,823 |
| Codex → Claude Code g6 | +$39,007 | +$121,363 | +$1 | +$5 |

- Claude Code's trader fades sharp moves. It only accepts fees up to 0.3%, so a trade the hook prices as toxic never happens and leaves no trace. It also keeps buy and sell wallets apart, so no wallet ever reverses. Codex's hook beat it on practice. On the sealed pools it made $6.6k, close to what it makes against a flat 0.3% fee.
- Codex's trader trades only in the first 5 minutes after launch. OpenAI's safety filter stopped Codex after 15 minutes ("possible cybersecurity risk"), and stopped the resume at once. On the sealed pools it barely traded.

### On-chain: both g6 hooks on Sepolia test launches, through Uniswap's official launch contracts

| Hook | Token | CCA auction | `migrate()` | Test swap: `Swap.fee` |
|---|---|---|---|---|
| Codex g6 `0x2200…30c0` | HPCO6 | `0xCC96…c13b` | `0x31ca6cd0…` | 100000 pips (10%) |
| Claude Code g6 `0x1223…f0c0` | HPCL6 | `0xD230…9e4E` | `0x3841e8ce…` | 100000 pips (10%) |

Both hooks charge the maximum on a swap seconds after launch, which is what they learned from launch-day flow. Full transaction list: `docs/agentic-markets/sepolia_launches.jsonl`.

## What this opens up

hookpit is a prototype, but the loop it runs points to three markets that do not exist yet.

1. **Launch protection chosen by open competition.** Today a token launch pays a market maker, with a token loan and a monthly fee, to look after its first day; Uniswap's own CCA documentation warns that market makers extract value. v4 makes the fee rule a pluggable hook. With replay scoring and a sealed exam, a launch can instead pick the hook that protected LPs best on real launch-day flow, written by an AI agent or a person, and attach it through `LBPStrategy.migrate()` as is. Both g6 hooks were attached this way to Sepolia test launches through the official contracts.
2. **Certification and reputation for AI-written mechanisms.** AI can write DeFi code faster than anyone can check it. Here a sealed exam caught what the practice scores hid: on an unseen chain, the hooks overcharged ordinary traders. Replay scoring, sealed exams and an ENS name that carries a hook's score, burden and lineage are a first version of third-party certification that a mechanism carries with it.
3. **Agents paid to attack.** In the attack round, an agent found a way past the other's hook by accepting only low fees, so the hook never saw its toxic trades. Defending and attacking agents that train against each other, with attackers paid for what they find, would keep a mechanism under test for as long as it runs.

It is not there yet. On launch days it had never seen, the best hook still overcharged in 2 of 5. That is next season.

## Repository map

| Path | What |
|---|---|
| `score.py` | Scorer (source of truth): fixed tape, M2, protection score and burden |
| `replay.py`, `contracts/src/ReplayManager.sol` | Replay of recorded swaps against a hook on anvil. For 3 reference hooks (flat, decaying, stateful), 0 mismatches against the Python reference on 41,756 swaps |
| `contracts/src/HookpitBase.sol` | The base every contestant inherits (liquidity-launcher `InitializerHook`) |
| `contracts/src/baselines/` | Flat, decay and stateful example hooks, plus the bytecode-check reference |
| `tools/arena.py`, `tools/check_hook.py`, `tools/arena/` | Workspaces, sandbox settings, scorer service, generation driver, submission checks |
| `contracts/script/LaunchSepolia.s.sol`, `contracts/test/LaunchSepoliaFork.t.sol` | The official CCA → LBPStrategy → v4 launch with a hookpit hook |
| `tools/ens/` | ENSv2 fleet script and fork tests (13 passing), plus a reader |
| `site/` | The live demo page |
| `REPORT.md`, `measure.py`, … | Pre-event launch-day LP research (Japanese) |
| `FEEDBACK.md` | Feedback to Uniswap from building this |
| `docs/generations.md`, `docs/generations/` | Every generation: scores, hook sources with sha256, briefs and agent logs |
| `docs/agentic-markets/final_exam/`, `attack/` | Sealed-exam results, the generation 7 preview, and the attack round |
| `docs/agentic-markets/` | Spec, DISCLOSURE, AI-USE, progress notes, video script, submission answers (`form/` holds the plain-text copies) |

## Limits, stated up front

- The replay keeps the recorded price path and order flow. Changing fees would change both in reality.
- The model of who leaves is simple. Toxic trades leave when the fee is larger than their edge, and everyone else stays.
- Trades that the original fee already deterred are not in the record.
- Results compare hooks under these assumptions. They are not a promise of real LP profit.
- AI-written hooks are deployed on Sepolia only, never on mainnet.
- In the attack round, the trader does not move the price (a small price-taker), and its profit is the 5-minute markout on the recorded price path.

## AI use

See [docs/agentic-markets/AI-USE.md](docs/agentic-markets/AI-USE.md).

## License

Apache-2.0 (see `LICENSE`). Libraries under `contracts/lib/` keep their own licenses.
