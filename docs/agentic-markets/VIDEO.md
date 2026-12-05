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

## 2:00–2:30 · The sealed exam: it caught them

**On screen:** the unseal (the Keychain dialog, then "16 files, all hashes match"), then the final-exam table on the page with the "over cap" marks.

**Say:** "Practice scores can be overfit, so we sealed six launch days from Robinhood Chain before the agents ran. After the freeze we opened them. First, no winner: one pool had no migration record, and our rule, written before the event, says stop rather than guess. We missed that before sealing, and the record says so. But the other five pools tell the real story. Both hooks still protected LPs better than a flat fee — by charging ordinary traders 2 to 5 percent, way over the cap. On a chain they'd never seen, they taxed everyone. That's exactly the failure this contest exists to catch, and only the sealed exam could show it."

## 2:30–2:50 · Attack round: agents on both sides

**On screen:** `docs/agentic-markets/attack/claude_attacker.py` (the wallet split and the 0.3% fee cap), then the attack table.

**Say:** "Then we flipped it. Each agent wrote a trader to beat the other's hook. Claude's trader only accepts low fees, so the hook never sees its toxic trades, and it never lets a wallet reverse direction. On practice, Codex's hook beat it. On the sealed days, it made almost as much as against a flat fee."

## 2:50–3:00 · On-chain finish

**On screen:** Sepolia: the CCA auction → `migrate()` → the v4 pool with the hook → the `Swap` event with `fee = 100000`.

**Say:** "Both hooks are real Uniswap v4 hooks, attached here to official launches: auction, migrate, swap. Seconds after launch, they charge the maximum. Two AIs wrote them, and you can see exactly how — and exactly where they fail."

---

### Checklist before recording

- [ ] The page is deployed to GitHub Pages and loads ENS live.
- [x] Final exam table filled in (no winner; 5 reference pools).
- [x] Both g6 hooks launched on Sepolia; txs in `sepolia_launches.jsonl`.
- [x] Diff of a stolen idea picked from the real generations (g4/codex → g5/claude, difflib 0.98).
- [ ] 1280×720 or larger, own voice, no AI narration.
