"""過去の封印の候補を数え上げる(仕様 §19.1・§19.4)。試験の答え(markout)はここでは一切計算しない。

    python3 tools/holdout.py day ethereum 2026-09-15      # 1 日分(試しと速さの計測用)
    python3 tools/holdout.py range 2026-10-06 2026-12-04   # 凍結の後に、候補の 60 日を両チェーンで

各日 D について: D の中で Initialize と最初の swap があるプールを、仕様 §19.1 の順番 2〜3 の条件で判定し、
data/holdout/<chain>/<D>.json に保存する(既にあれば飛ばす=再開できる)。ログは block の区間ごとに
data/holdout/<chain>/logs/ に保存し、区間の取り直しはしない。
"""
import json, os, sys, time, math, datetime as dt, urllib.request

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "data", "holdout")

RPC = {"ethereum": ["https://ethereum-rpc.publicnode.com", "https://rpc.mevblocker.io"],
       "base": ["https://gateway.tenderly.co/public/base", "https://base.gateway.tenderly.co", "https://base-rpc.publicnode.com"]}
STEP = {"ethereum": 2000, "base": 1000}
PM = {"ethereum": "0x000000000004444c5dc75cB358380D2e3dE08A90", "base": "0x498581fF718922c3f8e6A244956aF099B2652b2b"}
T_INIT = "0xdd466e674ea557f56295e2d0218a125ea4b4f0f6f3307b95f85e6110838d6438"
T_SWAP = "0x40e9cecb9f5f1f1c5b9c97dec2917b7ee92e57ba5563708daca94dd84ad7112f"
T_MODL = "0xf208f4912782fd25c7f114ca3723a2d5dd6f3bcc3ac8db5af63baa85f711d5ec"
T_PFEE = "0xe9c42593e71f84403b84352cd168d693e2c9fcd1fdbcc3feb21d92b43e6696f9"   # ProtocolFeeUpdated(bytes32 indexed id, uint24 protocolFee)
T_PCTL = "0xb4bd8ef53df690b9943d3318996006dbb82a25f54719d8c8035b516a2a5b8acc"   # ProtocolFeeControllerUpdated(address indexed protocolFeeController)
ZERO = "0x0000000000000000000000000000000000000000"
CUR = {
    "ethereum": {ZERO: ("ETH", 18), "0xc02aaa39b223fe8d0a0e5c4f27ead9083c756cc2": ("WETH", 18), "0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48": ("USDC", 6)},
    "base": {ZERO: ("ETH", 18), "0x4200000000000000000000000000000000000006": ("WETH", 18), "0x833589fcd6edb6e08f4c7c32d4f71b54bda02913": ("USDC", 6)},
}
FLOORS = {"A": dict(liq=50_000, vol=250_000, senders=50), "B": dict(liq=20_000, vol=100_000, senders=30)}
MIN_SWAPS, MIN_SWAP_USD, TOP_SHARE, MAX_FEE = 200, 100, 0.30, 100_000
OBS, TAIL = 6 * 3600, 300
CHAINLINK_ETH_USD = "0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419"
Q96 = 2 ** 96


def call(ch, method, params, tries=8):
    last = None
    for k in range(tries):
        url = RPC[ch][k % len(RPC[ch])]
        try:
            body = json.dumps(dict(jsonrpc="2.0", id=1, method=method, params=params)).encode()
            r = json.load(urllib.request.urlopen(urllib.request.Request(url, data=body, headers={"content-type": "application/json", "User-Agent": "hookpit"}), timeout=90))
            if "error" in r:
                last = r["error"]
            else:
                return r["result"]
        except Exception as e:
            last = e
        time.sleep(min(30, 1 + 2 * k))
    raise RuntimeError(f"{ch} {method} {str(last)[:200]}")


