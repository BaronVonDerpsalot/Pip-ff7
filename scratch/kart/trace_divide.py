"""Traces The Divide's kart lap and its harbour short cut into data/kart/divide.json, keeping to the room there really is.
  python3 scratch/kart/trace_divide.py plots.json [picture.png]      (plots.json: scratch/kart/town_plots.tscn)
Run it again after the town's map is baked again. The start line, the fork and what the race calls things are at the top."""
import json, math, sys
sys.path.insert(0, "tools/town_map")
import lap

START = (103, 207)          # the line: on the freed gate, with the harbour on both sides
WIDE, NARROW = 5.0, 3.2     # half widths, most and least
SPACE = 6                   # metres between the points kept
FORK, JOIN = (80, 200), (93, 40)      # where the short cut leaves the lap and comes back
CUT = [(77, 190), (74.5, 178), (73.5, 167), (71, 147), (64.5, 122), (64, 92), (70, 66), (76.5, 52), (80.2, 44.5), (86, 39.5)]

m = json.load(open("data/town_maps/divide.json"))
raw = json.load(open(sys.argv[1]))
plots = [(x, y, w / 2, d / 2, math.cos(a), math.sin(a)) for x, y, w, d, a, h in raw["plots"]
         if max(w, d) > 2.2]      # crates, lamps and small trees are put away for the race (kart_town.gd)
high = raw["stand"]


def stand(p):
    x, z = min(max(p[0], 0), 229.99), min(max(p[1], 0), 249.99)
    i, j, fx, fz = int(x), int(z), x % 1, z % 1
    return (high[j][i] * (1 - fx) + high[j][i + 1] * fx) * (1 - fz) + (high[j + 1][i] * (1 - fx) + high[j + 1][i + 1] * fx) * fz


def solid(p, low):
    for x, y, w, d, c, s in plots:
        u, v = p[0] - x, p[1] - y
        if abs(u * c + v * s) < w and abs(v * c - u * s) < d:
            return True
    return stand(p) < low


def side(line, i, closed):
    n = len(line)
    a, b = (line[i - 1], line[(i + 1) % n]) if closed else (line[max(i - 1, 0)], line[min(i + 1, n - 1)])
    d = math.dist(a, b) or 1
    return -(b[1] - a[1]) / d, (b[0] - a[0]) / d      # to the right of the way round


def room(line, i, closed, low):
    p, (nx, ny), out = line[i], side(line, i, closed), []
    for s in (-1, 1):
        r = 0.0
        while r < 8 and not solid((p[0] + nx * r * s, p[1] + ny * r * s), low):
            r += .25
        out.append(r)
    return out


def ease(line, closed, by=2, hold=0):
    n, out = len(line), []
    for i, p in enumerate(line):
        if not closed and (i < hold or i >= n - hold):
            out.append(p)
            continue
        q = [line[(i + k) % n] if closed else line[min(max(i + k, 0), n - 1)] for k in range(-by, by + 1)]
        out.append(tuple(sum(v[j] for v in q) / len(q) for j in (0, 1)))
    return out


def trace(line, closed, low, rounds, hold=0):
    """Rounds the corners off, then lets the line drift to the middle of the room, never far from the street it was."""
    for r in range(4):
        line = ease(line, closed, 3 if closed else 2, hold)
    street = line
    for r in range(rounds):
        moved = []
        for i, p in enumerate(line):
            if not closed and (i < hold or i >= len(line) - hold):
                moved.append(p)
                continue
            a, b = room(line, i, closed, low)
            nx, ny = side(line, i, closed)
            k = max(-1.0, min(1.0, (min(b, 6) - min(a, 6)) * .5)) * .35
            home = min(street, key=lambda q: math.dist(p, q))
            far = max(0.0, math.dist(p, home) - 1.0) * .3 / (math.dist(p, home) or 1)
            moved.append((p[0] + nx * k + (home[0] - p[0]) * far, p[1] + ny * k + (home[1] - p[1]) * far))
        line = ease(moved, closed, 1, hold)
        line = lap.even(line + ([line[0]] if closed else []), 2.0)[: None if not closed else -1]
    half = [min(room(line, i, closed, low)) - .3 for i in range(len(line))]
    n = len(half)
    half = [min(half[(i + k) % n] if closed else half[min(max(i + k, 0), n - 1)] for k in range(-2, 3)) for i in range(n)]
    return line, [max(NARROW, min(WIDE, h)) for h in half], half


