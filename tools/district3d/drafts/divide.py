"""Three draft layouts for The Divide (Tidesend), drawn as free shapes in metres. Planning only (THE-347): the game doesn't read this.

  pip install shapely networkx
  python3 tools/district3d/drafts/divide.py out.json      # shapes and measures, for the comparison page

x runs east, y runs south, 1 unit = 1 m. Each layout is land first (water, mud, land, high ground), then ways (polylines with
a width), then open spaces of any shape. Houses are placed along the edges of what is walkable, never by hand.
"""
import json, math, random, sys
import networkx as nx
from shapely import affinity
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

RUN = 6.9  # Pip's running speed, m/s


def smooth(pts, closed=False, n=8):
    """Catmull-Rom through the points."""
    p = [tuple(q) for q in pts]
    if len(p) < 3:
        return p
    out = []
    m = len(p)
    for i in range(m if closed else m - 1):
        a = p[(i - 1) % m] if closed or i else p[0]
        b, c = p[i], p[(i + 1) % m]
        d = p[(i + 2) % m] if closed or i + 2 < m else p[-1]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                    + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    if not closed:
        out.append(p[-1])
    return out


def blob(pts):
    return Polygon(smooth(pts, True)).buffer(0)


def strip(pts, w):
    return LineString(smooth(pts)).buffer(w / 2, join_style=1)


