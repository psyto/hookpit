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
