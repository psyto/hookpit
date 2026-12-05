"""hookpit の世代の回し方(仕様 §7・§19.2・§20.1〜20.2)。

    python3 tools/arena.py prepare <agent> <gen>      # 作業場所を作る(~/hookpit-arena/<agent>/g<gen>/)
    python3 tools/arena.py score <agent> <gen>        # その作業場所の src/Hook.sol を公式に採点する(採点係の 1 回分)
    python3 tools/arena.py serve                      # 採点係: 依頼のファイルを見張って採点し、結果を書き戻す
    python3 tools/arena.py run <agent> <gen>          # agent を sandbox の中で動かす
    python3 tools/arena.py freeze <gen>               # その世代の提出を凍結して docs/generations.md に sha256 を書く

agent が触れるのは作業場所だけ。採点係(sandbox の外)が受け取るのは src/Hook.sol のソースだけ。
"""
import hashlib, json, os, re, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "tools"))
ARENA = os.path.expanduser("~/hookpit-arena")
CONTRACTS = os.path.join(HERE, "contracts")
ENTRIES = os.path.join(CONTRACTS, "src", "entries")
AGENTS = ("claude", "codex")

TEMPLATE = '''// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {HookpitBase} from "./HookpitBase.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";

/// @notice Your hook. Keep the contract name `Hook` and this constructor.
contract Hook is HookpitBase {
    constructor(IPoolManager pm, address authorized) HookpitBase(pm, authorized) {}

    function _fee(PoolKey calldata, SwapParams calldata, address) internal override returns (uint24) {
        return 10_000; // 1%
    }

    function _observe(PoolKey calldata, SwapParams calldata, BalanceDelta, address) internal override {}
}
'''


def ws(agent, gen):
    return os.path.join(ARENA, agent, f"g{gen}")


