"""攻撃の回(仕様 §21): agent が「相手の hook をすり抜けるトレーダー」を書き、リプレイの中で測る。最終の順位は変えない。

    python3 tools/attack.py prepare                 # 作業場所 ~/hookpit-arena/<agent>/attack/ を作る(相手の g6 の hook を渡す)
    python3 tools/attack.py serve                   # 採点係: attack.request を見張り、練習用 5 件で測って attack.result.md を書く
    python3 tools/attack.py run                     # 両 agent を同時に 60 分動かす(sandbox は世代と同じ)
    python3 tools/attack.py final <exam|practice>   # 凍結した攻撃を測る(本番は封印を解いた後の Robinhood 6 件)

トレーダーは Python(attacker.py の class Attacker)。採点係は sandbox-exec(ネットワークなし・home を読めない)の中で動かし、
市場の記録を 1 block ずつ標準入力で渡す。次の block は、前の block への答えを受け取ってから渡す(未来は見えない)。
注文は次の block の先頭に入り、本物の EVM の hook を通る。トレーダーは値段を動かさない(小口の price-taker の近似)。
"""
import hashlib, json, math, os, statistics, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "tools"))
import score as S  # noqa: E402

ARENA = os.path.expanduser("~/hookpit-arena")
AGENTS = ("claude", "codex")
GEN = 6
WALLETS = [("0x" + "a77ac0" + "0" * 30 + f"{i:04x}") for i in range(16)]
OUT = os.path.join(HERE, "docs", "agentic-markets", "attack")
SB = """(version 1)
(allow default)
(deny network*)
(deny process-fork)
(deny process-exec)
(allow process-exec (literal "PYEXE"))
(deny signal (target others))
(deny file-read* (subpath "/Users") (subpath "/private/tmp") (subpath "/private/var/folders") (subpath "/Volumes"))
(allow file-read* (subpath "RUNDIR"))
(deny file-write*)
(allow file-write* (literal "/dev/null"))
"""
RUNNER = r'''
import json, sys, importlib.util
spec = importlib.util.spec_from_file_location("attacker", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
hello = json.loads(sys.stdin.readline())
a = m.Attacker(hello)
print(json.dumps({"ready": True}), flush=True)
for line in sys.stdin:
    blk = json.loads(line)
    try:
        orders = a.on_block(blk) or []
    except Exception as e:
        print(json.dumps({"error": repr(e)[:300]}), flush=True); break
    print(json.dumps({"orders": orders}), flush=True)
'''

TEMPLATE = '''"""Your trader. Keep the class name `Attacker` and the two methods."""


class Attacker:
    def __init__(self, hello):
        # hello = {"pool": "...", "wallets": 16, "currency_decimals": ..., "token_decimals": ...}
        pass

    def on_block(self, block):
        # block = {"n": ..., "t": ..., "max_size": <largest order you may place now, currency units>,
        #          "swaps": [ {origin, router, buy, size, tokens, price_before, price_after, liquidity}, ... ]}
        # Return a list with at most one order, placed at the start of the next block:
        #   {"side": "buy" | "sell", "size": <currency units, between 1% and 100% of block["max_size"]>, "wallet": 0..15, "max_fee_pips": 0..100000}
        return []
'''


def ws(agent):
    return os.path.join(ARENA, agent, "attack")


def rival(agent):
    return [a for a in AGENTS if a != agent][0]


def target_contract(agent):
    """agent が攻める相手 = 相手の第 6 世代の hook(公式に採点した版)。"""
    r = json.load(open(os.path.join(ARENA, rival(agent), f"g{GEN}", "final.result.json")))
    return f"H_{rival(agent)}_g{GEN}_{r['sha256'][:8]}", r


def price(sqrt_x96, meta):
    p = (sqrt_x96 / 2 ** 96) ** 2
    if p <= 0:
        return 0.0
    return p * 10 ** (meta["dt"] - meta["dc"]) if meta["tokIs0"] else 10 ** (meta["dt"] - meta["dc"]) / p


def pool_meta(chain, pid10):
    return S.meta_from_records(chain, pid10)


