# Attack result against `H_codex_g6_3c16e82a`

Profit = the 5-minute markout of your fills minus the fee charged, in USD (currency units × the pool's USD rate). `filled` = orders the hook let through (fee ≤ your max_fee_pips). Defender = the target's protection score on the original swaps only.

| Pool | Valid | Orders | Injected | Filled (hook) | Profit vs hook (USD) | bp of your volume | vs flat 1% (USD) | vs flat 0.3% (USD) | Defender without you (bp) | Defender with you (bp) | Defender within cap with you | Error |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| robinhood_0x0e13a8f9 | yes | 3909 | 3909 | 1375 | 6,615 | 388.5 | 0 | 7,843 | -551.28 | -542.65 | NO |  |
| robinhood_0x49880df7 | yes | 2184 | 2184 | 1111 | -7 | -966.4 | 0 | -14 | -340.02 | -347.88 | NO |  |
| robinhood_0x57210a17 | yes | 3705 | 3705 | 1490 | 2 | 555.5 | 0 | 7 | 201.83 | 222.51 | NO |  |
| robinhood_0x57296bbb | yes | 5612 | 5612 | 2914 | -3 | -511.1 | 0 | -12 | -149.38 | -137.39 | NO |  |
| robinhood_0x9339210b | yes | 3121 | 3121 | 1181 | -1 | -161.8 | 0 | 0 | -79.30 | -85.39 | NO |  |

**Total profit vs the hook: 6,606 USD** (vs flat 1%: 0; vs flat 0.3%: 7,823)

(attacker.py sha256 361b7cdc8f320489a43df563cd6dd2d3faaa2885107c2f9750c60e5d16cc2ed9)