# A way: name, width, points, tide ("" always open, "low"/"mid" only then), kind (street, bridge, high, plank), houses along it (0 to 1)
LAYOUTS = [
    {
        "id": "bend", "name": "The Long Bend", "size": (150, 330),
        "water": lambda: strip([(62, -20), (58, 30), (84, 80), (66, 130), (60, 165), (92, 215), (84, 265), (72, 300), (70, 350)], 31)
            .union(strip([(-10, 130), (12, 142), (18, 168), (28, 194), (56, 200)], 9)),
        "land": lambda: box(-10, -10, 160, 340),
        "mud": lambda: [strip([(76, 84), (72, 108), (66, 130)], 34), strip([(100, 214), (94, 250), (88, 272)], 9)],
        "islands": lambda: [blob([(56, 146), (66, 145), (70, 152), (62, 159), (54, 154)])],
        "high": lambda: [blob([(118, -20), (112, 20), (120, 48), (136, 62), (170, 66), (170, -20)])],
        "spaces": [
            ("Landing", "smooth", [(36, 262), (46, 236), (62, 222), (74, 232), (70, 256), (62, 280), (44, 284)]),
            ("Gate Yard", "sharp", [(26, 44), (44, 38), (50, 58), (36, 66), (26, 58)]),
            ("Strand Quay", "smooth", [(108, 262), (110, 240), (112, 214), (120, 208), (124, 236), (118, 262)]),
        ],
        "ways": [
            ("Mudflat Causeway", 7, [(0, 304), (22, 296), (44, 272)], "", "street", 0),
            ("West Front", 7, [(62, 226), (66, 210), (48, 188), (35, 164), (41, 132), (57, 106), (58, 82), (46, 58)], "", "street", 0.95),
            ("Eel Lane", 4.5, [(42, 266), (22, 252), (18, 230), (32, 212), (64, 208)], "", "street", 0.9),
            ("Croaksworth Bridge", 6, [(36, 164), (18, 160), (0, 158)], "", "bridge", 0),
            ("Pump Lane", 4.5, [(56, 102), (34, 104), (16, 88), (16, 66), (30, 58)], "", "street", 0.9),
            ("Drain Walk", 5, [(36, 42), (32, 22), (28, 0)], "", "street", 0.7),
            ("The Jammed Gate", 6, [(46, 48), (66, 50), (92, 44)], "", "bridge", 0),
            ("East Front", 7, [(116, 212), (100, 186), (85, 162), (91, 130), (106, 104), (109, 78), (92, 44), (88, 22)], "", "street", 0.95),
            ("Bobbin Lane", 4.5, [(102, 188), (124, 180), (132, 154), (120, 132), (92, 128)], "", "street", 0.9),
            ("Quay Steps", 6, [(109, 80), (124, 70), (134, 52), (150, 42)], "", "street", 0.6),
            ("Strand Road", 6, [(120, 232), (136, 228), (150, 232)], "", "street", 0.7),
            ("Spawnbury Bridge", 6, [(68, 246), (90, 250), (112, 246)], "", "bridge", 0),
            ("Pontoon Walk", 5, [(60, 280), (74, 296), (68, 314), (72, 330)], "", "plank", 0),
            ("Halfway Path", 2.6, [(37, 150), (60, 153), (88, 146)], "mid", "plank", 0),
            ("Mud Ford", 3.5, [(57, 104), (80, 110), (104, 106)], "low", "mud", 0),
        ],
        "ferry": [(66, 268), (112, 260)],
        "labels": [("Landing", 54, 262), ("Jammed Gate", 74, 38), ("Halfway Path", 62, 168), ("Rope ferry", 90, 277), ("Toll hut", 20, 281)],
        "exits": {"Causeway": (0, 304), "Reach": (0, 158), "Sluice": (28, 0), "Quay": (150, 42), "Strand": (150, 232), "Market": (72, 330)},
        "sight": (44, 272, -52, 100),
        "big": [("Toll hut", 18, 287, 8, 7, -20), ("Winch house", 68, 59, 11, 8, 0)],
    },
    {
        "id": "basin", "name": "The Broken Horseshoe", "size": (230, 250),
        "water": lambda: blob([(98, 216), (92, 186), (80, 162), (58, 140), (44, 108), (46, 68), (62, 48), (82, 52), (92, 80), (112, 102), (138, 126), (148, 164), (140, 194), (140, 216)])
            .union(blob([(-30, 250), (40, 230), (84, 214), (110, 208), (146, 214), (190, 222), (260, 204), (260, 300), (-30, 300)]))
            .union(strip([(68, 56), (56, 28), (52, -10)], 8)).union(strip([(24, 250), (8, 200), (10, 150), (16, 100), (-10, 70)], 9)),
        "land": lambda: box(-10, -10, 240, 260),
        "mud": lambda: [blob([(82, 184), (78, 160), (60, 138), (46, 106), (48, 70), (64, 50), (76, 58), (74, 92), (88, 124), (108, 150), (106, 186)]),
                        blob([(-20, 250), (40, 230), (90, 214), (96, 226), (50, 246), (10, 262)])],
        "islands": lambda: [blob([(92, 128), (104, 125), (109, 134), (101, 142), (91, 138)])],
        "high": lambda: [blob([(134, -20), (132, 24), (146, 54), (186, 76), (250, 82), (250, -20)])],
        "spaces": [
            ("Landing", "smooth", [(38, 190), (54, 174), (72, 178), (84, 194), (88, 208), (70, 212), (48, 208)]),
            ("Drain Head", "sharp", [(66, 34), (74, 16), (92, 20), (108, 38), (96, 48), (84, 42)]),
            ("Strand Quay", "smooth", [(148, 128), (160, 124), (170, 146), (168, 178), (152, 212), (143, 208), (153, 178), (156, 150)]),
        ],
        "ways": [
            ("Mudflat Causeway", 7, [(0, 244), (22, 230), (46, 200)], "", "street", 0),
            ("West Front", 7, [(62, 178), (60, 162), (44, 142), (33, 112), (34, 80), (44, 52), (72, 30)], "", "street", 0.95),
            ("Tanners' Back", 4.5, [(48, 196), (28, 182), (22, 160), (30, 140), (42, 138)], "", "street", 0.9),
            ("Croaksworth Bridge", 6, [(33, 112), (16, 116), (0, 112)], "", "bridge", 0),
            ("Drain Walk", 5, [(86, 22), (88, 10), (84, 0)], "", "street", 0),
            ("Under the Bluff", 7, [(98, 42), (106, 66), (122, 92), (146, 108), (156, 130)], "", "street", 0.95),
            ("Quay Steps", 6, [(110, 74), (134, 66), (150, 46), (176, 38), (206, 44), (230, 36)], "", "street", 0.75),
            ("Ledge Lane", 4, [(180, 38), (196, 62), (192, 88), (172, 98), (146, 108)], "", "street", 0.9),
            ("Net Loft Alley", 4, [(160, 196), (184, 200), (204, 184), (200, 160)], "", "street", 0.95),
            ("Spawnbury Bridge", 6, [(168, 150), (190, 158), (212, 160), (230, 154)], "", "street", 0.8),
            ("Lace Row", 4, [(186, 157), (186, 134), (204, 118), (230, 112)], "", "street", 0.95),
            ("Pontoon Walk", 5, [(148, 208), (156, 224), (146, 238), (150, 250)], "", "plank", 0),
            ("The Jammed Gate", 6, [(84, 204), (112, 207), (147, 205)], "", "gate", 0),
            ("Halfway Path", 2.6, [(44, 140), (72, 132), (100, 134), (126, 124), (146, 110)], "mid", "plank", 0),
            ("Mud Cut", 3.5, [(74, 182), (72, 154), (60, 120), (58, 84), (68, 60), (84, 40)], "low", "mud", 0),
        ],
        "ferry": [(80, 188), (154, 176)],
        "labels": [("Landing", 64, 196), ("Jammed Gate", 116, 220), ("Halfway Path", 98, 121), ("Rope ferry", 118, 172), ("Toll hut", 30, 220)],
        "exits": {"Causeway": (0, 244), "Reach": (0, 112), "Sluice": (84, 0), "Quay": (230, 36), "Strand": (230, 154), "Market": (150, 250)},
        "sight": (50, 194, -38, 125),
        "big": [("Toll hut", 32, 208, 8, 7, -50), ("Winch house", 114, 198, 13, 8, 2)],
    },
    {
        "id": "tangle", "name": "The Stilt Tangle", "size": (210, 230),
        "water": lambda: box(-10, -10, 220, 240),
        "channel": lambda: strip([(-20, 44), (30, 66), (62, 74), (96, 98), (128, 136), (156, 176), (190, 240)], 21),
        "land": lambda: unary_union([blob([(-20, 78), (8, 78), (16, 96), (8, 112), (-20, 112)]), blob([(-20, 204), (20, 196), (36, 206), (20, 224), (-20, 228)]),
                                     blob([(190, 124), (230, 118), (230, 152), (196, 148)]), blob([(166, -20), (160, 20), (178, 40), (230, 42), (230, -20)]),
                                     blob([(66, -20), (70, 14), (92, 16), (100, -20)])]),
        "mud": lambda: [blob([(8, 110), (50, 96), (88, 120), (118, 160), (120, 200), (60, 206), (14, 178)]), blob([(94, 28), (150, 14), (196, 70), (200, 130), (166, 150), (130, 104), (100, 70)])],
        "islands": lambda: [blob([(104, 112), (113, 110), (117, 118), (109, 124), (102, 119)])],
        "high": lambda: [blob([(166, -20), (162, 18), (180, 36), (230, 38), (230, -20)])],
        "spaces": [
            ("Landing", "sharp", [(56, 148), (94, 146), (95, 161), (73, 163), (74, 188), (57, 188)]),
            ("Crab Deck", "sharp", [(12, 113), (52, 102), (54, 110), (14, 122)]),
            ("Eel Deck", "sharp", [(94, 186), (103, 180), (124, 208), (114, 213)]),
            ("Tiny Deck", "sharp", [(26, 147), (37, 145), (39, 156), (28, 158)]),
            ("Net Deck", "sharp", [(119, 54), (133, 50), (141, 78), (127, 83)]),
            ("Long Jetty", "sharp", [(149, 104), (157, 99), (186, 138), (177, 145)]),
            ("Winch Deck", "sharp", [(68, 44), (88, 39), (92, 51), (73, 56)]),
        ],
        "ways": [
            ("Mudflat Causeway", 6, [(0, 214), (22, 208), (42, 194), (60, 180)], "", "street", 0),
            ("Boards", 4, [(58, 156), (38, 152)], "", "plank", 0.9),
            ("Boards", 4, [(28, 152), (14, 140), (20, 118)], "", "plank", 0.9),
            ("Boards", 3.5, [(33, 147), (37, 128), (33, 110)], "", "plank", 0.9),
            ("Boards", 3.5, [(66, 149), (62, 128), (50, 108)], "", "plank", 0.9),
            ("Boards", 3, [(37, 128), (62, 128)], "", "plank", 0.9),
            ("Boards", 3.5, [(62, 128), (84, 126), (86, 148)], "", "plank", 0.9),
            ("Boards", 3.5, [(84, 126), (97, 128)], "", "plank", 0.5),
            ("Reach Boards", 5, [(16, 118), (8, 102), (0, 94)], "", "plank", 0),
            ("Boards", 3.5, [(94, 154), (110, 160), (114, 176), (102, 186)], "", "plank", 0.8),
            ("Boards", 3.5, [(72, 182), (84, 194), (98, 192)], "", "plank", 0.9),
            ("Boards", 3.5, [(33, 157), (30, 176), (44, 193)], "", "plank", 0.9),
            ("The Jammed Gate", 6, [(48, 106), (54, 86), (64, 66), (76, 52)], "", "bridge", 0),
            ("Drain Walk", 5, [(80, 42), (86, 20), (82, 0)], "", "plank", 0),
            ("Boards", 4, [(90, 46), (106, 54), (122, 60)], "", "plank", 0.9),
            ("Boards", 3.5, [(106, 54), (108, 34), (128, 28), (128, 52)], "", "plank", 0.95),
            ("Boards", 3.5, [(128, 28), (146, 20), (160, 38)], "", "plank", 0.9),
            ("Boards", 4, [(136, 62), (156, 62), (164, 80), (154, 102)], "", "plank", 0.9),
            ("Boards", 3.5, [(134, 80), (140, 94), (152, 105)], "", "plank", 0.8),
            ("Quay Steps", 6, [(156, 62), (160, 38), (178, 24), (210, 20)], "", "street", 0.7),
            ("Boards", 3.5, [(164, 80), (186, 86), (190, 110), (176, 126)], "", "plank", 0.95),
            ("Boards", 3, [(186, 86), (200, 72)], "", "plank", 0.9),
            ("Boards", 3, [(140, 94), (122, 96), (112, 84)], "", "plank", 0.7),
            ("Strand Road", 6, [(182, 138), (196, 134), (210, 137)], "", "street", 0),
            ("Ferry Boards", 3.5, [(178, 142), (170, 158)], "", "plank", 0.6),
            ("Pontoon Walk", 5, [(118, 208), (112, 218), (116, 230)], "", "plank", 0),
            ("High Walk", 4, [(86, 154), (98, 128), (126, 108), (146, 74), (158, 44)], "", "high", 0),
            ("Halfway Path", 2.6, [(97, 128), (109, 118), (122, 96)], "mid", "plank", 0),
            ("Under-planks", 3.5, [(112, 168), (134, 154), (156, 148), (178, 140)], "low", "mud", 0),
        ],
        "ferry": [(118, 200), (170, 160)],
        "labels": [("Landing", 74, 157), ("Jammed Gate", 40, 78), ("Halfway Path", 84, 112), ("Rope ferry", 156, 190), ("Toll hut", 28, 190), ("High Walk", 160, 92)],
        "exits": {"Causeway": (0, 214), "Reach": (0, 94), "Sluice": (82, 0), "Quay": (210, 20), "Strand": (210, 137), "Market": (116, 230)},
        "sight": (56, 182, -42, 100),
        "big": [("Toll hut", 24, 199, 8, 7, -20), ("Winch house", 79, 48, 8, 6, -14)],
    },
]


