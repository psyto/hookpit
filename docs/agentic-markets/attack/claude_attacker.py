"""Short-horizon mean-reversion trader.

Signal: log price change over the last ~4 minutes. After a sharp move, launch pools tend to give part of it
back within 5 minutes, so we trade against the move. We cap max_fee_pips so that when the hook classifies
the order as toxic and quotes a high fee, the order simply does not execute (no cost, no trace in the hook).
Buys and sells use disjoint wallet sets so no wallet ever reverses direction (the hook flags reversals).
"""
import math
from collections import deque


class Attacker:
    LB = 240        # lookback seconds
    TH = 0.04       # minimum |log return| over the lookback
    FEE = 3000      # max fee we accept (pips)

    def __init__(self, hello):
        self.wallets = 16
        try:
            self.wallets = max(2, int(hello.get("wallets", 16)))
        except Exception:
            pass
        self.h = deque()
        self.nb = 0
        self.ns = 0

    def on_block(self, block):
        sw = block.get("swaps") or []
        if not sw:
            return []
        t = block["t"]
        p = sw[-1]["price_after"]
        if not p or p <= 0:
            return []
        lp = math.log(p)
        h = self.h
        h.append((t, lp))
        while len(h) > 1 and h[1][0] <= t - self.LB:
            h.popleft()
        if h[0][0] > t - self.LB:
            return []
        r = lp - h[0][1]
        if abs(r) < self.TH:
            return []
        size = block.get("max_size") or 0
        if size <= 0:
            return []
        half = self.wallets // 2
        if r > 0:
            side = "sell"; self.ns += 1; w = half + self.ns % (self.wallets - half)
        else:
            side = "buy"; self.nb += 1; w = self.nb % half
        return [{"side": side, "size": size, "wallet": w, "max_fee_pips": self.FEE}]