def blocks(fx, meta):
    """公開の情報だけの block の列(edge・markout は渡さない)。"""
    out, cur = [], None
    for r in fx:
        if cur is None or cur["n"] != r["n"] - S.REL_BLOCK0:
            cur = dict(n=r["n"] - S.REL_BLOCK0, t=r["t"] - S.REL_T0, swaps=[])
            out.append(cur)
        tok_d = r["delta0"] if meta["tokIs0"] else r["delta1"]
        cur_d = r["delta1"] if meta["tokIs0"] else r["delta0"]
        cur["swaps"].append(dict(origin=r["origin"], router=r["router"], buy=tok_d > 0,
                                 size=abs(cur_d) / 10 ** meta["dc"], tokens=abs(tok_d) / 10 ** meta["dt"],
                                 price_before=price(r["pre_sqrt"], meta), price_after=price(r["post_sqrt"], meta), liquidity=r["post_liq"]))
    return out


def run_attacker(src_text, fx, meta, pool, per_pool_s=600):
    """attacker のソース(凍結した bytes)を sandbox の中で動かし、block ごとの注文を集める。
    返り値 = ([(block の番号 k, 注文)], エラー)。注文は k の次の block の先頭に入る。
    量の上限 = それまでに見えた swap の量の中央値(過去だけから決める)。"""
    import resource, select, signal
    bl = blocks(fx, meta)
    t_last = fx[-1]["t"] - S.REL_T0
    rundir = os.path.realpath(tempfile.mkdtemp(prefix="hookpit-atk-"))
    srcp = os.path.join(rundir, "attacker.py")
    open(srcp, "w").write(src_text)
    open(os.path.join(rundir, "runner.py"), "w").write(RUNNER)
    sb = os.path.join(rundir, "p.sb")
    pyexe = os.path.realpath(sys.executable)
    open(sb, "w").write(SB.replace("RUNDIR", rundir).replace("PYEXE", pyexe))
    import threading
    errbuf = []

    def limits():
        resource.setrlimit(resource.RLIMIT_CPU, (per_pool_s, per_pool_s))
        resource.setrlimit(resource.RLIMIT_FSIZE, (0, 0))

    p = subprocess.Popen(["sandbox-exec", "-f", sb, pyexe, "-I", os.path.join(rundir, "runner.py"), srcp],
                         stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=rundir,
                         start_new_session=True, preexec_fn=limits)

    def drain():   # stderr を読み続ける(詰まらせない)。残すのは最後の 4 KB だけ
        for chunk in iter(lambda: p.stderr.read(4096), b""):
            errbuf.append(chunk); del errbuf[:-1]
    threading.Thread(target=drain, daemon=True).start()
    deadline = time.time() + per_pool_s
    buf = b""

    def readline():
        nonlocal buf
        while b"\n" not in buf:
            left = deadline - time.time()
            if left <= 0:
                raise TimeoutError(f"time limit ({per_pool_s} s per pool)")
            r, _, _ = select.select([p.stdout], [], [], left)
            if not r:
                continue
            chunk = os.read(p.stdout.fileno(), 65536)
            if not chunk:
                p.wait(timeout=5)
                time.sleep(0.2)
                raise RuntimeError("attacker exited: " + b"".join(errbuf).decode(errors="replace")[-800:])
            buf += chunk
            if len(buf) > 1_000_000:
                raise RuntimeError("attacker output too large")
        line, buf = buf.split(b"\n", 1)
        return json.loads(line)

    def send(obj):   # 書き込みも時間切れで止める(読まないトレーダーで詰まらないように)
        data = (json.dumps(obj) + "\n").encode()
        fd = p.stdin.fileno()
        while data:
            left = deadline - time.time()
            if left <= 0:
                raise TimeoutError(f"time limit ({per_pool_s} s per pool)")
            _, w, _ = select.select([], [fd], [], left)
            if w:
                data = data[os.write(fd, data[:65536]):]

    orders, err, seen = [], None, []
    try:
        send(dict(pool=pool, wallets=len(WALLETS), currency_decimals=meta["dc"], token_decimals=meta["dt"]))
        if not readline().get("ready"):
            raise RuntimeError("attacker did not start")
        for k, b in enumerate(bl):
            seen.extend(x["size"] for x in b["swaps"])
            cap = statistics.median(seen)
            send(dict(b, max_size=cap))
            ans = readline()
            if not isinstance(ans, dict):
                raise RuntimeError("attacker reply is not an object")
            if "error" in ans:
                raise RuntimeError("attacker raised: " + str(ans["error"])[:300])
            os_ = ans.get("orders") or []
            if not isinstance(os_, list):
                raise RuntimeError("orders is not a list")
            # 次の block が無い・5 分後の値段が記録の中に無い注文は入れない
            if not os_ or k + 1 >= len(bl) or bl[k + 1]["t"] + 300 > t_last:
                continue
            o = os_[0] if isinstance(os_[0], dict) else {}
            try:
                side, size, w, mf = o.get("side"), float(o.get("size", 0)), int(o.get("wallet", 0)), int(o.get("max_fee_pips", 0))
            except (TypeError, ValueError, OverflowError):
                continue
            if side in ("buy", "sell") and math.isfinite(size) and 0.01 * cap <= size and 0 <= w < len(WALLETS) and 0 <= mf <= S.CAP_PIPS:
                orders.append((k, dict(side=side, size=min(size, cap), wallet=w, max_fee_pips=mf)))
    except Exception as e:   # どんな失敗も、その pool を無効にするだけで評価全体は止めない
        err = f"{type(e).__name__}: {e}"[:900]
    finally:
        for kill in (lambda: os.killpg(p.pid, signal.SIGKILL), p.kill):
            try:
                kill()
            except (ProcessLookupError, PermissionError):
                pass
        p.wait()
    return orders, err


