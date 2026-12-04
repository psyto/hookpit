"""live demo のページ用のデータを書き出す(site/data/practice.json)。

    python3 tools/export_demo.py            # 練習用 5 件で、基準と各世代の最後の hook を再生して書き出す

各 hook × 各プールについて、1 件ずつの手数料と来た/来ないを公式の再生(replay.run_hook)で得て、
守りの点の累積(bp)を時間に沿って間引いて持つ。値段は swap 後の値段(通貨/トークン)。
"""
import glob, json, os, sys, math

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
import score as S
import replay as R

ARENA = os.path.expanduser("~/hookpit-arena")
OUT = os.path.join(HERE, "site", "data")
POINTS = 400


def contributions(fx, fees, came):
    out = []
    for r, f, c in zip(fx, fees, came):
        if r["E"] > 0:
            out.append(0.0 if not c else r["pre"] + f / S.PIPS * r["N"])
        else:
            out.append(r["pre"] + min(f, S.BENIGN_COUNTED_PIPS) / S.PIPS * r["N"])
    return out


def series(fx, contrib):
    tot = sum(r["N"] for r in fx)
    acc, pts = 0.0, []
    step = max(1, len(fx) // POINTS)
    for i, (r, c) in enumerate(zip(fx, contrib)):
        acc += c
        if i % step == 0 or i == len(fx) - 1:
            pts.append([r["t"] - (S.REL_T0 - 1), round(1e4 * acc / tot, 2)])
    return pts


def final_hooks():
    """docs/generations/g*/<agent>/ の最後の hook と、それに対応する entries の契約の名前。"""
    out = []
    gdirs = [p for p in glob.glob(os.path.join(HERE, "docs", "generations", "g*")) if os.path.basename(p)[1:].isdigit()]
    for gdir in sorted(gdirs, key=lambda p: int(os.path.basename(p)[1:])):
        gen = int(os.path.basename(gdir)[1:])
        for agent in ("claude", "codex"):
            res = os.path.join(ARENA, agent, f"g{gen}", "final.result.json")
            if not os.path.exists(res):
                continue
            r = json.load(open(res))
            if not r.get("ok"):
                continue
            label = f"{agent}_g{gen}_{r['sha256'][:8]}"
            out.append(dict(id=f"{agent}-g{gen}", agent=agent, gen=gen, contract=f"H_{label}", sha256=r["sha256"],
                            practice_bp=r["avg_bp"], ranked=r["ranked"]))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    hooks = final_hooks()
    data = dict(pools={}, hooks=[dict(id="flat-1%", agent="baseline", gen=None), dict(id="oracle", agent="baseline", gen=None)] + hooks)
    for name in S.PRACTICE:
        fx = S.fixture(name)
        meta = S.meta_from_records(*S.PRACTICE[name]["key"].split("_"))
        pool = dict(swaps=len(fx), price=[], lines={}, burden={})
        step = max(1, len(fx) // POINTS)
        for i, r in enumerate(fx):
            if i % step == 0:
                sp = r["post_sqrt"] / 2 ** 96
                p = sp * sp
                px = p * 10 ** (meta["dt"] - meta["dc"]) if meta["tokIs0"] else (1 / p) * 10 ** (meta["dt"] - meta["dc"]) if p else 0
                pool["price"].append([r["t"] - (S.REL_T0 - 1), px])
        runs = {"flat-1%": S.simulate(S.flat(10000), fx),
                "oracle": ([S.CAP_PIPS if r["E"] > 0 else S.BENIGN_COUNTED_PIPS for r in fx], None)}
        for h in hooks:
            got = R.run_hook(h["contract"], fx)
            runs[h["id"]] = (got["fees"], got["came"])
            print(name, h["id"], flush=True)
        for hid, (fees, came) in runs.items():
            if came is None:
                came = [not S.dropped(r, f) for r, f in zip(fx, fees)]
            sc = S.score(fx, fees, came)
            pool["lines"][hid] = series(fx, contributions(fx, fees, came))
            pool["burden"][hid] = dict(points_bp=round(sc["points_bp"], 2), burden_vol=round(100 * sc["burden_vol"], 3),
                                       burden_cnt=round(100 * sc["burden_cnt"], 3), within_cap=sc["within_cap"], dropped=sc["dropped"])
        data["pools"][name] = pool
    json.dump(data, open(os.path.join(OUT, "practice.json"), "w"))
    print("wrote", os.path.join(OUT, "practice.json"))


if __name__ == "__main__":
    main()
