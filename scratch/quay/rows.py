"""Packs the Quay's streets with houses, and draws its two decks (scratch: run by hand, then bake the map and run lap.py).
    python3 scratch/quay/rows.py"""
import json, math, random
SRC = "tools/town_map/maps/quay.json"
m = json.load(open(SRC)); b = json.load(open("data/town_maps/quay.json"))
kit = json.load(open("assets/houses/quay/kit.json"))["models"]
rnd = random.Random(7)
DECKS = [{"id": "s20", "layer": "space", "name": "Bell Square", "smooth": False, "houses": 0, "pts": [[139, 97], [150, 87.5], [172, 88.5], [176.5, 99], [165, 113], [154, 116.5]]},
         {"id": "s21", "layer": "space", "name": "The Wharf", "smooth": False, "houses": 0, "pts": [[233, 158], [246, 156], [258, 147], [264, 152], [261, 164], [248, 171.5], [234, 171.5]]}]
m["shapes"] = [s for s in m["shapes"] if s["layer"] != "space"] + DECKS
m["pins"] = [p for p in m["pins"] if not p["id"].startswith("h")]
for w in m["ways"]:
    if w.get("houses"): w["houses"] = .001
ways = [(w, w["line"]) for w in b["ways"]]
def seg(p, a, c):
    dx, dy = c[0] - a[0], c[1] - a[1]; L = dx * dx + dy * dy
    t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / L)) if L else 0
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)
off = lambda p, line: min(seg(p, line[i], line[i + 1]) for i in range(len(line) - 1))
def inside(p, l):
    r = False
    for i in range(len(l)):
        a, c = l[i], l[i - 1]
        if (a[1] > p[1]) != (c[1] > p[1]) and p[0] < (c[0] - a[0]) * (p[1] - a[1]) / (c[1] - a[1]) + a[0]: r = not r
    return r
bad = [(s["line"], {"water": 2.2, "mud": 0, "pond": 1.5, "cliff": 1.5, "gravel": 0, "thicket": 0}[s["layer"]], s["layer"]) for s in b["shapes"] if s["layer"] in ("water", "pond", "cliff", "gravel", "thicket")]
bad += [(d["pts"], .8, "deck") for d in DECKS]
taken = []
def corners(c, a, w, d):
    u, v = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    return [(c[0] + u[0] * w * x + v[0] * d * y, c[1] + u[1] * w * x + v[1] * d * y) for x in (-.5, 0, .5) for y in (-.5, 0, .5)]
for p in m["pins"]:
    if p["kind"] == "building": taken.append(((p["x"], p["y"]), math.radians(p["a"]), p["w"] + 1.0, p["d"] + 1.0))
    elif p["kind"] == "boulder": taken.append(((p["x"], p["y"]), 0, 2 * p["r"] + 1, 2 * p["r"] + 1))
    elif p["kind"] == "exit": taken.append(((p["x"], p["y"]), 0, 16, 16))
    elif p["id"] == "p6": taken.append(((p["x"], p["y"]), 0, 20, 20))
def clash(c, a, w, d):
    mine = corners(c, a, w, d)
    for q in mine:
        if not (4 < q[0] < 296 and 4 < q[1] < 276): return True
        for wy, line in ways:
            if off(q, line) < wy["w"] / 2 + .9: return True
        for l, grow, _ in bad:
            if inside(q, l) or (grow and off(q, l + l[:1]) < grow): return True
    for (c2, a2, w2, d2) in taken:
        if math.hypot(c[0] - c2[0], c[1] - c2[1]) > 14: continue
        for A, B in ((mine, (c2, a2, w2, d2)), (corners(c2, a2, w2, d2), (c, a, w, d))):
            o, aa, ww, dd = B
            for q in A:
                x, y = q[0] - o[0], q[1] - o[1]
                lx, ly = x * math.cos(aa) + y * math.sin(aa), -x * math.sin(aa) + y * math.cos(aa)
                if abs(lx) < ww / 2 and abs(ly) < dd / 2: return True
    return False
KINDS = ["net_hut", "stack", "net_hut_3", "twins", "net_hut_2", "wheelhouse"]
SKINS = ["ox", "tar", "slate", "grey", "pitch", "deep"]
n, last = 0, []
def row(wid, sides, gap=(.5, 2.2), back=(0.0, 1.2), to=(0, 1), yard=.25):
    global n
    line = b_way[wid]["line"]; half = b_way[wid]["w"] / 2
    cum = [0]
    for i in range(1, len(line)): cum.append(cum[-1] + math.dist(line[i - 1], line[i]))
    for side in sides:
        s = cum[-1] * to[0] + 1
        while s < cum[-1] * to[1] - 2:
            i = max(j for j in range(len(cum)) if cum[j] <= s); i = min(i, len(line) - 2)
            t = (s - cum[i]) / (cum[i + 1] - cum[i]); p = [line[i][k] + (line[i + 1][k] - line[i][k]) * t for k in (0, 1)]
            dx, dy = [(line[i + 1][k] - line[i][k]) / (cum[i + 1] - cum[i]) for k in (0, 1)]
            nx, ny = -dy * side, dx * side
            done = False
            order = KINDS[:]; rnd.shuffle(order)
            order.sort(key=lambda k: last[-3:].count(k))
            for k in order:
                x0, x1, y0, y1 = kit[k]["box"]; w, d = x1 - x0 + .1, y1 - y0 + .1
                o = half + 1.1 + d / 2 + rnd.uniform(*back)
                c = (p[0] + nx * o, p[1] + ny * o)
                a = math.atan2(nx, -ny) + rnd.uniform(-.06, .06)            # its door looks (-sin a, cos a)
                if not clash(c, a, w, d):
                    taken.append((c, a, w + .5, d + .5)); last.append(k)
                    skin = SKINS[(n * 5 + len(last) // 6) % 6] if n % 7 else "deep"
                    m["pins"].append({"id": f"h{n}", "kind": "building", "name": "", "x": round(c[0], 2), "y": round(c[1], 2), "w": round(w, 2), "d": round(d, 2), "a": round(math.degrees(a), 1), "fixed": True, "model": k, "skin": skin, "wear": rnd.choice([0, 1, 1, 2, 3])})
                    n += 1; s += w / 2 + rnd.uniform(*gap) + 2.6 + (5 if rnd.random() < yard else 0); done = True; break
            if not done: s += 1.0
b_way = {w["id"]: w for w in b["ways"]}
row("w1", (-1,), yard=.12)
row("w1", (1,), to=(0, .22)); row("w1", (1,), to=(.7, 1))
row("w2", (1, -1), yard=.1)
row("w3", (1,), yard=.45)
row("w4", (1, -1), yard=.75); row("w6", (1, -1), yard=.85); row("w9", (1, -1), yard=.3, to=(0, .6))
J = lambda v: json.dumps(v, ensure_ascii=False)
open(SRC, "w").write("{\n" + ",\n".join(f' "{k}": ' + ("[\n" + ",\n".join("  " + J(e) for e in v) + "\n ]" if isinstance(v, list) and v and isinstance(v[0], (dict, list)) else J(v)) for k, v in m.items()) + "\n}\n")
print("houses:", n)
