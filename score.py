"""hookpit の採点の正本(仕様 §5)。固定テープ、M2、守りの点と巻き込み。

使い方:
    python3 score.py baselines         # 練習用 5 件で基準を採点して表を出す
    python3 score.py parity            # frontier.py の数字と照合する

用語(仕様 §5):
    N    = 通貨側の量(記録の |uc|)
    pre  = 手数料前の LP の 5 分 markout(記録の m5 − feeRev、通貨建て)
    edge = −pre。edge > 0 が「悪い流れ」、edge <= 0 が「損をしていない側」
    来ない(M2): edge > 0 かつ edge <= f·N。判定は整数で行う(E·1e6 <= f·Nn、E と Nn は 1e18 倍)
    寄与: 悪い流れで来た = pre + f·N / 損をしていない側 = pre + min(f, 0.3%)·N / 来なかった = 0
    守りの点 = Σ 寄与 / Σ N(採点に使う全 swap)× 1e4 [bp]
    巻き込み (a) = 損をしていない側の Σ f·N / Σ N、(b) = 損をしていない側の f の平均。どちらも <= 1%
"""
import json, glob, math, os, sys, copy

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "data")
SCALE = 10 ** 18
PIPS = 1_000_000
CAP_PIPS = 100_000          # 1 件の手数料の上限 10%
BENIGN_COUNTED_PIPS = 3_000  # 損をしていない側から点に数える手数料の上限 0.3%
BURDEN_CAP = 0.01
REL_BLOCK0, REL_T0 = 1_000, 1_800_000_000  # block は記録の block の順番で 1 つずつ(空いた block は掘らない)、時刻は記録どおり

# 練習用 5 件(仕様 §3.1)。向きと桁は data/migr_*.json の currency0/1 と measure.py の読み方から
PRACTICE = {
    "Aztec":   dict(key="ethereum_0xce2899b1", tokIs0=False, dt=18, dc=18),
    "UMIA":    dict(key="base_0xbc6683f3",     tokIs0=True,  dt=18, dc=6),
    "wOCT":    dict(key="ethereum_0x5eb459d3", tokIs0=False, dt=6,  dc=18),
    "FOLD":    dict(key="ethereum_0x909e4a02", tokIs0=False, dt=18, dc=18),
    "BALANCE": dict(key="ethereum_0xd262227c", tokIs0=False, dt=18, dc=18),
}


def _lp_meta():
    return {e["poolId"][:10]: e for e in json.load(open(os.path.join(DATA, "lp_all.json")))}


def _migr_sqrt(pid10):
    for f in glob.glob(os.path.join(DATA, "migr_*.json")):
        d = json.load(open(f))
        for x in (d if isinstance(d, list) else d.values()):
            m = x.get("migr", x) if isinstance(x, dict) else None
            if isinstance(m, dict) and (m.get("poolId") or "")[:10] == pid10:
                return int(m["sqrtPriceX96"])
    raise KeyError(pid10)


def _sqrt_x96(price_cur_per_tok, meta):
    """measure.py の px() の逆。通貨/トークンの値段 -> 生の sqrtPriceX96(合成値)。"""
    dt, dc = meta["dt"], meta["dc"]
    p = price_cur_per_tok * 10 ** (dc - dt) if meta["tokIs0"] else 10 ** (dt - dc) / price_cur_per_tok
    return int(math.isqrt(int(p * 2 ** 192))) if p > 0 else 0


def _tick(sqrt_x96):
    p = (sqrt_x96 / 2 ** 96) ** 2
    return math.floor(math.log(p) / math.log(1.0001)) if p > 0 else 0


