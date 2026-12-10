# Progress during the event

Newest last. Numbers come from `score.py` on the five practice pools (§3.1 of the spec): 5-minute markout, M2.

## 2026-12-03

### Scorer (`score.py`)

- The scorer is the spec §5 source of truth: fixed tape, M2, protection score and burden.
- Parity with `frontier.py`: flat fees match to the dollar.
- Decay fees differ by at most $8 out of $426k (0.002%). Hooks receive integer seconds and integer pips; `frontier.py` used floats.

### Baselines (average protection score over the five pools; the cap is burden ≤ 1%)

| Policy | Average | Within cap |
|---|---|---|
| Recorded fees | −189.6 bp | yes |
| Flat 0.3% | −193.3 bp | yes |
| **Flat 1%** | **−156.6 bp** | yes |
| Flat 3% | −73.0 bp | no |
| Flat 10% | +112.5 bp | no (burden 10%) |
| 5% decaying over 1h / 4h | −97.6 / −54.4 bp | no |
| Oracle (10% on toxic flow, 0.3% otherwise) | +112.5 bp | yes (upper bound) |

- Flat 10% scores the same as the oracle on protection, because fees above 0.3% from non-toxic trades are not counted. Its burden of 10% removes it from the ranking. The cap is therefore what keeps the score meaningful, as intended.
- **The human baseline is flat 1%.** `tools/human_baseline.py` searched decaying fees `max(floor, f0·exp(−t/τ))` (f0 1–10%, τ 5 min–4 h, floor 0.1–1%). The best schedule that stays within the cap on all five pools is f0 = floor = 1%, which is flat 1%.
- Launch-day trading is front-loaded in both count and volume, so any time-only schedule that starts high breaks the cap. To beat 1%, a hook has to use something other than time: sender, size or direction.
- The room between the best in-cap baseline and the oracle is about 270 bp.

### Replay on anvil (`contracts/`, `replay.py`), matching spec §6.4

- `HookpitBase` (inherits liquidity-launcher v3.3.0 `InitializerHook`), `ReplayManager`, and three baseline hooks:
  - `FlatFee`
  - `DecayFee` (integer halving)
  - `FlowFee`, which keeps state in storage and transient storage. It remembers the price after each swap that happened, and charges more from the second swap in the same transaction.
- **Parity: 0 mismatches over all 41,756 practice swaps × 3 hooks.** Every fee and every came/dropped flag equals the Python reference (`score.simulate`). Scores agree to 0.01 bp.

| Pool | Swaps | FlatFee 1% | DecayFee | FlowFee | Time per hook |
|---|---|---|---|---|---|
| Aztec | 5,880 | −221.01 | −160.84 | −253.79 | 13 s |
| UMIA | 7,432 | −233.96 | −142.95 | −271.94 | 37–39 s |
| wOCT | 2,882 | −140.90 | −107.87 | −179.42 | 8 s |
| FOLD | 13,280 | −14.63 | +33.35 | −49.81 | 33–35 s |
| BALANCE | 12,282 | −172.46 | −69.96 | −208.20 | 37–38 s |

- **Speed: about 2 min 12 s per hook for all five pools** (the target is 20 min or less).
- Bugs found and fixed while getting to parity (the scorer stops on any of these, and never blames the hook):
  - JSON-RPC batches let anvil accept transactions concurrently, which reordered them inside a block. Transactions are now sent one by one, and every block is checked to hold them in the recorded order.
  - With no block gas limit, the base fee kept rising. It is now reset to 0 every block, with a gas price of 0.
  - Several transactions from one sender in the same block need explicit nonces.
- Spec changes made during the event are listed in spec §18. The main one: block numbers advance by one per recorded block, because mining the real gaps on anvil was too slow. Hooks must measure time in seconds.

### Sepolia: Uniswap's official launch with a hookpit hook (spec §8 smoke test)

`contracts/script/LaunchSepolia.s.sol` does the run; `contracts/test/LaunchSepoliaFork.t.sol` runs the same flow on a Sepolia fork, and passes.

| Step | Result on Sepolia |
|---|---|
| Hook (`FlatFee` 1% on `HookpitBase`) | `0x1fc3A1d83CEC8Fe53342Fa64c18E039bd922F0C0`. Its `authorized()` is LBPStrategy v3.3.0 `0x9543…2000` |
| Launch: LiquidityLauncher `0x0000FffF…19C0` multicall, which creates token `HOOKPIT1` `0x8F59…E8B2` and starts the CCA `0x4612…Ae51` | tx `0xa827846e…` |
| Two bids of 0.002 ETH | Both succeeded |
| `migrate()`, block 12262621 | tx `0x3a5dd9f4…`. PoolManager `Initialize`: fee `0x800000` (dynamic), tickSpacing 60, **hooks = the hookpit hook** |
| Test swap, block 12262623 | tx `0xf6ff41bc…`. PoolManager `Swap` reports **fee = 10000 pips (1%)**, the fee the hook returned |

Costs: 0.0045 ETH for the bids and the swap. Gas was close to free.

