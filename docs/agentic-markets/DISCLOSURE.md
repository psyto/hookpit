# Disclosure: what existed before ETHGlobal Agentic Markets

hookpit is entered in the **Continuity** track. This file states what existed before the event started on 2026-12-03 (JST), so judges can tell pre-event work from event work.

## Before the event

| What | When | Evidence |
|---|---|---|
| Launch-day LP research: `REPORT.md` and the research scripts (`measure.py`, `replay_policies.py`, `catalog.py`, `logs.py`, `find_migration.py`, `newchains*.py`, `rh_*.py`, `rpc.py`, `run_measure.py`, `scan_rpc_auctions.py`, `tables.py`, `enrich.py`, `fetch_auctions.py`) | Written 2026-11-21 (file mtimes). First committed and pushed 2026-12-02 (commit `197713c`, pushed 07:06 UTC) | Commit message says so |
| Raw data (about 350 MB, not in git) | Fetched 2026-11-21 from public RPCs | `DATA_SHA256.txt` |
| `frontier.py` (shows that scoring by LP PnL alone is degenerate) | 2026-12-02 | Commit `62c24cb` |
| Contest spec `docs/agentic-markets/spec.md`, v0 to v5 | 2026-12-02 | Commits `62c24cb` to `e510187` |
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

The last pre-event commit is **`364c3e66b671f223bbb745a13ae9dfb48dbfcd24`** (committed 2026-12-02 18:10 JST). Nothing was committed between then and this amendment. Every commit after this one is event work.