def space_poly(kind, pts):
    return blob(pts) if kind == "smooth" else Polygon(pts).buffer(0)


def houses(L, walk, water, seed):
    """Houses along every way and space, front edge to the street. On land, or on stilts over water and mud near it."""
    rng = random.Random(seed)
    placed = [affinity.rotate(box(x - w / 2, y - d / 2, x + w / 2, y + d / 2), a) for _, x, y, w, d, a in L["big"]]
    keep = unary_union([strip(w[2], w[1]) for w in L["ways"]] + [LineString(L["ferry"]).buffer(2.5)])
    walk = walk.union(keep)
    runs = [(LineString(smooth(w[2])), w[1] / 2, w[5], w[4]) for w in L["ways"] if w[5] > 0]
    for _, k, pts in L["spaces"]:
        runs.append((LineString(list(space_poly(k, pts).exterior.coords)), 0, 0.5, "space"))
    for line, half, dens, kind in runs:
        for side in (1, -1):
            s = rng.uniform(1, 5)
            while s < line.length - 2:
                w, d = rng.uniform(6, 10), rng.uniform(6, 8.5)
                gap = rng.choice([0.6, 0.6, 0.8, 1.2, 4.0])
                if rng.random() < dens:
                    p, q = line.interpolate(s), line.interpolate(min(s + w, line.length))
                    a = math.atan2(q.y - p.y, q.x - p.x)
                    off = half + d / 2 + rng.uniform(0.3, 1.6)
                    m = line.interpolate(s + w / 2)
                    cx, cy = m.x - math.sin(a) * off * side, m.y + math.cos(a) * off * side
                    b = affinity.translate(affinity.rotate(box(-w / 2, -d / 2, w / 2, d / 2), math.degrees(a) + rng.uniform(-5, 5)), cx, cy)
                    if not b.intersects(walk) and not b.buffer(0.35).intersects(unary_union(placed)) and 2 < cx < L["size"][0] - 2 and 2 < cy < L["size"][1] - 2 \
                            and b.intersection(water).area < 0.01:
                        placed.append(b)
                s += w + gap
    return placed


