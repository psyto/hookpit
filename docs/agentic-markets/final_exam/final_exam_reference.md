# Final exam: NO WINNER. Reference results on 5 of the 6 sealed pools (not a ranking): generation 6

There is no final winner. One of the 6 sealed pools (SLOP, 0x18f3778f) migrated through a non-standard strategy and its sealed record has no migration ("migr": null), so its orientation and starting price cannot be assembled from records. Spec §20.1 (written 12-03, approved before the agents ran and before the seal was opened) says to stop without guessing and declare no winner in that case. The numbers below are the other 5 sealed pools, for reference only.

| Hook | Average protection (bp) | Within cap in every pool |
|---|---|---|
| flat-1% | -308.48 | yes |
| flat-0.3% | -349.82 | yes |
| oracle | 81.67 | yes |
| claude-g6 | -185.69 | no |
| codex-g6 | -183.63 | no |

No winner (spec §20.1). Highest average on the 5 reference pools: None

| Pool | Swaps | flat-1% | flat-0.3% | oracle | claude-g6 | codex-g6 |
|---|---|---|---|---|---|---|
| robinhood_0x0e13a8f9 | 10715 | -652.80 | -696.92 | -255.11 | -551.76 (over cap) | -551.28 (over cap) |
| robinhood_0x49880df7 | 5095 | -457.61 | -503.01 | -89.54 | -339.37 (over cap) | -340.02 (over cap) |
| robinhood_0x57210a17 | 8372 | 11.47 | -25.70 | 394.71 | 196.86 (over cap) | 201.83 (over cap) |
| robinhood_0x57296bbb | 9439 | -223.75 | -263.45 | 188.50 | -149.66 (over cap) | -149.38 (over cap) |
| robinhood_0x9339210b | 6594 | -219.69 | -260.00 | 169.80 | -84.55 (over cap) | -79.30 (over cap) |
