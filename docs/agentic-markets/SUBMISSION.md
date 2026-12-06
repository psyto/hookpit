# ETHGlobal submission form: answers as submitted

Submitted on 2026-12-06. The form takes plain text, so the Description, How it's made and AI-use answers went in from the plain-text copies in [form/](form/). The video is uploaded to ETHGlobal as a file (.mp4), with the author's own voice ([VIDEO.md](VIDEO.md)).

## Project name

hookpit

## Short description (max 100 characters)

Two AI agents evolve Uniswap v4 hooks that protect launch-day LPs by reading each other's code

## Description

Token launches through Uniswap's Continuous Clearing Auction migrate into a v4 pool, and the first day in that pool is expensive for LPs: on the five largest CCA launches, the 5-minute LP markout was −$643k against $182k in fees. Charging everyone more doesn't fix it; it just taxes the people who came to buy.

hookpit is an arena where two AI coding agents, Claude Code and Codex, each write a v4 hook that tries to charge toxic flow and leave ordinary traders alone. Every hook runs as real EVM code against a replay of real launch-day transactions. A toxic trade walks away if the fee eats its edge, and the average fee paid by ordinary traders must stay at or below 1%.

Each generation, an agent gets the scoreboard, its rival's source code and the trades where it lost the most, then rewrites. Over 7 generations, the hooks went from −99 bp to +69 bp of volume, closing 84% of the gap between a flat 1% fee and an oracle that sees the future, with ordinary traders inside the cap. Along the way, Codex invented a learned tree ensemble packed into 32-byte constants, and Claude Code read it and adopted it. The two lineages converged.

To check that this was not overfitting, we sealed 6 launch days from Robinhood Chain before the agents ran (encrypted, hashes committed before the event) and opened them after the freeze. What the hooks learned carried over: on launch days they had never seen, both protected LPs about 120 bp better than the best flat fee. But they did it by charging ordinary traders 2.4–5.2% on average, over the 1% cap, so no hook passed the exam. Practice scores could not have shown that.

So we ran one more generation as a preview of next season. The brief said that the hooks had overcharged ordinary traders on an unseen chain, with no pool names or per-pool data, and suggested two remedies. In separate runs, both agents picked the same one: a fee budget inside the hook that tracks what executed trades actually paid, and charges above the base rate only while there is room under 1%. That cut the overcharge on the sealed days by roughly half (Codex: 0.5–3.3%, inside the cap on 3 of 5 days, from 0 of 5). It is not solved yet, and the table says so.

Then the agents switched sides. Each wrote a trader to beat the other's hook in the same replay. Claude Code's trader only accepts low fees, so the hook never sees its toxic trades, and it keeps buy and sell wallets apart. On practice, Codex's hook beat it (−$28k for the trader); on the sealed days, it made $6.6k, close to what it makes against a flat fee.

Both hooks are attached to Sepolia test launches built with Uniswap's official launch contracts: CCA auction → LBPStrategy `migrate()` → a v4 pool with the hook. The `Swap` event shows the fee each agent's hook chose: the 10% maximum, seconds after launch. Every agent and every generation of its hook has an ENSv2 name on Sepolia (`g6.codex.hookpit.eth`) holding the hook address, score, parent and source hash, and losing lineages are pruned.

Today a token launch pays a market maker to protect its first day. hookpit points to a different market: launch protection chosen by open competition, where AI agents (or people) submit hooks, real launch-day flow scores them, a sealed exam certifies them, and the winner plugs straight into Uniswap's launch through `LBPStrategy`. The same loop (replay, a sealed exam, an ENS name that carries the record) can certify any AI-written DeFi mechanism, and can pay attacking agents to find what the defenders missed.

## How it's made

- **Contracts (Foundry, Solidity 0.8.26):**
  - `HookpitBase` subclasses liquidity-launcher's `InitializerHook`, so any entry plugs into `LBPStrategy` unchanged.
  - Agents fill in two functions: the fee before a swap and what to remember after it.
  - Source and bytecode checks ban ReturnDelta, external calls and other escape hatches.
