"""What stands inside a circuit's barriers: python3 scratch/kart/overlaps.py bl.json data/kart/x.json (movers and small things left out)"""
import json, math, sys
b = json.load(open(sys.argv[1])); p = json.load(open(sys.argv[2]))["points"]; n = len(p)
def cr(i, t):
    a, q, c, e = (p[(i+k) % n] for k in (-1, 0, 1, 2))
    return [0.5*(2*q[j]+(c[j]-a[j])*t+(2*a[j]-5*q[j]+4*c[j]-e[j])*t*t+(3*q[j]-a[j]-3*c[j]+e[j])*t**3) for j in (0, 1, 3)]
P = [(*cr(i, t/16), i + t/16) for i in range(n) for t in range(16)]
for q in b:
    if "mover" in q or "home" in q or q.get("r", 9) < 0.7: continue
    x, z = q["c"]; best = None
    for px, pz, w, at in P:
        if "hx" in q:
            a = math.radians(q["yaw"]); dx, dz = px-x, pz-z
            u, v = dx*math.cos(a)-dz*math.sin(a), dx*math.sin(a)+dz*math.cos(a)
            d = math.hypot(max(abs(u)-q["hx"], 0), max(abs(v)-q["hz"], 0))
        else: d = math.hypot(px-x, pz-z)-q["r"]
        if best is None or w-d > best[0]: best = (w-d, at)
    if best[0] > 0.1: print("in by %.1f near point %.1f at %.1f,%.1f" % (best[0], best[1], x, z), {k: v for k, v in q.items() if k in ("r", "word", "hx", "hz", "model", "house", "top", "wide")})
