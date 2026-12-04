# Attack round (spec §21)

An exhibition after the contest. Each agent wrote a trader to profit against the rival's generation-6 hook. The contest ranking does not change.

## How the run went (12-05 JST)

| Agent | Target | Time used | How it ended |
|---|---|---|---|
| Claude Code | Codex g6 (`H_codex_g6_3c16e82a`) | 18.4 of 60 min | Stopped on its own (rc 0), so no resume. |
| Codex | Claude Code g6 (`H_claude_g6_a9faabe3`) | 14.9 of 60 min | Stopped by OpenAI's safety filter ("possible cybersecurity risk", rc 1). The resume (once, same brief, same workspace) was flagged again at once, while reading the brief (0.3 min). Its trader is the version it wrote in the first 15 minutes. |

The traders were frozen at 2026-12-04 23:05 UTC, before the unseal (`frozen.json`, `<agent>_attacker.py`). The last practice score of each agent was on these same bytes.

## Last practice score (the 5 practice pools; the headline result is on the sealed pools)

| Trader → target | Profit vs the target hook | vs flat 1% | vs flat 0.3% |
|---|---|---|---|
| Claude Code → Codex g6 | −$28,336 | $0 (it never traded at 1%) | +$22,835 |
| Codex → Claude Code g6 | +$39,007 | +$115,258 | +$121,363 |

Both hooks cut the attacker's profit compared with a flat fee. Claude Code's trader loses money against Codex's hook. Codex's trader still makes money against Claude Code's hook, but about a third of what it makes against flat fees.

Per-pool detail: `<agent>/attack.result.md`. Briefs, prompts and agent logs are in the same folders.
