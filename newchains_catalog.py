"""newchains.py の AuctionCreated を解いて、今の状態(集めた額・約定値・graduated)を batch eth_call で読む。
usage: python3 newchains_catalog.py CHAIN -> data/newchains/CHAIN_catalog.json と月別表"""
import json,sys,time,bisect,collections,datetime,urllib.request
from eth_abi import decode
import newchains as N
ch=sys.argv[1]; URL=N.RPC[ch][0]
d=json.load(open(f"data/newchains/{ch}_logs.json"))
inv={v.lower():k for k,v in N.F.items()}
def batch(reqs,size=40):
    out=[None]*len(reqs)
    for s in range(0,len(reqs),size):
        body=[dict(jsonrpc="2.0",id=s+k,method=m,params=p) for k,(m,p) in enumerate(reqs[s:s+size])]
        for k in range(6):
            try:
                r=json.load(urllib.request.urlopen(urllib.request.Request(URL,data=json.dumps(body).encode(),headers={"content-type":"application/json","User-Agent":"cca-measure"}),timeout=90))
                for x in r:
                    if "result" in x: out[x["id"]]=x["result"]
                break
            except Exception as e: time.sleep(2+3*k)
    return out
def u(h): return int(h,16) if h and h!="0x" else None
def sym(h):
    if not h or h=="0x": return None
    b=bytes.fromhex(h[2:])
    try: return decode(["string"],b)[0]
    except Exception: return b.rstrip(b"\0").decode(errors="ignore")
A=[]
for it in d["auctions"]:
    amount,cfg=decode(["uint256","bytes"],bytes.fromhex(it["data"][2:]))
    p=decode(["(address,address,address,uint64,uint64,uint64,uint256,address,uint256,uint128,bytes)"],cfg)[0]
    A.append(dict(chain=ch,ver=inv[it["address"].lower()],block=int(it["blockNumber"],16),tx=it["transactionHash"],auction="0x"+it["topics"][1][26:],
        token="0x"+it["topics"][2][26:],amount=amount,currency=p[0].lower(),tokensRecipient=p[1],fundsRecipient=p[2].lower(),startBlock=p[3],endBlock=p[4],
        floorPriceQ96=p[8],requiredCurrencyRaised=p[9],validationHook=p[7]))
SEL=dict(currencyRaised="0x998ba4fc",clearingPrice="0x32a0f2d7",isGraduated="0x9e5f2602")
reqs=[("eth_call",[dict(to=a["auction"],data=s),"latest"]) for a in A for s in SEL.values()]
res=batch(reqs)
for i,a in enumerate(A):
    for j,k in enumerate(SEL): a[k]=u(res[i*3+j])
toks=sorted({a["token"] for a in A}|{a["currency"] for a in A}-{"0x"+"0"*40})
r2=batch([("eth_call",[dict(to=t,data=s),"latest"]) for t in toks for s in ("0x95d89b41","0x313ce567")])
ti={t:(sym(r2[2*i]),u(r2[2*i+1])) for i,t in enumerate(toks)}; ti["0x"+"0"*40]=("ETH",18)
for a in A: a["tokSym"],a["tokDec"]=ti.get(a["token"],(None,None)); a["curSym"],a["curDec"]=ti.get(a["currency"],(None,None))
# block -> time: 25 点で補間
blks=sorted({a["block"] for a in A}|{a["endBlock"] for a in A}); lo,hi=min(blks),int(N.call(ch,"eth_blockNumber",[]),16)
pts=[int(lo+k*(hi-lo)/40) for k in range(41)]
tt=batch([("eth_getBlockByNumber",[hex(n),False]) for n in pts],size=10)
P=sorted((n,u(t["timestamp"])) for n,t in zip(pts,tt) if t)
def bt(n):
    NN=[x[0] for x in P]; i=min(max(bisect.bisect_left(NN,n),1),len(P)-1); (n0,t0),(n1,t1)=P[i-1],P[i]; return t0+(t1-t0)*(n-n0)/(n1-n0)
eth=json.load(open("data/eth_usd_daily.json"))["prices"]; ET=[p[0]/1000 for p in eth]
def ethusd(t): i=max(0,min(len(ET)-1,bisect.bisect_left(ET,t))); return eth[i][1]
STABLE={"USDC","USDT","USD₮0","USDT0","DAI","USDS","USDG","USDe"}
for a in A:
    a["created"]=datetime.datetime.utcfromtimestamp(bt(a["block"])).strftime("%Y-%m-%d"); te=bt(a["endBlock"])
    a["end"]=datetime.datetime.utcfromtimestamp(te).strftime("%Y-%m-%d %H:%M")
    x=(a["currencyRaised"] or 0)/10**(a["curDec"] or 18); a["raised"]=x
    a["raisedUSD"]=x*ethusd(te) if a["curSym"] in("ETH","WETH") else x if a["curSym"] in STABLE else None
    a["amount"]=str(a["amount"]); a["floorPriceQ96"]=str(a["floorPriceQ96"]); a["requiredCurrencyRaised"]=str(a["requiredCurrencyRaised"])
json.dump(A,open(f"data/newchains/{ch}_catalog.json","w"),indent=1)
mon=collections.defaultdict(lambda:[0,0,0,0,0.0])
for a in A:
    k=a["created"][:7]; g=a["isGraduated"]==1; v=a["raisedUSD"] or 0
    mon[k][0]+=1; mon[k][1]+=g; mon[k][2]+=g and v>=1e4; mon[k][3]+=g and v>=1e5; mon[k][4]+=v if g else 0
print(ch,"month created graduated grad>=10k grad>=100k gradUSD")
for k in sorted(mon): print(k,*mon[k][:4],round(mon[k][4]))
print("total",len(A),"grad",sum(a["isGraduated"]==1 for a in A),"gradUSD",round(sum(a["raisedUSD"] or 0 for a in A if a["isGraduated"]==1)))
print("currencies",collections.Counter(a["curSym"] for a in A).most_common(8))
print("fundsRecipient top",collections.Counter(a["fundsRecipient"] for a in A).most_common(8))