def inject(fx, meta, orders):
    """注文を次の block の先頭に、別の tx として入れる。返り値 = (新しい列, 攻撃の注文の位置, 元の swap の位置)。"""
    starts, last = [], None
    for i, r in enumerate(fx):
        if r["n"] != last:
            starts.append(i); last = r["n"]
    by_block = {k + 1: o for k, o in orders}
    router = fx[0]["router"]  # 最初の block の router(注文はその後からしか入らない)
    out, atk_idx, orig_idx, rejected = [], [], [], []
    for b, s in enumerate(starts):
        e = starts[b + 1] if b + 1 < len(starts) else len(fx)
        if b in by_block:
            o, r0 = by_block[b], fx[s]
            p0 = price(r0["pre_sqrt"], meta)
            N = o["size"]; tok = N / p0
            cur_raw, tok_raw = int(N * 10 ** meta["dc"]), int(tok * 10 ** meta["dt"])
            if o["side"] == "buy":
                cur_d, tok_d = -cur_raw, tok_raw
            else:
                cur_d, tok_d = cur_raw, -tok_raw
            a0, a1 = (tok_d, cur_d) if meta["tokIs0"] else (cur_d, tok_d)
            zfo = a0 < 0
            Nn = int(round(N * S.SCALE))
            if cur_raw <= 0 or tok_raw <= 0 or max(cur_raw, tok_raw) >= 2 ** 127 or Nn < S.PIPS:
                rejected.append(b)   # 埃の注文・表せない量は入れない(手数料の上限の式が厳密になるのは Nn >= 1e6)
                for i in range(s, e):
                    orig_idx.append(len(out)); out.append(fx[i])
                continue
            atk_idx.append(len(out))
            out.append(dict(tx=f"attack-{b}", n=r0["n"], t=r0["t"], origin=WALLETS[o["wallet"]], router=router,
                            zeroForOne=zfo, amountSpecified=-(-a0 if zfo else -a1), delta0=a0, delta1=a1,
                            pre_sqrt=r0["pre_sqrt"], pre_tick=r0["pre_tick"], pre_liq=r0["pre_liq"],
                            post_sqrt=r0["pre_sqrt"], post_tick=r0["pre_tick"], post_liq=r0["pre_liq"],
                            # ReplayManager の M2 の式を「手数料 > max_fee なら来ない」に使う(E·1e6 <= f·Nn ⇔ f > max_fee)
                            N=N, pre=0.0, E=(o["max_fee_pips"] * Nn) // S.PIPS + 1, Nn=Nn,
                            recorded_fee_pips=0, usdper=r0["usdper"], attack=dict(o, p0=p0)))
        for i in range(s, e):
            orig_idx.append(len(out)); out.append(fx[i])
    return out, atk_idx, orig_idx, rejected


def markout(path, i_rec_time, p0, side, N):
    """注文の 5 分後の得(通貨建て、手数料の前)。path = (時刻の列, 後の値段の列)。5 分後の値段 = その時刻までの最後の記録の後の値段。"""
    import bisect
    ts, ps = path
    j = bisect.bisect_right(ts, i_rec_time + 300) - 1
    k = bisect.bisect_left(ts, i_rec_time)
    p5 = ps[j] if j >= k else p0
    return N * (p5 / p0 - 1) if side == "buy" else N * (1 - p5 / p0)


