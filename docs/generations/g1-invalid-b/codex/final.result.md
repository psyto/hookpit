# Score: disqualified

- does not compile: Error: Compiler run failed:
Error: Compiler error (/solidity/libsolidity/codegen/LValue.cpp:55):Stack too deep. Try compiling with `--via-ir` (cli) or the equivalent `viaIR: true` (standard JSON) while enabling the optimizer. Otherwise, try removing local variables.
  --> src/entries/H_codex_g1_8356385c.sol:67:73:
   |
67 |         bool repeated = age < 600 && trader.seen && trader.direction == params.zeroForOne
   |                                                                         ^^^^^^



(source sha256 4da6237fc92ff2b253dda467816151d358048c78b1c37bc26be1cc7c1425e8c8)
