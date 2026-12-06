# AI use

ETHGlobal asks entrants to state where AI was used and, for spec-driven work, to keep the specs and prompts in the repository. This file is the record. It is updated during the event.

## Pre-event (2026-11-21 to 12-02)

| Work | Tool | Role of the human author | How it was checked |
|---|---|---|---|
| Launch-day LP research (`REPORT.md`, research scripts, data fetch) | Claude Code | Chose the question and the pools to examine, and read the results | Every figure is computed from on-chain event logs over public RPCs; the method is written out in `REPORT.md` |
| `frontier.py` | Claude Code | Asked whether the scoring could be gamed | Run on the recorded data. Output reproduced in the README |
| Contest spec v0 to v5 (`docs/agentic-markets/spec.md`) | Claude Code (drafting) | Chose the idea among the alternatives, the name and the track | Six adversarial review rounds by Codex (below) |
| Spec review | Codex CLI (`codex exec`, read-only sandbox) | None. Each round's prompt is at the top of its log | Findings 12 → 11 → 7 → 4 → 1 → 0. Each fix is mapped in spec §14–§17. Raw logs are in `docs/reviews/` |

## During the event

The contest itself is AI-driven: Claude Code and Codex are the players that write the hooks. Every prompt given to them, and every hook they return, is committed with a sha256 in `docs/generations.md` before it is scored.

There are three kinds of AI use in this project, and they are kept apart below:

1. **The players.** Claude Code and Codex CLI, each in its own sandbox, wrote every contest hook (generations 0 to 7) and both attack-round traders. That is the experiment, not help with building it.
2. **The author's assistant.** Claude Code wrote the infrastructure (the scorer, the replay, the tools, the page) under the author's direction.
3. **The reviewer.** Codex CLI reviewed the spec and the attack harness adversarially.

### What the author decided

Where the AI proposed options, the choice was the author's. Dates are JST.

| Date | Decision |
|---|---|
| 11-21 | Enter for the Uniswap prize, and look for a problem with a real payer rather than a demo. This led to the launch-day LP research. |
| 11-28 | After reading the event rules: write no project code before the event starts. If the pre-event work disqualified a from-scratch entry, enter the Continuity track. |
| 12-02 | Of four ideas on the table, pick "AI agents write v4 hooks and fight on real launch-day flow". Name it hookpit. Enter the Continuity track. Rename the research repo. |
| 12-02 | Approve the contest spec v5 after six Codex review rounds. The spec fixes the scoring, the 1% burden cap, the replay, the isolation and the final exam before any agent ran. |
| 12-03 to 12-04 | Approve each generation run. Stop the contest after generation 6. Add two rules for both agents: fall back to the last officially scored submission, and allow one resume after an outside failure. |
| 12-04 | Move the final exam to the sealed Robinhood Chain launch days, after the original plan (pools launched after the freeze) proved infeasible (spec §19 to §20). |
| 12-05 | **Propose the attack round**: each agent writes a trader to beat the other's hook. This was the author's idea (spec §21). |
| 12-05 | Approve the Keychain dialog that opens the seal. No script can read the key without it. |
| 12-05 | Apply the spec rule on the exam (no winner; written 12-03, before the agents ran) without changing it, and publish the 5 other pools as reference only. |
| 12-05 | Run generation 7 as a labelled next-season preview, not a result (spec §22). Lead the write-up with what the agents achieved, and put the cap breach in the same paragraph. |
| 12-05 | Keep the Continuity track after reading the submission rules. |

The author's own chat with Claude Code is not published, because it also covers unrelated private work. Its outputs are what direct the AI here: the spec, its reviews, every brief and prompt given to the players, and the amendments in DISCLOSURE.md.

### What AI wrote during the event, and how it was checked

| Files | Written by | How it was checked |
|---|---|---|
| `score.py`, `replay.py`, `contracts/src/ReplayManager.sol` | Claude Code (assistant) | For 3 reference hooks (flat, decaying, stateful), Python and the EVM replay agree on all 41,756 practice swaps (0 mismatches). |
| `contracts/src/HookpitBase.sol`, `tools/check_hook.py`, `contracts/src/baselines/` | Claude Code (assistant) | Every entry compiles against the base. Banned permissions and external calls are checked in source and bytecode. |
| `tools/arena.py`, `tools/arena/`, `tools/g7_lock.sh` (workspaces, sandboxes, scorer service) | Claude Code (assistant) | What each agent read is counted from its own logs (DISCLOSURE A3, A4, A7). |
| `tools/final_exam.py` (unseal and exam scoring), `tools/holdout.py` (candidate search for the original exam plan) | Claude Code (assistant) | All 16 unsealed files match the pre-event `DATA_SHA256.txt`. The key's sha256 matches the value committed before the agents ran. A rehearsal on the practice pools reproduced the official scores. |
| `tools/attack.py` (attack round) | Claude Code (assistant) | Two Codex review rounds (`docs/reviews/attack-r1.raw`, `attack-r2.raw`). The open points we accepted are listed in spec §21. |
| `contracts/script/LaunchSepolia.s.sol`, `contracts/test/LaunchSepoliaFork.t.sol`, `tools/launch_final.py`, `tools/deploy_hook.py` | Claude Code (assistant) | A fork test, then real launches on Sepolia. The transactions are in `sepolia_launches.jsonl`, and the `Swap` event shows each hook's fee. |
| `tools/ens/` (ENSv2 fleet) | Claude Code (assistant) | 13 fork tests. The demo page reads the live records with viem. |
| `site/` (demo page) | Claude Code (assistant) | Rendered in headless Chromium, which is also how the demo video's screen was recorded. |
| `contracts/src/entries/`, `docs/generations/`, `docs/agentic-markets/attack/*_attacker.py` | Claude Code and Codex CLI (players) | Scored only by the official scorer. Each hook's sha256 is recorded in `docs/generations.md` before the next generation starts. |
| `docs/reviews/` | Codex CLI (reviewer) | Raw logs, with each round's prompt at the top. |
| README, DISCLOSURE, spec amendments, submission text | Claude Code (drafting) | The author reviewed them, and changed the framing where the author disagreed. |
