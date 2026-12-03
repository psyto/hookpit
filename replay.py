"""hook を anvil の上で再生して、各 swap の手数料と来た/来ないを得る(仕様 §6)。

    python3 replay.py check            # 基準の hook を練習用 5 件で再生し、score.py の Python 版と照合する
    python3 replay.py bench            # 速さを測る(仕様 §6.4、合格 = 1 hook 20 分以下)

流れ: anvil を立てる → ReplayManager を配備 → hook を CREATE2 で権限ビットに合うアドレスに配備 →
launch(beforeInitialize/afterInitialize)→ 記録の block ごとに、元の tx ごとの replayTx を送って 1 block 掘る。
"""
import json, os, subprocess, sys, time, socket, urllib.request
from eth_abi import encode
from eth_utils import keccak, to_checksum_address

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import score as S

OUT = os.path.join(HERE, "contracts", "out")
CREATE2 = "0x4e59b44847b379578588920ca78fbf26c0b4956c"  # anvil に最初からある決定的な配備の契約
DEPLOYER = "0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266"   # anvil の既定の口座 0
# Hooks のビット: beforeInitialize 13, afterInitialize 12, beforeSwap 7, afterSwap 6
FLAGS = (1 << 13) | (1 << 12) | (1 << 7) | (1 << 6)
ALL_HOOK_MASK = (1 << 14) - 1
OUTER_BASE, OUTER_PER_SWAP = 1_000_000, 800_000


def sel(sig):
    return keccak(text=sig)[:4]


REC_T = "(address,bool,int256,int256,int256,uint160,int24,uint128,uint160,int24,uint128)"
LAB_T = "(int256,uint256)"
REPLAY_SEL = sel(f"replayTx(uint256,{REC_T}[],{LAB_T}[])")
SWAPPED_TOPIC = "0x" + keccak(text="Swapped(uint256,uint24,bool)").hex()
FAILED_TOPIC = "0x" + keccak(text="Failed(uint256,uint8)").hex()