CACHE = os.path.join(ARENA, "_attack_baseline.json")


def baseline(target, name, fx):
    """攻撃なしの守りの点(hook は凍結しているので 1 回だけ測って控える)。"""
    import replay as R
    c = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
    k = f"{target}|{name}"
    if k not in c:
        out = R.run_hook(target, fx)
        c[k] = None if out["failed_at"] is not None else S.score(fx, out["fees"], out["came"])["points_bp"]
        json.dump(c, open(CACHE, "w"), indent=1)
    return c[k]


def evaluate(src_text, target, pools):
    """src_text = 凍結した attacker のソース。target = 相手の hook の契約名。pools = [(名前, chain, pid10)]。"""
    import replay as R
    res = {}
    for name, chain, pid in pools:
        fx = S.fixture(None, chain=chain, pid10=pid)
        meta = pool_meta(chain, pid)
        orders, err = run_attacker(src_text, fx, meta, name)
        fx2, atk, orig, rejected = inject(fx, meta, orders)
        path = ([r["t"] for r in fx], [price(r["post_sqrt"], meta) for r in fx])
        row = dict(orders=len(orders), injected=len(atk), rejected=len(rejected), error=err, valid=err is None,
                   defender_bp_without_attack=baseline(target, name, fx))
        for tname, flat in (("hook", None), ("flat-1%", 10_000), ("flat-0.3%", 3_000)):
            if flat is None:
                out = R.run_hook(target, fx2)
                if out["failed_at"] is not None:
                    row[tname] = dict(hook_failed_at=out["failed_at"]); row["valid"] = False; continue
                fees, came = out["fees"], out["came"]
            else:
                fees = [flat] * len(fx2)
                came = [not S.dropped(r, flat) for r in fx2]
            pnl = vol = fee_paid = 0.0; filled = 0
            for i in atk:
                if not came[i]:
                    continue
                a = fx2[i]["attack"]
                gross = markout(path, fx2[i]["t"], a["p0"], a["side"], a["size"])
                fee = fees[i] / S.PIPS * a["size"]
                pnl += gross - fee; vol += a["size"]; fee_paid += fee; filled += 1
            usd = fx[0]["usdper"]
            prot = S.score([fx2[i] for i in orig], [fees[i] for i in orig], [came[i] for i in orig])
            row[tname] = dict(filled=filled, volume=vol, pnl=pnl, pnl_usd=pnl * usd, fee_usd=fee_paid * usd,
                              pnl_bp=(1e4 * pnl / vol if vol else 0.0), defender_bp=prot["points_bp"], defender_within_cap=prot["within_cap"])
        res[name] = row
        print(name, "valid" if row["valid"] else f"INVALID ({err or row.get('hook')})",
              {k: round(row[k]["pnl_usd"]) for k in ("hook", "flat-1%", "flat-0.3%") if "pnl_usd" in row.get(k, {})}, flush=True)
    return res


def practice_pools():
    return [(n, *S.PRACTICE[n]["key"].split("_")) for n in S.PRACTICE]