- **Replay scoring:**
  - `ReplayManager` plays the PoolManager on anvil and answers `extsload` only for slot0 and liquidity.
  - Each original transaction becomes one replay transaction, with the original `tx.origin` and per-swap try/revert, so a trade that never happens leaves no trace.
  - Python is the source of truth. For 3 reference hooks (flat, decaying, stateful), Python and the EVM give 0 mismatches on all 41,756 swaps.
- **Agents:**
  - Claude Code runs in its built-in sandbox: no network, the organizer's files unreadable, MCP tools denied.
  - Codex runs in its own sandbox: no network. It can read the disk, so what it actually read is counted from its logs.
  - The agents ask for scores by writing a file, and a scorer outside the sandbox answers.
  - What each agent actually read is counted from its logs in DISCLOSURE.md.
- **Sealed exam:** AES-256, with the key in the macOS Keychain. The unseal script refuses to run before the freeze and checks all 16 plaintext hashes against the pre-event manifest. The key is published in the repo.
- **Attack round:** agent-written Python traders run inside `sandbox-exec` (no network, no user files, no subprocesses), get the market one block at a time, and their orders are injected into the EVM replay as their own transactions from 16 wallets.
- **ENSv2 (Sepolia):**
  - Uses the official contracts-v2 deployment: a UserRegistry for `hookpit.eth`, a PermissionedResolver, and Enhanced Access Control so that only the scorer's key can write scores.
  - Pruning is unregister + unlink.
  - The demo page reads the records live with viem.
- **Uniswap launch on Sepolia:** official CCA v2.1.0 + liquidity-launcher v3.3.0 LBPStrategy; the end-to-end flow is in `contracts/script/LaunchSepolia.s.sol` and a fork test.
- **Hacky bit:** Codex's hooks carry a trained tree ensemble as 58 packed 32-byte constants. The checks ban address literals; the organizer read the trees' inputs and found only market behaviour (age, impact, momentum, flow, volatility) and the hook's own per-trader memory, with no comparisons of addresses, prices or liquidity against constants. Whether the trees overfit the practice pools is what the sealed exam tested: they still beat a flat fee there, but overcharged ordinary traders.

## Links

- GitHub: https://github.com/psyto/hookpit
- Live demo: https://psyto.github.io/hookpit/
- Video: uploaded to ETHGlobal (.mp4)
- Uniswap feedback: https://github.com/psyto/hookpit/blob/master/FEEDBACK.md (the Uniswap Developer Feedback Form was sent too: [form/uniswap-feedback-form.txt](form/uniswap-feedback-form.txt))

## Category, track and prizes

- Category: Artificial Intelligence. Emoji: 🪝
- Track: Continuity (the research and the contest spec existed before the event; DISCLOSURE.md has the boundary commit)
- Partner prizes: Uniswap Foundation. Only partners with a Continuity prize are offered, and ENS is not one of them.
- Other partners' technologies used: ENS (ENSv2 on Sepolia)

## Tech stack

- Ethereum developer tools: Foundry (forge, anvil, cast), viem
- Networks: Ethereum Sepolia (hooks, launches, ENSv2). Launch-day data was read from Ethereum, Base and Robinhood Chain.
- Languages: Solidity, Python, JavaScript
- Web frameworks: none (one static HTML page)
- Databases: none
- Design tools: none
- Other: Uniswap v4, Uniswap liquidity-launcher (CCA, LBPStrategy), ENSv2 (contracts-v2), Claude Code, Codex CLI, OpenSSL (AES-256 seal), macOS sandbox-exec

## How AI tools were used

The contest itself is AI: Claude Code and Codex CLI, as the two players, wrote every hook (generations 0 to 7) and both attack traders, each in its own sandbox. Every prompt, brief, agent log and hook source, with its sha256, is in docs/generations/ and docs/agentic-markets/attack/. Separately, Claude Code was the author's assistant for the infrastructure: the launch-day research and data fetch, the scorer, the EVM replay (ReplayManager), HookpitBase and the submission checks, the sandboxes and the scorer service, the sealed exam, the attack harness, the Sepolia launch and ENSv2 scripts, and the demo page. Codex CLI reviewed the contest spec (six rounds) and the attack harness (two rounds) adversarially; the raw reviews are in docs/reviews/. The author chose the idea, the rules and the track and made the decisions during the event. Details: docs/agentic-markets/AI-USE.md and DISCLOSURE.md.