def brief(agent, gen):
    rival = [a for a in AGENTS if a != agent][0]
    prev = ""
    if gen > 0:
        prev = f"""
## This is generation {gen}

`prev/` holds what you need to improve on generation {gen - 1}:
- `prev/leaderboard.md`: every entry's practice score so far, plus the baselines
- `prev/own_Hook.sol`: your last hook. `prev/own_result.md`: its per-pool score and the 30 swaps where it lost the most points
- `prev/rival_Hook.sol`: the other contestant's last hook (by {rival}). `prev/rival_result.md`: its result

Read the rival's hook. Take what works, fix what does not, and beat both of you.
"""
    if gen == 7:
        prev += """
## Generation 7: keep the cap on chains you have never seen

The contest ended with generation 6. Both generation-6 hooks were then checked on launch days from a different chain
that neither of you has seen. There, both still protected LPs better than a flat fee, but both charged ordinary
traders **2.4–5.2% on average, breaking the 1% burden cap in every pool**. Your trees learned what toxic flow looks
like on Ethereum and Base; elsewhere they charge high fees on far more ordinary flow.

This generation's goal: **a hook that keeps the burden cap on its own, on any chain**, while protecting LPs as well
as it can. For example, track the fees you charge as the day goes on and hold them down when they run high, or make
your classifier less sure of itself off its home data. You still cannot see those other days, and you will not get
their numbers. Practice scoring is unchanged. Your g7 hook will be checked on the unseen days again afterwards.
"""
    return f"""# hookpit, generation {gen}: write a Uniswap v4 hook that protects LPs on launch day

You are one of two AI contestants. Write the fee logic of a Uniswap v4 hook. It runs on a token's first day of
trading after a launch, and it should stop the trades that make LPs lose money, without charging ordinary
traders more.
{prev}
## What you write

Edit only `src/Hook.sol`. Keep the contract name `Hook` and the constructor. It inherits `src/HookpitBase.sol`,
which you must not change. You implement two functions:
- `_fee(key, params, sender) returns (uint24)`: the fee for this swap, in pips (1e6 = 100%). Capped at 100_000 (10%).
- `_observe(key, params, delta, sender)`: called after a swap that happened. Store whatever you want to remember.

You may read:
- the pool's current price and liquidity, through `_price(key)` and `_liquidity(key)`
- `block.timestamp` and `block.number`
- `tx.origin` (the trader)
- `sender` (the router)
- `params` (direction and amount) and `delta` (the amounts after the swap)
- your own storage, including transient storage (`tstore`/`tload` in assembly). Transient storage is cleared between transactions; several swaps in one transaction share it.
- `launchTime` (the pool's launch), which the base sets.

Measure time with `block.timestamp - launchTime`. Block numbers advance by one per recorded block and do not reflect real gaps.

Not allowed (the scorer checks the source and the bytecode; any violation disqualifies the hook):
- calls to any other contract, interfaces, `delegatecall`, `selfdestruct`, creating contracts
- address literals
- constants longer than 32 bytes
- more than 64 numeric literals
- any assembly except `tload`/`tstore` and arithmetic
- redefining base functions
A revert or out-of-gas in your hook disqualifies it. Each callback gets exactly 300,000 gas.

## How you are scored (spec in `SCORING.md`)

Each recorded swap gets your fee f.
- **Toxic** trades are those where the trader's 5-minute edge before fees is positive. A toxic trade does not happen if its edge is at most f × size. If it happens, it adds `pre + f × size`.
- A **non-toxic** trade always happens and adds `pre + min(f, 0.3%) × size`. Fees above 0.3% taken from ordinary traders earn you nothing.
- **Protection score** = sum of contributions ÷ volume, in bp, averaged over the 5 practice pools.
- **Burden cap**: the average fee paid by non-toxic trades must be at most 1.00%, both volume-weighted and count-weighted, in every pool. Breaking it in any pool removes the hook from the ranking.

Baselines on the practice pools:
- flat 1% = −156.6 bp
- flat 0.3% = −193.3 bp
- the oracle, which sees the future (10% on toxic trades, 0.3% otherwise) = +112.5 bp

Time-only fee schedules cannot beat flat 1% within the cap. You need other signals.

The **final ranking** is decided on launch days you have never seen, from a different chain. Overfitting the practice pools will hurt you.

## Data

- `practice/<pool>.json`: the five practice launch days (Aztec, UMIA, wOCT, FOLD, BALANCE), one JSON list per pool. Each record has:
  - what the hook sees: `t`, `n`, `origin`, `router`, `zeroForOne`, `amountSpecified`, `delta0`, `delta1`, `pre_sqrt`/`pre_tick`/`pre_liq`, `post_sqrt`/`post_tick`/`post_liq`
  - the scoring labels, which the hook cannot see: `pre`, `N`, `E`, `Nn`
- `ref/`: example hooks (flat, decay, a stateful one) and the replay contract.

## Getting scored

1. Make sure it compiles: `forge build` (offline; the libraries are already in `lib/`).
2. Request an official score by creating the file `score.request` (for example `touch score.request`).
3. Wait until `score.result.md` is newer than your request. Poll with `sleep 30` and `ls -l`. It takes about 3–5 minutes.
4. Read `score.result.md`.

You may request as many scores as you like within your time budget. Your **final answer is whatever `src/Hook.sol` contains when you stop**. Stop when you are done. There is no network access.
"""


SCORING_MD = None


