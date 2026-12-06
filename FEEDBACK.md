# Uniswap developer feedback from hookpit

**hookpit**, ETHGlobal Agentic Markets (Continuity track). Repository: <https://github.com/psyto/hookpit>.
The base every AI-written hook inherits: [`contracts/src/HookpitBase.sol`](contracts/src/HookpitBase.sol) (a liquidity-launcher `InitializerHook`).
On Sepolia, on the real PoolManager `0xE03A1074c86CFeDd5C142C4F04F1a1536e203543`, both generation-6 hooks were attached to test launches we ran with Uniswap's official launch contracts: CCA → `LBPStrategy.migrate()` → a dynamic-fee v4 pool → a swap.

| Hook (written by) | Address | CCA auction | `migrate()` | Swap (`Swap.fee`) |
|---|---|---|---|---|
| Codex g6 | [`0x220094e2…`](https://sepolia.etherscan.io/address/0x220094e2feff941990898b83451455fcaafc30c0) | [`0xCC96f059…`](https://sepolia.etherscan.io/address/0xCC96f0597ef4d9e80aEeeF338741550cDA63c13b) | [`0x31ca6cd0…`](https://sepolia.etherscan.io/tx/0x31ca6cd097d3ddffb4d487970ddfa9ed11acabc1e734d1fe4a96f70654526f8c) | [`0x26066762…`](https://sepolia.etherscan.io/tx/0x2606676227432c846cda72127f602bfbbc4a8a4b5793cb4263f7f94795e010ad) (100000) |
| Claude Code g6 | [`0x1223af5a…`](https://sepolia.etherscan.io/address/0x1223af5a38e85dcb74092597cd4cc2655dbbf0c0) | [`0xD230f375…`](https://sepolia.etherscan.io/address/0xD230f375Da11554AF42C3a68b82DE898287C9e4E) | [`0x3841e8ce…`](https://sepolia.etherscan.io/tx/0x3841e8ced3785a8d106512e6e25f3e089ea5401c19360b06a7faf7e7a6041ce2) | [`0xebad963a…`](https://sepolia.etherscan.io/tx/0xebad963a929ba3defd05d3138dbd7fa463cd1cee001a5b0161ea1f87ae1e3626) (100000) |

Every item below is something we hit while building it (2026-12-03 to 12-06), with the measurement, the file or the transaction that shows it. Where we have a suggestion, it follows the problem.

## 1. Both AI agents keyed their hooks on `tx.origin`, and the attack round went after exactly that

This is the item we would most like an answer to.

`beforeSwap`'s `sender` is whoever unlocked the PoolManager, i.e. the router, not the trader. A launch-day hook that wants to tell a sniper from a buyer needs per-trader memory, so both agents used `tx.origin`, which our brief offered as "the trader":

- Codex g6: `Trader memory trader = traders[tx.origin];` ([`docs/generations/g6/codex/Hook.sol`](docs/generations/g6/codex/Hook.sol), 5 uses)
- Claude Code g7: the same pattern ([`docs/generations/g7/claude/Hook.sol`](docs/generations/g7/claude/Hook.sol), 5 uses)

It works on the recorded flow, and it is fragile in two ways we measured:

- **Routers.** The 41,756 practice swaps came through **375 different routers** from 14,193 different senders. The top 5 routers carry 58% of the swaps. A trusted-router allowlist with `IMsgSender(sender).msgSender()` would have to cover hundreds of contracts on a launch day, and every one it misses falls back to the router's address.
- **Wallet splitting.** In our attack round, an agent-written trader used 16 wallets and kept buys and sells on separate wallets, so no `tx.origin` ever reversed direction, which is what the hook's per-trader memory (`direction`, `repeats`) watches. Against Codex's g6 hook it made $6,606 on 5 unseen launch days, close to the $7,823 it makes against a flat 0.3% fee ([attack round](docs/agentic-markets/attack/)). The same trader also accepted only low fees, so we cannot say how much of that came from splitting alone.

`tx.origin` will also become a bundler or relayer as smart accounts spread.

**Suggestion:** a trust-minimised way for a hook to learn the end user, or a documented `hookData` convention for routers to forward it, would make per-trader hooks safe to write. Today every launch-protection hook will reach for `tx.origin`, as both of our agents did.

## 2. What we measured that may matter to Uniswap: launch-day LPs lose, and a hook can win most of it back

- On the five largest CCA launches that traded on v4, the **5-minute LP markout on day one was −$643k** (−140 bp of $46.0M volume), against $182k of fees ([REPORT.md](REPORT.md)).
- A flat 1% fee is the best of the time-only schedules we tried within a 1% cap on ordinary traders: −156.6 bp. An oracle that sees the future reaches +112.5 bp. The AI-written dynamic-fee hooks reached +69.3 bp, **84% of that gap**, within the cap ([leaderboard](docs/agentic-markets/leaderboard.md)).
- On 5 sealed launch days from another chain, they still beat a flat fee by about 120 bp, but by charging ordinary traders 2.4–5.2%. A fee budget inside the hook (generation 7) cut that by roughly half. Not solved yet.

This is why the hook point on the migrated pool matters: the launch's own LP is the party losing, and `LBPStrategy` already lets a launch choose the hook.

## What worked well (why v4 made this possible)

- **`InitializerHook` as the contract for "bring your own hook" launches.** A hook that inherits it plugs straight into `LBPStrategy.poolParameters.hook`. Our whole contest base (`contracts/src/HookpitBase.sol`) is one `InitializerHook` subclass. The winner can be attached to an official launch with no glue code: we ran CCA → `migrate()` → a dynamic-fee v4 pool with our hook on Sepolia, and the PoolManager `Swap` event showed the hook's fee.
- **`StateLibrary` reads through `extsload`.** We could write a tiny contract that plays the PoolManager for replay scoring. It answers only the pool's slot0 and liquidity slots and nothing else, and real hooks run against it unchanged.
- **The fee-override flag on dynamic-fee pools** is exactly the interface a contest needs: a hook returns one number per swap.

## 3. Friction, in the order we hit it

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

- `contracts/src/ReplayManager.sol` + `replay.py`: replay recorded v4 swaps against any hook on anvil, one original transaction per replay transaction, with the original `tx.origin`, relative time, and per-swap try/revert so dropped trades leave no trace. For 3 reference hooks (flat, decaying, stateful), the Python reference and the EVM give 0 mismatches on all 41,756 swaps.
- `score.py`: a launch-day LP-protection benchmark (5-minute markout, with a cap on the fee burden for ordinary traders).
- `contracts/test/LaunchSepoliaFork.t.sol`: the official launch path end to end on a Sepolia fork, with a custom hook.
