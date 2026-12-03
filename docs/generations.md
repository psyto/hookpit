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
