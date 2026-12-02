import json, glob, math, sys
sys.path.insert(0, '.')
MAIN = {"Aztec": "ethereum_0xce2899b1", "UMIA": "base_0xbc6683f3", "wOCT": "ethereum_0x5eb459d3",
        "FOLD": "ethereum_0x909e4a02", "BALANCE": "ethereum_0xd262227c"}
LP = {e["poolId"][:10]: e for e in json.load(open("data/lp_all.json"))}
def load(key):
    sw = json.load(open(glob.glob(f"data/swaps_{key}.json")[0])); sw.sort(key=lambda s: (s["n"], s["i"]))
    t0 = sw[0]["t"]; return [s for s in sw if s["t"]-t0 <= 86400 and s.get("m5") is not None], t0
flat = lambda f: (lambda s,t0: f)
decay = lambda f0,tau: (lambda s,t0: max(0.003, f0*math.exp(-(s["t"]-t0)/tau)))
POL = {"actual":None,"flat0.3%":flat(.003),"flat1%":flat(.01),"flat3%":flat(.03),"flat10%":flat(.10),
       "decay5%/1h":decay(.05,3600),"decay5%/4h":decay(.05,4*3600),"oracle(toxic only 10%)":"oracle"}
for name,key in MAIN.items():
    sw,t0 = load(key); usd = LP[key.split("_")[1][:10]]["usdper"]
    print(f"\n{name} n={len(sw)}")
    for pn,pol in POL.items():
        lp=0; bfee=0; bvol=0; tox_left=0
        for s in sw:
            N=abs(s["uc"]); pre=s["m5"]-s["feeRev"]; edge=-pre
            if pol is None: f=s["fee"]
            elif pol=="oracle": f=0.10 if edge>0 else 0.003
            else: f=pol(s,t0)
            if edge>0 and edge<=f*N: tox_left+=1; continue   # M2: toxic trade leaves
            lp+=pre+f*N
            if edge<=0: bfee+=f*N; bvol+=N
        print(f"  {pn:24s} LP(M2) {lp*usd:>11,.0f}  benign avg fee {100*bfee/bvol:5.2f}%  benign fees ${bfee*usd:>10,.0f}  toxic left {tox_left}")
