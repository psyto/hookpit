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