def fixture(name, hours=24, chain=None, pid10=None):
    """1 件を、hook に見せる形の記録の列にする(仕様 §6.3)。練習用は名前で、試験用は chain と pid10 で指定する。
    向きと桁は移行の記録から決める(meta_from_records)。"""
    if chain is None:
        chain, pid10 = PRACTICE[name]["key"].split("_")
    meta = meta_from_records(chain, pid10)
    sw = json.load(open(glob.glob(os.path.join(DATA, f"swaps_{meta['key']}.json"))[0]))
    sw.sort(key=lambda s: (s["n"], s["i"]))
    t0, n0 = sw[0]["t"], sw[0]["n"]
    sw = [s for s in sw if s["t"] - t0 <= hours * 3600 and s.get("m5") is not None]
    lp = _lp_meta().get(pid10, {})   # USD 換算の表示用だけ。無ければ 1(点は bp なので影響しない)
    prev_sqrt = meta["P0sqrt"]
    prev_liq = sw[0]["liq"]  # 最初の swap の前の流動性 = 最初の swap の後の流動性(仕様 §6.3)
    out = []
    blk_ord, last_n = -1, None
    for s in sw:
        if s["n"] != last_n:
            blk_ord += 1
            last_n = s["n"]
        N = abs(s["uc"])
        pre = s["m5"] - s["feeRev"]
        edge = -pre
        tok_raw = int(round(s["ut"] * 10 ** meta["dt"]))
        cur_raw = int(round(s["uc"] * 10 ** meta["dc"]))
        a0, a1 = (tok_raw, cur_raw) if meta["tokIs0"] else (cur_raw, tok_raw)
        zero_for_one = a0 < 0           # 利用者が token0 を払う
        amount_in = -a0 if zero_for_one else -a1
        post_sqrt = _sqrt_x96(s["after"], meta)
        out.append(dict(
            tx=s["tx"], n=REL_BLOCK0 + blk_ord, t=int(round(s["t"] - t0)) + REL_T0,
            origin=(s.get("from") or "").lower(), router=s["router"].lower(),
            zeroForOne=zero_for_one, amountSpecified=-amount_in, delta0=a0, delta1=a1,
            pre_sqrt=prev_sqrt, pre_tick=_tick(prev_sqrt), pre_liq=prev_liq,
            post_sqrt=post_sqrt, post_tick=_tick(post_sqrt), post_liq=s["liq"],
            N=N, pre=pre, E=int(round(edge * SCALE)), Nn=int(round(N * SCALE)),
            recorded_fee_pips=int(round(s["fee"] * PIPS)), usdper=lp.get("usdper", 1.0),
        ))
        prev_sqrt, prev_liq = post_sqrt, s["liq"]
    return out


def migr_record(chain, pid10):
    """data/migr_<chain>.json(と .v1)から、そのプールの移行の記録と CCA の情報を返す。"""
    for f in sorted(glob.glob(os.path.join(DATA, f"migr_{chain}*.json"))):
        d = json.load(open(f))
        for x in (d if isinstance(d, list) else d.values()):
            m = x.get("migr", x) if isinstance(x, dict) else None
            if isinstance(m, dict) and (m.get("poolId") or "")[:10] == pid10:
                return x, m
    raise KeyError(f"{chain} {pid10}: no migration record")


# 仮想トークン(Aztec の VAZT)など、移行先のプールのトークンが CCA のトークンと違うときの実際の桁(measure.py は RPC で読んだ)
REAL_TOKEN_DECIMALS = {"0xa27ec0006e59f245217ff08cd52a7e8b169e62d2": 18}


def meta_from_records(chain, pid10):
    """向き(tokIs0)と桁(dt, dc)を、移行の記録から measure.py と同じ規則で決める。決め打ちしない。"""
    a, m = migr_record(chain, pid10)
    tok, cur = (a.get("token") or "").lower(), (a.get("currency") or "").lower()
    c0, c1 = m["currency0"].lower(), m["currency1"].lower()
    tok_is0 = (c1 == cur) if cur in (c0, c1) else (c0 == tok)
    dt, dc = a.get("tokDec") or 18, a.get("curDec") or 18
    if tok not in (c0, c1):
        real = c0 if tok_is0 else c1
        if real not in REAL_TOKEN_DECIMALS:
            raise KeyError(f"{chain} {pid10}: real token {real} decimals unknown")
        dt = REAL_TOKEN_DECIMALS[real]
    return dict(key=f"{chain}_{pid10}", tokIs0=tok_is0, dt=dt, dc=dc, P0sqrt=int(m["sqrtPriceX96"]))


def dropped(rec, f_pips):
    """M2: 悪い流れで、得が手数料以下なら来ない。整数で判定(ReplayManager と同じ式)。"""
    return rec["E"] > 0 and rec["E"] * PIPS <= f_pips * rec["Nn"]


def score(fx, fees, came=None):
    """fees[i] = hook が i 件目に返した手数料(pips)。came を渡されたら M2 の判定と一致するか確かめる。"""
    assert len(fees) == len(fx)
    tot_N = sum(r["N"] for r in fx)
    contrib = lp_full = 0.0
    b_fee = b_N = 0.0
    b_cnt = b_fsum = 0
    n_drop = 0
    for i, (r, f) in enumerate(zip(fx, fees)):
        f = min(int(f), CAP_PIPS)
        d = dropped(r, f)
        if came is not None and came[i] == d:
            raise ValueError(f"came[{i}] does not match the M2 rule (f={f})")
        if r["E"] > 0:
            if d:
                n_drop += 1
                continue
            contrib += r["pre"] + f / PIPS * r["N"]
            lp_full += r["pre"] + f / PIPS * r["N"]
        else:
            contrib += r["pre"] + min(f, BENIGN_COUNTED_PIPS) / PIPS * r["N"]
            lp_full += r["pre"] + f / PIPS * r["N"]
            b_fee += f / PIPS * r["N"]
            b_N += r["N"]
            b_cnt += 1
            b_fsum += f
    usd = fx[0]["usdper"] if fx else 1.0
    burden_a = b_fee / b_N if b_N else 0.0
    burden_b = b_fsum / PIPS / b_cnt if b_cnt else 0.0
    ok = round(burden_a, 9) <= BURDEN_CAP and round(burden_b, 9) <= BURDEN_CAP
    return dict(points_bp=1e4 * contrib / tot_N, burden_vol=burden_a, burden_cnt=burden_b, within_cap=ok,
                dropped=n_drop, n=len(fx), lp_full_usd=lp_full * usd, protect_usd=contrib * usd)


