"""Does each landscape draft leave alone what must survive?  python3 scratch/divide_land/check.py <stands.json>
Measures every feature against the race lap (as raced, 5 m each side), streets, houses as built, and the quest's places."""
import json, math, sys
plan = json.load(open("scratch/divide_land/plan.json")); town = json.load(open("data/town_maps/divide.json"))
stands = json.load(open(sys.argv[1])); race = json.load(open("data/kart/divide.json"))
lap = [p[:2] for p in race["points"]]
race2 = json.load(open("data/kart/divide_race.json"))
spots = {"drain handle/tenement": (42.8, 153.4), "warren": (111.9, 56.3), "longhouse": (124.7, 104.7), "winch deck": (107.1, 197), "handle in the mud": (112.6, 190.6),
  "Tad lands": (99.5, 142), "Tad stops": (99.5, 166), "ferry west": (80, 188), "ferry east": (154, 176), "Tad's garage": race2["garage"]["at"], "race starter": race2["host"]["at"],
  "gate west": (86, 204), "gate east": (143, 205)}
def seg(p, a, b):
    dx, dy = b[0]-a[0], b[1]-a[1]; t = max(0, min(1, ((p[0]-a[0])*dx+(p[1]-a[1])*dy)/((dx*dx+dy*dy) or 1)))
    return math.hypot(p[0]-a[0]-t*dx, p[1]-a[1]-t*dy)
def smooth(p, closed):
    n = len(p); out = []
    for i in range(n if closed else n-1):
        b, c = p[i], p[(i+1) % n]; a = p[i-1] if closed or i else b; d = p[(i+2) % n] if closed or i+2 < n else c
        for k in range(8):
            t = k/8; out.append([.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0, 1)])
    return out + ([] if closed else [p[-1]])
def inside(p, l):
    r = False
    for i in range(len(l)):
        a, b = l[i], l[i-1]
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]: r = not r
    return r
def gap(p, f):
    """metres from a point to the feature's edge, negative inside"""
    k = f["kind"]
    if k in ("rocks", "stacks"): return min(math.dist(p, q[:2])-q[2] for q in f["pts"])
    closed = k in ("pond", "estuary", "cliff", "beach"); l = smooth(f["pts"], closed)
    d = min(seg(p, l[i], l[(i+1) % len(l)]) for i in range(len(l) if closed else len(l)-1))
    if closed: return (-d if inside(p, l) else d) - (f["face"][1]*.5 if k == "cliff" else 0)
    return d - f.get("w", 4)/2
bad = 0
for key, draft in plan.items():
    for f in draft["features"]:
        if f["kind"] in ("cave", "fall", "path"): continue
        say = lambda t: print(f"  {key} {f['id']}: {t}")
        g = min(gap(p, f) for p in lap)
        if g < 6: bad += 1; say(f"LAP only {g:.1f} m from its middle")
        for n, p in spots.items():
            if gap(p, f) < 5: bad += 1; say(f"QUEST {n} {gap(p, f):.1f} m")
        for h in stands["houses"]:
            if h[2] < 2.5: continue   # posts and jars
            c, s = math.cos(h[4]), math.sin(h[4])
            d = min(gap((h[0]+c*u*h[2]/2-s*v*h[3]/2, h[1]+s*u*h[2]/2+c*v*h[3]/2), f) for u in (-1, 0, 1) for v in (-1, 0, 1))
            if d < 1: bad += 1; say(f"HOUSE at {h[0]:.0f},{h[1]:.0f} {h[5]} {d:.1f} m")
        for w in town["ways"]:
            if w["kind"] in ("creek", "ferry") or w["id"] in f.get("crosses", []): continue
            d = min(gap(p, f) for p in w["line"]) - w["w"]/2
            if d < 1: bad += 1; say(f"WAY {w['name']} {d:.1f} m")
print("PASS" if not bad else f"{bad} clashes")
