import math,bisect
class Attacker:
 def __init__(self,hello):
  self.ts=[];self.ps=[];self.w=[0,8];self.initial=None;self.launch_pred=None;self.flow=0.;self.vol=0.
 def on_block(self,b):
  ss=b.get('swaps',[])
  if not ss:return []
  t=b['t'];p=math.log(ss[-1]['price_after'])
  if self.initial is None:self.initial=math.log(ss[0]['price_before'])
  for s in ss:
   self.flow+=s['size']*(1 if s['buy'] else -1);self.vol+=s['size']
  self.ts.append(t);self.ps.append(p)
  j=max(0,bisect.bisect_right(self.ts,t-300)-1)
  mom=p-self.ps[j]
  pred=-.3*mom
  if t<300:
   imbalance=self.flow/max(self.vol,1e-30)
   impulse=p-self.initial
   # A launch dominated by one side tends to continue its initial price discovery.
   if self.launch_pred is None:self.launch_pred=.4*impulse if abs(imbalance)>.8 else -.4*impulse
   pred=self.launch_pred
  if t>=300:return []
  if abs(pred)<.006:return []
  side=int(pred<0);wallet=self.w[side];self.w[side]=(wallet//8)*8+(wallet+1)%8
  cap=100000
  return [dict(side='sell' if side else 'buy',size=b['max_size'],wallet=wallet,max_fee_pips=cap)]
