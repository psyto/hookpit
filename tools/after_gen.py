"""1 世代が終わった後の手順をまとめて行う。

    python3 tools/after_gen.py <gen>

1. 記録(docs/generations・順位表・entries)をコミットして push
2. その世代の両 agent の最後の hook を Sepolia に配備(tools/deploy_hook.py)
3. ENS に g<gen>.<agent>.hookpit.eth を作る(hook のアドレス・点・巻き込み・親・sha256)
4. 淘汰: 第 gen-1 世代で負けた方の g<gen-1>.<agent> を刈る
5. site/data/fleet.json の名前の一覧を更新してコミット

鍵は ~/.testnet-keys/requester.key(画面に出さない)。SEPOLIA_RPC はここで固定する(シェルに別の値がある)。
"""
import json, os, subprocess, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARENA = os.path.expanduser("~/hookpit-arena")
RPC = "https://ethereum-sepolia-rpc.publicnode.com"
OPERATOR = "0x0ef0341aA0c9353A27E438b4C7ad795d01Bfbc30"
AGENTS = ("claude", "codex")


def sh(cmd, cwd=HERE, env=None, check=True):
    r = subprocess.run(cmd, cwd=cwd, env=env, shell=isinstance(cmd, str), capture_output=True, text=True)
    if check and r.returncode != 0:
        raise SystemExit(f"failed: {cmd if isinstance(cmd, str) else ' '.join(cmd)}\n{(r.stderr + r.stdout)[-1500:]}")
    return r.stdout


def git_commit(msg, paths):
    sh(["git", "add", "-A", *paths])
    if subprocess.run(["git", "diff", "--cached", "--quiet"], cwd=HERE).returncode == 0:
        return
    sh(["git", "-c", "user.name=psyto", "-c", "user.email=saito.hiroyuki@gmail.com", "commit", "-q", "-m",
        msg + "\n\nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"])
    sh(["git", "push", "-q"])


def result(agent, gen):
    return json.load(open(os.path.join(ARENA, agent, f"g{gen}", "final.result.json")))


def main(gen):
    pk = open(os.path.expanduser("~/.testnet-keys/requester.key")).read().strip()
    pk = pk if pk.startswith("0x") else "0x" + pk
    env = dict(os.environ, SEPOLIA_RPC=RPC, PRIVATE_KEY=pk, PK=pk, ENS_PARENT="hookpit", OPERATOR=OPERATOR)
    res = {a: result(a, gen) for a in AGENTS}
    sc = ", ".join(f"{a} {res[a]['avg_bp']:.2f} bp" if res[a].get("ok") else f"{a} disqualified" for a in AGENTS)
    git_commit(f"Generation {gen}: {sc}", ["docs/generations.md", f"docs/generations/g{gen}", "docs/agentic-markets/leaderboard.md",
                                            "contracts/entries-archive", "contracts/src/entries"])
    dep_path = os.path.join(HERE, "docs", "agentic-markets", "sepolia_hooks.jsonl")
    for a in AGENTS:
        r = res[a]
        if not r.get("ok"):
            continue
        name = f"H_{a}_g{gen}_{r['sha256'][:8]}"
        sh(["forge", "build", "--quiet", f"src/entries/{name}.sol"], cwd=os.path.join(HERE, "contracts"))
        out = sh(["python3", "tools/deploy_hook.py", name], env=env).strip()
        open(dep_path, "a").write(out + "\n")
        hook = json.loads(out)["address"]
        b = sum(p["burden_vol"] for p in r["pools"].values()) / len(r["pools"])
        genv = dict(env, STEP="gen", AGENT=a, GEN=str(gen), HOOK=hook, PRACTICE_BP=f"{r['avg_bp']:.2f}", BURDEN=f"{100 * b:.3f}%",
                    SHA="0x" + r["sha256"], PARENT_NAME=f"g{gen - 1}.{a}.hookpit.eth" if gen > 0 else "")
        sh(["forge", "script", "script/EnsFleet.s.sol", "--rpc-url", RPC, "--private-key", pk, "--broadcast", "--slow", "--skip-simulation"],
           cwd=os.path.join(HERE, "tools", "ens", "forge"), env=genv)
        print(f"g{gen}.{a}.hookpit.eth -> {hook} ({r['avg_bp']:.2f} bp)", flush=True)
    if gen >= 1:
        prev = {a: result(a, gen - 1) for a in AGENTS}
        loser = min(AGENTS, key=lambda a: prev[a]["avg_bp"] if prev[a].get("ok") else -1e9)
        penv = dict(env, STEP="prune", AGENT=loser, GEN=str(gen - 1))
        sh(["forge", "script", "script/EnsFleet.s.sol", "--rpc-url", RPC, "--private-key", pk, "--broadcast", "--slow", "--skip-simulation"],
           cwd=os.path.join(HERE, "tools", "ens", "forge"), env=penv)
        print(f"pruned g{gen - 1}.{loser}.hookpit.eth", flush=True)
    fp = os.path.join(HERE, "site", "data", "fleet.json")
    d = json.load(open(fp))
    d["names"] = ["hookpit.eth"] + sum(([f"{a}.hookpit.eth"] + [f"g{g}.{a}.hookpit.eth" for g in range(gen, -1, -1)] for a in AGENTS), [])
    json.dump(d, open(fp, "w"), indent=1)
    git_commit(f"ENS: g{gen} names on Sepolia hooks" + (f"; g{gen - 1} loser pruned" if gen >= 1 else ""),
               ["site/data/fleet.json", "docs/agentic-markets/sepolia_hooks.jsonl"])


if __name__ == "__main__":
    main(int(sys.argv[1]))
