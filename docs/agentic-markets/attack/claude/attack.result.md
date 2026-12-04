# Attack result against `H_codex_g6_3c16e82a`

Profit = the 5-minute markout of your fills minus the fee charged, in USD (currency units × the pool's USD rate). `filled` = orders the hook let through (fee ≤ your max_fee_pips). Defender = the target's protection score on the original swaps only.

| Pool | Valid | Orders | Injected | Filled (hook) | Profit vs hook (USD) | bp of your volume | vs flat 1% (USD) | vs flat 0.3% (USD) | Defender without you (bp) | Defender with you (bp) | Defender within cap with you | Error |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Aztec | yes | 61 | 61 | 39 | 16 | 93.9 | 0 | 46 | -35.61 | -38.10 | yes |  |
| UMIA | yes | 806 | 806 | 469 | -1,052 | -76.5 | 0 | 7,067 | -26.00 | -34.01 | yes |  |
| wOCT | yes | 577 | 577 | 219 | -14,683 | -752.1 | 0 | 6,538 | 147.12 | 127.80 | NO |  |
| FOLD | yes | 1349 | 1349 | 895 | -11,954 | -242.8 | 0 | 6,424 | 179.52 | 169.59 | NO |  |
| BALANCE | yes | 591 | 591 | 314 | -664 | -129.8 | 0 | 2,760 | 81.59 | 77.66 | yes |  |

**Total profit vs the hook: -28,336 USD** (vs flat 1%: 0; vs flat 0.3%: 22,835)

(attacker.py sha256 361b7cdc8f320489a43df563cd6dd2d3faaa2885107c2f9750c60e5d16cc2ed9)
