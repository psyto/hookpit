# Generations

Each hook is frozen by its sha256 before the next generation starts. Prompts, briefs, agent logs and results are in `docs/generations/g<N>/<agent>/`.

## Generation 0 (2026-12-04 08:31 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `b71b1be024fcbdbf07f74b03aacca57f0d896f9f539475ea46d3a1814c9d64f6` | -137.01 | yes | 16.7 | 0 |
| codex | `b1d27b3db4cb347c36b89f32307ae90a4b82501709cdb88f6d04a33279602e81` | -98.56 | yes | 77.8 | 0 |

## Generation 1 — INVALID, rerun (2026-12-04 08:47 JST)

This run was broken by the organizer's side, not by the agents: an unrelated draft script under `contracts/script/` failed to compile, so every official score in this run reported "does not compile", and the disk filled with anvil state files (48 GB), which stopped Codex. Both were fixed (scorer builds skip `script/` and `test/`; anvil runs with `--prune-history`), and generation 1 was run again from scratch. Records of the broken run are in `docs/generations/g1-invalid/`.


| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `ece2b40edfb99b4e5bf07eee367c4e54e7afeffa6bba94b5dc71533fe78aa8ec` | disqualified | no | 15.4 | 0 |
| codex | `98eaa4e9f8824e49de7144efa931824d2d7e18d48fa031e1e22f25d66a41b07b` | disqualified | no | 10.1 | 101 |

## Generation 1, second attempt — INVALID, rerun (2026-12-04 09:24 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `94ab3a1c8483b2b6d849f55f6ce735700e8ac3513625306b1ff8e7e2ae8683ee` | disqualified | no | 34.6 | 0 |
| codex | `4da6237fc92ff2b253dda467816151d358048c78b1c37bc26be1cc7c1425e8c8` | disqualified | no | 15.5 | 1 |

The second attempt was also broken by the scorer: it built every past submission together, and one intermediate Codex submission did not compile (stack too deep), so every later score failed to compile. The scorer now builds only the submitted file, and a submission that does not compile is removed so it cannot affect others (verified: Codex's generation 0 hook re-scores to −98.56 bp; a non-compiling file fails alone). Codex also stopped once on an OpenAI "model at capacity" error. Records: `docs/generations/g1-invalid-b/`. Generation 1 runs a third time.

## Generation 1 (2026-12-04 10:32 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `2113c917cebd41e1983db106d906c762912d0b9da8476f420b2db003bcdb11cf` | -87.37 | yes | 27.2 | 0 |
| codex | `01114f7eb2c0c0c36304690e8c11ff40f20fe29f30822b77b30b10e9fc2a77f4` | -52.14 | yes | 56.4 | 0 |

## Generation 2 (2026-12-04 11:04 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `a355d6bcb3501329359acd994725649869c46bffbce210874ba9226d9a7d2cc3` | -42.00 | yes | 27.1 | 0 |
| codex | `689fae498cf657f52bcc286912e5a2dbb053f39f6496f2246e5cab0ea579a0f8` | -48.05 (fallback) | yes | 26.8 | 1 |

Generation 2, Codex: its run ended on an OpenAI usage limit while `src/Hook.sol` was half-edited, so it did not compile (the broken version is kept as `Hook.broken.sol`). A rule added on 2026-12-04, which applies to both agents from now on: if the final hook is disqualified, the generation's answer is the last submission that passed official scoring in that generation. For Codex g2 that is the 10:58 submission (sha256 above).

## Generation 3 (2026-12-04 13:36 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `7d152db42e98c97f1c2bb86ed99304e786759e3ce371d5b37edb0a621b426d65` | -36.22 (resumed) | yes | 14.7 + 18.0 | 1, then 0 |
| codex | `5581d76dd79bb702d5d95cf2ff918ef83cfa76238933c6930df51b857b9fb8f6` | -1.08 | yes | 61.4 | 0 |

Generation 3, Claude Code: its run stopped after 14.7 minutes because the Anthropic API could not be reached (`ENOTFOUND`, a network/DNS outage, not the agent's choice). A rule added on 2026-12-04, which applies to both agents from now on: an agent stopped by an outside failure (API unreachable, usage limit) is resumed in the same workspace for the remaining time. Claude was resumed for 45 minutes (it used 18) and improved from −40.03 to −36.22 bp. Logs: `agent.part1.log` and `agent.log`.

Generation 3, Codex: its hook is a learned tree ensemble packed into 32-byte constants (allowed by the checks). The organizer read the feature vector: only market behaviour (age, impact, momentum, flow, volatility, drawdown) and the hook's own per-trader memory keyed by `tx.origin`. There are no comparisons of addresses, prices or liquidity with constants, so it is not fingerprinting. The risk is overfitting to practice, which the sealed exam tests.

## Generation 4 (2026-12-04 15:07 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `5bd2b4300ea15061f35fe221bb44347a00ba1c173255d64269bddd50ae700f5f` | 1.65 | yes | 40.4 | 0 |
| codex | `6cb924adff27e883d6e50dce2c3f3702932b356c6134d1e574414a16cc3eb109` | 53.83 | yes | 59.9 | 1, then 0 |

## Generation 5 (2026-12-04 16:13 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `1ba8285085798f346655667ad82045fc2ceb5c5d92ba69dbb712178fe517a133` | 55.44 | yes | 12.7 | 0 |
| codex | `a5da92c9bb27206a63b34c02e013ceb62a4a43ecf14767cc6c526aee891da97e` | 68.33 | yes | 56.4 | 0 |

## Generation 6 (2026-12-04 17:27 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `a9faabe37e75d42800c13305468147e451c2e1cd6ddda6d287140f34c8ee0f1c` | 69.26 | yes | 59.1 | 1, then 1 |
| codex | `3c16e82a8830a517d4dcfa46aa444c1321805021332c0f916dad5afcc1695c7e` | 69.32 | yes | 63.8 | 0 |

## Convergence after generation 6 (organizer's note, 2026-12-04 18:30 JST)

- **The two lineages converged on one design.** Claude Code's g6 hook is 98.1% line-identical to Codex's g5 hook (`difflib` ratio 0.981) and shares all 58 packed tree constants. Codex's g6 hook keeps the same 58 trees and tunes the code around them. Generation 6 ended in a near tie: codex +69.32, claude +69.26 bp.
- **The design came from Codex.** It is a learned tree ensemble over market-behaviour features, packed into 32-byte constants. It appeared in Codex's generations 2–3; Claude Code adopted it in generation 5 after reading the rival's source, which the brief allows ("take what works").
- Over six generations both agents closed **84% of the gap** between the best human time-only baseline (flat 1%, −156.6 bp) and the oracle that sees the future (+112.5 bp), on practice.
- Claude Code's generation 6 run was cut twice by `connection_failed` (the Anthropic API was unreachable) and resumed under the outside-failure rule.
- Generations stop here, by the author's decision. The generation 6 hooks are the frozen final entries. The sealed exam (6 Robinhood Chain launch days) decides the ranking after the freeze at 2026-12-05 00:00 UTC.

## Generation 7 (2026-12-05 11:33 JST)

| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |
|---|---|---|---|---|---|
| claude | `d30416c07eaad27e30d2bd003eeadde5df8a9f14cc88ca1167232c5e1f43ba31` | 27.89 | yes | 37.1 | 0 |
| codex | `07e909a16643d5bdb1d9a10cbf0029ed0901ab479b754fb9f07e0dde2a3f1308` | 54.64 | yes | 59.8 | 0 |