# ---- Python で書いた基準(状態を持たないもの)。hook と同じ情報しか使わない ----
def flat(p):
    return lambda r, st: p


def decay(f0_pips, tau_s, floor_pips=3000):
    return lambda r, st: max(floor_pips, int(f0_pips * math.exp(-(r["t"] - REL_T0) / tau_s)))


def recorded(r, st):
    return r["recorded_fee_pips"]


def simulate(policy, fx, observe=None):
    """状態を持つ方策も扱う参照の実装。来なかった swap では状態を巻き戻す(仕様 §6.1)。
    policy(rec, state) -> f_pips、observe(rec, state, f) は来た swap の後に呼ばれる。
    state["t"] は tx ごとに消える(transient storage の代わり)。"""
    st = {"s": {}, "t": {}}
    fees, came = [], []
    cur_tx = None
    for r in fx:
        if r["tx"] != cur_tx:
            st["t"] = {}
            cur_tx = r["tx"]
        snap = copy.deepcopy(st)
        f = min(int(policy(r, st)), CAP_PIPS)
        if dropped(r, f):
            st = snap
            came.append(False)
        else:
            if observe:
                observe(r, st, f)
            came.append(True)
        fees.append(f)
    return fees, came


def oracle_bound(fx):
    """神の目(仕様 §5): 悪い流れに 10%、損をしていない側にちょうど 0.3%。"""
    fees = [CAP_PIPS if r["E"] > 0 else BENIGN_COUNTED_PIPS for r in fx]
    return score(fx, fees)


BASELINES = {
    "recorded": recorded,
    "flat0.3%": flat(3000),
    "flat1%": flat(10000),
    "flat3%": flat(30000),
    "flat10%": flat(100000),
    "decay5%/1h": decay(50000, 3600),
    "decay5%/4h": decay(50000, 4 * 3600),
}


def main(cmd):
    fxs = {n: fixture(n) for n in PRACTICE}
    if cmd == "parity":
        # frontier.py と同じ方策で、手数料こみの LP の損益(lp_full_usd)が一致するか
        ref = {"Aztec": {"flat0.3%": -236599, "flat1%": -189782, "flat3%": -91780, "flat10%": 189839, "decay5%/1h": -144641, "decay5%/4h": -115457},
               "FOLD": {"flat0.3%": -110898, "flat1%": 38189, "flat3%": 432834, "flat10%": 1577228, "decay5%/1h": 219832, "decay5%/4h": 426482}}
        bad = 0
        for name, pols in ref.items():
            for pn, want in pols.items():
                fees, came = simulate(BASELINES[pn], fxs[name])
                got = score(fxs[name], fees, came)["lp_full_usd"]
                okk = abs(got - want) <= max(2, 1e-4 * abs(want))  # 減衰は hook と同じ整数の秒・整数の pips に丸めるので frontier.py と僅かにずれる
                bad += not okk
                print(f"{name:8s} {pn:11s} frontier {want:>11,}  score.py {got:>13,.0f}  {'OK' if okk else 'DIFF'}")
        sys.exit(1 if bad else 0)
    rows = []
    for pn, pol in list(BASELINES.items()) + [("oracle", None)]:
        res = {}
        for name, fx in fxs.items():
            if pol is None:
                res[name] = oracle_bound(fx)
            else:
                fees, came = simulate(pol, fx)
                res[name] = score(fx, fees, came)
        avg = sum(r["points_bp"] for r in res.values()) / len(res)
        ok = all(r["within_cap"] for r in res.values())
        rows.append((pn, avg, ok, res))
    print(f"{'policy':12s} {'avg bp':>8s} {'cap':>4s}  " + "  ".join(f"{n:>22s}" for n in fxs))
    for pn, avg, ok, res in rows:
        cells = "  ".join(f"{r['points_bp']:>8.1f}bp {100*r['burden_vol']:4.2f}/{100*r['burden_cnt']:4.2f}%" for r in res.values())
        print(f"{pn:12s} {avg:>8.1f} {'ok' if ok else 'OVER':>4s}  {cells}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "baselines")
