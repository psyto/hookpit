"""最終試験の成り立ちを数える(仕様 §3.2 の「確かめること(12-03)」)。

直近 7 日の各日 D について、D 00:00〜12:00 UTC に Initialize され、最初の swap も同じ窓にある
Ethereum と Base の v4 プールのうち、§3.2 の条件を満たす件数を数える。案 A(仕様の下限)と案 B(下げた下限)の両方。

近似(数える目的なので、採点では使わない):
- USD 換算: ETH・WETH は実行時の Chainlink ETH/USD を全期間に使う。USDC は 1。
- 流動性: 1 時間後・6 時間後の直前の swap の L と sqrtPrice から、通貨側の仮想残高(全範囲とみなした量)を出す。
  集中した位置では実際より大きく出る。
"""
import json, sys, time, os, datetime as dt, argparse
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import rpc

PM = {"ethereum": "0x000000000004444c5dc75cB358380D2e3dE08A90", "base": "0x498581fF718922c3f8e6A244956aF099B2652b2b"}
INIT = "0xdd466e674ea557f56295e2d0218a125ea4b4f0f6f3307b95f85e6110838d6438"
SWAP = "0x40e9cecb9f5f1f1c5b9c97dec2917b7ee92e57ba5563708daca94dd84ad7112f"
ZERO = "0x0000000000000000000000000000000000000000"
CUR = {  # address -> (symbol, decimals)
    "ethereum": {ZERO: ("ETH", 18), "0xc02aaa39b223fe8d0a0e5c4f27ead9083c756cc2": ("WETH", 18), "0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48": ("USDC", 6)},
    "base": {ZERO: ("ETH", 18), "0x4200000000000000000000000000000000000006": ("WETH", 18), "0x833589fcd6edb6e08f4c7c32d4f71b54bda02913": ("USDC", 6)},
}
STEP = {"ethereum": 5000, "base": 1000}
PLANS = {"A": dict(liq=50_000, vol=250_000, senders=50), "B": dict(liq=20_000, vol=100_000, senders=30)}
MIN_SWAPS, MIN_SWAP_USD, TOP_SHARE = 200, 100, 0.30
OBS = 6 * 3600


def eth_usd():
    r = rpc.call("ethereum", "eth_call", [dict(to="0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419", data="0x50d25bcd"), "latest"])
    return int(r, 16) / 1e8


def block_ts(ch, n):
    return int(rpc.call(ch, "eth_getBlockByNumber", [hex(n), False])["timestamp"], 16)


def block_at(ch, ts, hi=None):
    """時刻 ts 以降の最初の block。"""
    hi = hi or rpc.bn(ch)
    lo = 1
    while lo < hi:
        m = (lo + hi) // 2
        if block_ts(ch, m) < ts:
            lo = m + 1
        else:
            hi = m
    return lo


def get_logs(ch, topics, frm, to):
    out, b, st = [], frm, STEP[ch]
    while b <= to:
        e = min(b + st - 1, to)
        try:
            r = rpc.call(ch, "eth_getLogs", [dict(address=PM[ch], topics=topics, fromBlock=hex(b), toBlock=hex(e))], tries=6)
        except RuntimeError:
            if st > 100:
                st //= 2
                continue
            raise
        out += r
        b = e + 1
    return out


def words(data):
    d = data[2:]
    return [d[i:i + 64] for i in range(0, len(d), 64)]


def s256(w):
    v = int(w, 16)
    return v - (1 << 256) if v >> 255 else v


MODE = "A"


