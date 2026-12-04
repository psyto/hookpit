"""hookpit の hook を Sepolia に配備する(ENS の addr(60) と、勝者の上場に使う)。

    python3 tools/deploy_hook.py <ContractName>        # contracts/out/<ContractName>.sol/<ContractName>.json の hook

constructor は (IPoolManager = Sepolia の PoolManager, authorized = LBPStrategy v3.3.0)。
権限ビット(beforeInitialize・afterInitialize・beforeSwap・afterSwap)に合うアドレスを CREATE2 の salt で探す。
ガスは Sepolia のノードの見積もり(cast send が eth_estimateGas を使う)。既に配備済みなら送らない。
鍵は環境変数 PRIVATE_KEY(画面に出さない)。
"""
import json, os, subprocess, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
import replay as R
from eth_abi import encode

RPC = os.environ.get("SEPOLIA_RPC", "https://ethereum-sepolia-rpc.publicnode.com")
POOL_MANAGER = "0xE03A1074c86CFeDd5C142C4F04F1a1536e203543"
LBP_STRATEGY = "0x95434E898Af471945Cab33D5064d2aC1A6Ba2000"


def deploy(name):
    art = json.load(open(os.path.join(HERE, "contracts", "out", f"{name}.sol", f"{name}.json")))
    init = bytes.fromhex(art["bytecode"]["object"][2:]) + encode(["address", "address"], [POOL_MANAGER, LBP_STRATEGY])
    salt, addr = R.mine_salt(init)
    code = subprocess.run(["cast", "code", addr, "--rpc-url", RPC], capture_output=True, text=True).stdout.strip()
    if code not in ("0x", ""):
        return addr, "already deployed"
    r = subprocess.run(["cast", "send", R.CREATE2, "0x" + (salt + init).hex(), "--rpc-url", RPC,
                        "--private-key", os.environ["PRIVATE_KEY"], "--json"], capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(r.stderr[-800:])
    rc = json.loads(r.stdout)
    if rc.get("status") not in ("0x1", 1, "1"):
        raise SystemExit(f"deploy tx failed: {rc.get('transactionHash')}")
    code = subprocess.run(["cast", "code", addr, "--rpc-url", RPC], capture_output=True, text=True).stdout.strip()
    if code in ("0x", ""):
        raise SystemExit("no code at the predicted address")
    return addr, rc["transactionHash"]


if __name__ == "__main__":
    addr, tx = deploy(sys.argv[1])
    print(json.dumps(dict(contract=sys.argv[1], address=addr, tx=tx)))
