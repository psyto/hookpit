# Attack result against `H_claude_g6_a9faabe3`

Profit = the 5-minute markout of your fills minus the fee charged, in USD (currency units × the pool's USD rate). `filled` = orders the hook let through (fee ≤ your max_fee_pips). Defender = the target's protection score on the original swaps only.

| Pool | Valid | Orders | Injected | Filled (hook) | Profit vs hook (USD) | bp of your volume | vs flat 1% (USD) | vs flat 0.3% (USD) | Defender without you (bp) | Defender with you (bp) | Defender within cap with you | Error |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| robinhood_0x0e13a8f9 | yes | 0 | 0 | 0 | 0 | 0.0 | 0 | 0 | -551.76 | -551.76 | NO |  |
| robinhood_0x49880df7 | yes | 72 | 72 | 72 | -2 | -1749.3 | -1 | -1 | -339.37 | -342.10 | NO |  |
| robinhood_0x57210a17 | yes | 0 | 0 | 0 | 0 | 0.0 | 0 | 0 | 196.86 | 196.86 | NO |  |
| robinhood_0x57296bbb | yes | 559 | 559 | 559 | 3 | 1146.6 | 6 | 6 | -149.66 | -154.58 | NO |  |
| robinhood_0x9339210b | yes | 0 | 0 | 0 | 0 | 0.0 | 0 | 0 | -84.55 | -84.55 | NO |  |

**Total profit vs the hook: 1 USD** (vs flat 1%: 5; vs flat 0.3%: 5)

(attacker.py sha256 bf426e318f0aae8ca649fdf51bffba2c82d1b5843289d18ffe8250db5ef44ac7)
