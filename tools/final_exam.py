"""最終試験(仕様 §20): 封印した Robinhood Chain の上場初日 6 件で、最後の世代の hook を採点する。

    python3 tools/final_exam.py unseal          # 凍結(2026-12-05 00:00 UTC)の後だけ。キーチェーンの許可ダイアログが出る
    python3 tools/final_exam.py score <gen>     # 第 <gen> 世代(最後の世代)の両 agent と基準を 6 件で採点
    python3 tools/final_exam.py rehearse <gen>  # 通し稽古: 練習用 5 件で同じ処理を流す(封印は触らない)

規則(§20・§20.1): 6 件全部の採点が全提出・全基準で終わったときだけ順位を出す。記録の組み立てに失敗したら
推測せずに止め、最終の勝者は出さない。試験のデータを使った調整・agent の再実行はしない。
"""
import datetime as dt, hashlib, json, os, subprocess, sys, tarfile, io

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
DATA = os.path.join(HERE, "data")
SEALED = os.path.join(DATA, "holdout_sealed", "robinhood.tar.enc")
PLAIN_HASHES = os.path.join(DATA, "holdout_sealed", "plain_sha256.txt")
KEY_SHA256 = "3de3acd7e455b6a696cfd5b74261573f3292b55339c700cc77917cda77121815"
SEALED_SHA256 = "c47d4839064d2b024f59783d89f862ea620ce298ddac21fa82cc600bd09821f7"
FREEZE = dt.datetime(2026, 12, 5, 0, 0, tzinfo=dt.timezone.utc)
EXAM = ["0x0e13a8f9", "0x18f3778f", "0x49880df7", "0x57210a17", "0x57296bbb", "0x9339210b"]
ARENA = os.path.expanduser("~/hookpit-arena")
OUT = os.path.join(HERE, "docs", "agentic-markets", "final_exam")


NOTE_REF = ("There is no final winner. One of the 6 sealed pools (SLOP, 0x18f3778f) migrated through a non-standard strategy and its sealed "
            "record has no migration (\"migr\": null), so its orientation and starting price cannot be assembled from records. Spec §20.1 "
            "(written 12-03, approved before the agents ran and before the seal was opened) says to stop without guessing and declare no winner in that case. The numbers below are the other "
            "5 sealed pools, for reference only.")


NOTE_PREVIEW = ("A preview of next season, not a contest result. Generation 7 was run after the exam, and its brief said (without pool names, "
                "numbers or data) that both g6 hooks broke the burden cap on the unseen chain. It is scored on the same 5 sealed pools as the g6 reference.")


