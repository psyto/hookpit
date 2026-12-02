"""4 チェーン以外(Robinhood Chain・Avalanche・Ink・XLayer・Arc・Elysium)の CCA と liquidity-launcher を公開 RPC で数える。
usage: python3 newchains.py CHAIN [threads]  -> data/newchains/CHAIN_logs.json
既存の data/auctions*.json には触らない。"""
import json,urllib.request,time,sys,concurrent.futures as cf
RPC={"robinhood":("https://rpc.mainnet.chain.robinhood.com",100000),
     "avalanche":("https://avalanche-c-chain-rpc.publicnode.com",50000),
     "ink":("https://rpc-gel.inkonchain.com",100000),
     "xlayer":("https://xlayer.drpc.org",10000),
     "elysium":("https://rpc.elysium.kinetiq.xyz",100000),
     "arc":("https://rpc.mainnet.arc.io",10000)}
F={"v2.1.0":"0x000000001F26a0044BaA66024e7b6599c61963F8","v2.0.0":"0x00cCa200BF124dBfA848937c553864f4B4CE0632",
   "v1.1.0":"0xCCccCcCAE7503Cac057829BF2811De42E16e0bD5","v1.0.0":"0x0000ccaDF55C911a2FbC0BB9d2942Aa77c6FAa1D"}
LAUNCHER="0x0000FffFBE8efE702c8703aE3477FF5dE3d319C0"
T_AUC="0x7ede475fad18ccf0039f2b956c4d43a8b4ed0853de4daaa8ae25299f331ae3b9"   # AuctionCreated
def call(ch,m,p,tries=8):
    u=RPC[ch][0];last=None
    for k in range(tries):
        try:
            r=json.load(urllib.request.urlopen(urllib.request.Request(u,data=json.dumps(dict(jsonrpc="2.0",id=1,method=m,params=p)).encode(),
                headers={"content-type":"application/json","User-Agent":"cca-measure"}),timeout=90))
            if "error" in r: last=r["error"]
            else: return r["result"]
        except Exception as e: last=e
        time.sleep(1+2*k)
    raise RuntimeError(f"{ch} {m} {last}")
def scan(ch,addrs,topics,frm,to,step,threads=8):
    rng=[(b,min(b+step-1,to)) for b in range(frm,to+1,step)]
    def one(r): return call(ch,"eth_getLogs",[dict(address=addrs,topics=topics,fromBlock=hex(r[0]),toBlock=hex(r[1]))])
    out=[]
    with cf.ThreadPoolExecutor(threads) as ex:
        for k,res in enumerate(ex.map(one,rng)):
            out+=res
            if k%200==0: print(ch,k,len(rng),len(out),file=sys.stderr,flush=True)
    return out
if __name__=="__main__":
    ch=sys.argv[1]; th=int(sys.argv[2]) if len(sys.argv)>2 else 8
    frm=int(sys.argv[3]) if len(sys.argv)>3 else 0
    head=int(call(ch,"eth_blockNumber",[]),16)-20
    codes={k:len(call(ch,"eth_getCode",[a,"latest"]))//2-1 for k,a in list(F.items())+[("launcher",LAUNCHER)]}
    live=[F[k] for k in F if codes[k]>0]
    print(ch,"head",head,codes,file=sys.stderr)
    auc=scan(ch,live,[T_AUC],frm,head,RPC[ch][1],th) if live else []
    lau=scan(ch,[LAUNCHER],[],frm,head,RPC[ch][1],th) if codes["launcher"]>0 else []
    json.dump(dict(chain=ch,frm=frm,head=head,codes=codes,auctions=auc,launcher=lau),open(f"data/newchains/{ch}_logs.json","w"),indent=1)
    print(ch,"auctions",len(auc),"launcher_logs",len(lau))
