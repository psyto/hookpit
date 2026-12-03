"""提出された hook の検査(仕様 §4・§19.2)。違反が 1 つでもあれば失格。

    python3 tools/check_hook.py path/to/Hook.sol ContractName

1. ソースの字句: 禁止の語、アドレスの直書き、32 バイトを超える定数の列、数値の定数の数、土台の関数の上書き、import の範囲。
2. バイトコード: 外部呼び出し・作成・自己破壊の命令の数を、同じ土台の最小の hook(FlatFee)と比べる。
   土台の外で外部呼び出しを足せば数が増える。PUSH のデータは命令として数えない。
"""
import json, os, re, subprocess, sys, tempfile, shutil

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTRACTS = os.path.join(HERE, "contracts")

BANNED_WORDS = [r"\bdelegatecall\b", r"\bselfdestruct\b", r"\bcallcode\b", r"\bnew\s+[A-Z]", r"\bcreate2?\s*\(",
                r"\.call\s*[\({]", r"\.staticcall\s*\(", r"\.delegatecall\s*\(", r"\.transfer\s*\(", r"\.send\s*\(",
                r"\bextcodecopy\b", r"\bextcodesize\b", r"\bextcodehash\b", r"\bblockhash\b", r"\bblobhash\b",
                r"\bsstore\b", r"\bsload\b", r"\bmstore8?\b", r"\bcalldatacopy\b", r"\breturndatacopy\b", r"\bcodecopy\b",
                r"\bgasleft\s*\(", r"\bgas\s*\(\s*\)", r"\bcoinbase\b", r"\bprevrandao\b", r"\bdifficulty\b", r"\bchainid\b"]
ALLOWED_IMPORT_PREFIXES = ("../HookpitBase.sol", "./HookpitBase.sol", "@uniswap/v4-core/src/")
BASE_FUNCS = ["getHookPermissions", "_beforeSwap", "_afterSwap", "_beforeInitialize", "_afterInitialize", "beforeSwap",
              "afterSwap", "beforeInitialize", "afterInitialize", "supportsInterface", "_price", "_liquidity", "validateHookAddress"]
MAX_NUM_LITERALS = 64
CALLISH = {0xF1: "CALL", 0xF2: "CALLCODE", 0xF4: "DELEGATECALL", 0xFA: "STATICCALL", 0xF0: "CREATE", 0xF5: "CREATE2", 0xFF: "SELFDESTRUCT"}


def strip_comments(src):
    src = re.sub(r"/\*.*?\*/", "", src, flags=re.S)
    return re.sub(r"//[^\n]*", "", src)