class Anvil:
    def __init__(self, port=None):
        s = socket.socket(); s.bind(("127.0.0.1", 0)); self.port = port or s.getsockname()[1]; s.close()
        self.p = subprocess.Popen(["anvil", "--port", str(self.port), "--no-mining", "--order", "fifo",
                                   "--disable-block-gas-limit", "--disable-code-size-limit",
                                   "--block-base-fee-per-gas", "0", "--gas-price", "0", "--silent", "--prune-history",
                                   "--timestamp", str(S.REL_T0 - 100)],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.url = f"http://127.0.0.1:{self.port}"
        for _ in range(100):
            try:
                self.rpc("eth_chainId"); break
            except Exception:
                time.sleep(0.1)

    def rpc(self, m, params=None):
        body = json.dumps(dict(jsonrpc="2.0", id=1, method=m, params=params or [])).encode()
        r = json.load(urllib.request.urlopen(urllib.request.Request(self.url, data=body, headers={"content-type": "application/json"}), timeout=120))
        if "error" in r:
            raise RuntimeError(f"{m}: {r['error']}")
        return r["result"]

    def batch(self, calls):
        body = json.dumps([dict(jsonrpc="2.0", id=i, method=m, params=p) for i, (m, p) in enumerate(calls)]).encode()
        r = json.load(urllib.request.urlopen(urllib.request.Request(self.url, data=body, headers={"content-type": "application/json"}), timeout=600))
        r.sort(key=lambda x: x["id"])
        for x in r:
            if "error" in x:
                raise RuntimeError(f"{calls[x['id']][0]}: {x['error']}")
        return [x["result"] for x in r]

    def mine(self, ts=None):
        # 毎 block で base fee を 0 に戻す(block の gas 上限を外しているので、放っておくと上がり続ける)
        self.rpc("anvil_setNextBlockBaseFeePerGas", ["0x0"])
        if ts is not None:
            self.rpc("evm_setNextBlockTimestamp", [hex(ts)])
        self.rpc("evm_mine")

    def send_and_mine(self, frm, to, data, gas=30_000_000, ts=None):
        h = self.rpc("eth_sendTransaction", [dict(**{"from": frm}, to=to, data="0x" + data.hex(), gas=hex(gas), gasPrice="0x0")])
        self.mine(ts)
        rc = self.rpc("eth_getTransactionReceipt", [h])
        if rc["status"] != "0x1":
            raise RuntimeError(f"tx failed: {h}")
        return rc

    def close(self):
        self.p.terminate(); self.p.wait()


def artifact(name):
    j = json.load(open(os.path.join(OUT, f"{name}.sol", f"{name}.json")))
    return bytes.fromhex(j["bytecode"]["object"][2:])


def create2_addr(salt, initcode):
    return "0x" + keccak(b"\xff" + bytes.fromhex(CREATE2[2:]) + salt + keccak(initcode))[12:].hex()


def mine_salt(initcode):
    ih = keccak(initcode)
    pre = b"\xff" + bytes.fromhex(CREATE2[2:])
    for i in range(10_000_000):
        salt = i.to_bytes(32, "big")
        a = keccak(pre + salt + ih)[12:]
        if int.from_bytes(a[-2:], "big") & ALL_HOOK_MASK == FLAGS:
            return salt, "0x" + a.hex()
    raise RuntimeError("no salt")


def setup(av, hook_name, ctor_types=(), ctor_args=()):
    """ReplayManager と hook を配備して launch する。hook の constructor は (IPoolManager, address authorized, ...)。"""
    rc = av.send_and_mine(DEPLOYER, None, artifact("ReplayManager"), ts=S.REL_T0 - 50)
    rm = rc["contractAddress"]
    init = artifact(hook_name) + encode(["address", "address", *ctor_types], [rm, rm, *ctor_args])
    salt, addr = mine_salt(init)
    av.send_and_mine(DEPLOYER, CREATE2, salt + init, ts=S.REL_T0 - 40)
    if av.rpc("eth_getCode", [addr, "latest"]) in ("0x", ""):
        raise RuntimeError("hook deploy failed")
    av.send_and_mine(DEPLOYER, rm, sel("setHook(address)") + encode(["address"], [addr]), ts=S.REL_T0 - 30)
    return rm, addr


def replay(av, rm, fx, launch_sqrt, launch_tick):
    """fx = score.fixture() の列。launch は最初の swap の 1 秒前・1 block 前(仕様 §6.2 の相対時刻)。"""
    n = int(av.rpc("eth_blockNumber"), 16)
    if n < S.REL_BLOCK0 - 2:
        av.rpc("anvil_mine", [hex(S.REL_BLOCK0 - 2 - n), hex(0)])
    av.send_and_mine(DEPLOYER, rm, sel("launch(uint160,int24)") + encode(["uint160", "int24"], [launch_sqrt, launch_tick]), ts=S.REL_T0 - 1)
    fees = [None] * len(fx); came = [None] * len(fx); failed_at = None
    # 記録の block ごと → 元の tx ごとにまとめる
    i = 0; cur_block = int(av.rpc("eth_blockNumber"), 16)
    funded = set()
    nonce = {}
    while i < len(fx):
        b = fx[i]["n"]; j = i
        while j < len(fx) and fx[j]["n"] == b:
            j += 1
        if b != cur_block + 1:
            raise RuntimeError(f"scorer fault: block {b} does not follow {cur_block}")
        calls = []
        k = i
        while k < j:
            tx = fx[k]["tx"]; m = k
            while m < j and fx[m]["tx"] == tx:
                m += 1
            origin = to_checksum_address(fx[k]["origin"] or DEPLOYER)
            if origin not in funded:
                calls.append(("anvil_impersonateAccount", [origin]))
                calls.append(("anvil_setBalance", [origin, hex(10 ** 24)]))
                funded.add(origin)
                nonce[origin] = int(av.rpc("eth_getTransactionCount", [origin, "latest"]), 16)
            recs = [(r["router"], r["zeroForOne"], r["amountSpecified"], r["delta0"], r["delta1"],
                     r["pre_sqrt"], r["pre_tick"], r["pre_liq"], r["post_sqrt"], r["post_tick"], r["post_liq"]) for r in fx[k:m]]
            labs = [(r["E"], r["Nn"]) for r in fx[k:m]]
            data = REPLAY_SEL + encode(["uint256", f"{REC_T}[]", f"{LAB_T}[]"], [k, recs, labs])
            calls.append(("eth_sendTransaction", [dict(**{"from": origin}, to=rm, data="0x" + data.hex(), gas=hex(OUTER_BASE + OUTER_PER_SWAP * (m - k)), gasPrice="0x0", nonce=hex(nonce[origin]))]))
            nonce[origin] += 1
            k = m
        # 口座の用意は batch でよいが、tx は 1 件ずつ順に送る(batch だと anvil が並行に受け付け、block の中の順が変わる)
        prep = [c for c in calls if c[0] != "eth_sendTransaction"]
        if prep:
            av.batch(prep)
        hashes = [av.rpc("eth_sendTransaction", c[1]) for c in calls if c[0] == "eth_sendTransaction"]
        av.mine(fx[i]["t"])
        cur_block = int(av.rpc("eth_blockNumber"), 16)
        rcs = av.batch([("eth_getTransactionReceipt", [h]) for h in hashes])
        for pos, rc in enumerate(rcs):
            if rc is None or int(rc["blockNumber"], 16) != cur_block:
                raise RuntimeError("scorer fault: a replay tx did not land in its block")
            if int(rc["transactionIndex"], 16) != pos:
                raise RuntimeError(f"scorer fault: tx order in block {cur_block} differs from the record")
            if rc["status"] != "0x1":
                raise RuntimeError(f"scorer fault: replay tx reverted {rc['transactionHash']}")
            for lg in rc["logs"]:
                if lg["topics"][0] == SWAPPED_TOPIC:
                    seq = int(lg["topics"][1], 16)
                    d = bytes.fromhex(lg["data"][2:])
                    fees[seq] = int.from_bytes(d[:32], "big"); came[seq] = bool(int.from_bytes(d[32:64], "big"))
                elif lg["topics"][0] == FAILED_TOPIC and failed_at is None:
                    failed_at = int(lg["topics"][1], 16)
        if failed_at is not None:
            return dict(failed_at=failed_at, fees=fees, came=came)
        i = j
    return dict(failed_at=None, fees=fees, came=came)


def run_hook(name, fx, ctor_types=(), ctor_args=(), launch_sqrt=None):
    av = Anvil()
    try:
        rm, hook = setup(av, name, ctor_types, ctor_args)
        sp = launch_sqrt or fx[0]["pre_sqrt"]
        return replay(av, rm, fx, sp, S._tick(sp))
    finally:
        av.close()


# ---- 照合用: Solidity の基準と同じ規則の Python 版 ----
def py_decay_halving(f0, half, floor):
    launch = S.REL_T0 - 1
    def pol(r, st):
        h = (r["t"] - launch) // half
        f = 0 if h >= 24 else f0 >> h
        return max(f, floor)
    return pol


def py_flow():
    LO, HI, EXTRA = 3000, 20000, 5000
    def pol(r, st):
        f = LO
        last = st["s"].get("last", 0)
        sp = r["pre_sqrt"]
        if last:
            a = abs(sp - last)
            if a * 200 > last:
                f = HI
        n = st["t"].get("n", 0); st["t"]["n"] = n + 1
        if n > 0:
            f += EXTRA
        return f
    def obs(r, st, f):
        st["s"]["last"] = r["post_sqrt"]
    return pol, obs


def check(pools=None, hours=None):
    pools = pools or list(S.PRACTICE)
    cases = [
        ("FlatFee 1%", "FlatFee", ("uint24",), (10000,), S.flat(10000), None),
        ("DecayFee 5%/half 30m/floor 0.3%", "DecayFee", ("uint24", "uint256", "uint24"), (50000, 1800, 3000), py_decay_halving(50000, 1800, 3000), None),
        ("FlowFee (stateful + transient)", "FlowFee", (), (), *py_flow()),
    ]
    bad = 0
    for name in pools:
        fx = S.fixture(name, hours=hours or 24)
        for label, sol, ct, ca, pol, obs in cases:
            t = time.time()
            got = run_hook(sol, fx, ct, ca)
            dt = time.time() - t
            pf, pc = S.simulate(pol, fx, obs)
            if got["failed_at"] is not None:
                print(f"{name:8s} {label:32s} HOOK FAILED at {got['failed_at']}"); bad += 1; continue
            diff = sum(1 for a, b, c, d in zip(got["fees"], pf, got["came"], pc) if a != b or c != d)
            s_evm = S.score(fx, got["fees"], got["came"])["points_bp"]
            s_py = S.score(fx, pf, pc)["points_bp"]
            ok = diff == 0 and abs(s_evm - s_py) <= 0.01
            bad += not ok
            print(f"{name:8s} {label:32s} swaps {len(fx):>6}  mismatches {diff:>4}  evm {s_evm:8.2f}bp  py {s_py:8.2f}bp  {dt:6.1f}s  {'OK' if ok else 'DIFF'}", flush=True)
    return bad


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "check":
        sys.exit(1 if check(sys.argv[2:] or None) else 0)
    if cmd == "quick":
        sys.exit(1 if check(["wOCT"], hours=2) else 0)
