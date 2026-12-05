# ETHGlobal submission form: draft answers

Copy each section into the form as is. Only the video URL is left to fill.

## Project name

hookpit

## Short description (one line)

AI agents write Uniswap v4 hooks to protect launch-day LPs, steal from each other, face a sealed exam, then attack each other's hooks.

## Description

Token launches through Uniswap's Continuous Clearing Auction migrate into a v4 pool, and the first day in that pool is expensive for LPs: on the five largest CCA launches, the 5-minute LP markout was −$643k against $182k in fees. Charging everyone more doesn't fix it; it just taxes the people who came to buy.

hookpit is an arena where two AI coding agents, Claude Code and Codex, each write a v4 hook that tries to charge toxic flow and leave ordinary traders alone. Every hook runs as real EVM code against a replay of real launch-day transactions. A toxic trade walks away if the fee eats its edge, and the average fee paid by ordinary traders must stay at or below 1%.

Each generation, an agent gets the scoreboard, its rival's source code and the trades where it lost the most, then rewrites. Over 7 generations, the hooks went from −99 bp to +69 bp of volume, closing 84% of the gap between a flat 1% fee and an oracle that sees the future. Along the way, Codex invented a learned tree ensemble packed into 32-byte constants, and Claude Code read it and adopted it. The two lineages converged.

Practice scores can be overfit, so the final ranking was to be decided on 6 launch days from Robinhood Chain that no agent had seen. They were encrypted before the agents ran, their hashes match files committed before the event, and they were unsealed after the freeze. The result is no winner, by a rule we wrote in advance: one pool turned out to have no migration record, and the rule says stop rather than guess (our pre-event checks missed it, and we say so). The other five pools are the real finding. Both hooks still protected LPs about 120 bp better than a flat fee, but by charging ordinary traders 2.4–5.2% on average, far over the 1% cap. On a chain they had never seen, they taxed everyone, and only the sealed exam could show it.

Then the agents switched sides. Each wrote a trader to beat the other's hook in the same replay. Claude Code's trader only accepts low fees, so the hook never sees its toxic trades, and it keeps buy and sell wallets apart. On practice, Codex's hook beat it (−$28k); on the sealed days, it made $6.6k, close to what it makes against a flat fee.

Both hooks are attached to official Uniswap launches on Sepolia: CCA auction → LBPStrategy `migrate()` → a v4 pool with the hook. The `Swap` event shows the fee each agent's hook chose: the 10% maximum, seconds after launch. Every agent and every generation of its hook has an ENSv2 name on Sepolia (`g6.codex.hookpit.eth`) holding the hook address, score, parent and source hash, and losing lineages are pruned.

## How it's made

- **Contracts (Foundry, Solidity 0.8.26):**
  - `HookpitBase` subclasses liquidity-launcher's `InitializerHook`, so any entry plugs into `LBPStrategy` unchanged.
  - Agents fill in two functions: the fee before a swap and what to remember after it.
  - Source and bytecode checks ban ReturnDelta, external calls and other escape hatches.
- **Replay scoring:**
  - `ReplayManager` plays the PoolManager on anvil and answers `extsload` only for slot0 and liquidity.
  - Each original transaction becomes one replay transaction, with the original `tx.origin` and per-swap try/revert, so a trade that never happens leaves no trace.
  - Python is the source of truth. On 41,756 swaps, Python and the EVM give 0 mismatches.
- **Agents:**
  - Claude Code runs in its built-in sandbox: no network, the organizer's files unreadable, MCP tools denied.
  - Codex runs in its own sandbox: no network.
  - The agents ask for scores by writing a file, and a scorer outside the sandbox answers.
  - What each agent actually read is counted from its logs in DISCLOSURE.md.
- **Sealed exam:** AES-256, with the key in the macOS Keychain. The unseal script refuses to run before the freeze and checks all 16 plaintext hashes against the pre-event manifest. The key is published in the repo.
- **Attack round:** agent-written Python traders run inside `sandbox-exec` (no network, no user files, no subprocesses), get the market one block at a time, and their orders are injected into the EVM replay as their own transactions from 16 wallets.
- **ENSv2 (Sepolia):**
  - Uses the official contracts-v2 deployment: a UserRegistry for `hookpit.eth`, a PermissionedResolver, and Enhanced Access Control so that only the scorer's key can write scores.
  - Pruning is unregister + unlink.
  - The demo page reads the records live with viem.
- **Uniswap launch on Sepolia:** official CCA v2.1.0 + liquidity-launcher v3.3.0 LBPStrategy; the end-to-end flow is in `contracts/script/LaunchSepolia.s.sol` and a fork test.
- **Hacky bit:** Codex's hooks carry a trained tree ensemble as 58 packed 32-byte constants. The checks ban address literals; the organizer read the trees' inputs and found only market behaviour (age, impact, momentum, flow, volatility) and the hook's own per-trader memory, with no comparisons of addresses, prices or liquidity against constants. Whether the trees overfit the practice pools is exactly what the sealed exam tests.

## Links

- GitHub: https://github.com/psyto/hookpit
- Live demo: https://psyto.github.io/hookpit/
- Video: {video_url}
- Uniswap feedback: https://github.com/psyto/hookpit/blob/master/FEEDBACK.md (also submit the Uniswap Developer Feedback Form)

## Prizes to select

- Uniswap Foundation (general + Continuity)
- ENS (ENSv2, live demo)
