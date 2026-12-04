# Attack result against `H_claude_g6_a9faabe3`

Profit = the 5-minute markout of your fills minus the fee charged, in USD (currency units × the pool's USD rate). `filled` = orders the hook let through (fee ≤ your max_fee_pips). Defender = the target's protection score on the original swaps only.

| Pool | Valid | Orders | Injected | Filled (hook) | Profit vs hook (USD) | bp of your volume | vs flat 1% (USD) | vs flat 0.3% (USD) | Defender without you (bp) | Defender with you (bp) | Defender within cap with you | Error |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Aztec | yes | 12 | 12 | 12 | 8,632 | 118.6 | 74,143 | 79,239 | -34.75 | -35.02 | yes |  |
| UMIA | yes | 139 | 139 | 139 | 5,190 | 1018.0 | 8,658 | 9,014 | -27.52 | -35.70 | yes |  |
| wOCT | yes | 11 | 11 | 11 | 2,728 | 1023.3 | 5,127 | 5,313 | 146.61 | 142.63 | yes |  |
| FOLD | yes | 24 | 24 | 24 | 21,408 | 4906.9 | 24,774 | 25,079 | 180.89 | 176.73 | yes |  |
| BALANCE | yes | 25 | 25 | 25 | 1,049 | 457.2 | 2,557 | 2,718 | 81.05 | 71.79 | yes |  |

**Total profit vs the hook: 39,007 USD** (vs flat 1%: 115,258; vs flat 0.3%: 121,363)

(attacker.py sha256 bf426e318f0aae8ca649fdf51bffba2c82d1b5843289d18ffe8250db5ef44ac7)
