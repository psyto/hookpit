"""上場初日 24 時間の swap を、別の手数料の決め方で再生し、LP の 5 分 markout を比べる。
流れの扱いは 2 通り: M1 = 流れは変わらない / M2 = 5 分で得をする取引(LP が損)は、得が手数料以下なら来ない。損をする側の取引はそのまま来る。
どちらも、取引が消えたことでその後の価格が変わる影響は入れていない。"""
import json, glob, math

MAIN = {"Aztec": "ethereum_0xce2899b1", "UMIA": "base_0xbc6683f3", "wOCT": "ethereum_0x5eb459d3",
        "FOLD": "ethereum_0x909e4a02", "BALANCE": "ethereum_0xd262227c"}
LP = {e["poolId"][:10]: e for e in json.load(open("data/lp_all.json"))}

def load(key):
    sw = json.load(open(glob.glob(f"data/swaps_{key}.json")[0]))
    sw.sort(key=lambda s: (s["n"], s["i"]))
    t0 = sw[0]["t"]
    return [s for s in sw if s["t"] - t0 <= 86400 and s.get("m5") is not None], t0

def flat(f): return lambda s, ctx: f
def decay(f0, tau, floor=0.003): return lambda s, ctx: max(floor, f0 * math.exp(-(s["t"] - ctx["t0"]) / tau))
def momentum(hi=0.03, lo=0.003, thr=0.6, win=300, minn=3):
    # 直近 5 分の流れが一方向(正味/総量 > thr)のとき、同じ向きの取引だけ高い手数料
    def f(s, ctx):
        rec = [r for r in ctx["hist"] if s["t"] - r[0] <= win]
        if len(rec) < minn: return lo
        tot = sum(abs(r[1]) for r in rec); net = sum(r[1] for r in rec)
        d = 1 if s["uc"] < 0 else -1   # uc<0 = 通貨を払う=トークンを買う
        return hi if tot and abs(net) / tot > thr and (net > 0) == (d > 0) else lo
    return f

POL = {"実際": None, "一律0.3%": flat(0.003), "一律1%": flat(0.01), "一律3%": flat(0.03),
       "5%から1時間で減衰": decay(0.05, 3600), "5%から4時間で減衰": decay(0.05, 4 * 3600),
       "流れの向きで3%": momentum()}

out = {}
for name, key in MAIN.items():
    sw, t0 = load(key); usd = LP[key.split("_")[1][:10]]["usdper"]
    res = {}
    for pn, pol in POL.items():
        ctx = {"t0": t0, "hist": []}; m1 = m2 = fee2 = vol2 = 0.0; drop = 0; noise_fee = 0.0
        for s in sw:
            N = abs(s["uc"]); pre = s["m5"] - s["feeRev"]
            f = s["fee"] if pol is None else pol(s, ctx)
            ctx["hist"].append((s["t"], N if s["uc"] < 0 else -N))
            m1 += pre + f * N
            edge = -pre   # 取引者の 5 分の得(手数料前)
            if edge > 0 and edge <= f * N: drop += 1; continue
            m2 += pre + f * N; fee2 += f * N; vol2 += N
            if edge <= 0: noise_fee += f * N
        res[pn] = dict(M1_usd=round(m1 * usd), M2_usd=round(m2 * usd), dropped=drop, n=len(sw),
                       M2_vol_usd=round(vol2 * usd), noise_fee_usd=round(noise_fee * usd))
    out[name] = res
json.dump(out, open("data/replay_policies.json", "w"), ensure_ascii=False, indent=1)
for name, res in out.items():
    print(f"\n{name} (n={res['実際']['n']})")
    for pn, r in res.items():
        print(f"  {pn:14s} M1 {r['M1_usd']:>10,}  M2 {r['M2_usd']:>10,}  消えた {r['dropped']:>5}  残り出来高 {r['M2_vol_usd']:>11,}  損側の手数料 {r['noise_fee_usd']:>9,}")
tot = {pn: (sum(out[k][pn]["M1_usd"] for k in out), sum(out[k][pn]["M2_usd"] for k in out)) for pn in POL}
print("\n合計"); [print(f"  {pn:14s} M1 {a:>10,}  M2 {b:>10,}") for pn, (a, b) in tot.items()]