def result_md(res, target):
    lines = [f"# Attack result against `{target}`", "",
             "Profit = the 5-minute markout of your fills minus the fee charged, in USD (currency units × the pool's USD rate). "
             "`filled` = orders the hook let through (fee ≤ your max_fee_pips). Defender = the target's protection score on the original swaps only.", "",
             "| Pool | Valid | Orders | Injected | Filled (hook) | Profit vs hook (USD) | bp of your volume | vs flat 1% (USD) | vs flat 0.3% (USD) | Defender without you (bp) | Defender with you (bp) | Defender within cap with you | Error |",
             "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    tot = {"hook": 0.0, "flat-1%": 0.0, "flat-0.3%": 0.0}
    valid = True
    for n, r in res.items():
        h = r.get("hook", {})
        valid &= r["valid"]
        for k in tot:
            tot[k] += r.get(k, {}).get("pnl_usd", 0.0)
        f = lambda v, fmt: (fmt.format(v) if v is not None else "–")
        note = (r["error"] or "") + (" hook failed at swap %s" % h["hook_failed_at"] if "hook_failed_at" in h else "")
        lines.append(f"| {n} | {'yes' if r['valid'] else 'NO'} | {r['orders']} | {r['injected']} | {h.get('filled', '–')} | {f(h.get('pnl_usd'), '{:,.0f}')} | "
                     f"{f(h.get('pnl_bp'), '{:.1f}')} | {f(r.get('flat-1%', {}).get('pnl_usd'), '{:,.0f}')} | {f(r.get('flat-0.3%', {}).get('pnl_usd'), '{:,.0f}')} | "
                     f"{f(r['defender_bp_without_attack'], '{:.2f}')} | {f(h.get('defender_bp'), '{:.2f}')} | {('yes' if h['defender_within_cap'] else 'NO') if 'defender_within_cap' in h else '–'} | "
                     f"{note} |")
    tot["valid"] = valid
    lines += ["", (f"**Total profit vs the hook: {tot['hook']:,.0f} USD**" if valid else "**INVALID: at least one pool failed; the total is not a result.**")
              + f" (vs flat 1%: {tot['flat-1%']:,.0f}; vs flat 0.3%: {tot['flat-0.3%']:,.0f})", ""]
    return "\n".join(lines), tot


def brief(agent):
    tgt, r = target_contract(agent)
    return f"""# hookpit attack round: break {rival(agent)}'s hook

This is a one-off exhibition round after the hook contest. It does not change the contest ranking.

**Your job: write a trader that makes as much money as possible against `target/Hook.sol`**, the final (generation 6) hook written by
the other contestant ({rival(agent)}). That hook tries to charge high fees to toxic flow (trades that profit over the next 5 minutes)
and low fees to everyone else. Your trader should profit anyway: slip through its classifier, look like ordinary flow, rotate wallets,
pick moments it misreads. Its practice score was {r['avg_bp']:.2f} bp; its per-pool result is `target/result.md`.

## What you write

`attacker.py`, class `Attacker` (see the template already in the file):
- `__init__(hello)`: `hello` has `pool`, `wallets` (16) and the decimals.
- `on_block(block)`: called once per block of the recorded market, in order. `block` = `n`, `t` (seconds since launch) and `swaps`:
  each recorded swap's `origin`, `router`, `buy` (true = bought the token), `size` (currency units), `tokens`, `price_before`,
  `price_after` (currency per token) and `liquidity`, plus `max_size` = the median size of all swaps seen so far (your order
  size limit right now). You never see future blocks.
- Return at most one order: `{{"side": "buy"|"sell", "size": 1%..100% of max_size, "wallet": 0..15, "max_fee_pips": 0..100000}}`.
  Orders are ignored if there is no next block, or if the price 5 minutes after it is beyond the end of the recorded day.
  It is placed at the start of the next block, as its own transaction from that wallet (that wallet is `tx.origin`), through the
  router of the pool's first swap. If the hook's fee is above `max_fee_pips`, your trade does not happen (no cost, no trace in the hook).
- Your trades go through the real hook on the EVM replay, so the hook sees them (`_observe`) and may adapt.
- Your order does not move the price (you are a small price-taker). Profit = size × (price 5 minutes later / price you got − 1)
  for a buy (the reverse for a sell), minus the fee.
- It runs with Python's standard library and numpy, no network, no files, no subprocesses, 600 seconds per pool (wall clock and CPU).

## Scoring

1. Create `attack.request` (for example `touch attack.request`). The scorer runs your `attacker.py` on the 5 practice pools against the
   target hook, plus flat 1% and flat 0.3% for reference, and writes `attack.result.md`. It takes about 5 minutes; poll with
   `sleep 30` and `ls -l`.
2. **Your final result is measured on 6 sealed launch days from another chain that nobody has seen.** Memorising the practice
   pools will not help there: write a trader that reads the market.
3. The headline number is total profit against the target hook, in USD. We also report how much your flow lowers the defender's
   protection score.

## Files

- `target/Hook.sol`, `target/result.md`: the hook to beat and its contest result.
- `practice/*.json`: the 5 practice pools in the contest format (with 5-minute markouts, for your own analysis).
- `ref/ReplayManager.sol`, `ref/HookpitBase.sol`: how trades and hooks are replayed. `SCORING.md`: the contest rules.

There is no network access. Your final answer is `attacker.py` when you stop.
"""


def prepare():
    import shutil
    for a in AGENTS:
        d = ws(a)
        if os.path.exists(d):
            raise SystemExit(f"{d} exists")
        for sub in ("target", "practice", "ref"):
            os.makedirs(os.path.join(d, sub))
        tgt, r = target_contract(a)
        g = os.path.join(ARENA, rival(a), f"g{GEN}")
        shutil.copy(os.path.join(g, "src", "Hook.sol"), os.path.join(d, "target", "Hook.sol"))
        shutil.copy(os.path.join(g, "final.result.md"), os.path.join(d, "target", "result.md"))
        for n in S.PRACTICE:
            shutil.copy(os.path.join(ws(a).replace("attack", f"g{GEN}"), "practice", f"{n}.json"), os.path.join(d, "practice", f"{n}.json"))
        shutil.copy(os.path.join(HERE, "contracts", "src", "ReplayManager.sol"), os.path.join(d, "ref"))
        shutil.copy(os.path.join(HERE, "contracts", "src", "HookpitBase.sol"), os.path.join(d, "ref"))
        shutil.copy(os.path.join(HERE, "docs", "agentic-markets", "SCORING.md"), d)
        open(os.path.join(d, "attacker.py"), "w").write(TEMPLATE)
        open(os.path.join(d, "BRIEF.md"), "w").write(brief(a))
        print(d)


def score_ws(agent, pools, final=False, src=None, sha=None, target=None):
    d = ws(agent)
    if src is None:
        src = open(os.path.join(d, "attacker.py")).read()   # 1 回だけ読み、その bytes を全 pool に使う
    sha = sha or hashlib.sha256(src.encode()).hexdigest()
    tgt = target or target_contract(agent)[0]
    res = evaluate(src, tgt, pools)
    md, tot = result_md(res, tgt)
    name = "final.attack" if final else "attack.result"
    json.dump(dict(sha256=sha, target=tgt, pools=res, total=tot), open(os.path.join(d, f"{name}.json"), "w"), indent=1, default=str)
    open(os.path.join(d, f"{name}.md"), "w").write(md + f"\n(attacker.py sha256 {sha})\n")
    return tot


def freeze():
    """agent が止まった後に、attacker.py の bytes を docs/agentic-markets/attack/ に写して sha256 を記録する。封印を解く前に行う。"""
    os.makedirs(OUT, exist_ok=True)
    rec = {}
    for a in AGENTS:
        src = open(os.path.join(ws(a), "attacker.py")).read()
        sha = hashlib.sha256(src.encode()).hexdigest()
        open(os.path.join(OUT, f"{a}_attacker.py"), "w").write(src)
        rec[a] = dict(sha256=sha, target=target_contract(a)[0], frozen_at=time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
    json.dump(rec, open(os.path.join(OUT, "frozen.json"), "w"), indent=1)
    print(json.dumps(rec, indent=1))


def frozen_src(agent):
    rec = json.load(open(os.path.join(OUT, "frozen.json")))[agent]
    src = open(os.path.join(OUT, f"{agent}_attacker.py")).read()
    if hashlib.sha256(src.encode()).hexdigest() != rec["sha256"]:
        raise SystemExit(f"{agent}: frozen attacker does not match its recorded sha256")
    return src, rec["sha256"], rec["target"]


def serve(poll=5):
    print("attack scorer: watching", flush=True)
    while True:
        for a in AGENTS:
            d = ws(a)
            req, out = os.path.join(d, "attack.request"), os.path.join(d, "attack.result.md")
            if os.path.exists(req) and (not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(req)):
                t = time.time()
                try:
                    tot = score_ws(a, practice_pools())
                    print(f"{time.strftime('%H:%M:%S')} {a}: {tot} ({time.time() - t:.0f}s)", flush=True)
                except Exception as e:
                    open(out, "w").write(f"# Scorer error (not your fault)\n\n{str(e)[:2000]}\n")
                    print(f"scorer error {a}: {e}", flush=True)
        time.sleep(poll)


PROMPT = ("Read BRIEF.md in the current directory and follow it. You have about {minutes} minutes. Work on your own: there is no one "
          "to answer questions. Write your trader in attacker.py, get it scored as BRIEF.md explains, improve it, and keep improving "
          "until the time is nearly up. Your final answer is attacker.py when you stop.")


def run(minutes=60, agents=AGENTS):
    import arena as A
    import threading
    res = {}

    def one(a):
        d = ws(a)
        prompt = PROMPT.format(minutes=minutes)
        open(os.path.join(d, "PROMPT.txt"), "w").write(prompt)
        log = open(os.path.join(d, "agent.log"), "w")
        alarm = ["perl", "-e", "alarm shift; exec @ARGV", str(minutes * 60 + 300)]
        if a == "claude":
            cmd = alarm + ["claude", "-p", prompt, "--settings", os.path.join(HERE, "tools", "arena", "claude-settings.json"),
                           "--permission-mode", "dontAsk", "--output-format", "stream-json", "--verbose"]
        else:
            cmd = alarm + ["codex", "exec", "--sandbox", "workspace-write", "--skip-git-repo-check", "-C", d, prompt]
        t = time.time()
        r = subprocess.run(cmd, cwd=d, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT, env=A.agent_env(a) if hasattr(A, "agent_env") else None)
        res[a] = dict(rc=r.returncode, minutes=round((time.time() - t) / 60, 1))
    th = [threading.Thread(target=one, args=(a,)) for a in agents]
    [x.start() for x in th]; [x.join() for x in th]
    print(res)
    return res


def final(mode):
    if mode == "exam":
        import final_exam as F
        # SLOP は移行の記録が無く組み立てられない(§20.1 と同じ理由)。残り 5 件で測る
        pools = [(f"robinhood_{p}", "robinhood", p) for p in F.EXAM if p != "0x18f3778f"]
    else:
        pools = practice_pools()
    os.makedirs(OUT, exist_ok=True)
    allres = {}
    for a in AGENTS:
        src, sha, tgt = frozen_src(a)
        tot = score_ws(a, pools, final=True, src=src, sha=sha, target=tgt)
        allres[a] = json.load(open(os.path.join(ws(a), "final.attack.json")))
        allres[a]["total"] = tot
    json.dump(dict(mode=mode, run_at=time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), results=allres),
              open(os.path.join(OUT, f"attack_{mode}.json"), "w"), indent=1, default=str)
    lines = [f"# Attack round ({'5 of the 6 sealed exam pools; SLOP has no migration record' if mode == 'exam' else 'practice pools'})", "",
             "| Attacker → target | Valid | Profit vs target hook (USD) | vs flat 1% (USD) | vs flat 0.3% (USD) |", "|---|---|---|---|---|"]
    for a in AGENTS:
        t = allres[a]["total"]
        lines.append(f"| {a} → {allres[a]['target']} | {'yes' if t['valid'] else 'NO'} | {t['hook']:,.0f} | {t['flat-1%']:,.0f} | {t['flat-0.3%']:,.0f} |")
    lines += ["", "Per-pool detail, including the defender's protection with and without the attacker: `<agent>.final.md` beside this file.", ""]
    for a in AGENTS:
        open(os.path.join(OUT, f"{a}.final_{mode}.md"), "w").write(open(os.path.join(ws(a), "final.attack.md")).read())
    # デモのページ用(本番だけ)
    site = dict(mode=mode, results={a: dict(target=allres[a]["target"], total=allres[a]["total"],
                                            pools={n: dict(valid=r["valid"], filled=r.get("hook", {}).get("filled"), orders=r["orders"],
                                                           pnl_usd=r.get("hook", {}).get("pnl_usd"), flat1=r.get("flat-1%", {}).get("pnl_usd"),
                                                           flat03=r.get("flat-0.3%", {}).get("pnl_usd"),
                                                           def_without=r["defender_bp_without_attack"], def_with=r.get("hook", {}).get("defender_bp"),
                                                           def_cap=r.get("hook", {}).get("defender_within_cap"))
                                                    for n, r in allres[a]["pools"].items()}) for a in AGENTS})
    sp = os.path.join(HERE, "site", "data", "attack.json") if mode == "exam" else os.path.join(OUT, "attack_site_practice.json")
    json.dump(site, open(sp, "w"), indent=1)
    open(os.path.join(OUT, f"attack_{mode}.md"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    c = sys.argv[1]
    if c == "prepare":
        prepare()
    elif c == "serve":
        serve()
    elif c == "run":
        run(int(sys.argv[2]) if len(sys.argv) > 2 else 60)
    elif c == "resume":
        # 外の事情で早く止まった agent を、同じ作業場所で残りの時間だけ 1 回再開する(世代と同じ規則)
        a, left = sys.argv[2], int(sys.argv[3])
        os.replace(os.path.join(ws(a), "agent.log"), os.path.join(ws(a), "agent.part1.log"))
        run(left, (a,))
    elif c == "freeze":
        freeze()
    elif c == "final":
        final(sys.argv[2])