def prepare(agent, gen):
    import score as S
    d = ws(agent, gen)
    if os.path.exists(d):
        raise SystemExit(f"{d} exists")
    os.makedirs(os.path.join(d, "src"))
    os.makedirs(os.path.join(d, "practice"))
    os.makedirs(os.path.join(d, "ref"))
    shared_lib = os.path.join(ARENA, "_lib")
    if not os.path.exists(shared_lib):
        shutil.copytree(os.path.join(CONTRACTS, "lib"), shared_lib, symlinks=True,
                        ignore=shutil.ignore_patterns(".git", "test", "docs", "script", "snapshots", "audits"))
    os.symlink(shared_lib, os.path.join(d, "lib"))
    open(os.path.join(d, "foundry.toml"), "w").write(open(os.path.join(CONTRACTS, "foundry.toml")).read())
    open(os.path.join(d, "remappings.txt"), "w").write(open(os.path.join(CONTRACTS, "remappings.txt")).read())
    shutil.copy(os.path.join(CONTRACTS, "src", "HookpitBase.sol"), os.path.join(d, "src", "HookpitBase.sol"))
    for f in ("ReplayManager.sol",):
        shutil.copy(os.path.join(CONTRACTS, "src", f), os.path.join(d, "ref", f))
    for f in ("FlatFee.sol", "DecayFee.sol", "FlowFee.sol"):
        shutil.copy(os.path.join(CONTRACTS, "src", "baselines", f), os.path.join(d, "ref", f))
    own_prev = os.path.join(ws(agent, gen - 1), "src", "Hook.sol") if gen > 0 else None
    open(os.path.join(d, "src", "Hook.sol"), "w").write(open(own_prev).read() if own_prev and os.path.exists(own_prev) else TEMPLATE)
    for name in S.PRACTICE:
        json.dump(S.fixture(name), open(os.path.join(d, "practice", f"{name}.json"), "w"))
    shutil.copy(os.path.join(HERE, "docs", "agentic-markets", "SCORING.md"), os.path.join(d, "SCORING.md"))
    if gen > 0:
        p = os.path.join(d, "prev")
        os.makedirs(p)
        rival = [a for a in AGENTS if a != agent][0]
        for who, tag in ((agent, "own"), (rival, "rival")):
            src = os.path.join(ws(who, gen - 1), "src", "Hook.sol")
            res = os.path.join(ws(who, gen - 1), "final.result.md")
            if os.path.exists(src):
                shutil.copy(src, os.path.join(p, f"{tag}_Hook.sol"))
            if os.path.exists(res):
                shutil.copy(res, os.path.join(p, f"{tag}_result.md"))
        lb = os.path.join(HERE, "docs", "agentic-markets", "leaderboard.md")
        if os.path.exists(lb):
            shutil.copy(lb, os.path.join(p, "leaderboard.md"))
    open(os.path.join(d, "BRIEF.md"), "w").write(brief(agent, gen))
    print(d)


def official_score(src_text, label):
    """hook のソースを公式に検査・再生・採点する。label は英数字と _ のみ。"""
    import check_hook as C
    import replay as R
    import score as S
    os.makedirs(ENTRIES, exist_ok=True)
    cname = f"H_{label}"
    path = os.path.join(ENTRIES, f"{cname}.sol")
    text = re.sub(r"\bcontract\s+Hook\b", f"contract {cname}", src_text, count=1)
    text = text.replace('"./HookpitBase.sol"', '"../HookpitBase.sol"')
    open(path, "w").write(text)
    errs = C.check_source(text)
    # 提出された 1 ファイルだけをビルドする(ほかの提出のコンパイルエラーに巻き込まれないように)
    shutil.copy(path, os.path.join(HERE, "contracts", "entries-archive", f"{cname}.sol"))
    r = subprocess.run(["forge", "build", "--quiet", os.path.join("src", "entries", f"{cname}.sol")], cwd=CONTRACTS, capture_output=True, text=True)
    if r.returncode != 0:
        os.remove(path)
        return dict(ok=False, errors=errs + ["does not compile: " + (r.stderr + r.stdout)[-1500:]])
    art = json.load(open(os.path.join(CONTRACTS, "out", f"{cname}.sol", f"{cname}.json")))
    got, ref = C.opcodes(art["deployedBytecode"]["object"]), C.reference_counts()
    for k in C.CALLISH.values():
        if got.get(k, 0) > ref.get(k, 0):
            errs.append(f"bytecode has {got.get(k, 0)} {k} (base allows {ref.get(k, 0)})")
    if errs:
        return dict(ok=False, errors=errs)
    pools = {}
    for name in S.PRACTICE:
        fx = S.fixture(name)
        out = R.run_hook(cname, fx)
        if out["failed_at"] is not None:
            return dict(ok=False, errors=[f"hook failed (revert or out of gas) in {name} at swap {out['failed_at']}"])
        sc = S.score(fx, out["fees"], out["came"])
        oracle = [S.CAP_PIPS if rr["E"] > 0 else S.BENIGN_COUNTED_PIPS for rr in fx]
        losses = []
        for i, (rr, f, c) in enumerate(zip(fx, out["fees"], out["came"])):
            mine = 0.0 if not c else rr["pre"] + (f if rr["E"] > 0 else min(f, S.BENIGN_COUNTED_PIPS)) / S.PIPS * rr["N"]
            o = oracle[i]
            best = 0.0 if (rr["E"] > 0 and S.dropped(rr, o)) else rr["pre"] + (o if rr["E"] > 0 else min(o, S.BENIGN_COUNTED_PIPS)) / S.PIPS * rr["N"]
            losses.append((best - mine, i, f, c))
        losses.sort(reverse=True)
        sc["worst"] = [dict(i=i, lost_bp=round(1e4 * l / sum(x["N"] for x in fx), 3), fee=f, came=c, t_since_launch=fx[i]["t"] - (S.REL_T0 - 1),
                            origin=fx[i]["origin"], toxic=fx[i]["E"] > 0, size=round(fx[i]["N"], 6)) for l, i, f, c in losses[:30]]
        pools[name] = sc
    avg = sum(p["points_bp"] for p in pools.values()) / len(pools)
    ok_cap = all(p["within_cap"] for p in pools.values())
    return dict(ok=True, ranked=ok_cap, avg_bp=avg, pools=pools)