def batch(ch, method, plist, size=20):
    out = [None] * len(plist)
    for s in range(0, len(plist), size):
        req = [dict(jsonrpc="2.0", id=s + k, method=method, params=p) for k, p in enumerate(plist[s:s + size])]
        for k in range(8):
            try:
                url = RPC[ch][k % len(RPC[ch])]
                r = json.load(urllib.request.urlopen(urllib.request.Request(url, data=json.dumps(req).encode(), headers={"content-type": "application/json", "User-Agent": "hookpit"}), timeout=120))
                if isinstance(r, dict):
                    raise RuntimeError(r)
                for x in r:
                    if "result" in x:
                        out[x["id"]] = x["result"]
                if all(out[s + j] is not None for j in range(len(req))):
                    break
            except Exception:
                pass
            time.sleep(1 + 2 * k)
    return out


_ts_cache = {}


def block_ts(ch, n):
    if (ch, n) not in _ts_cache:
        _ts_cache[(ch, n)] = int(call(ch, "eth_getBlockByNumber", [hex(n), False])["timestamp"], 16)
    return _ts_cache[(ch, n)]


_tip = {}


def block_at(ch, ts):
    """時刻 ts 以降の最初の block。実際の block 間隔から見当をつけ、範囲を倍々に広げてから二分探索する。"""
    if ch not in _tip:
        n = int(call(ch, "eth_blockNumber", []), 16)
        t = block_ts(ch, n)
        m = n - 200_000
        bt = (t - block_ts(ch, m)) / (n - m)
        _tip[ch] = (n, t, bt)
    n_tip, t_tip, bt = _tip[ch]
    guess = max(1, min(n_tip, n_tip - int((t_tip - ts) / bt)))
    lo, hi = guess, guess
    step = 64
    while lo > 1 and block_ts(ch, lo) >= ts:
        lo = max(1, lo - step); step *= 2
    step = 64
    while hi < n_tip and block_ts(ch, hi) < ts:
        hi = min(n_tip, hi + step); step *= 2
    while lo < hi:
        m = (lo + hi) // 2
        if block_ts(ch, m) < ts:
            lo = m + 1
        else:
            hi = m
    return lo


