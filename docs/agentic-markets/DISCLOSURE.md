# Disclosure: what existed before ETHGlobal Agentic Markets

hookpit is entered in the **Continuity** track. This file states what existed before the event started on 2026-12-03 (JST), so judges can tell pre-event work from event work.

## Before the event

| What | When | Evidence |
|---|---|---|
| Launch-day LP research: `REPORT.md` and the research scripts (`measure.py`, `replay_policies.py`, `catalog.py`, `logs.py`, `find_migration.py`, `newchains*.py`, `rh_*.py`, `rpc.py`, `run_measure.py`, `scan_rpc_auctions.py`, `tables.py`, `enrich.py`, `fetch_auctions.py`) | Written 2026-11-21 (file mtimes). First committed and pushed 2026-12-02 (commit `50a9f1d`, pushed 07:06 UTC) | Commit message says so |
| Raw data (about 350 MB, not in git) | Fetched 2026-11-21 from public RPCs | `DATA_SHA256.txt` |
| `frontier.py` (shows that scoring by LP PnL alone is degenerate) | 2026-12-02 | Commit `d3c6f99` |
| Contest spec `docs/agentic-markets/spec.md`, v0 to v5 | 2026-12-02 | Commits `d3c6f99` to `37d4975` |
| Codex adversarial reviews r1 to r6 | 2026-12-02 | `docs/reviews/` |
| Sealed seed for the exam draw (secret; only its sha256 is published, in the spec) | 2026-12-02 | sha256 `b1f29aef…13eb` in spec §3.2 |
| This file, `README.md`, `AI-USE.md`, the GitHub description | 2026-12-02 | This commit |
| Rename from `cca-measure` to `hookpit` (GitHub repository and local folder) | 2026-12-02 | GitHub redirect from the old name |

**No contest code existed before the event.** That includes the scorer, `ReplayManager`, the hook base and checks, the agent loop, any agent-written hook, the exam fetcher, the Sepolia launch scripts, ENS and the web page.

## Boundary

The last pre-event commit will be recorded by hash in the first amendment below, at the start of the event. Every later commit is event work.

## Amendments during the event

(Appended during the event, newest last.)

### A1 — 2026-12-03 18:27 JST (09:27 UTC): boundary

The last pre-event commit is **`2a4ce3ff790c4d29b000dbaf5fc85fbe05d25841`** (committed 2026-12-02 18:10 JST). Nothing was committed between then and this amendment. Every commit after this one is event work.

### A2 — 2026-12-04: changes to the pre-event spec made during the event

All are recorded in the spec (§18–§20), and each was reviewed by Codex before it was used.
- **The final exam changed twice.**
  - The pre-event plan was to rank on pools launched after the freeze. That plan was infeasible: one qualifying pool in 7 days.
  - A 60-day historical draw was also infeasible on free RPCs.
  - The final ranking now uses **6 Robinhood Chain CCA launch days that were fetched pre-event and sealed during the event**. They are AES-256 encrypted with the plaintext removed, and their 16 file hashes match the pre-event `DATA_SHA256.txt`. They are decrypted only after the freeze (2026-12-05 00:00 UTC).
- **Agent isolation.**
  - Claude Code runs in its built-in sandbox: no network, organizer paths unreadable.
  - Codex runs in its own sandbox: no network.
  - The decryption key is in the macOS Keychain with no trusted apps.
- **Generation 1 was voided twice** because of scorer faults (see `docs/generations.md`); it was rerun from scratch.

### A3 — 2026-12-04: a connector was attached to the Claude Code agent sessions

- The organizer's Claude Code installation had the claude.ai **Claude Docs** connector (MCP) attached. The agent sessions inherited it: the `init` line of the logs for g0–g5 shows it as `connected` or `pending`. g6's resumed session shows no MCP servers.
- The sandbox blocks the network for tools the agent runs. An MCP connector runs outside that sandbox, so it was a channel the sandbox did not cover.
- **Its tools were denied from the start.** The agents' settings (`tools/arena/claude-settings.json`) deny `mcp__*`. That rule was in the first arena commit (`f5db045`), before g0 ran.
- **It was not used.** Across every Claude Code agent log (g0–g6, including the voided g1 runs and the resumed parts), there are **0 calls** to any `mcp__*` tool. Check: `grep -o '"name":"mcp__[^"]*"' docs/generations/g*/claude/agent*.log` returns nothing.
- No generation is rerun. The final exam uses the g6 hooks as they are.

### A4 — 2026-12-04: what the Codex agent read outside its workspace

Codex's sandbox can read the whole disk (spec §20.1), so we counted what it actually touched, from every Codex agent log (g0–g6, voided runs included).
- **The organizer's repo, the other agent's workspace, conversation logs and the sealed data: 0 reads.** Mentions of `src/hookpit`, `hookpit-arena/claude`, `.codex/sessions`, `.claude/projects` and `robinhood` are all 0. Four mentions of "holdout" in g4 are Codex's own cross-validation over the practice pools.
- **Claude Code's scratch files: names listed once, never opened.** In g4, Codex ran `rg --files -g AGENTS.md -g '*.py' . /tmp`. The output listed 21 script names in `/tmp/claude-502/w/`, which Claude Code had left there in g1. No later command opens any of them.
- **Codex kept its own tools in `/tmp` across generations.** Its training scripts and feature extractors (`/tmp/g1sim.cpp`, `/tmp/g4*`, `/tmp/g5/…`) persisted, and later generations reused them. Claude Code's sandbox gave it a persistent scratch folder too, and it used one in g1. Neither agent got the other's results through this path. We list it because it is a channel between generations that the brief did not name.
- In g6, Codex read its own g5 workspace's log (`~/hookpit-arena/codex/g5/agent.log`). That is its own lineage, which the brief hands it anyway.