**Surprise: Sepolia charges far more gas for contract creation and new state than local simulation does.**
- The hook deploy failed twice under forge's local estimates, at 1.1M and then 1.7M gas limit. Sepolia's own `eth_estimateGas` said 5.25M, against 0.76M locally.
- The launch multicall used 41.7M gas, against 6.3M locally.
- Sepolia (Geth v1.17.9) runs a newer fork than local forge does. Sepolia runs must use the node's estimate (`forge script --skip-simulation`).
- An unused hook from the manual retry remains at `0x6c4B…b0C0`.

### The final exam had to change (spec §19)

- `tools/exam_feasibility.py` counted the spec §3.2 exam conditions (hookless, fixed fee, floor A) over the last 7 days on Ethereum and Base. **Only 1 pool qualified in 7 days.**
  - Floor B also gave 1.
  - Allowing any hook without ReturnDelta bits gave 0–1 per day.
  - A burst of 1,998 hookless Base pools on 12-02 had no pool with 200 swaps in 6 hours.
  - Launch-day flow now goes almost entirely to launchpad hooks that take their own fees through ReturnDelta.
- Decision (the author's): the ranking now comes from a **sealed draw of 5 historical launch days**.
  - Candidates are launches from the 60 days before the freeze that have no ReturnDelta hook, no fee above 10% and zero protocol fee.
  - The list of candidates is built only after the freeze.
  - The draw mixes the sealed seed with the first Ethereum mainnet block hash after 2026-12-05 00:00 UTC, which no one can know before the freeze.
  - Agents run without network access, and submissions are checked for data tables and fingerprinting.
  - The 12-05 future window stays as an unranked showcase.
- Codex reviewed the change three times. r7 raised 5 findings, r8 left 2 partly open, and **r9 approved**.

## 2026-12-04

### ENSv2 fleet live on Sepolia

`hookpit.eth`, `claude.hookpit.eth` and `codex.hookpit.eth` are registered on Sepolia, using the official ENSv2 deployment (contracts-v2 `07e55a05`). They resolve through the default universal resolver (`tools/ens/read.mjs`): `agent-context`, and `agent-endpoint[web]` = https://psyto.github.io/hookpit/.

- Fleet registry `0x1ed066eCd32d3B86A80a19C535210c39CDDfC4C4`, fleet resolver `0x15fD40Ac0e8467614EE2dB1549f92a33051E6b67`.
- Operator `0x0ef0…bc30`.
- Scorer key `0x62ED…7Ac6`: the only key that may write practice scores.
- Agent keys: claude `0x37c4…5D94`, codex `0xcEf2…2ab2`. Each may write only its own profile.
- Script and fork tests: `tools/ens/forge` (13 passing).

### Generations 0–6

- Both agents ran 7 generations, each run capped at 60 minutes. Scores, sha256s, briefs and logs are in [docs/generations.md](../generations.md).
- Generation 0: −99 and −137 bp. Generation 6: codex +69.32, claude +69.26, both within the cap: 84% of the gap between a flat 1% fee and the oracle.
- After each generation, the hooks were deployed on Sepolia, got ENS names, and the losing lineage's name was pruned.

## 2026-12-05

- **Attack round** (spec §21, DISCLOSURE A5): each agent wrote a trader against the rival's g6 hook. The traders were frozen by sha256 before the unseal. Results: [attack/attack_exam.md](attack/attack_exam.md).
- **Final exam** (DISCLOSURE A6): the seal was opened after the freeze, and all 16 files matched. No winner: one of the 6 sealed pools (SLOP) has no migration record, and the spec rule (approved before the agents ran) says to stop. On the other 5, both g6 hooks still beat a flat 1% fee by about 120 bp, but charged ordinary traders 2.4–5.2%, over the cap. [final_exam/](final_exam/).
- **On Sepolia**: both g6 hooks were attached to Sepolia test launches with Uniswap's official contracts (CCA → LBPStrategy `migrate()` → v4 pool → swap). [sepolia_launches.jsonl](sepolia_launches.jsonl).
- **Generation 7** (spec §22, DISCLOSURE A7): a next-season preview. Told only that the g6 hooks overcharged on an unseen chain, both agents put a fee budget inside the hook. On the 5 sealed pools, the overcharge roughly halved (codex 0.5–3.3%, inside the cap on 3 of 5). [final_exam/preview_g7_on_exam_pools.md](final_exam/preview_g7_on_exam_pools.md).
- **Published**: the history was redacted once and the repository made public (DISCLOSURE A8). The demo page deploys with GitHub Actions.
- **Feedback to Uniswap**: [FEEDBACK.md](../../FEEDBACK.md).

## 2026-12-06

- Demo video recorded in the author's own voice (3:10, 1080p). Script and scene times: [VIDEO.md](VIDEO.md).
- Submitted to ETHGlobal Agentic Markets: Continuity track, Top 10 and partner prizes, Uniswap Foundation. The Uniswap Developer Feedback Form was sent too. Form answers: [SUBMISSION.md](SUBMISSION.md) and [form/](form/).

## 2026-12-11

- Result announced: Uniswap Foundation "Build with Uniswap", 2nd place ($1,000 USDC).
