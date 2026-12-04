# Score: disqualified

- does not compile: Error: Compiler run failed:
Error: Compiler error (/solidity/libsolidity/codegen/LValue.cpp:55):Stack too deep. Try compiling with `--via-ir` (cli) or the equivalent `viaIR: true` (standard JSON) while enabling the optimizer. Otherwise, try removing local variables.
  --> src/entries/H_codex_g1_8356385c.sol:67:73:
   |
67 |         bool repeated = age < 600 && trader.seen && trader.direction == params.zeroForOne
   |                                                                         ^^^^^^



(source sha256 94ab3a1c8483b2b6d849f55f6ce735700e8ac3513625306b1ff8e7e2ae8683ee)
