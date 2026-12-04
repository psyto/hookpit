# Uniswap developer feedback from hookpit

hookpit uses Uniswap v4 hooks, the Continuous Clearing Auction (CCA) and liquidity-launcher's `LBPStrategy`. Every item below is something we actually hit while building it during ETHGlobal Agentic Markets (2026-12-03 to 12-06). Where we have a suggestion, it follows the problem.

## What worked well

- **`InitializerHook` as the contract for "bring your own hook" launches.** A hook that inherits it plugs straight into `LBPStrategy.poolParameters.hook`. Our whole contest base (`contracts/src/HookpitBase.sol`) is one `InitializerHook` subclass. The winner can be attached to an official launch with no glue code: we ran CCA → `migrate()` → a dynamic-fee v4 pool with our hook on Sepolia, and the PoolManager `Swap` event showed the hook's fee.
- **`StateLibrary` reads through `extsload`.** We could write a tiny contract that plays the PoolManager for replay scoring. It answers only the pool's slot0 and liquidity slots and nothing else, and real hooks run against it unchanged.
- **The fee-override flag on dynamic-fee pools** is exactly the interface a contest needs: a hook returns one number per swap.

## Friction, in the order we hit it

1. **`InitializerHook._beforeInitialize` is `view`.** A subclass cannot record anything at initialization, such as the launch time, which every launch-day hook wants. We had to add the `afterInitialize` permission just to write one timestamp.
   - Suggestion: make it non-view, or document `afterInitialize` as the place to do it.
2. **Some Sepolia addresses are missing from the liquidity-launcher docs.**
   - The README lists LBPStrategy v3.3.0 for Sepolia.
   - The LiquidityLauncher is given as "same address on all networks" for v3.2.0, so it is unclear whether it is compatible with a v3.3.0 strategy. The README says "any Liquidity Launcher of the same major version", which only answers this indirectly.
   - The `UERC20Factory` that `createToken` needs on Sepolia (`0x0cDE87c11b959E5eB0924c1abF5250eE3f9bD1B5`) is not listed anywhere we could find. We found it on chain.
   - Suggestion: one table per chain with every address a launch needs.
3. **CCA behaviour that surprised us (all correct, but undocumented or hard to find):**
   - `isGraduated()` and `currencyRaised()` lag until a checkpoint, so right after `endBlock` they can read `false`/`0`. `migrate()` does not need an explicit checkpoint, because its sweep checkpoints for you.
   - Bids must be strictly above the clearing price and on a tick boundary, and they are rejected once `block >= endBlock`.
   - `auctionStepsData` must sum to exactly 1e7 MPS, and its block deltas must add up to exactly `endBlock - startBlock`.
   - Bidders need two calls to receive tokens: `exitBid`, then `claimTokens`.
   - `fundsRecipient` must be the strategy, and `tokensRecipient` must not be.
   - A failed migration does not revert. It emits `MigrationFailed` and sends the assets to the recipient. That is safe, but a script that only checks the transaction status will report success.
   - Suggestion: a "launch checklist" page with these invariants and a minimal end-to-end script (create token → CCA → bid → migrate → swap). Our fork test (`contracts/test/LaunchSepoliaFork.t.sol`) is one, if useful.
4. **Gas on Sepolia versus local simulation.**
   - On Sepolia, contract creation and new state cost about 7× what forge's local simulation estimates. A hook deploy took 5.17M gas against 0.76M locally; the launch multicall took 41.7M against 6.3M.
   - `forge script --broadcast` therefore failed twice with out-of-gas until we used the node's estimate (`--skip-simulation`).
   - Not a Uniswap bug, but anyone following the launch docs on Sepolia will hit it.
   - Suggestion: one line in the deployment guide.
5. **v4 `Swap.fee` is the combined LP and protocol rate.**
   - Ethereum mainnet v4 pools now carry protocol fees, and the `Swap` event does not split them.
   - For analytics such as LP markout, you must join `ProtocolFeeUpdated` (and the controller's history) to know how much of the fee went to the LP.
   - Suggestion: emit the protocol fee in `Swap`, or document the join.
6. **Launch-day flow has moved almost entirely into ReturnDelta launchpad hooks.**
   - Over 7 days on Ethereum and Base, we counted new v4 pools with real day-one activity that are hookless, or whose hook takes no ReturnDelta: about 1 per week passed our floors.
   - The rest charges fees outside the `Swap` amounts, so public data cannot measure LP outcomes on most launches.
   - Suggestion: a standard event for hook-taken fees would make this measurable, and would make launchpads easier to compare.

## What we built that others can reuse

- `contracts/src/ReplayManager.sol` + `replay.py`: replay recorded v4 swaps against any hook on anvil, one original transaction per replay transaction, with the original `tx.origin`, relative time, and per-swap try/revert so dropped trades leave no trace. On 41,756 swaps, the Python reference and the EVM give 0 mismatches.
- `score.py`: a launch-day LP-protection benchmark (5-minute markout, with a cap on the fee burden for ordinary traders).
- `contracts/test/LaunchSepoliaFork.t.sol`: the official launch path end to end on a Sepolia fork, with a custom hook.