def check_source(src):
    errs = []
    code = strip_comments(src)
    nostr = re.sub(r'"(?:\\.|[^"\\])*"', '""', code)
    for w in BANNED_WORDS:
        if re.search(w, nostr):
            errs.append(f"banned construct: {w}")
    for m in re.finditer(r"\bassembly\b[^{]*\{(.*?)\}", nostr, flags=re.S):
        body = m.group(1)
        ops = set(re.findall(r"\b([a-z][a-z0-9]*)\s*\(", body))
        bad = ops - {"tload", "tstore", "add", "sub", "mul", "div", "eq", "lt", "gt", "iszero", "and", "or", "not", "shl", "shr"}
        if bad:
            errs.append(f"assembly may only use tload/tstore and arithmetic, found: {sorted(bad)}")
    if re.search(r"\binterface\b", nostr):
        errs.append("declares an interface (calls to other contracts are not allowed)")
    if re.search(r"\b(?!IPoolManager\b)[A-Z]\w*\s*\([^()]*\)\s*\.\s*\w+\s*\(", nostr):
        errs.append("calls a function on another contract")
    if re.search(r"\bpoolManager\s*\.", nostr):
        errs.append("calls the pool manager directly (use _price/_liquidity)")
    if re.search(r"0x[0-9a-fA-F]{40}\b", nostr):
        errs.append("address literal")
    for lit in re.findall(r"hex\"([0-9a-fA-F]*)\"", code) + re.findall(r"0x([0-9a-fA-F]{65,})", nostr):
        if len(lit) > 64:
            errs.append("constant longer than 32 bytes")
    no_imports = re.sub(r"^\s*import\s[^;]*;", "", code, flags=re.M)
    for s in re.findall(r'"((?:\\.|[^"\\])*)"', no_imports):
        if len(s.encode()) > 32:
            errs.append("string constant longer than 32 bytes")
    nums = re.findall(r"(?<![A-Za-z0-9_])(?:0x[0-9a-fA-F]+|\d[\d_]*(?:e\d+)?)(?![A-Za-z0-9_])", nostr)
    nums = [n for n in nums if n not in ("0", "1")]
    if len(nums) > MAX_NUM_LITERALS:
        errs.append(f"{len(nums)} numeric literals (max {MAX_NUM_LITERALS})")
    if re.search(r"\[\s*\d+\s*\]\s*(?:public|private|internal|constant|immutable|memory)?\s*[A-Za-z_]+\s*=\s*\[", nostr):
        errs.append("constant array")
    for f in BASE_FUNCS:
        if re.search(rf"\bfunction\s+{f}\s*\(", nostr):
            errs.append(f"redefines base function {f}")
    for imp in re.findall(r"import\s+[^;]*?[\"']([^\"']+)[\"']", code):
        if not imp.startswith(ALLOWED_IMPORT_PREFIXES):
            errs.append(f"import not allowed: {imp}")
    if not re.search(r"\bfunction\s+_fee\s*\(", nostr) or not re.search(r"\bfunction\s+_observe\s*\(", nostr):
        errs.append("must define _fee and _observe")
    return errs


def opcodes(runtime_hex):
    b = bytes.fromhex(runtime_hex[2:] if runtime_hex.startswith("0x") else runtime_hex)
    if len(b) > 2:
        b = b[: len(b) - 2 - int.from_bytes(b[-2:], "big")]   # 末尾の CBOR のメタデータは命令ではない
    i, counts = 0, {}
    while i < len(b):
        op = b[i]
        if op in CALLISH:
            counts[CALLISH[op]] = counts.get(CALLISH[op], 0) + 1
        if 0x60 <= op <= 0x7F:
            i += op - 0x5F
        i += 1
    return counts


def build_and_count(sol_path, contract):
    """contracts/ の一時ディレクトリに置いてコンパイルし、runtime の命令を数える。"""
    tmpdir = os.path.join(CONTRACTS, "src", "_check")
    os.makedirs(tmpdir, exist_ok=True)
    dst = os.path.join(tmpdir, os.path.basename(sol_path))
    src = open(sol_path).read().replace('"../HookpitBase.sol"', '"../HookpitBase.sol"').replace('"./HookpitBase.sol"', '"../HookpitBase.sol"')
    open(dst, "w").write(src)
    try:
        r = subprocess.run(["forge", "build", "--quiet", "--skip", "script", "--skip", "test"], cwd=CONTRACTS, capture_output=True, text=True)
        if r.returncode != 0:
            return None, r.stderr[-2000:] + r.stdout[-2000:]
        art = json.load(open(os.path.join(CONTRACTS, "out", os.path.basename(sol_path), f"{contract}.json")))
        return art["deployedBytecode"]["object"], None
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


def reference_counts():
    art = json.load(open(os.path.join(CONTRACTS, "out", "RefReads.sol", "RefReads.json")))
    return opcodes(art["deployedBytecode"]["object"])


def check(sol_path, contract):
    errs = check_source(open(sol_path).read())
    code, err = build_and_count(sol_path, contract)
    if err:
        return errs + [f"does not compile: {err}"]
    got, ref = opcodes(code), reference_counts()
    for k in CALLISH.values():
        if got.get(k, 0) > ref.get(k, 0):
            errs.append(f"bytecode has {got.get(k, 0)} {k} (base hook has {ref.get(k, 0)})")
    if len(code) // 2 - 1 > 24576:
        errs.append("runtime code larger than 24,576 bytes")
    return errs


if __name__ == "__main__":
    e = check(sys.argv[1], sys.argv[2])
    print(json.dumps(dict(ok=not e, errors=e), indent=1))
    sys.exit(0 if not e else 1)