def logs_range(ch, topic, frm, to):
    """[frm, to] の PoolManager のログ(topic0 で絞るだけ)。区間ごとに保存し、保存済みは読むだけ。"""
    d = os.path.join(OUT, ch, "logs", topic[2:10])
    os.makedirs(d, exist_ok=True)
    st = STEP[ch]
    out = []
    b = (frm // st) * st
    while b <= to:
        e = b + st - 1
        f = os.path.join(d, f"{b}-{e}.json")
        if os.path.exists(f):
            chunk = json.load(open(f))
        else:
            chunk = []
            sub = st
            x = b
            while x <= e:
                y = min(x + sub - 1, e)
                try:
                    r = call(ch, "eth_getLogs", [dict(address=PM[ch], topics=[topic], fromBlock=hex(x), toBlock=hex(y))], tries=4)
                except RuntimeError:
                    if sub > 50:
                        sub //= 4
                        continue
                    raise
                chunk += [dict(n=int(l["blockNumber"], 16), i=int(l["logIndex"], 16), tx=l["transactionHash"], topics=l["topics"], data=l["data"]) for l in r]
                x = y + 1
            # 区間が全部取れたか: 区間の最後の block が今の先頭より前であること(未来の区間は保存しない)
            if e < int(call(ch, "eth_blockNumber", []), 16) - 64:
                json.dump(chunk, open(f, "w"))
        out += [l for l in chunk if frm <= l["n"] <= to]
        b += st
    return out


def words(data):
    d = data[2:]
    return [d[i:i + 64] for i in range(0, len(d), 64)]


def s256(w):
    v = int(w, 16)
    return v - (1 << 256) if v >> 255 else v


def sqrt_at_tick(t):
    return math.sqrt(1.0001 ** t)


def cur_amount(positions, sp, side):
    """位置の一覧から、値段 sp(sqrtPrice、実数)での通貨側の量(生の単位)。side=0 なら通貨は token0。"""
    tot = 0.0
    for lo, hi, L in positions.values():
        if L <= 0:
            continue
        a, b = sqrt_at_tick(lo), sqrt_at_tick(hi)
        if side == 0:   # amount0
            if sp <= a:
                tot += L * (b - a) / (a * b)
            elif sp < b:
                tot += L * (b - sp) / (sp * b)
        else:           # amount1
            if sp >= b:
                tot += L * (b - a)
            elif sp > a:
                tot += L * (sp - a)
    return tot


def eth_usd_at(n_eth_block):
    r = call("ethereum", "eth_call", [dict(to=CHAINLINK_ETH_USD, data="0x50d25bcd"), hex(n_eth_block)])
    return int(r, 16) / 1e8


def protocol_fee_controller(ch, frm, to):
    """[frm, to] のあいだずっと protocolFeeController が 0 なら True(§19.1: そのとき全プールの protocol fee は 0)。"""
    at = call(ch, "eth_call", [dict(to=PM[ch], data="0xf02de3b2"), hex(frm)])
    if int(at, 16) != 0:
        return False
    return all(int(l["topics"][1], 16) == 0 for l in logs_range(ch, T_PCTL, frm, to))


def day(ch, D, practice=frozenset()):
    """1 日分の候補(§19.1 の 2〜3 の判定に必要な量)を返す。"""
    t0 = int(D.timestamp())
    f = os.path.join(OUT, ch, f"{D:%Y-%m-%d}.json")
    if os.path.exists(f):
        return json.load(open(f))
    tic = time.time()
    b0, b1 = block_at(ch, t0), block_at(ch, t0 + 86400)
    bend = block_at(ch, t0 + 86400 + OBS + TAIL)
    eth_px = eth_usd_at(block_at("ethereum", t0 + 43200))
    inits = logs_range(ch, T_INIT, b0, b1 - 1)
    pools = {}
    for l in inits:
        pid = l["topics"][1]
        if pid in practice:
            continue
        c0, c1 = "0x" + l["topics"][2][26:], "0x" + l["topics"][3][26:]
        w = words(l["data"])
        fee, hooks, sqrtp = int(w[0], 16), "0x" + w[2][24:], int(w[3], 16)
        if int(hooks, 16) & 0xF:
            continue          # ReturnDelta の権限
        k0, k1 = c0 in CUR[ch], c1 in CUR[ch]
        if k0 == k1:
            continue
        side = 0 if k0 else 1
        pools[pid] = dict(pid=pid, cur=(c0 if k0 else c1), tok=(c1 if k0 else c0), side=side, fee=fee, hooks=hooks,
                          initBlock=l["n"], initSqrt=sqrtp, swaps=[], ml=[])
    n_init = len(inits)
    if pools:
        for l in logs_range(ch, T_SWAP, b0, bend):
            p = pools.get(l["topics"][1])
            if p is not None:
                p["swaps"].append(l)
        for l in logs_range(ch, T_MODL, b0, bend):
            p = pools.get(l["topics"][1])
            if p is not None:
                p["ml"].append(l)
        pfee = logs_range(ch, T_PFEE, b0, bend)
        pfee_pools = {l["topics"][1] for l in pfee if int(words(l["data"])[0], 16) != 0}
    else:
        pfee_pools = set()
    ctl_zero = protocol_fee_controller(ch, b0, bend)
    out = []
    for pid, p in pools.items():
        sw = sorted(p["swaps"], key=lambda l: (l["n"], l["i"]))
        if len(sw) < MIN_SWAPS or sw[0]["n"] >= b1:
            continue
        t_first = block_ts(ch, sw[0]["n"])
        b_obs = block_at(ch, t_first + OBS)
        b_1h = block_at(ch, t_first + 3600)
        sw = [l for l in sw if l["n"] < b_obs]
        if len(sw) < MIN_SWAPS:
            continue
        sym, dec = CUR[ch][p["cur"]]
        usd = 1.0 if sym == "USDC" else eth_px
        bad_fee = zero_amt = 0
        vol = 0.0
        rows = []
        for l in sw:
            w = words(l["data"])
            a0, a1, spx, fee = s256(w[0]), s256(w[1]), int(w[2], 16), int(w[5], 16) & 0xFFFFFF
            if fee > MAX_FEE:
                bad_fee += 1
            if a0 == 0 or a1 == 0:
                zero_amt += 1
            amt = abs(a0 if p["side"] == 0 else a1) / 10 ** dec * usd
            vol += amt
            rows.append((l["n"], l["i"], l["tx"], amt, spx))
        # 流動性: 位置を ModifyLiquidity から再構成し、1h・6h の時点の値段で通貨側の量
        ml = sorted(p["ml"], key=lambda l: (l["n"], l["i"]))
        def liq_usd_at(bn):
            pos = {}
            for l in ml:
                if l["n"] >= bn:
                    break
                w = words(l["data"])
                lo, hi, dL, salt = s256(w[0]), s256(w[1]), s256(w[2]), w[3]
                key = (l["topics"][2], lo, hi, salt)
                old = pos.get(key, (lo, hi, 0))
                pos[key] = (lo, hi, old[2] + dL)
            sp = p["initSqrt"] / Q96
            for n, i, tx, amt, spx in rows:
                if n >= bn:
                    break
                sp = spx / Q96
            return cur_amount(pos, sp, p["side"]) / 10 ** dec * usd
        liq1, liq6 = liq_usd_at(b_1h), liq_usd_at(b_obs)
        out.append(dict(pid=pid, chain=ch, day=f"{D:%Y-%m-%d}", tok=p["tok"], cur=sym, fee=p["fee"], hooks=p["hooks"],
                        n=len(rows), vol=vol, liq1h=liq1, liq6h=liq6, maxFeeOver=bad_fee, zeroAmt=zero_amt,
                        protocolFeeEvent=pid in pfee_pools, firstSwapBlock=sw[0]["n"], obsEndBlock=b_obs,
                        txs=sorted({r[2] for r in rows}), _rows=[(r[2], r[3]) for r in rows]))
    # 送り手は下限 B の流動性・出来高を越え、手数料と量の条件を満たすものだけ
    for c in out:
        if c["vol"] < FLOORS["B"]["vol"] or min(c["liq1h"], c["liq6h"]) < FLOORS["B"]["liq"] or c["maxFeeOver"] or c["zeroAmt"] or c["protocolFeeEvent"]:
            continue
        got = batch(ch, "eth_getTransactionByHash", [[h] for h in c["txs"]])
        frm = {h: (g or {}).get("from") for h, g in zip(c["txs"], got)}
        by, mx = {}, {}
        for h, amt in c["_rows"]:
            o = frm.get(h)
            if o:
                by[o] = by.get(o, 0.0) + amt
                mx[o] = max(mx.get(o, 0.0), amt)
        c["senders100"] = sum(1 for v in mx.values() if v >= MIN_SWAP_USD)
        c["topShare"] = max(by.values(), default=0) / c["vol"] if c["vol"] else 1
        c["originsMissing"] = sum(1 for h in c["txs"] if not frm.get(h))
    for c in out:
        c.pop("_rows", None); c.pop("txs", None)
    res = dict(chain=ch, day=f"{D:%Y-%m-%d}", blocks=[b0, b1, bend], inits=n_init, considered=len(pools), over200=len(out),
               protocolFeeControllerZero=ctl_zero,
               eth_usd=eth_px, seconds=round(time.time() - tic, 1), candidates=out)
    os.makedirs(os.path.dirname(f), exist_ok=True)
    json.dump(res, open(f, "w"), indent=1)
    return res


def eligible(c, floor, ctl_zero=True):
    th = FLOORS[floor]
    if not ctl_zero:
        return False   # 管理者が 0 でない日は、各プールの slot0 を読む処理が要る(未実装。起きたら止めて足す)
    return (not c["maxFeeOver"] and not c["zeroAmt"] and not c["protocolFeeEvent"] and c["vol"] >= th["vol"]
            and min(c["liq1h"], c["liq6h"]) >= th["liq"] and c.get("senders100", 0) >= th["senders"]
            and c.get("topShare", 1) <= TOP_SHARE)


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "day":
        ch, D = sys.argv[2], dt.datetime.strptime(sys.argv[3], "%Y-%m-%d").replace(tzinfo=dt.timezone.utc)
        r = day(ch, D)
        print(json.dumps({k: v for k, v in r.items() if k != "candidates"}))
        for floor in "AB":
            print(floor, sum(1 for c in r["candidates"] if eligible(c, floor, r["protocolFeeControllerZero"])))