def main(days=7, chains=("ethereum", "base"), only=None, out="data/exam_feasibility.json"):
    px = eth_usd()
    now = int(time.time())
    today = dt.datetime.now(dt.timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
    day_list = [today - dt.timedelta(days=k) for k in range(days, 0, -1)]
    res = {"eth_usd": px, "run_at": now, "plans": PLANS, "days": {}}
    for ch in chains:
        tip = rpc.bn(ch)
        for D in day_list:
            if only and f"{D:%m-%d}" not in only:
                continue
            d0 = int(D.timestamp())
            b0, b12, bend = block_at(ch, d0, tip), block_at(ch, d0 + 12 * 3600, tip), block_at(ch, d0 + 18 * 3600 + 300, tip)
            inits = get_logs(ch, [INIT], b0, b12 - 1)
            cands = {}
            for l in inits:
                c0, c1 = "0x" + l["topics"][2][26:], "0x" + l["topics"][3][26:]
                w = words(l["data"])
                fee, hooks = int(w[0], 16), "0x" + w[2][24:]
                if MODE == "C":
                    # 案 C: ReturnDelta の権限ビット(下位 4 ビット)を持つ hook だけ除く。動的手数料も可(実際の手数料は Swap に記録される)
                    if int(hooks, 16) & 0xF:
                        continue
                elif hooks != ZERO or fee not in (500, 3000, 10000):
                    continue
                k0, k1 = c0 in CUR[ch], c1 in CUR[ch]
                if k0 == k1:
                    continue
                cur, side = (c0, 0) if k0 else (c1, 1)
                tok = c1 if k0 else c0
                cands[l["topics"][1]] = dict(cur=cur, side=side, tok=tok, fee=fee, hooks=hooks, initBlock=int(l["blockNumber"], 16))
            print(f"{ch} {D:%m-%d}: inits {len(inits)}, hookless fixed-fee with currency {len(cands)}", flush=True)
            swaps = {}
            ids = list(cands)
            for s in range(0, len(ids), 50):
                for l in get_logs(ch, [SWAP, ids[s:s + 50]], b0, bend):
                    swaps.setdefault(l["topics"][1], []).append(l)
            pools = []
            for pid, c in cands.items():
                sw = sorted(swaps.get(pid, []), key=lambda l: (int(l["blockNumber"], 16), int(l["logIndex"], 16)))
                if len(sw) < MIN_SWAPS:
                    continue
                # 時刻: 最初の swap の block 時刻、以後は block 番号から近似せず取得(候補が少ないので個別に引く)
                t_first = block_ts(ch, int(sw[0]["blockNumber"], 16))
                if t_first >= d0 + 12 * 3600:
                    continue
                last_blk = block_at(ch, t_first + OBS, tip)
                sw = [l for l in sw if int(l["blockNumber"], 16) < last_blk]
                if len(sw) < MIN_SWAPS:
                    continue
                sym, dec = CUR[ch][c["cur"]]
                usd_per = 1.0 if sym == "USDC" else px
                rows = []
                for l in sw:
                    w = words(l["data"])
                    a = [s256(w[0]), s256(w[1])][c["side"]]
                    sp = int(w[2], 16) / 2 ** 96
                    L = int(w[3], 16)
                    virt = (L / sp if c["side"] == 0 else L * sp) / 10 ** dec * usd_per
                    rows.append(dict(blk=int(l["blockNumber"], 16), tx=l["transactionHash"], usd=abs(a) / 10 ** dec * usd_per, virt=virt))
                vol = sum(r["usd"] for r in rows)
                b1h = block_at(ch, t_first + 3600, tip)
                liq1 = next((r["virt"] for r in reversed(rows) if r["blk"] < b1h), 0)
                liq6 = rows[-1]["virt"]
                pools.append(dict(pid=pid, tok=c["tok"], cur=sym, fee=c["fee"], hooks=c.get("hooks"), n=len(rows), vol=vol, liq1h=liq1, liq6h=liq6, rows=rows))
            # 送り手は出来高の下限(案 B)を越えたプールだけ引く
            for p in pools:
                if p["vol"] < PLANS["B"]["vol"] or min(p["liq1h"], p["liq6h"]) < PLANS["B"]["liq"]:
                    continue
                txs = sorted({r["tx"] for r in p["rows"]})
                got = rpc.batch(ch, "eth_getTransactionByHash", [[h] for h in txs])
                frm = {h: (g or {}).get("from") for h, g in zip(txs, got)}
                by = {}
                for r in p["rows"]:
                    o = frm.get(r["tx"])
                    if o:
                        by.setdefault(o, [0.0, 0])
                        by[o][0] += r["usd"]
                        by[o][1] = max(by[o][1], r["usd"])
                p["senders100"] = sum(1 for v in by.values() if v[1] >= MIN_SWAP_USD)
                p["topShare"] = max((v[0] for v in by.values()), default=0) / p["vol"] if p["vol"] else 1
                p["originsMissing"] = sum(1 for h in txs if not frm.get(h))
            out = {}
            for plan, th in PLANS.items():
                ok = [p for p in pools if p["vol"] >= th["vol"] and min(p["liq1h"], p["liq6h"]) >= th["liq"]
                      and p.get("senders100", 0) >= th["senders"] and p.get("topShare", 1) <= TOP_SHARE]
                best = {}
                for p in ok:
                    if p["tok"] not in best or p["vol"] > best[p["tok"]]["vol"]:
                        best[p["tok"]] = p
                out[plan] = len(best)
            res["days"].setdefault(f"{D:%Y-%m-%d}", {})[ch] = dict(
                inits=len(inits), candidates=len(cands), over200=len(pools), qualified=out,
                pools=[{k: v for k, v in p.items() if k != "rows"} for p in pools])
            print(f"   >=200 swaps in 6h: {len(pools)}  qualified A={out['A']} B={out['B']}", flush=True)
    os.makedirs("data", exist_ok=True)
    json.dump(res, open(out, "w"), indent=1)
    print("\nday         A(eth+base)  B(eth+base)")
    for d, v in res["days"].items():
        a = sum(v[c]["qualified"]["A"] for c in v)
        b = sum(v[c]["qualified"]["B"] for c in v)
        print(f"{d}  {a:>4}         {b:>4}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", default="A")
    ap.add_argument("--chains", default="ethereum,base")
    ap.add_argument("--only", default="")
    ap.add_argument("--out", default="data/exam_feasibility.json")
    a = ap.parse_args()
    MODE = a.mode
    main(chains=tuple(a.chains.split(",")), only=set(a.only.split(",")) if a.only else None, out=a.out)