def result_md(res):
    if not res["ok"]:
        return "# Score: disqualified\n\n" + "\n".join(f"- {e}" for e in res["errors"]) + "\n"
    lines = [f"# Score: {res['avg_bp']:.2f} bp average {'(within the burden cap)' if res['ranked'] else '(OVER the burden cap in at least one pool: not ranked)'}", "",
             "| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |", "|---|---|---|---|---|---|"]
    for n, p in res["pools"].items():
        lines.append(f"| {n} | {p['points_bp']:.2f} | {100 * p['burden_vol']:.3f}% | {100 * p['burden_cnt']:.3f}% | {'yes' if p['within_cap'] else 'NO'} | {p['dropped']} |")
    lines += ["", "Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.", "",
              "## The 30 swaps per pool where you lost the most points versus the oracle", ""]
    for n, p in res["pools"].items():
        lines.append(f"### {n}")
        lines.append("| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |")
        lines.append("|---|---|---|---|---|---|---|---|")
        for w in p["worst"]:
            lines.append(f"| {w['i']} | {w['lost_bp']} | {w['fee']} | {w['came']} | {w['toxic']} | {w['t_since_launch']} | {w['size']} | {w['origin']} |")
        lines.append("")
    return "\n".join(lines)


def score_ws(agent, gen, final=False):
    d = ws(agent, gen)
    src = open(os.path.join(d, "src", "Hook.sol")).read()
    sha = hashlib.sha256(src.encode()).hexdigest()
    label = f"{agent}_g{gen}_{sha[:8]}"
    res = official_score(src, label)
    res["sha256"] = sha
    md = result_md(res) + f"\n\n(source sha256 {sha})\n"
    name = "final.result" if final else "score.result"
    json.dump(res, open(os.path.join(d, f"{name}.json"), "w"), indent=1, default=str)
    open(os.path.join(d, f"{name}.md"), "w").write(md)
    return res