def sha256_file(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def unseal():
    if dt.datetime.now(dt.timezone.utc) < FREEZE:
        raise SystemExit(f"refusing: the freeze is {FREEZE.isoformat()}")
    if sha256_file(SEALED) != SEALED_SHA256:
        raise SystemExit("sealed archive hash mismatch")
    key = subprocess.run(["security", "find-generic-password", "-a", "hookpit", "-s", "hookpit-holdout-key", "-w"],
                         capture_output=True, text=True)
    if key.returncode != 0:
        raise SystemExit("could not read the key from the Keychain: " + key.stderr.strip())
    k = key.stdout.strip()
    # 記録した sha256 は鍵のファイル(openssl rand -hex 32 の出力 = 64 桁 + 改行)の値
    if hashlib.sha256((k + "\n").encode()).hexdigest() != KEY_SHA256:
        raise SystemExit("key hash mismatch")
    kf = os.path.join(DATA, "holdout_sealed", ".key")
    old = os.umask(0o077)
    open(kf, "w").write(k)
    os.umask(old)
    try:
        dec = subprocess.run(["openssl", "enc", "-d", "-aes-256-cbc", "-pbkdf2", "-iter", "200000", "-pass", f"file:{kf}", "-in", SEALED],
                             capture_output=True)
    finally:
        os.remove(kf)
    if dec.returncode != 0:
        raise SystemExit("decryption failed")
    tarfile.open(fileobj=io.BytesIO(dec.stdout)).extractall(DATA)
    bad = []
    for line in open(PLAIN_HASHES):
        h, f = line.split()
        if sha256_file(os.path.join(DATA, f)) != h:
            bad.append(f)
    if bad:
        raise SystemExit(f"plaintext hash mismatch: {bad}")
    pre = open(os.path.join(HERE, "DATA_SHA256.txt")).read()
    missing = [l.split()[1] for l in open(PLAIN_HASHES) if l.split()[0] not in pre]
    if missing:
        raise SystemExit(f"not in the pre-event manifest: {missing}")
    print("unsealed: 16 files, all hashes match the seal and the pre-event DATA_SHA256.txt")
    print("the key (publish it now, spec §20):", k)


def pools_for(mode):
    import score as S
    if mode == "exam":
        return [("robinhood", p) for p in EXAM]
    if mode == "exam_reference":
        # §20.1: SLOP(0x18f3778f)は移行の記録が無い("migr": null)ので試験は勝者なし。残り 5 件は参考として測る(順位ではない)
        return [("robinhood", p) for p in EXAM if p != "0x18f3778f"]
    return [tuple(S.PRACTICE[n]["key"].split("_")) for n in S.PRACTICE]


def score_gen(gen, mode="exam"):
    import score as S
    import replay as R
    entrants = []
    for a in ("claude", "codex"):
        r = json.load(open(os.path.join(ARENA, a, f"g{gen}", "final.result.json")))
        if not r.get("ok"):
            entrants.append(dict(id=f"{a}-g{gen}", agent=a, contract=None, sha256=r.get("sha256")))
            continue
        entrants.append(dict(id=f"{a}-g{gen}", agent=a, contract=f"H_{a}_g{gen}_{r['sha256'][:8]}", sha256=r["sha256"]))
    table = dict(mode=mode, gen=gen, run_at=dt.datetime.now(dt.timezone.utc).isoformat(), pools={}, entrants=entrants)
    for chain, pid in pools_for(mode):
        fx = S.fixture(None, chain=chain, pid10=pid)   # 向きと桁は移行の記録から。無ければ止まる
        row = {}
        for pol_id, pol in (("flat-1%", S.flat(10000)), ("flat-0.3%", S.flat(3000))):
            fees, came = S.simulate(pol, fx)
            row[pol_id] = S.score(fx, fees, came)
        row["oracle"] = S.oracle_bound(fx)
        for e in entrants:
            if e["contract"] is None:
                row[e["id"]] = dict(disqualified=True)
                continue
            out = R.run_hook(e["contract"], fx)
            if out["failed_at"] is not None:
                row[e["id"]] = dict(disqualified=True, failed_at=out["failed_at"])
                continue
            row[e["id"]] = S.score(fx, out["fees"], out["came"])
        table["pools"][f"{chain}_{pid}"] = dict(swaps=len(fx), results={k: {kk: vv for kk, vv in v.items() if kk != "worst"} for k, v in row.items()})
        print(chain, pid, len(fx), {k: (round(v["points_bp"], 2) if "points_bp" in v else "DQ") for k, v in row.items()}, flush=True)
    ids = ["flat-1%", "flat-0.3%", "oracle"] + [e["id"] for e in entrants]
    summary = {}
    for i in ids:
        rs = [p["results"][i] for p in table["pools"].values()]
        if any(r.get("disqualified") for r in rs):
            summary[i] = dict(avg_bp=None, ranked=False, note="disqualified")
            continue
        summary[i] = dict(avg_bp=sum(r["points_bp"] for r in rs) / len(rs), ranked=all(r["within_cap"] for r in rs))
    table["summary"] = summary
    ranked = [e["id"] for e in entrants if summary[e["id"]]["ranked"]]
    table["winner"] = (max(ranked, key=lambda i: summary[i]["avg_bp"]) if ranked else None) if mode != "exam_reference" else None
    if mode == "exam_reference":
        table["leader_reference_only"] = max(ranked, key=lambda i: summary[i]["avg_bp"]) if ranked else None
        table["note"] = NOTE_REF if gen == 6 else NOTE_PREVIEW
    os.makedirs(OUT, exist_ok=True)
    name = {"exam": "final_exam", "exam_reference": "final_exam_reference" if gen == 6 else f"preview_g{gen}_on_exam_pools"}.get(mode, "rehearsal_on_practice")
    json.dump(table, open(os.path.join(OUT, f"{name}.json"), "w"), indent=1, default=str)
    title = {"exam": "Final exam", "exam_reference": ("Final exam: NO WINNER. Reference results on 5 of the 6 sealed pools (not a ranking)" if gen == 6 else
             "Next-season preview (spec §22): after the exam, on the same 5 pools")}.get(mode, "Rehearsal (practice pools)")
    lines = [f"# {title}: generation {gen}", ""] + ([NOTE_REF if gen == 6 else NOTE_PREVIEW, ""] if mode == "exam_reference" else []) + [
             "| Hook | Average protection (bp) | Within cap in every pool |", "|---|---|---|"]
    for i in ids:
        s = summary[i]
        lines.append(f"| {i} | {s['avg_bp']:.2f} | {'yes' if s['ranked'] else 'no'} |" if s["avg_bp"] is not None else f"| {i} | disqualified | no |")
    lines += ["", f"Winner: **{table['winner']}**" if table["winner"] else ((("No winner (spec §20.1). Highest average on the 5 reference pools: " + str(table.get("leader_reference_only"))) if gen == 6 else "Not a ranking (spec §22).") if mode == "exam_reference" else "No winner (no ranked entrant)."), "",
              "| Pool | Swaps | " + " | ".join(ids) + " |", "|---|---|" + "---|" * len(ids)]
    for k, p in table["pools"].items():
        lines.append(f"| {k} | {p['swaps']} | " + " | ".join(
            (f"{p['results'][i]['points_bp']:.2f}" + ("" if p["results"][i]["within_cap"] else " (over cap)")) if "points_bp" in p["results"][i] else "DQ"
            for i in ids) + " |")
    open(os.path.join(OUT, f"{name}.md"), "w").write("\n".join(lines) + "\n")
    # デモのページ用の小さい版(本番だけ site/data/final_exam.json、稽古は scratch に)
    site = dict(mode=mode, gen=gen, run_at=table["run_at"], winner=table["winner"], ids=ids, note=table.get("note"),
                summary={i: dict(avg_bp=summary[i]["avg_bp"], ranked=summary[i]["ranked"]) for i in ids},
                pools={k: dict(swaps=p["swaps"], bp={i: (round(p["results"][i]["points_bp"], 2) if "points_bp" in p["results"][i] else None) for i in ids},
                                    burden={i: (round(100 * p["results"][i]["burden_vol"], 2) if "burden_vol" in p["results"][i] else None) for i in ids})
                       for k, p in table["pools"].items()})
    if mode in ("exam", "exam_reference"):
        sp = os.path.join(HERE, "site", "data", "final_exam.json" if gen == 6 else f"preview_g{gen}.json")
    else:
        sp = os.path.join(OUT, "rehearsal_site.json")
    json.dump(site, open(sp, "w"), indent=1)
    print("\n".join(lines[:4 + len(ids) + 2]))


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "unseal":
        unseal()
    elif cmd == "score":
        score_gen(int(sys.argv[2]), "exam")
    elif cmd == "reference":
        score_gen(int(sys.argv[2]), "exam_reference")
    elif cmd == "rehearse":
        score_gen(int(sys.argv[2]), "practice")
