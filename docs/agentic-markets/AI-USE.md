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

(Per-file notes on AI-written code are added here during the event.)
