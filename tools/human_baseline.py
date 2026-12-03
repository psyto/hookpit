"""上限内に収まる人の答え(仕様 §5・§7): 減衰の手数料 max(floor, f0·exp(-t/tau)) の始め・速さ・床を、
練習用 5 件の全部で巻き込み (a)(b) <= 1% を守るなかで、守りの点の平均が最大になるよう総当たりで決める。"""
import itertools, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import score as S
fxs = {n: S.fixture(n) for n in S.PRACTICE}
best = None; rows = []
for f0, tau, floor in itertools.product([10000, 20000, 30000, 50000, 100000], [300, 900, 1800, 3600, 7200, 14400], [1000, 3000, 5000, 8000, 10000]):
    if floor > f0: continue
    pol = S.decay(f0, tau, floor)
    res = {n: S.score(fx, *S.simulate(pol, fx)) for n, fx in fxs.items()}
    ok = all(r["within_cap"] for r in res.values())
    avg = sum(r["points_bp"] for r in res.values()) / len(res)
    rows.append(dict(f0=f0, tau=tau, floor=floor, ok=ok, avg_bp=avg))
    if ok and (best is None or avg > best["avg_bp"]):
        best = dict(f0=f0, tau=tau, floor=floor, avg_bp=avg, per_pool={n: round(r["points_bp"], 1) for n, r in res.items()},
                    burden={n: (round(100*r["burden_vol"], 2), round(100*r["burden_cnt"], 2)) for n, r in res.items()})
json.dump(dict(best=best, grid=rows), open("data/human_baseline.json", "w"), indent=1)
print(json.dumps(best, indent=1))
