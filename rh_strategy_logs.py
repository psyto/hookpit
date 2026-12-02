"""Robinhood Chain の LBPStrategy(0x05d5…6000・0xbf1a…e000)の全ログを取る。 -> data/newchains/robinhood_lbp_logs.json"""
import json,newchains as N
head=int(N.call("robinhood","eth_blockNumber",[]),16)-20
L=N.scan("robinhood",["0x05d552391067389ee44fec3924157ed33f976000","0xbf1aB81f7d534b2CC0Da76fcf4d541322bB0e000"],[],0,head,100000,8)
json.dump(dict(head=head,logs=L),open("data/newchains/robinhood_lbp_logs.json","w"))
import collections; print(len(L),collections.Counter((l["address"].lower()[:8],l["topics"][0][:10]) for l in L).most_common(20))