def keep(line, half, closed):
    step = SPACE // 2
    pick = list(range(0, len(line) - (step - 1 if closed else 0), step))
    if not closed and pick[-1] != len(line) - 1:
        pick[-1] = len(line) - 1
    return [[round(line[i][0], 1), round(line[i][1], 1), 0, round(half[i], 1)] for i in pick]


ring = lap.best(m)[0]["ring"]
main, half, true = trace(ring[:-1], True, 1.0, 40)
at = lambda q: min(range(len(main)), key=lambda i: math.dist(main[i], q))
a, b = at(FORK), at(JOIN)
cut0 = lap.even([main[a - 2], main[a]] + CUT + [main[b], main[b + 2]], 2.0)
cut, chalf, ctrue = trace(cut0, False, -9, 12, 3)   # it is given a floor of its own
pts = keep(main, half, True)
k = min(range(len(pts)), key=lambda i: math.dist(pts[i][:2], START))
xs, ys = [p[0] for p in main], [p[1] for p in main]
out = {"title": "The Divide", "town": True, "laps": 3, "start": k,
       "middle": [round((min(xs) + max(xs)) / 2), round((min(ys) + max(ys)) / 2)],
       "points": pts, "cut": {"name": "Harbour floor", "points": keep(cut, chalf, False)}}
line = lambda q: "[" + ", ".join(json.dumps(p) for p in q) + "]"
head = {k: v for k, v in out.items() if k not in ("points", "cut")}
open("data/kart/divide.json", "w").write(json.dumps(head)[:-1] + ',\n"points": ' + line(pts) + ',\n"cut": {"name": "Harbour floor", "points": '
                                         + line(out["cut"]["points"]) + "}}\n")
L = lap.length(main + [main[0]])
print(f"lap {L:.0f} m, cut {lap.length(cut):.0f} m against {lap.length(main[a-2:] + main[:b+2] if a > b else main[a-2:b+3]):.0f}")
print("tight room on the lap:", [(round(p[0]), round(p[1]), round(h, 1)) for p, h in zip(main, true) if h < 3.4][::2])
print("tight room on the cut:", [(round(p[0]), round(p[1]), round(h, 1)) for p, h in zip(cut, ctrue) if h < 3.4])
if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    K = 4
    im = Image.new("RGB", (230 * K, 250 * K))
    px = im.load()
    for y in range(250 * K):
        for x in range(230 * K):
            h = stand((x / K, y / K))
            px[x, y] = (120, 160, 175) if h < -1.2 else (160, 135, 110) if h < .9 else (200 - int(h * 8), 205, 170)
    g = ImageDraw.Draw(im)
    for x, y, w, d, c, s in plots:
        g.polygon([((x + c * i * w - s * j * d) * K, (y + s * i * w + c * j * d) * K) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill="#7a5a45")
    for line, hs, col, closed in ((main, half, "#c22", True), (cut, chalf, "#24c", False)):
        for s in (-1, 0, 1):
            q = [(p[0] + side(line, i, closed)[0] * hs[i] * s, p[1] + side(line, i, closed)[1] * hs[i] * s) for i, p in enumerate(line)]
            g.line([(x * K, y * K) for x, y in q + ([q[0]] if closed else [])], fill=col, width=2)
    g.ellipse([START[0] * K - 6, START[1] * K - 6, START[0] * K + 6, START[1] * K + 6], fill="yellow")
    im.save(sys.argv[2])