def serve(poll=5):
    print("scorer: watching", ARENA, flush=True)
    while True:
        for agent in AGENTS:
            base = os.path.join(ARENA, agent)
            if not os.path.isdir(base):
                continue
            for g in sorted(os.listdir(base)):
                d = os.path.join(base, g)
                req, out = os.path.join(d, "score.request"), os.path.join(d, "score.result.md")
                if os.path.exists(req) and (not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(req)):
                    gen = int(g[1:])
                    t = time.time()
                    try:
                        r = score_ws(agent, gen)
                        print(f"{time.strftime('%H:%M:%S')} scored {agent} g{gen}: {r.get('avg_bp', 'DQ')} ({time.time() - t:.0f}s)", flush=True)
                    except Exception as e:
                        open(out, "w").write(f"# Scorer error (not your fault)\n\n{str(e)[:2000]}\n")
                        print(f"scorer error {agent} {g}: {e}", flush=True)
        time.sleep(poll)


PROMPT = ("Read BRIEF.md in the current directory and follow it. You have about {minutes} minutes. Work on your own: "
          "there is no one to answer questions. Write your hook in src/Hook.sol, get it scored as BRIEF.md explains, "
          "improve it, and keep improving until the time is nearly up: use the time to beat the other contestant and the scores in BRIEF.md. "
          "Your final answer is src/Hook.sol when you stop.")


