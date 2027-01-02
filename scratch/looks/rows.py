"""Packs a looks-only district's streets with its houses and stands its landmarks (scratch: run by hand, then bake, lap.py, world.py).
    python3 scratch/looks/rows.py reach      then   scratch/looks/bake.sh reach"""
import json, math, random, sys
ID = sys.argv[1]
SRC = f"tools/town_map/maps/{ID}.json"
m = json.load(open(SRC)); b = json.load(open(f"data/town_maps/{ID}.json"))
kit = json.load(open(f"assets/houses/{ID}/kit.json"))["models"]
rnd = random.Random(7)
m["pins"] = [p for p in m["pins"] if not (p["id"].startswith("h") and p["id"][1:].isdigit())]
for w in m["ways"]:
    if w.get("houses"): w["houses"] = .001
ways = [(w, w["line"]) for w in b["ways"]]
W, H = m["size"]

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
GROW = {"water": 2.2, "mud": 0, "pond": 1.5, "cliff": 1.5, "gravel": 0, "thicket": 0, "space": .8}
if ID == "sunken": del GROW["mud"]                      # the whole of it stands on the sea floor
shapes = [(s["line"], s["layer"], s["name"]) for s in b["shapes"] + [{**q, "layer": "space"} for q in b.get("spaces", [])] if s["layer"] in GROW]
if ID == "sunken": shapes = [q for q in shapes if q[2] != "The sea floor"]
def corners(c, a, w, d):
    u, v = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    return [(c[0] + u[0] * w * x + v[0] * d * y, c[1] + u[1] * w * x + v[1] * d * y) for x in (-.5, -.25, 0, .25, .5) for y in (-.5, 0, .5)]
taken = []

def clash(c, a, w, d, wet=False, spare=.9):
    mine = corners(c, a, w, d)
    for wy, line in ways:                                      # a narrow way right through a wide house
        for q in line:
            x, y = q[0] - c[0], q[1] - c[1]
            if abs(x * math.cos(a) + y * math.sin(a)) < w / 2 + wy["w"] / 2 and abs(-x * math.sin(a) + y * math.cos(a)) < d / 2 + wy["w"] / 2: return True
    for q in mine:
        if not (4 < q[0] < W - 4 and 4 < q[1] < H - 4): return True
        for wy, line in ways:
            if off(q, line) < wy["w"] / 2 + spare: return True
        for l, layer, _ in shapes:
            if wet and layer in ("mud", "water"): continue
            g = GROW[layer]
            if inside(q, l) or (g and off(q, l + l[:1]) < g): return True
    if wet and not all(any(inside(q, l) for l, layer, _ in shapes if layer == "mud" or (ID == "market" and layer == "water")) for q in mine): return True
    for (c2, a2, w2, d2) in taken:
        if math.hypot(c[0] - c2[0], c[1] - c2[1]) > (w + d + w2 + d2) / 2: continue
        for A, B in ((mine, (c2, a2, w2, d2)), (corners(c2, a2, w2, d2), (c, a, w, d))):
            o, aa, ww, dd = B
            for q in A:
                x, y = q[0] - o[0], q[1] - o[1]
                lx, ly = x * math.cos(aa) + y * math.sin(aa), -x * math.sin(aa) + y * math.cos(aa)
                if abs(lx) < ww / 2 and abs(ly) < dd / 2: return True
    return False

def size(k):
    x0, x1, y0, y1 = kit[k]["box"]
    return x1 - x0 + .1, y1 - y0 + .1
n, last = 0, []
def stand(id, k, x, y, a, skin, wear=0, roof="tealtin"):
    """A landmark the map already has a pin for: what it is, and its plot the size of that."""
    w, d = size(k)
    p = next(p for p in m["pins"] if p["id"] == id)
    p.update({"x": x, "y": y, "w": round(w, 2), "d": round(d, 2), "a": a, "fixed": True, "model": k, "skin": skin, "wear": wear, "roof": roof})
def put(c, a, k, skin, wear):
    global n
    w, d = size(k)
    taken.append((c, a, w + .5, d + .5)); last.append(k)
    m["pins"].append({"id": f"h{n}", "kind": "building", "name": "", "x": round(c[0], 2), "y": round(c[1], 2), "w": round(w, 2), "d": round(d, 2), "a": round(math.degrees(a), 1), "fixed": True, "model": k, "skin": skin, "wear": wear})
    n += 1
def start():
    for p in m["pins"]:
        if p["kind"] == "building": taken.append(((p["x"], p["y"]), math.radians(p["a"]), p["w"] + 1.0, p["d"] + 1.0))
        elif p["kind"] == "boulder": taken.append(((p["x"], p["y"]), 0, 2 * p["r"] + 1, 2 * p["r"] + 1))
        elif p["kind"] == "exit": taken.append(((p["x"], p["y"]), 0, 16, 16))
