"""Draws what blockers.gd listed, and a track over it: python3 scratch/kart/plot.py bl.json out.png [data/kart/x.json]"""
import json, math, sys
from PIL import Image, ImageDraw
b = json.load(open(sys.argv[1])); K = 6; X0, Z0 = -112, -108; W, H = 160, 150
im = Image.new("RGB", (W*K, H*K), "white"); d = ImageDraw.Draw(im)
T = lambda x, z: ((x-X0)*K, (z-Z0)*K)
for x in range(-110, 48, 10):
    d.line([T(x, Z0), T(x, Z0+H)], fill="#ddd"); d.text(T(x, Z0+1), str(x), fill="#888")
for z in range(-100, 42, 10):
    d.line([T(X0, z), T(X0+W, z)], fill="#ddd"); d.text(T(X0+1, z), str(z), fill="#888")
for q in b:
    x, z = q["c"]
    if "r" in q:
        c = "#f99" if q.get("mover") or "home" in q else "#48f" if q.get("word") == "lamp" else "#c80" if q.get("word") else "#393" if "top" in q else "#b3b"
        r = q["r"]; d.ellipse([T(x-r, z-r), T(x+r, z+r)], fill=c)
    else:
        a = math.radians(q["yaw"]); pts = []
        for sx, sz in ((1,1),(1,-1),(-1,-1),(-1,1)):
            u, v = sx*q["hx"], sz*q["hz"]
            pts.append(T(x+u*math.cos(-a)-v*math.sin(-a), z+u*math.sin(-a)+v*math.cos(-a)))
        d.polygon(pts, fill="#777")
if len(sys.argv) > 3:
    p = json.load(open(sys.argv[3]))["points"]; n = len(p)
    def cr(i, t):
        a, b_, c, e = (p[(i+k) % n] for k in (-1, 0, 1, 2))
        return [0.5*(2*b_[j]+(c[j]-a[j])*t+(2*a[j]-5*b_[j]+4*c[j]-e[j])*t*t+(3*b_[j]-a[j]-3*c[j]+e[j])*t**3) for j in (0, 1, 3)]
    P = [cr(i, t/12) for i in range(n) for t in range(12)]
    for i, (x, z, w) in enumerate(P):
        x2, z2, _ = P[(i+1) % len(P)]; l = math.hypot(x2-x, z2-z) or 1; tx, tz = (x2-x)/l, (z2-z)/l
        for s in (-1, 1): d.ellipse([T(x-tz*w*s-.3, z+tx*w*s-.3), T(x-tz*w*s+.3, z+tx*w*s+.3)], fill="red")
    for i, q in enumerate(p): d.text(T(q[0], q[1]), str(i), fill="red")
L=sum(math.dist(P[i][:2],P[(i+1)%len(P)][:2]) for i in range(len(P))); print("lap",round(L)); im.save(sys.argv[2])
