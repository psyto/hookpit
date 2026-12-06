# hookpit: demo video (as submitted)

- Length 3:10, 1920×1080, H.264/AAC. Narration in the author's own voice, no music, no AI voice.
- The screen was recorded with headless Chromium (puppeteer) driving the live demo page and a few code cards. The captions on screen are part of the recording.
- Uploaded to ETHGlobal as a file.

## Scenes and narration

Times are in the submitted video. The narration is as spoken.

| Time | On screen | Narration |
|---|---|---|
| 0:00–0:23 | Replay panel, pool Aztec, ▶ Play: flat 1% sinks, the hooks and the oracle stay near the top | This is the first day of a real token launch on Uniswap. Liquidity providers lose money on almost every trade. Higher fees for everyone just hurt normal buyers. |
| 0:23–0:48 | Rules panel, then `HookpitBase.sol` (`_fee`, `_observe`) | hookpit is an arena. Two AI agents write Uniswap v4 hooks. Each agent writes two functions: the fee, and what to remember. The hooks run as real EVM code, on real launch-day trades. |
| 0:48–1:25 | Leaderboard g0 → g6, then the diff of `g4/codex/Hook.sol` and `g5/claude/Hook.sol` | After each round, an agent sees the scores and its rival's code. Then it rewrites. In round zero, both hooks lost money for LPs. In round three, Codex packed a small learned model into its hook. Claude Code read it, and copied it. 98% the same. |
| 1:25–1:40 | ENS panel, read live from Sepolia | Every hook has an ENS name on Sepolia. The name holds the hook's address, score and parent. |
| 1:40–2:29 | Final exam and generation 7 sections, then the g7 fee-budget code | Then a sealed test: six launch days from a chain they never saw. The hooks still beat a flat fee, by 120 basis points. But they charged normal traders too much. No hook passed. We told the agents only that. Then, one more round. The overcharge dropped by about half. Both agents found the same fix on their own: a fee budget inside the hook. |
| 2:29–2:49 | Attack round section and card | Then they switched sides. Each wrote a trader to beat the other's hook. Claude's trader only pays low fees, so the hook never sees it. |
| 2:49–3:10 | Sepolia launches card, then "What this opens up" | These hooks run on real Uniswap launches, on Sepolia. Two AIs wrote them, and taught each other. Tomorrow, every launch could pick its hook from an open competition. |

## Where each claim is backed

| Claim | Evidence |
|---|---|
| LPs lose on launch day | [REPORT.md](../../REPORT.md): −$643k 5-minute markout against $182k in fees on the five largest CCA launches |
| Real EVM on real trades | `contracts/src/ReplayManager.sol`, `replay.py`: for 3 reference hooks, 0 mismatches with the Python scorer on 41,756 swaps |
| 98% the same | [docs/generations.md](../generations.md): the two lineages converged |
| ENS names | `g6.codex.hookpit.eth` and the rest, on Sepolia ENSv2: [PROGRESS.md](PROGRESS.md), and live on the [demo page](https://psyto.github.io/hookpit/) |
| Sealed test, 120 bp, over the cap | [final_exam/](final_exam/), DISCLOSURE A6 |
| Overcharge halved, fee budget (one of two remedies the brief suggested; the narration's "on their own" means in separate runs) | [final_exam/preview_g7_on_exam_pools.md](final_exam/preview_g7_on_exam_pools.md), DISCLOSURE A7 |
| Attack round | [attack/attack_exam.md](attack/attack_exam.md), DISCLOSURE A5 |
| Real Uniswap launches on Sepolia | [sepolia_launches.jsonl](sepolia_launches.jsonl): CCA → LBPStrategy `migrate()` → v4 pool → swap |