b_way = {w["id"]: w for w in b["ways"]}
def row(wid, sides, kinds, skins, gap=(.4, 1.6), back=(0.0, 1.0), to=(0, 1), yard=.15, wears=(0, 0, 1), turn=.05, front=1.1, even=False):
    line = b_way[wid]["line"]; half = b_way[wid]["w"] / 2
    cum = [0]
    for i in range(1, len(line)): cum.append(cum[-1] + math.dist(line[i - 1], line[i]))
    for side in sides:
        s = cum[-1] * to[0] + 1
        while s < cum[-1] * to[1] - 2:
            i = min(max(j for j in range(len(cum)) if cum[j] <= s), len(line) - 2)
            t = (s - cum[i]) / (cum[i + 1] - cum[i]); p = [line[i][k] + (line[i + 1][k] - line[i][k]) * t for k in (0, 1)]
            dx, dy = [(line[i + 1][k] - line[i][k]) / (cum[i + 1] - cum[i]) for k in (0, 1)]
            nx, ny = -dy * side, dx * side
            done = False
            order = list(kinds); rnd.shuffle(order)
            order.sort(key=lambda k: last.count(k) + 3 * last[-2:].count(k) if even else last[-4:].count(k))      # even: as many of the wide ones as of the narrow
            for k in order:
                w, d = size(k)
                o = half + front + d / 2 + rnd.uniform(*back)
                c = (p[0] + nx * o, p[1] + ny * o)
                a = math.atan2(nx, -ny) + rnd.uniform(-turn, turn)                # its door looks (-sin a, cos a)
                if not clash(c, a, w, d, kit[k].get("water", False)):
                    put(c, a, k, skins[(n * 5 + len(last) // 7) % len(skins)], rnd.choice(wears))
                    s += w / 2 + rnd.uniform(*gap) + 2.6 + (6 if rnd.random() < yard else 0); done = True; break
            if not done: s += 1.0

def reach():
    stand("b3", "manor", 46, 130, -90, "swan")
    stand("b4", "title_office", 314, 106, 0, "sky")
    if not any(p["id"] == "b5" for p in m["pins"]): m["pins"].append({"id": "b5", "kind": "building", "name": "The orangery"})
    stand("b5", "orangery", 90, 92, 20, "swan")
    start()
    dry, wet = ["townhouse", "townhouse_2", "townhouse_3", "townhouse_4", "townhouse_5", "crescent"], ["sunk", "false_front", "sunk_2", "false_front_2"]
    skins = ["rose", "sky", "butter", "grey", "pistachio", "swan"]
    row("w2", (-1,), dry, skins); row("w3", (1,), dry, skins)
    row("w2", (1,), dry[:5], skins, yard=.5, gap=(1, 5)); row("w3", (-1,), dry[:5], skins, yard=.5, gap=(1, 5))
    for w in ("w4", "w5", "w6"):
        row(w, (1, -1), wet, skins, wears=(2, 1, 4, 2), turn=.14, gap=(.8, 2.5), yard=.25, front=.9)

def cypress():
    stand("b2", "manor_back", 160, 286, 0, "manor")
    stand("b3", "frog_porch", 78, 176, 0, "plum")
    stand("b4", "pie_window", 200, 176, 0, "fox")
    start()
    for x, y, r in GIANTS: taken.append(((x, y), 0, r * 2, r * 2))
    taken.append(((160, 264), 0, 62, 22))                 # the view of the manor's back
    taken.append(((174, 192), 0, 26, 20))                 # and of the tree with the butterflies
    taken.append(((78, 190), 0, 13, 15)); taken.append(((200, 189), 0, 12, 16))   # and of the porch, and the pies
    skins = ["fox", "plum", "fern", "moss", "berry", "grey"]
    tall = ["trunk_house", "trunk_house_2", "trunk_house_3", "parasol", "pods", "pods_2"]
    low = ["burrow", "burrow_2", "longleaf", "knees", "knees_2", "parasol_2"]
    row("w0", (1, -1), tall + low, skins, gap=(.3, 2.2), yard=.15, turn=.12)
    row("w1", (-1, 1), low + tall, skins, gap=(.3, 2.2), yard=.15, turn=.12)
    row("w2", (-1, 1), tall + low + ["knees_wet"], skins, gap=(.3, 2.2), yard=.15, turn=.12)
    row("w8", (-1, 1), ["knees_wet"], skins, wears=(2, 1, 4), gap=(1, 4), front=.9)
GIANTS = [tuple(g) for g in json.load(open(f"scratch/looks/{ID}.json")).get("giants", [])]   # x, z, radius: big trees its script stands, kept clear

def sluice():
    stand("b3", "clog", 130, 36, 0, "brick")
    stand("b4", "winch_hall", 76, 118, -90, "brick", roof="tin")
    stand("b5", "lodge", 77, 206, -90, "pale", roof="mosstin")
    start()
    for x, y in ((112.6, 128), (147.4, 128), (112.6, 200), (147.4, 200)): taken.append(((x, y + 2), 0, 7, 10))
    for x, y, r in GIANTS: taken.append(((x, y), 0, r * 2, r * 2))
    taken.append(((95, 118), 0, 12, 14)); taken.append(((92, 206), 0, 14, 12))
    skins = ["brick", "grey", "buff", "glazed", "pale"]
    every = ["kiln", "kiln_2", "boiler", "boiler_2", "sawtooth", "sawtooth_2", "gasholder", "stepped", "stepped_2", "stepped_3", "tank_tower"]
    for w, out in (("w0", 1), ("w1", -1)):
        row(w, (out,), every, skins, even=True, gap=(.3, 1.5), yard=.1)
        row(w, (out,), every, skins, even=True, gap=(.5, 3), yard=.3, front=14, turn=.2)
    row("w9", (1, -1), every, skins, even=True, gap=(.3, 2), yard=.15)
    row("w9", (1, -1), every, skins, even=True, gap=(.5, 4), yard=.3, front=13, turn=.2)
    row("w7", (1, -1), every, skins, even=True, gap=(.5, 2))

def sunken():
    stand("b1", "glass_garden", 110, 240, 8, "chalk", roof="tealtin")
    stand("b2", "library", 118, 120, 180, "chalk", roof="tealtin")
    stand("b3", "kitchen", 68, 203, 180, "chalk", roof="rust")
    start()
    for x, y, r in GIANTS: taken.append(((x, y), 0, r * 2, r * 2))
    taken.append(((118, 104), 0, 20, 14)); taken.append(((142, 240), 0, 20, 16))
    skins = ["chalk", "rose", "foam", "sand", "grey"]
    every = ["insula", "temple", "nautilus", "rotunda", "conch", "insula_2", "clam", "colossus", "aqueduct", "amphora", "stairhead", "temple_2", "nautilus_2", "conch_2", "amphora_2"]
    row("w0", (1, -1), every, skins, even=True, gap=(.3, 2), yard=.12, turn=.12)
    every.remove("nautilus_2")
    row("w0", (1, -1), every, skins, even=True, gap=(.5, 3), yard=.25, front=13, turn=.3)
    row("w3", (1, -1), every, skins, even=True, gap=(.3, 2)); row("w4", (1, -1), every, skins, even=True, gap=(.3, 2))
    row("w5", (1, -1), every, skins, even=True, gap=(1, 6), yard=.3)
    row("w1", (1, -1), every, skins, even=True, gap=(2, 8), yard=.4)

def market():
    stand("b4", "lantern_boat", 70, 218, 30, "jam", roof="rust")
    stand("b5", "barge", 172, 269, 0, "grey", roof="mosstin")
    stand("b6", "perch", 266, 217, 90, "parrot", roof="tin")
    start()
    for x, y, r in GIANTS: taken.append(((x, y), 0, r * 2, r * 2))
    taken.append(((166, 156), 0, 20, 17))
    skins = ["parrot", "jam", "fig", "custard", "milk", "lime"]
    boats = ["teapot", "junk", "boot", "carp", "galleon", "pumpkin", "snail", "tophat", "cheese", "junk", "paddler", "gramophone", "pie", "teacup"]
    for w in ("w3", "w8", "w13", "w4", "w5", "w6", "w7", "w9", "w10", "w11", "w12", "w14", "w15", "w16", "w17"):
        row(w, (1, -1), boats, skins, even=True, gap=(-.9, 1.0), yard=0, front=.5, back=(0, .5), turn=.09, wears=(0,))
    for w in ("w3", "w8", "w13"):       # and a second rank, and a third, waiting to get in
        row(w, (1, -1), boats, skins, even=True, gap=(0, 4), yard=.1, front=9, back=(0, 3), turn=.5, wears=(0,))
        row(w, (1, -1), boats, skins, even=True, gap=(2, 9), yard=.3, front=18, back=(0, 6), turn=1.2, wears=(0,))
    row("w1", (1, -1), boats, skins, even=True, gap=(6, 16), yard=.6, front=4.5, back=(0, 9), turn=.5, wears=(0,))
    shore = ["stern", "heap", "pavilion", "luggage", "barrels", "stern_2", "pavilion_2", "heap_2", "luggage_2", "barrels_2"]
    row("w0", (1, -1), shore, skins, even=True, gap=(.3, 1.6), yard=.12, turn=.08)
    row("w0", (1, -1), shore, skins, even=True, gap=(.5, 3), yard=.3, front=12, turn=.25)
    for w in ("w18", "w19", "w20", "w21"): row(w, (1, -1), shore, skins, even=True, gap=(.5, 3), yard=.25)

{"market": market, "sunken": sunken, "reach": reach, "cypress": cypress, "sluice": sluice}[ID]()
J = lambda v: json.dumps(v, ensure_ascii=False)
open(SRC, "w").write("{\n" + ",\n".join(f' "{k}": ' + ("[\n" + ",\n".join("  " + J(e) for e in v) + "\n ]" if isinstance(v, list) and v and isinstance(v[0], (dict, list)) else J(v)) for k, v in m.items()) + "\n}\n")
from collections import Counter
print("houses:", n, dict(Counter(last)), "triangles:", sum(kit[p["model"]]["triangles"] for p in m["pins"] if p.get("model")))
