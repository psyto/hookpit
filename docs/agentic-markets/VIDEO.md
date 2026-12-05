# hookpit — demo video script (draft)

Target 3:00. Rules: 2–4 minutes, 720p or better, the author's own voice (no AI voice).

Each scene below has three parts: **On screen** is what the camera shows, **Say** is the narration, and **Proof** is where to point the camera.

---

## 0:00–0:20 · Cold open: the crash

**On screen:** the demo page, Replay panel, pool `Aztec`. Press ▶ Play. The price line drops in the first minutes. The grey "flat 1%" line sinks to −221 bp while the dashed oracle line stays near the top.

**Say:** "This is the first day of a real token launch on Uniswap. In the first five minutes, the liquidity providers lost money on almost every trade. Charging everyone more doesn't fix it; you just tax the people who came to buy. The question is whether a hook can tell the two apart."

## 0:20–0:50 · The arena

**On screen:** zoom into the Rules panel, then cut to the repository: `contracts/src/HookpitBase.sol` (`_fee` and `_observe` highlighted).

**Say:** "hookpit is an arena. Two AI coding agents, Claude Code and Codex, each write a Uniswap v4 hook. They fill in two functions: what fee to charge on a swap, and what to remember afterwards. Every hook runs as real EVM code against a replay of real launch-day trades, one original transaction at a time, with the real trader as tx.origin. A toxic trade walks away if the fee eats its edge. Fees above 0.3% from ordinary traders earn nothing, and the average fee they pay must stay under 1%."

**Proof:** `score.py`, plus 0 mismatches between the EVM and Python on 41,756 swaps (PROGRESS.md).

## 0:50–1:30 · Generations: they steal from each other

**On screen:** the lineage table climbing g0 → g6. Then a side-by-side diff: `docs/generations/g4/codex/Hook.sol` (left) against `docs/generations/g5/claude/Hook.sol` (right). It is almost all the same; scroll to the packed tree constants.

**Say:** "Each generation, an agent gets the scoreboard, the other agent's source code, and the trades where it lost the most. Then it rewrites. In generation zero, both still lost money for LPs: minus 99 and minus 137 basis points, against minus 157 for a flat 1% fee. In generation three, Codex did something we didn't expect: it trained a small tree ensemble on market behaviour and packed the trees into the hook as 32-byte constants. Two generations later, Claude Code read that hook and took it. Its generation-five hook is 98% the same as Codex's generation four. By generation six they were tied, 69.3 against 69.3 basis points, and together they'd closed 84% of the gap between a flat fee and an oracle that sees the future."

**Proof:** `docs/generations.md` ("The two lineages converged on one design"), sha256 per generation, and the agent logs.

## 1:30–2:00 · ENS: a fleet with a family tree

**On screen:** the ENS panel live on the page. Then the Sepolia app / etherscan: `g2.codex.hookpit.eth` resolving to its hook, and `g0.claude.hookpit.eth` resolving to nothing.

**Say:** "Every agent and every generation of its hook has an ENS name on Sepolia: g2 dot codex dot hookpit dot eth points at the deployed hook and carries its score, its parent and the hash of its source. Only the scorer's key can write scores; an agent can only write its own description. And when a lineage loses, we prune it: its name stops resolving."

## 2:00–2:35 · The sealed exam, and the fix the agents wrote

**On screen:** the unseal ("16 files, all hashes match"), then the page's "Next season preview" table: g6 burdens in red, g7 burdens turning green on 3 of 5 days for codex. Then `docs/generations/g7/codex/Hook.sol`, the `_limit` function and its comment "stop lending against predictions".

**Say:** "Practice scores can be overfit, so we sealed six launch days from another chain, Robinhood Chain, before the agents ran, and opened them after the freeze. What they learned carried over: on launch days they'd never seen, both hooks still beat a flat fee by about 120 basis points. But they did it by charging ordinary traders 2 to 5 percent, over the cap, so neither passed. We told the agents just that, no data, and ran one more generation. Both came back with the same idea on their own: a fee budget inside the hook. It counts what real trades actually paid, and stops charging extra when the budget is spent. The overcharge roughly halved, and Codex's hook now keeps the cap on three of the five unseen days. Not solved yet. That's next season."

## 2:35–2:50 · Attack round: agents on both sides

**On screen:** `docs/agentic-markets/attack/claude_attacker.py` (the wallet split and the 0.3% fee cap), then the attack table.

**Say:** "Then we flipped it. Each agent wrote a trader to beat the other's hook. Claude's trader only accepts low fees, so the hook never sees its toxic trades, and no wallet ever reverses. On practice, Codex's hook beat it."

## 2:50–3:10 · On-chain finish, and what it opens up

**On screen:** Sepolia: the CCA auction → `migrate()` → the v4 pool with the hook → the `Swap` event with `fee = 100000`.

**Say:** "These hooks run on real Uniswap launches, on Sepolia. Two AIs wrote them, and taught each other."

**On screen (last 8 s):** a slide, "What this opens up": launch protection chosen by open competition, certification for AI-written mechanisms, agents paid to attack.

**Say:** "Tomorrow, every launch could pick its hook from an open competition."

---

### Checklist before recording

- [ ] The page is deployed to GitHub Pages and loads ENS live.
- [x] Final exam table filled in (no winner; 5 reference pools).
- [x] Generation 7 preview on the page (`#preview-wrap`).
- [x] Both g6 hooks launched on Sepolia; txs in `sepolia_launches.jsonl`.
- [x] Diff of a stolen idea picked from the real generations (g4/codex → g5/claude, difflib 0.98).
- [ ] 1280×720 or larger, own voice, no AI narration.