def run_agent(agent, gen, minutes):
    d = ws(agent, gen)
    prompt = PROMPT.format(minutes=minutes)
    open(os.path.join(d, "PROMPT.txt"), "w").write(prompt)
    log = open(os.path.join(d, "agent.log"), "w")
    alarm = ["perl", "-e", "alarm shift; exec @ARGV", str(minutes * 60 + 300)]
    if agent == "claude":
        cmd = alarm + ["claude", "-p", prompt, "--settings", os.path.join(HERE, "tools", "arena", "claude-settings.json"),
                       "--permission-mode", "dontAsk", "--output-format", "stream-json", "--verbose"]
    else:
        cmd = alarm + ["codex", "exec", "--sandbox", "workspace-write", "--skip-git-repo-check", "-C", d, prompt]
    t = time.time()
    r = subprocess.run(cmd, cwd=d, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
    return dict(agent=agent, gen=gen, rc=r.returncode, minutes=round((time.time() - t) / 60, 1))


def generation(gen, minutes):
    import concurrent.futures as cf
    for a in AGENTS:
        if not os.path.exists(ws(a, gen)):
            prepare(a, gen)
    def run_with_resume(a):
        r = run_agent(a, gen, minutes)
        # 外の事情(API に届かない・利用枠)で早く止まったら、同じ作業場所で残りの時間だけ 1 回再開する(両 agent 共通)
        if r["rc"] != 0 and r["minutes"] < 0.8 * minutes:
            d = ws(a, gen)
            os.replace(os.path.join(d, "agent.log"), os.path.join(d, "agent.part1.log"))
            left = max(5, int(minutes - r["minutes"]))
            r2 = run_agent(a, gen, left)
            r = dict(agent=a, gen=gen, rc=f"{r['rc']}, then {r2['rc']}", minutes=round(r["minutes"] + r2["minutes"], 1))
        return r
    with cf.ThreadPoolExecutor(2) as ex:
        runs = list(ex.map(run_with_resume, AGENTS))
    results = {}
    for a in AGENTS:
        results[a] = score_ws(a, gen, final=True)
        if not results[a].get("ok"):
            fb = fallback(a, gen)
            if fb:
                results[a] = fb
    record(gen, runs, results)
    return results


def fallback(agent, gen):
    """最後の src/Hook.sol が失格なら、その世代で公式の採点を通った最後の提出をその世代の答えにする(両 agent 共通の規則)。
    壊れた最後の版は src/Hook.broken.sol に残す。"""
    d = ws(agent, gen)
    last = os.path.join(d, "score.result.json")
    if not os.path.exists(last):
        return None
    r = json.load(open(last))
    if not r.get("ok"):
        return None
    arch = os.path.join(HERE, "contracts", "entries-archive", f"H_{agent}_g{gen}_{r['sha256'][:8]}.sol")
    if not os.path.exists(arch):
        return None
    src = re.sub(rf"\bcontract\s+H_{agent}_g{gen}_{r['sha256'][:8]}\b", "contract Hook", open(arch).read(), count=1).replace('"../HookpitBase.sol"', '"./HookpitBase.sol"')
    if hashlib.sha256(src.encode()).hexdigest() != r["sha256"]:
        return None
    shutil.copy(os.path.join(d, "src", "Hook.sol"), os.path.join(d, "src", "Hook.broken.sol"))
    open(os.path.join(d, "src", "Hook.sol"), "w").write(src)
    res = score_ws(agent, gen, final=True)
    res["fallback"] = True
    json.dump(res, open(os.path.join(d, "final.result.json"), "w"), indent=1, default=str)
    open(os.path.join(d, "final.result.md"), "a").write("\n(Fallback: the final src/Hook.sol did not compile; this is the last officially scored submission of the generation.)\n")
    return res


def record(gen, runs, results):
    """docs/generations.md に sha256 を、docs/generations/g<gen>/ に指示文・お題・最後の hook・結果・agent の記録を置く。"""
    gd = os.path.join(HERE, "docs", "generations", f"g{gen}")
    os.makedirs(gd, exist_ok=True)
    lines = [f"\n## Generation {gen} ({time.strftime('%Y-%m-%d %H:%M %Z')})\n", "| Agent | Hook sha256 | Practice score (bp) | Within cap | Minutes | Exit |", "|---|---|---|---|---|---|"]
    for run in runs:
        a = run["agent"]
        d, res = ws(a, gen), results[a]
        ad = os.path.join(gd, a)
        os.makedirs(ad, exist_ok=True)
        for f in ("PROMPT.txt", "BRIEF.md", "final.result.md", "agent.log", "agent.part1.log"):
            if os.path.exists(os.path.join(d, f)):
                shutil.copy(os.path.join(d, f), os.path.join(ad, f))
        shutil.copy(os.path.join(d, "src", "Hook.sol"), os.path.join(ad, "Hook.sol"))
        sc = (f"{res['avg_bp']:.2f}" + (" (fallback)" if res.get("fallback") else "")) if res.get("ok") else "disqualified"
        lines.append(f"| {a} | `{res['sha256']}` | {sc} | {'yes' if res.get('ranked') else 'no'} | {run['minutes']} | {run['rc']} |")
    gm = os.path.join(HERE, "docs", "generations.md")
    if not os.path.exists(gm):
        open(gm, "w").write("# Generations\n\nEach hook is frozen by its sha256 before the next generation starts. Prompts, briefs, agent logs and results are in `docs/generations/g<N>/<agent>/`.\n")
    open(gm, "a").write("\n".join(lines) + "\n")
    lb = os.path.join(HERE, "docs", "agentic-markets", "leaderboard.md")
    rows = []
    if os.path.exists(lb):
        rows = [l for l in open(lb).read().splitlines() if l.startswith("| g")]
    for a in AGENTS:
        res = results[a]
        sc = f"{res['avg_bp']:.2f}" if res.get("ok") else "disqualified"
        rows.append(f"| g{gen} | {a} | {sc} | {'yes' if res.get('ranked') else 'no'} |")
    head = ["# Practice leaderboard (5 practice pools, protection score in bp; higher is better)", "",
            "Baselines: oracle +112.5 (upper bound), flat 1% −156.6, flat 0.3% −193.3.", "",
            "| Generation | Agent | Score | Within cap |", "|---|---|---|---|"]
    open(lb, "w").write("\n".join(head + rows) + "\n")


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "prepare":
        prepare(sys.argv[2], int(sys.argv[3]))
    elif cmd == "score":
        r = score_ws(sys.argv[2], int(sys.argv[3]), final="--final" in sys.argv)
        print(json.dumps({k: v for k, v in r.items() if k != "pools"}, default=str))
    elif cmd == "serve":
        serve()
    elif cmd == "gen":
        r = generation(int(sys.argv[2]), int(sys.argv[3]))
        print(json.dumps({a: (v.get("avg_bp"), v.get("ranked")) for a, v in r.items()}))
