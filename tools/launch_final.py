"""第 6 世代の hook を、Uniswap の公式の上場(CCA → LBPStrategy.migrate → v4)に付けて Sepolia で動かす。

    python3 tools/launch_final.py codex claude     # 書いた順に 1 件ずつ

最終試験は勝者なし(§20.1)なので、両方の第 6 世代の hook をそれぞれ上場する。鍵は ~/.testnet-keys/requester.key(画面に出さない)。
結果は docs/agentic-markets/sepolia_launches.jsonl に足す。
"""
import json, os, re, subprocess, sys, time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RPC = "https://ethereum-sepolia-rpc.publicnode.com"
POOL_MANAGER = "0xE03A1074c86CFeDd5C142C4F04F1a1536e203543".lower()
SWAP_TOPIC = None


def sh(args, env, cwd):
    r = subprocess.run(args, cwd=cwd, env=env, capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(f"failed: {' '.join(args[:6])}…\n{(r.stdout + r.stderr)[-2000:]}")
    return r.stdout


def block():
    return int(subprocess.run(["cast", "block-number", "--rpc-url", RPC], capture_output=True, text=True).stdout.strip())


def wait_block(n):
    while block() < n:
        time.sleep(6)


def forge(sig, env):
    return sh(["forge", "script", "script/LaunchSepolia.s.sol:LaunchSepolia", "--sig", sig, "--rpc-url", RPC,
               "--private-key", env["PK"], "--broadcast", "--slow", "--skip-simulation"], env, os.path.join(HERE, "contracts"))


def hashes(out):
    """forge が保存した tx の記録(「Transactions saved to: …」)から tx の hash を順に返す。"""
    m = re.search(r"Transactions saved to: (\S+)", out)
    if not m:
        raise SystemExit("no broadcast file in forge output:\n" + out[-1500:])
    return [t["hash"] for t in json.load(open(m.group(1)))["transactions"]]


def hook_of(agent):
    for line in open(os.path.join(HERE, "docs", "agentic-markets", "sepolia_hooks.jsonl")):
        d = json.loads(line)
        if d.get("contract", "").startswith(f"H_{agent}_g6_"):
            addr = d["address"]
    return addr


def swap_fee(tx):
    topic = subprocess.run(["cast", "keccak", "Swap(bytes32,address,int128,int128,uint160,uint128,int24,uint24)"], capture_output=True, text=True).stdout.strip()
    rc = json.loads(subprocess.run(["cast", "receipt", tx, "--json", "--rpc-url", RPC], capture_output=True, text=True).stdout)
    for lg in rc["logs"]:
        if lg["address"].lower() == POOL_MANAGER and lg["topics"][0] == topic:
            d = bytes.fromhex(lg["data"][2:])
            return int.from_bytes(d[-32:], "big")
    return None


def launch(agent):
    pk = open(os.path.expanduser("~/.testnet-keys/requester.key")).read().strip()
    pk = pk if pk.startswith("0x") else "0x" + pk
    hook = hook_of(agent)
    symbol = f"HP{agent.upper()[:2]}6"
    env = dict(os.environ, PK=pk, HOOK=hook, SYMBOL=symbol)
    if os.environ.get("CONTINUE_LAUNCH_TX"):   # 上場は済んでいて、その後から続ける
        out = open(os.environ["CONTINUE_LOG"]).read()
        launch_tx = os.environ["CONTINUE_LAUNCH_TX"]
    else:
        out = forge("launch()", env)
        launch_tx = hashes(out)[-1]
    v = {k: re.search(rf"{k}\s+(\S+)", out).group(1) for k in ("token", "AUCTION \\(CCA\\)", "startBlock", "endBlock", "migrationBlock")}
    auction = v["AUCTION \\(CCA\\)"]
    rec = dict(agent=agent, hook=hook, symbol=symbol, token=v["token"], auction=auction, launch_tx=launch_tx)
    print(agent, "launched", rec, flush=True)
    wait_block(int(v["startBlock"]))
    env["AUCTION"] = auction
    rec["bid_txs"] = []
    for _ in range(2):
        rec["bid_txs"].append(hashes(forge("bid()", env))[-1])
    wait_block(int(v["migrationBlock"]))
    rec["migrate_tx"] = hashes(forge("migrate()", env))[-1]
    rec["swap_tx"] = hashes(forge("swap()", env))[-1]
    rec["swap_fee_pips"] = swap_fee(rec["swap_tx"])
    rec["at"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    open(os.path.join(HERE, "docs", "agentic-markets", "sepolia_launches.jsonl"), "a").write(json.dumps(rec) + "\n")
    print(agent, "done", rec, flush=True)


if __name__ == "__main__":
    for a in sys.argv[1:]:
        launch(a)