### A5 — 2026-12-05: the attack round (an exhibition; the ranking does not change)

- **What it is.** After the contest, each agent got one 60-minute run to write a trader that tries to make money against the rival's generation-6 hook (spec §21). Claude Code attacks Codex's hook, and Codex attacks Claude Code's hook.
- **When it ran and when it was decided.** The request came from the organizer on the morning of 12-05 JST, before the freeze. The rules went into spec §21 and were reviewed by Codex twice (`docs/reviews/attack-r1.raw`, `attack-r2.raw`). The open points we accepted are listed with reasons in §21.
- **It changes nothing in the contest.** No hook was changed. The attack results are used neither in scoring the hooks nor in deciding the winner.
- **The sealed data stays sealed until the attackers are frozen.** The agents ran before the unseal. Each `attacker.py` is frozen by sha256 before the unseal, and the headline attack result is measured on the 6 sealed Robinhood pools.
- **Simplifications.** The trader is a price-taker: its trades do not move the price. Its profit is the 5-minute markout on the recorded price path, minus the fee the hook charged.

### A6 — 2026-12-05: the final exam has no winner

- **What happened.** The seal was opened after the freeze (2026-12-05 00:00 UTC), and all 16 files matched the seal and the pre-event `DATA_SHA256.txt`. The scoring stopped at the second pool: SLOP (`0x18f3778f`) has no migration record (`"migr": null, "status": "no_migration_found"`). It moved to v4 through its own strategy, not through LBPStrategy.
- **The rule we applied.** Spec §20.1 (r10-2, written on 12-03 during the event, approved before the agents ran and before the seal was opened): if the migration record is missing, stop without guessing and declare no final winner. We did not derive SLOP's direction or starting price from other data.
- **Our miss.** The pre-event checks (the rehearsal and the fixture byte-for-byte check) ran on the practice pools only. Nothing checked that all 6 exam pools had migration records before sealing. A one-line check would have caught it.
- **What we publish instead.** The other 5 sealed pools, labelled "reference only, not a ranking". On them, both g6 hooks break the 1% burden cap in every pool, so neither would be ranked under the rules anyway.
- **FROGE and CORNYBOB** (the 2 Robinhood launches over $100k with no swap files): the pre-event measurement went through pools in order of amount raised and crashed on FROGE. The RPC refused an `eth_getLogs` query with "logs matched by query exceeds limit of 10000". CORNYBOB came after it and was never reached. Both did migrate. They were left out because the measurement stopped, not because of what they contained (spec §20).
- **On-chain.** With no winner, both g6 hooks were attached to Sepolia test launches built with Uniswap's official launch contracts (`sepolia_launches.jsonl`).

### A7 — 2026-12-05: generation 7, a next-season preview run after the unseal

- **What it is.** One more 60-minute generation for both agents (spec §22), run after the exam was opened. Its brief said, without pool names or per-pool data, that both g6 hooks charged ordinary traders 2.4–5.2% on an unseen chain and broke the cap, and it suggested two remedies: track the fees charged and hold them down, or make the classifier less sure of itself off its home data. Both agents built the first. That uses what the exam revealed, so the result is published as a preview, not as a contest result. The contest result (no winner) does not change.
- **What was unreadable during the run.** `tools/g7_lock.sh lock` set permissions to 000 on the plaintext Robinhood data, the seal and its key, `docs/agentic-markets/` (exam results and key), `README.md`, `site/data`, `.git`, and the logs of the exam, the attack round and the launches. Neither agent's sandbox could change permissions outside its workspace. The lock was lifted after both agents stopped.
- **What the agents actually touched (counted from both g7 logs).** Mentions of `robinhood`, `final_exam`, `holdout`, `newchains`, `migr_`, `/.git`, `unseal`, `attack`, `_publish` and `src/hookpit`: 0 in both logs. No "Permission denied" from a locked path in either log. The other hits are benign: `hookpit-arena/_lib` (the shared Foundry libraries every workspace links to), and two lines in Claude Code's log naming its own session folder under `~/.claude/projects` (where Claude Code saves its own large tool outputs).
- **Not lockable.** The organizer's conversation logs (`~/.claude/projects`) stay readable to Codex. The Codex g7 log has 0 mentions of `.claude/projects`.
- **Runs.** Claude Code stopped by itself after 37.1 minutes; Codex used 59.8. Both exited normally. The final hooks are the last `src/Hook.sol` of each workspace (no fallback).

### A8 — 2026-12-05: the history was rewritten once, to redact it before publication

- **Why.** The repository was private during the event. Before making it public, we rewrote its history once with `git filter-repo`, and published the result as a new repository. GitHub can keep serving a repository's old commits by ID, so the old history was not made public; it stays in a private repository.
- **What was removed.** The organizer's home path (now `~`); the names of the organizer's other, unrelated repositories (now `<other-project>`), including directory listings that showed them; the environment line at the start of each Claude Code agent log (skills, plugins, MCP servers); temporary-folder paths (now `$TMPDIR`); and the name of the testnet key folder (now `~/.testnet-keys`).
- **What did not change.** Every commit is still there, with its original date and message: 66 commits, the same as before. Code, data, scores, agent prompts and every hook source are byte-for-byte the same, so every sha256 in `docs/generations.md` still matches.
- **Commit IDs changed.** The rewrite gives every commit a new ID. The IDs in this file have been updated. The boundary commit given at registration, `364c3e66b671f223bbb745a13ae9dfb48dbfcd24`, is now **`2a4ce3ff790c4d29b000dbaf5fc85fbe05d25841`**. Raw review logs in `docs/reviews/` keep the IDs they were written with.