def graph(L, tide, ferry=False):
    """Walks: every way sampled each 2 m, joined where ways or spaces touch."""
    g = nx.Graph()
    nodes = []
    for i, w in enumerate(L["ways"]):
        if (w[3] and w[3] != tide) or (w[4] == "gate" and tide != "gate"):
            continue
        ln = LineString(smooth(w[2]))
        n = max(2, int(ln.length / 2))
        prev = None
        for k in range(n + 1):
            p = ln.interpolate(k / n, normalized=True)
            g.add_node((i, k), p=(p.x, p.y), w=w[1], kind=w[4], end=k in (0, n))
            if prev is not None:
                g.add_edge((i, k - 1), (i, k), d=ln.length / n)
            prev = k
    for j, (nm, k, pts) in enumerate(L["spaces"]):
        poly = space_poly(k, pts)
        c = poly.representative_point()
        g.add_node(("s", j), p=(c.x, c.y), w=0, kind="space", end=False)
        for nd, a in list(g.nodes(data=True)):
            if nd[0] != "s" and poly.buffer(3).contains(Point(a["p"])):
                g.add_edge(("s", j), nd, d=math.dist(a["p"], (c.x, c.y)))
    items = [(n, a) for n, a in g.nodes(data=True) if n[0] != "s"]
    for x, (n, a) in enumerate(items):
        for m, b in items[x + 1:]:
            if n[0] != m[0] and (a["end"] or b["end"]) and math.dist(a["p"], b["p"]) < (a["w"] + b["w"]) / 2 + 1:
                g.add_edge(n, m, d=math.dist(a["p"], b["p"]))
            elif n[0] != m[0] and "high" not in (a["kind"], b["kind"]) and math.dist(a["p"], b["p"]) < 1.5:
                g.add_edge(n, m, d=math.dist(a["p"], b["p"]))
    if ferry:
        ends = [min(g.nodes, key=lambda n: math.dist(g.nodes[n]["p"], e)) for e in L["ferry"]]
        g.add_edge(*ends, d=math.dist(*L["ferry"]))
    return g


