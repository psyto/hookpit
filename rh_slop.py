"""SLOP(Robinhood Chain、$988k、独自 strategy 0x037af830)は LBPStrategy の Migrated が無いので、strategy のログの tx から直接 migrate を組み立てて測る。
usage: python3 rh_slop.py -> data/lp_robinhood_slop.json"""
import json,rpc,measure
from eth_abi import decode
TX="0x25e64d72e0cb87bf260fc49fcf71e750ba6795b179e0cea605e3f7e6f36b0173"
INIT="0xdd466e674ea557f56295e2d0218a125ea4b4f0f6f3307b95f85e6110838d6438"; MODL="0xf208f4912782fd25c7f114ca3723a2d5dd6f3bcc3ac8db5af63baa85f711d5ec"
PM="0x8366a39cc670b4001a1121b8f6a443a643e40951"
a=[x for x in json.load(open("data/newchains/robinhood_catalog.json")) if x["tokSym"]=="SLOP"][0]
r=rpc.call("robinhood","eth_getTransactionReceipt",[TX])
l=[x for x in r["logs"] if x["address"].lower()==PM and x["topics"][0]==INIT][0]
fee,ts,hook,sp,tick=decode(["uint24","int24","address","uint160","int24"],bytes.fromhex(l["data"][2:])); pid=l["topics"][1]
mods=[list(decode(["int24","int24","int256","bytes32"],bytes.fromhex(x["data"][2:]))[:3]) for x in r["logs"] if x["address"].lower()==PM and x["topics"][0]==MODL and x["topics"][1]==pid]
a["migr"]=dict(tx=TX,block=int(r["blockNumber"],16),poolId=pid,currency0="0x"+l["topics"][2][26:],currency1="0x"+l["topics"][3][26:],fee=fee,tickSpacing=ts,hooks=hook,sqrtPriceX96=sp,tick=tick,positions=mods)
res=measure.run("robinhood",a)
sm=measure.summarize(a,res,1.0); sm.update(chain="robinhood",tok="SLOP",cur="USDG",poolId=pid,hooks=hook,fee=fee,migrBlock=a["migr"]["block"],migrTx=TX,raisedUSD=a["raisedUSD"],positions=mods)
json.dump(res["day"],open(f"data/swaps_robinhood_{pid[:10]}.json","w"))
json.dump(sm,open("data/lp_robinhood_slop.json","w"),indent=1,default=str)
print(json.dumps({k:v for k,v in sm.items() if k!="top5"},default=str))
