"""Can this district be turned into a racetrack? Finds every closed loop of streets in a baked town map and checks each
against the lap rule (docs/recipes/town-map.md, "Every district holds a lap").

  python3 tools/town_map/lap.py data/town_maps/divide.json [picture.png] [--all]
  python3 tools/town_map/lap.py --test

Says PASS when one loop meets every number, or FAIL with what is wrong with the nearest one. It measures the middles of the
streets as drawn, so treat lengths as good to a few metres. Heights aren't in it: look at the hills yourself.
"""
import json, math, sys

LAP = (500, 700)   # metres round
ROOM = 10.0        # metres clear of houses and water, side to side
PINCH = (6.0, 20)  # it may squeeze to this, for this many metres of the lap in all
TIGHT = 6.0        # a bend tighter than this needs the brake; a lap may have one
SPEED = 17.0       # the test drive's top speed, m/s
CLOSED = ("creek", "ferry", "mud path", "planks")  # not road: water, a boat, and what the tide covers or floats

dist = math.dist


def inside(p, poly):
    r, j = False, len(poly) - 1
    for i, a in enumerate(poly):
        b = poly[j]
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]:
            r = not r
        j = i
    return r


def seg(p, a, b):
    """Distance from p to the stretch a-b."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / ((dx * dx + dy * dy) or 1)))
    return dist(p, (a[0] + dx * t, a[1] + dy * t))


def length(l):
    return sum(dist(a, b) for a, b in zip(l, l[1:]))


def even(l, step):
    """The same line with a point every `step` metres."""
    out, need = [tuple(l[0])], step
    for a, b in zip(l, l[1:]):
        d, at = dist(a, b), 0.0
        while d - at >= need:
            at += need
            out.append((a[0] + (b[0] - a[0]) * at / d, a[1] + (b[1] - a[1]) * at / d))
            need = step
        need -= d - at
    return out


def graph(m):
    """Streets cut wherever they meet. Edges: (node, node, points, way)."""
    nodes, edges = [], []

    def node(p):
        for i, n in enumerate(nodes):
            if dist(n, p) < 3:
                return i
        nodes.append(tuple(p))
        return len(nodes) - 1

    ways = [w for w in m["ways"] if w["kind"] not in CLOSED]
    spaces = [s for s in m["shapes"] if s["layer"] == "space"]
    cuts = {w["id"]: {0, len(w["line"]) - 1} for w in ways}
    joins = []
    for w in ways:
        l = w["line"]
        for e in (0, len(l) - 1):
            for v in ways:
                if v is w or v["up"]:
                    continue
                i = min(range(len(v["line"])), key=lambda k: dist(v["line"][k], l[e]))
                if dist(v["line"][i], l[e]) <= v["w"] / 2 + 2.5:
                    cuts[v["id"]].add(i)
                    joins.append((l[e], v["line"][i]))
        for v in ways:  # crossing in the middle of both
            if v["id"] <= w["id"] or v["up"] or w["up"]:
                continue
            i, j = min(((i, j) for i in range(len(l)) for j in range(len(v["line"]))), key=lambda t: dist(l[t[0]], v["line"][t[1]]))
            if dist(l[i], v["line"][j]) < 2.5:
                cuts[w["id"]].add(i)
                cuts[v["id"]].add(j)
                joins.append((l[i], v["line"][j]))
    for w in ways:
        c = sorted(cuts[w["id"]])
        for a, b in zip(c, c[1:]):
            edges.append((node(w["line"][a]), node(w["line"][b]), [tuple(q) for q in w["line"][a:b + 1]], w))
    for a, b in joins:
        if node(a) != node(b):
            edges.append((node(a), node(b), [tuple(a), tuple(b)], None))
    for s in spaces:  # straight over an open square
        near = [i for i, n in enumerate(nodes) if inside(n, s["line"]) or min(dist(n, q) for q in s["line"]) < 4]
        for k, a in enumerate(near):
            for b in near[k + 1:]:
                edges.append((a, b, [nodes[a], nodes[b]], None))
    return nodes, edges


def loops(edges):
    """Every way round that never visits a junction twice, each once."""
    at, seen, out = {}, set(), []
    for i, e in enumerate(edges):
        at.setdefault(e[0], []).append((e[1], i))
        at.setdefault(e[1], []).append((e[0], i))

    def go(first, n, path, been, run):
        for to, i in at.get(n, []):
            if i in path or to < first or run + length(edges[i][2]) > LAP[1] * 1.5:
                continue
            if to == first and path:
                k = frozenset(path + [i])
                if k not in seen:
                    seen.add(k)
                    out.append(path + [i])
            elif to not in been and to != first:
                go(first, to, path + [i], been | {to}, run + length(edges[i][2]))

    for n in sorted(at):
        go(n, n, [], {n}, 0)
    return out


def walk(edges, ids):
    """One line round the loop, and the way under each point."""
    a, b = edges[ids[0]], edges[ids[1]]
    here = a[0] if a[1] in b[:2] else a[1]
    if a[0] in b[:2] and a[1] in b[:2]:
        here = a[0]
    pts, way = [], []
    for i in ids:
        e = edges[i]
        l = e[2] if e[0] == here else e[2][::-1]
        here = e[1] if e[0] == here else e[0]
        for q in l:
            if not pts or dist(pts[-1], q) > .05:
                pts.append(q)
                way.append(e[3])
    return pts, way


def judge(m, edges, ids, blocks):
    pts, way = walk(edges, ids)
    ring = even(pts + [pts[0]], 2.0)
    half = [(way[min(range(len(pts)), key=lambda k: dist(pts[k], p))] or {"w": 6})["w"] / 2 for p in ring]
    n, used = len(ring), {edges[i][3]["id"]: edges[i][3] for i in ids if edges[i][3]}
    # room to each side: the nearest house, pin building or water, looking square across the road
    room = []
    decks = [w for w in used.values() if w["kind"] == "bridge"]
    for i, p in enumerate(ring):
        a, b = ring[i - 1], ring[(i + 1) % n]
        d = dist(a, b) or 1
        nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        deck = next((w for w in decks if min(dist(p, q) for q in w["line"]) < 2.5), None)
        if deck:
            room.append(deck["w"])
            continue
        side = []
        for s in (1, -1):
            r = half[i]  # the road itself is clear, over a creek too
            while r < 8 and not blocks((p[0] + nx * r * s, p[1] + ny * r * s)):
                r += .25
            side.append(r)
        room.append(sum(side))
    # bends: nobody drives the exact middle, so the line is eased over 6 m each way first. Then the circle through points
    # 6 m apart, one count for each bend, not each point
    line = [tuple(sum(ring[(i + k) % n][j] for k in range(-3, 4)) / 7 for j in (0, 1)) for i in range(n)]
    tight, last = [], -99
    for i in range(n):
        a, b, c = line[i - 3], line[i], line[(i + 3) % n]
        area = abs((b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])) / 2
        r = dist(a, b) * dist(b, c) * dist(a, c) / (4 * area) if area > .01 else 999
        if r < TIGHT:
            if i - last > 5:
                tight.append((r, ring[i]))
            elif r < tight[-1][0]:
                tight[-1] = (r, ring[i])
            last = i
    mouths = sum(1 for w in m["ways"] if w["id"] not in used and w["kind"] not in ("creek", "ferry")
                 for e in (0, -1) if min(dist(w["line"][e], q) for q in ring) < 7)
    L, short, bad = length(pts + [pts[0]]), 2 * sum(r < ROOM for r in room), []
    if not LAP[0] <= L <= LAP[1]:
        bad.append(f"{L:.0f} m round, wants {LAP[0]} to {LAP[1]}")
    if short > PINCH[1] or min(room) < PINCH[0]:
        k = min(range(n), key=lambda i: room[i])
        bad.append(f"under {ROOM:.0f} m of room for about {short} m of it, least {room[k]:.1f} m at {ring[k][0]:.0f}, {ring[k][1]:.0f}; {PINCH[1]} m of pinches is the most")
    if len(tight) > 1:
        bad.append(f"{len(tight)} bends tighter than {TIGHT:.0f} m, wants one at most: " + "; ".join(f"{r:.1f} m at {p[0]:.0f}, {p[1]:.0f}" for r, p in tight))
    return dict(m=L, bad=bad, names=[w["name"] for w in used.values()], mouths=mouths, ring=ring, room=room, short=short,
                needs=sorted({w["open"] for w in used.values() if w["open"]}))


def blocker(m):
    boxes = [(x, y, w / 2, d / 2, math.cos(a), math.sin(a)) for x, y, w, d, a in m["houses"]]
    boxes += [(p["x"], p["y"], p["w"] / 2, p["d"] / 2, math.cos(math.radians(p["a"])), math.sin(math.radians(p["a"])))
              for p in m["pins"] if p["kind"] == "building"]
    water = [s["line"] for s in m["shapes"] if s["layer"] == "water"]
    dry = [s["line"] for s in m["shapes"] if s["layer"] == "land"]  # an isle or a spit drawn on the water
    creeks = [w for w in m["ways"] if w["kind"] == "creek"]

    def blocks(p):
        for x, y, w, d, c, s in boxes:
            u, v = p[0] - x, p[1] - y
            if abs(u * c + v * s) < w and abs(v * c - u * s) < d:
                return True
        return (any(inside(p, s) for s in water) and not any(inside(p, s) for s in dry)) or any(
            min(seg(p, a, b) for a, b in zip(w["line"], w["line"][1:])) < w["w"] / 2 for w in creeks)
    return blocks


def picture(m, best, out):
    from PIL import Image, ImageDraw
    k = 4
    im = Image.new("RGB", (m["size"][0] * k, m["size"][1] * k), "#dfe5c8")
    g = ImageDraw.Draw(im)
    at = lambda l: [(x * k, y * k) for x, y in l]
    for s in m["shapes"]:
        g.polygon(at(s["line"]), fill={"water": "#8fb8c9", "mud": "#b7a184", "high": "#cbd3a6"}.get(s["layer"], "#e9dcc0"))
    for w in m["ways"]:
        g.line(at(w["line"]), fill="#8fb8c9" if w["kind"] == "creek" else "#f3ead6", width=int(w["w"] * k), joint="curve")
    for x, y, w, d, a in m["houses"]:
        c, s = math.cos(a), math.sin(a)
        g.polygon(at([(x + c * i * w / 2 - s * j * d / 2, y + s * i * w / 2 + c * j * d / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]), fill="#8a6f55")
    n = len(best["ring"])
    for i, p in enumerate(best["ring"]):
        g.line(at([p, best["ring"][(i + 1) % n]]), fill="#2f8f4e" if best["room"][i] >= ROOM else "#d1432f", width=9)
    im.save(out)


def test():
    """A round road passes, and fails once half of it is a narrow bridge, too short, or cut."""
    def town(r=90, w=10, cut=0):
        arc = lambda a, b: [[150 + r * math.cos(t / 40 * math.pi), 150 + r * math.sin(t / 40 * math.pi)] for t in range(a, b + 1)]
        way = lambda i, l, w, k: dict(id=i, name=i, kind=k, w=w, open="", up=0, line=l)
        return dict(name="ring", shapes=[], pins=[], houses=[], ways=[way("a", arc(0, 40), 10, "street"), way("b", arc(40, 80 - cut), w, "bridge")])
    want = [(town(), True), (town(w=6), False), (town(r=50), False), (town(cut=6), False)]
    ok = all((bool(f := best(t)) and not f[0]["bad"]) == good for t, good in want)
    print("PASS lap" if ok else "FAIL lap")
    return ok


def best(m):
    """Every loop worth measuring, the nearest to a good lap first."""
    _, edges = graph(m)
    blocks = blocker(m)
    # one of each: squares can be crossed several ways, and the shortest will do
    each = {}
    for ids in loops(edges):
        L, k = sum(length(edges[i][2]) for i in ids), frozenset(i for i in ids if edges[i][3])
        if L >= LAP[0] * .5 and L < each.get(k, (1e9,))[0]:
            each[k] = (L, ids)
    # the likeliest dozen by length, then measured properly
    rough = sorted(each.values(), key=lambda e: max(0, LAP[0] - e[0], e[0] - LAP[1]))[:12]
    return sorted((judge(m, edges, ids, blocks) for _, ids in rough), key=lambda r: (len(r["bad"]), r["short"]))


if __name__ == "__main__":
    if "--test" in sys.argv:
        sys.exit(not test())
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    m = json.load(open(args[0]))
    found = best(m)
    if not found:
        print(f"FAIL {m['name']}: no closed loop of streets of {LAP[0] * .5:.0f} m or more")
        sys.exit(1)
    for r in found if "--all" in sys.argv else found[:1]:
        print("PASS" if not r["bad"] else "FAIL", f"{m['name']}: {r['m']:.0f} m, about {r['m'] / SPEED:.0f} s a lap, {r['mouths']} side mouths to close"
              + (f", only when open: {', '.join(r['needs'])}" if r["needs"] else ""))
        print("  by way of " + ", ".join(r["names"]))
        for b in r["bad"]:
            print("  - " + b)
    if len(args) > 1:
        picture(m, found[0], args[1])
    sys.exit(bool(found[0]["bad"]))