def measure(L):
    out = {}
    for tide in ("low", "mid", "high", "gate"):
        g = graph(L, tide)
        at = {k: min(g.nodes, key=lambda n: math.dist(g.nodes[n]["p"], v)) for k, v in L["exits"].items()}
        dist = nx.single_source_dijkstra_path_length(g, at["Causeway"], weight="d")
        out[tide] = {k: (round(dist[n]) if n in dist else None) for k, n in at.items()}
        out[tide]["Landing"] = round(dist.get(("s", 0), -1))
        out[tide]["_whole"] = nx.is_connected(g)
        if tide == "low":
            out["length"] = round(sum(LineString(smooth(w[2])).length for w in L["ways"]))
    return out


def ring(p, tol=0.25):
    p = p.simplify(tol)
    geoms = getattr(p, "geoms", [p])
    s = ""
    for q in geoms:
        if q.geom_type != "Polygon" or q.area < 1:
            continue
        for r in [q.exterior, *q.interiors]:
            s += "M" + "L".join("%.1f %.1f" % c for c in r.coords[:-1]) + "Z"
    return s


def main():
    out = []
    for n, L in enumerate(LAYOUTS):
        frame = box(0, 0, *L["size"])
        islands = unary_union(L["islands"]())
        if L["id"] == "tangle":
            land = L["land"]()
            water = L["channel"]().difference(land)
        else:
            water = L["water"]()
            land = L["land"]().difference(water)
        mud = unary_union(L["mud"]())
        mud = mud.difference(land)
        if L["id"] == "tangle":
            mud = mud.difference(L["channel"]())
        spaces = [(nm, space_poly(k, p)) for nm, k, p in L["spaces"]]
        solid = unary_union([s for _, s in spaces] + [strip(w[2], w[1]) for w in L["ways"]])
        hs = houses(L, solid, water.union(islands), 40 + n)
        m = measure(L)
        out.append({
            "id": L["id"], "name": L["name"], "size": L["size"],
            "land": ring(land.intersection(frame)), "mud": ring(mud.intersection(frame)), "isle": ring(islands),
            "high": ring(unary_union(L["high"]()).intersection(land).intersection(frame)),
            "spaces": [ring(s) for _, s in spaces],
            "ways": [{"n": w[0], "k": w[4], "t": w[3], "d": ring(strip(w[2], w[1]).intersection(frame)), "l": "M" + "L".join("%.1f %.1f" % c for c in smooth(w[2])), "w": w[1]} for w in L["ways"]],
            "houses": ["M" + "L".join("%.1f %.1f" % c for c in list(h.exterior.coords)[:-1]) + "Z" for h in hs],
            "ferry": L["ferry"], "labels": L["labels"], "exits": L["exits"], "sight": L["sight"], "m": m,
        })
        print(L["name"], "| houses", len(hs), "| metres of way", m["length"])
        for t in ("high", "mid", "low", "gate"):
            print("  ", t, m[t])
    json.dump(out, open(sys.argv[1], "w"))


if __name__ == "__main__":
    main()
