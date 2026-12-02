"""Robinhood Chain: LBPStrategy の Migrated(topic1=オークション)から migrate の tx を引き、receipt の Initialize/ModifyLiquidity で
poolId・hook・位置を読む。find_migration.py と同じ形の data/migr_robinhood.json を作る(graduated・$MIN 以上)。
usage: python3 rh_migr.py [MIN_USD]"""
import json,sys,rpc
from eth_abi import decode
MINUSD=float(sys.argv[1]) if len(sys.argv)>1 else 1000
INIT="0xdd466e674ea557f56295e2d0218a125ea4b4f0f6f3307b95f85e6110838d6438"; MODL="0xf208f4912782fd25c7f114ca3723a2d5dd6f3bcc3ac8db5af63baa85f711d5ec"
MIG="0xbcc36534419debbbf0f25857d1fef3e4bbce9527091c805e9a7da93dbfd828f4"
PM="0x8366a39cc670b4001a1121b8f6a443a643e40951"
L=json.load(open("data/newchains/robinhood_lbp_logs.json"))["logs"]
mig={"0x"+l["topics"][1][26:]:l for l in L if l["topics"][0]==MIG}
A=[a for a in json.load(open("data/newchains/robinhood_catalog.json")) if a["isGraduated"]==1 and (a["raisedUSD"] or 0)>=MINUSD]
out=[]
for a in A:
    a["chain"]="robinhood"; m=mig.get(a["auction"]); a["migr"]=None
    if m:
        r=rpc.call("robinhood","eth_getTransactionReceipt",[m["transactionHash"]])
        ini=[l for l in r["logs"] if l["address"].lower()==PM and l["topics"][0]==INIT]
        if ini:
            l=ini[0]; c0="0x"+l["topics"][2][26:]; c1="0x"+l["topics"][3][26:]
            fee,ts,hook,sp,tick=decode(["uint24","int24","address","uint160","int24"],bytes.fromhex(l["data"][2:])); pid=l["topics"][1]
            mods=[]
            for x in r["logs"]:
                if x["address"].lower()==PM and x["topics"][0]==MODL and x["topics"][1]==pid:
                    tl,tu,ld,salt=decode(["int24","int24","int256","bytes32"],bytes.fromhex(x["data"][2:])); mods.append([tl,tu,ld])
            a["migr"]=dict(tx=m["transactionHash"],block=int(r["blockNumber"],16),from_=r.get("from"),poolId=pid,currency0=c0,currency1=c1,fee=fee,tickSpacing=ts,hooks=hook,sqrtPriceX96=sp,tick=tick,positions=mods,strategy=m["address"])
    a["status"]="migrated" if a["migr"] else "no_migration_found"
    print(a["tokSym"],a["curSym"],round(a["raisedUSD"]),a["status"],a["migr"] and (a["migr"]["fee"],a["migr"]["hooks"],len(a["migr"]["positions"])),file=sys.stderr,flush=True)
    out.append(a)
json.dump(out,open("data/migr_robinhood.json","w"),indent=1)
print(len(out),sum(a["status"]=="migrated" for a in out))
