#!/usr/bin/env python3
"""Lay out a region's 3D world from the map board's scene spec (THE-178).

    python3 tools/district3d/layout.py tools/district3d/wickwater_hand.json [--png out.png]

Reads the board spec named in the hand file (tools/map_board/specs/<region>.json: districts, centre and tails,
joins, gates, overworld roads, each scene's shot, kind, env and props) and the hand file (district origins, tail
directions, hand-laid districts such as the Lantern Market, interiors, extra placements), and writes the data the
game's shared builder reads (scripts/district_3d.gd): squares, streets, doors, exits and placements in metres.

How a board scene becomes 3D:
- A district's centre is a big square at the district's origin; each tail is a spoke out from it.
- An outdoor scene is a square (radius by shot: wide 15, mid 11, close 8.5) joined to the one before it by a street.
- An interior scene (env int) is a painted-interior door on the rim of the square before it.
- Joins inside a district become streets when the two squares are close; gates between districts become streets
  (with bends from the hand file's gate_via, and winding by its gate_wind); overworld roads become exit gates.
- Props: the board's words (stall, lamp, bench, tree ...) become kit pieces placed round the square, and its
  shapes (block, cyl, roof with @x:z ^y and row or grid) are drawn as toon shapes, turned so the scene's own
  "way in" (local +z) faces the street Pip arrives by.
Prints a report and the checks (overlaps, streets through squares, board scenes left out). Exit code 1 on a FAIL.
"""
import json
import math
import re
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
R_SHOT = {"wide": 15.0, "mid": 11.0, "close": 8.5}
STREET_HALF = 5.0
STREET_LEN = 24.0
WIND_STEP = 8.0       # a winding road is cut into straight walkable pieces about this long
WIND_STRAIGHT = 14.0  # and leaves each square straight for this far, unless gate_wind says otherwise
SQUARE_GAP = 14.0   # between the rims of two squares (their house rings stand 5.5 m out)
SHAPE_RE = re.compile(r"^(block|cyl|roof)\s+(\d+(?:\.\d+)?)\s*[x×]\s*(\d+(?:\.\d+)?)(?:\s*[x×]\s*(\d+(?:\.\d+)?))?"
                      r"(?:\s*@\s*(-?\d+(?:\.\d+)?)\s*:\s*(-?\d+(?:\.\d+)?))?(?:\s*\^\s*(\d+(?:\.\d+)?))?"
                      r"(?:\s+(row|grid)\s+(\d+(?:\s*[x×]\s*\d+)?)\s+step\s+(\d+(?:\.\d+)?)(?:\s+turn\s+(-?\d+(?:\.\d+)?))?)?$")
WORD_RE = re.compile(r"^([a-z ]+?)\s*(?:[x×*]\s*(\d+))?$")
ALIASES = {"stilts": "stilt", "posts": "stilt", "pillars": "pillar", "oaks": "oak", "round tree": "oak", "arches": "arch",
           "bridges": "bridge", "benches": "bench", "walls": "lowwall", "low wall": "lowwall", "shopfronts": "shopfront",
           "shop": "shopfront", "barns": "barn", "cottage": "house", "houses": "house", "fences": "fence", "ponds": "pond",
           "logs": "log", "mushrooms": "mushroom", "stumps": "stump", "heaps": "heap", "rubbish": "heap", "trash heap": "heap",
           "trees": "tree", "bushes": "bush", "rocks": "rock", "barrels": "barrel", "crates": "crate", "lamps": "lamp",
           "signs": "sign", "stalls": "stall", "huts": "hut", "wells": "well", "fountains": "fountain"}
HOUSELIKE = {"house", "hut", "barn", "shopfront"}
# own radius for spacing, in metres
PROP_R = {"tree": 1.6, "oak": 2.4, "bush": 1.0, "rock": 0.9, "barrel": 1.3, "crate": 1.3, "bench": 1.1, "fence": 2.0,
          "lowwall": 2.0, "sign": 0.7, "well": 1.2, "fountain": 2.2, "pond": 3.0, "log": 1.4, "mushroom": 0.6, "stump": 0.8,
          "heap": 1.4, "stilt": 0.4, "pillar": 0.5, "arch": 1.8, "house": 4.5, "hut": 3.6, "barn": 4.5, "shopfront": 4.0,
          "lamp": 0.6}
BARK_POOL = ["crowd_h1_market_hagglers", "crowd_h1_froglets", "bark_festival_frog", "crowd_h1_sweethearts",
             "bark_courtyard_gossip_squirrel", "crowd_h1_bench_grumblers", "bark_lane_dusk_squirrel", "crowd_h1_squirrel_gossips",
             "bark_washing_frog", "bark_boat_frog", "crowd_h1_light_watchers", "crowd_h1_festival_helpers", "bark_arch_squirrel",
             "bark_festival_squirrel", "crowd_h1_tub_watchers", "bark_after_tidier_squirrel", "bark_sign_painter",
             "bark_young_lamplighter", "bark_festival_lamplighters", "bark_tub_prodder"]
FALLBACK_INTERIORS = ["h1_hut_interior_day_01", "m1_toad_interior_day_01", "h1_hut_interior_night_01", "r23_d_shed_interior_day_01",
                      "r12_d_ferry_hut_interior_day_01", "h2_beached_interior_day_01", "h2_drowned_interior_day_01", "h2_sluice_interior_day_01"]


class Rng:
    """Small deterministic generator (same numbers on every machine and Python version)."""

    def __init__(self, seed):
        self.s = zlib.crc32(str(seed).encode()) or 1

    def f(self):
        self.s = (self.s * 1103515245 + 12345) & 0x7FFFFFFF
        return self.s / 0x7FFFFFFF

    def rng(self, a, b):
        return a + (b - a) * self.f()


def v_add(a, b): return [a[0] + b[0], a[1] + b[1]]
def v_sub(a, b): return [a[0] - b[0], a[1] - b[1]]
def v_mul(a, k): return [a[0] * k, a[1] * k]
def v_len(a): return math.hypot(a[0], a[1])
def v_dir(deg): return [math.cos(math.radians(deg)), math.sin(math.radians(deg))]
def ang_of(v): return math.degrees(math.atan2(v[1], v[0]))
def ang_diff(a, b): return abs((a - b + 180.0) % 360.0 - 180.0)
def r1(x): return round(x, 2)


def seg_dist(p, a, b):
    ab = v_sub(b, a)
    t = max(0.0, min(1.0, ((p[0] - a[0]) * ab[0] + (p[1] - a[1]) * ab[1]) / max(ab[0] ** 2 + ab[1] ** 2, 1e-6)))
    return v_len(v_sub(p, v_add(a, v_mul(ab, t))))


class World:
    def __init__(self):
        self.squares = []      # dicts (output form)
        self.streets = []
        self.sq = {}           # id -> square
        self.where = {}        # "District:key" -> ("square", id) | ("door", host id) | ("point", [x, z], y)
        self.problems = []
        self.notes = []

    def add_square(self, s):
        self.squares.append(s)
        self.sq[s["id"]] = s
        return s

    def end_xy(self, e):
        return self.sq[e]["c"] if isinstance(e, str) else e[:2]

    def street_seg(self, st):
        a, b = self.end_xy(st["a"]), self.end_xy(st["b"])
        d = v_sub(b, a)
        n = v_mul(d, 1.0 / max(v_len(d), 1e-6))
        if isinstance(st["a"], str):
            a = v_add(a, v_mul(n, self.sq[st["a"]]["r"]))
        if isinstance(st["b"], str):
            b = v_sub(b, v_mul(n, self.sq[st["b"]]["r"]))
        return a, b

    def square_clear(self, c, r, ignore=()):
        for s in self.squares:
            if s["id"] in ignore:
                continue
            if v_len(v_sub(c, s["c"])) < r + s["r"] + SQUARE_GAP:
                return False
        for st in self.streets:
            if (isinstance(st["a"], str) and st["a"] in ignore) or (isinstance(st["b"], str) and st["b"] in ignore):
                continue
            a, b = self.street_seg(st)
            if seg_dist(c, a, b) < r + STREET_HALF + 6.0:
                return False
        return True

    def street_clear(self, a, b, ends=()):
        for s in self.squares:
            if s["id"] in ends:
                continue
            if seg_dist(s["c"], a, b) < s["r"] + STREET_HALF + 3.0:
                return False
        return True


def parse_props(text):
    shapes, words = [], []
    for tok in re.split(r"[,;\n]", str(text)):
        t = tok.strip().lower()
        if not t:
            continue
        m = SHAPE_RE.match(t)
        if m:
            shapes.append(m.groups())
            continue
        m = WORD_RE.match(t)
        if m:
            w = m.group(1).strip()
            words.append((ALIASES.get(w, w), min(12, int(m.group(2) or 1))))
    return shapes, words


def expand_shapes(groups):
    """Board shapes to local boxes: {shape, w, d, h, x, z, y, yaw} (local +z is the way in)."""
    out = []
    for g in groups:
        kind, a, b, c, ox, oz, y, rep, cnt, step, turn = g
        a, b = float(a), float(b)
        c = float(c) if c else None
        cx, cz = float(ox or 0), float(oz or 0)
        yy = float(y or 0)
        spots = [(cx, cz, 0.0)]
        if rep:
            cs = [max(1, round(float(s))) for s in re.split(r"[x×]", cnt)]
            cols = min(40 if rep == "row" else 20, cs[0])
            rows = 1 if rep == "row" else max(1, min(20, cs[1] if len(cs) > 1 else cs[0]))
            st, tu = float(step), float(turn or 0)
            spots = []
            for j in range(rows):
                for i in range(cols):
                    lx, lz = (i - (cols - 1) / 2) * st, (j - (rows - 1) / 2) * st
                    ca, sa = math.cos(math.radians(tu)), math.sin(math.radians(tu))
                    spots.append((cx + lx * ca - lz * sa, cz + lx * sa + lz * ca, tu))
        for (x, z, yw) in spots:
            if kind == "block":
                out.append({"shape": "block", "w": a, "d": b, "h": c if c is not None else 1.5, "x": x, "z": z, "y": yy, "yaw": yw})
            elif kind == "cyl":
                out.append({"shape": "cyl", "w": a, "d": a, "h": b, "x": x, "z": z, "y": yy, "yaw": yw})
            else:
                out.append({"shape": "roof", "w": a, "d": b, "h": c if c is not None else 1.5, "x": x, "z": z, "y": yy, "yaw": yw})
    return out


def hero_extent(scene):
    """How far the scene's ground shapes reach from its centre, so the square leaves room to walk round them."""
    shapes, _ = parse_props(scene.get("props", ""))
    ext = 0.0
    for s in expand_shapes(shapes):
        if s["y"] < 1.2:
            ext = max(ext, math.hypot(s["x"], s["z"]) + math.hypot(s["w"], s["d"]) * 0.5)
    return ext


def local_to_world(lx, lz, win):
    """Local scene coords (camera at +z looking toward -z) to a world offset, with local +z along win."""
    return [lx * win[1] + lz * win[0], -lx * win[0] + lz * win[1]]


def yaw_of(win):
    return math.degrees(math.atan2(win[0], win[1]))


def shape_colour(s):
    if s["shape"] == "roof":
        return "56804a"
    if s["shape"] == "cyl":
        return "8d8a80" if s["h"] > 3 * s["w"] else "7a5c40"
    if s["h"] < 1.0:
        return "8a6a48"
    return "b08a60" if s["h"] < 3.0 else "a97a52"


def dress_square(world, sq, scene, rng, exits_deg, extra, doors=(), dname=""):
    """Turns the scene's props into placements on the square."""
    shapes, words = parse_props(scene.get("props", ""))
    win = sq["win"]
    place = sq.setdefault("place", [])
    taken = []   # (offset, radius)
    drop = set(extra.get("drop_shapes", []))
    story_shapes = {int(k): v for k, v in extra.get("story_shapes", {}).items()}  # board shape index -> story NPC id
    # the board's shapes keep their layout; the whole set swings round the centre, if it must, to clear the street mouths
    items = []
    for i, s in enumerate(expand_shapes(shapes)):
        if i in drop:
            continue
        off = local_to_world(s["x"], s["z"], win)
        lim = sq["r"] - 1.0 - max(s["w"], s["d"]) * 0.5
        if v_len(off) > max(lim, 0.0):
            off = v_mul(off, max(lim, 0.0) / max(v_len(off), 1e-6))
        items.append((s, off, math.hypot(s["w"], s["d"]) * 0.5 + 0.3))
        if i in story_shapes:
            s["story"] = story_shapes[i]

    def turned(off, tt):
        ca, sa = math.cos(math.radians(tt)), math.sin(math.radians(tt))
        return [off[0] * ca - off[1] * sa, off[0] * sa + off[1] * ca]

    def margin(tt):
        worst = 99.0
        for s, off, rad in items:
            if s["y"] >= 1.2:
                continue
            q = turned(off, tt)
            for e in exits_deg:
                d = v_dir(e)
                if q[0] * d[0] + q[1] * d[1] > -rad:
                    worst = min(worst, abs(-q[0] * d[1] + q[1] * d[0]) - STREET_HALF - rad)
        return worst

    turn = 0.0
    if items and margin(0.0) < 0.0:
        cands = [(k + 1) // 2 * 10.0 * (1 if k % 2 else -1) for k in range(0, 37)]
        ok = [t for t in cands if margin(t) >= 0.0]
        turn = ok[0] if ok else max(cands, key=margin)
    # a big ground block is a building: it becomes one of the house models, and a roof sitting on it goes with it
    big = [s for s, _, _ in items if s["shape"] == "block" and s["y"] < 1.0 and s["h"] >= 2.5 and max(s["w"], s["d"]) >= 4.0 and min(s["w"], s["d"]) >= 2.5]
    for s, off, rad in items:
        off = turned(off, turn)
        if s in big:
            place.append({"t": "building", "w": r1(max(s["w"], s["d"])), "at": [r1(off[0]), r1(off[1])], "yaw": r1(yaw_of(win) + s["yaw"] - turn),
                          "foot": [r1(s["w"]), r1(s["d"])]})
            taken.append((off, rad + 0.5))
            continue
        if s["shape"] == "roof" and any(abs(b["x"] - s["x"]) < 0.5 and abs(b["z"] - s["z"]) < 0.5 and abs(s["y"] - b["h"]) < 1.0 for b in big):
            continue
        place.append({"t": "shape", "shape": s["shape"], "size": [r1(s["w"]), r1(s["d"]), r1(s["h"])], "at": [r1(off[0]), r1(off[1])],
                      "y": r1(s["y"]), "yaw": r1(yaw_of(win) + s["yaw"] - turn), "col": shape_colour(s)})
        if "story" in s:
            place[-1]["story"] = s["story"]  # Talk beside it plays its story entry (lines/story_3d.txt), e.g. a stone to read
        taken.append((off, rad + 0.5))

    # doors on the rim, clear of street mouths and of the shapes
    rr_d = sq["r"] - 1.8
    step = math.degrees(3.6 / rr_d)
    used_angles = []
    for ds, a in doors:
        cand = a
        for k in range(0, 60):
            cand = a + (k + 1) // 2 * step * 0.5 * (1 if k % 2 else -1)
            pd = v_mul(v_dir(cand), rr_d)
            clear = all(ang_diff(cand, m) > math.degrees(math.asin(min(0.99, (STREET_HALF + 1.6) / rr_d))) for m in exits_deg)
            if clear and all(ang_diff(cand, u) > step * 0.95 for u in used_angles) and not any(v_len(v_sub(q, pd)) < qr + 1.6 for q, qr in taken):
                break
        used_angles.append(cand)
        off = v_mul(v_dir(cand), rr_d)
        interior = world.hand.get("interiors", {}).get(f"{dname}:{ds['key']}") or FALLBACK_INTERIORS[zlib.crc32(ds["key"].encode()) % 8]
        place.append({"t": "door", "text": f"{ds['name']} door", "at": [r1(off[0]), r1(off[1])], "interior": interior,
                      "yaw": r1(yaw_of(v_mul(off, -1.0))), "covers": [f"{dname}:{ds['key']}"]})
        taken.append((off, 2.4))

    def clear_of_exits(p, pad):
        for e in exits_deg:
            d = v_dir(e)
            t = p[0] * d[0] + p[1] * d[1]
            perp = abs(-p[0] * d[1] + p[1] * d[0])
            if t > 0 and perp < STREET_HALF + pad:
                return False
        return True

    def spot(minf, maxf, own):
        for _ in range(120):
            a = rng.f() * 360.0
            rr = sq["r"] * rng.rng(minf, maxf)
            p = v_mul(v_dir(a), rr)
            if not clear_of_exits(p, own + 0.8):
                continue
            if any(v_len(v_sub(q, p)) < qr + own for q, qr in taken):
                continue
            taken.append((p, own))
            return p
        return None

    stalls = 0
    used, skipped = [], []
    for w, n in words:
        if w == "stall":
            stalls += n
            continue
        if w == "lamp" and sq["lamps"]:
            continue
        if w in HOUSELIKE and (sq["ring"] in ("houses", "mixed") or sq["r"] < 10.0):
            continue
        if w == "bridge":
            skipped.append(w)
            continue
        if w not in PROP_R:
            skipped.append(w)
            continue
        if w in extra.get("drop_props", []):  # the hand file places its own
            continue
        own = PROP_R[w]
        lo, hi = (0.72, 0.9) if w in HOUSELIKE or w in ("tree", "oak", "fence", "lowwall", "stilt") else (0.3, 0.85)
        for _ in range(n):
            p = spot(lo, hi, own)
            if p is None:
                skipped.append(w)
                continue
            place.append({"t": "prop", "word": w, "at": [r1(p[0]), r1(p[1])], "yaw": r1(rng.f() * 360.0)})
            used.append(w)
    for e in extra.get("place", []):
        it = dict(e)
        if "at" in it:
            off = local_to_world(it["at"][0], it["at"][1], win)
            it["at"] = [r1(off[0]), r1(off[1])]
            if "yaw" in it:
                it["yaw"] = r1(yaw_of(win) + it["yaw"])
        if "stand" in it:  # where Pip stands to talk, from the thing itself
            off = local_to_world(it["stand"][0], it["stand"][1], win)
            it["stand"] = [r1(off[0]), r1(off[1])]
        place.append(it)
    return stalls, used, skipped


def square_defaults(sq, kind, centre, stalls_from_props, seed, pool=None):
    r = sq["r"]
    sq["kind"] = kind
    sq["ring"] = "trees" if kind == "clearing" else ("mixed" if kind == "yard" else "houses")
    sq["paving"] = {"plaza": 0.55, "junction": 0.45, "lane": 0.45}.get(kind, 0.0)
    sq["ground"] = "grass" if kind == "clearing" else "dirt"
    sq["lamps"] = kind != "clearing"
    sq["bunting"] = kind in ("plaza", "lane", "junction")
    sq["stalls"] = max(stalls_from_props, 4 if centre and kind == "plaza" else 0)
    sq["stall_inset"] = r1(max(3.5, r * 0.28))
    sq["strollers"] = int(max(2, min(12, round(math.pi * r * r / 110.0))))
    sq["stroll_min"] = 2.5
    sq["stroll_edge"] = r1(min(8.0, r * 0.45))
    # the district's own bark pool (hand file "crowds"), else the shared one; 4 voices a square, spread round the pool
    pool = pool or BARK_POOL
    k = zlib.crc32(seed.encode()) % len(pool)
    step = next(n for n in (3, 5, 7, 1) if math.gcd(n, len(pool)) == 1)
    sq["crowd"] = list(dict.fromkeys(pool[(k + i * step) % len(pool)] for i in range(4)))


def tail_angles(dspec, hd, origin, world, region, dname):
    tails = dspec["tails"]
    fixed = hd.get("tail_angles", {})
    ang = [None] * len(tails)
    # gates point at the district they lead to
    for i, t in enumerate(tails):
        keys = [s["key"] for s in t["scenes"]]
        for k in keys:
            if k in fixed:
                ang[i] = float(fixed[k])
        if ang[i] is None:
            for g in region.get("gates", []):
                for mine, other in ((g[0], g[1]), (g[1], g[0])):
                    dn, k = mine.split(":")
                    if dn == dname and k in keys:
                        od = other.split(":")[0]
                        oo = world.origins.get(od)
                        if oo:
                            ang[i] = ang_of(v_sub(oo, origin))
    # a gate that ends on the centre itself keeps its way clear of tails
    reserved = []
    for g in region.get("gates", []):
        for mine, other in ((g[0], g[1]), (g[1], g[0])):
            if mine == f"{dname}:c":
                oo = world.origins.get(other.split(":")[0])
                if oo:
                    reserved.append(ang_of(v_sub(oo, origin)))
    # the rest fill the widest gaps, in spec order clockwise from north
    for i in range(len(tails)):
        if ang[i] is not None:
            continue
        taken = [a for a in ang if a is not None] + reserved
        best, best_d = -90.0, -1.0
        for c in range(0, 360, 5):
            cand = -90.0 + c
            dmin = min([ang_diff(cand, a) for a in taken] or [360.0])
            if dmin > best_d + 1e-6:
                best, best_d = cand, dmin
        ang[i] = best
    return ang


def gen_district(world, region, dspec, dname, hd):
    short = hd["short"]
    origin = hd["origin"]
    y = float(hd.get("y", 0.0))
    extra_all = world.hand.get("extra", {})
    centre = dspec["centre"]
    ckind = centre.get("kind", "plaza")
    angs = tail_angles(dspec, hd, origin, world, region, dname)
    # the centre faces its way in: the main road tail, else the first gate tail, else south
    win_ang = 90.0
    for i, t in enumerate(dspec["tails"]):
        if any(s.get("overworld") == "main" for s in t["scenes"]) or t.get("type") == "landmark" and i == 0:
            win_ang = angs[i]
            break
    c_sq = world.add_square({"id": f"{short}.c", "district": dname, "scene": "c", "name": centre["name"], "c": [r1(origin[0]), r1(origin[1])],
                             "r": 22.0 if ckind == "plaza" else 20.0, "y": y, "win": v_dir(win_ang), "covers": [f"{dname}:c"]})
    world.where[f"{dname}:c"] = ("square", c_sq["id"])
    pending = [(c_sq, centre, True, None)]
    door_hosts = {}   # host id -> list of (scene, angle)
    gate_keys = {side.split(":")[1] for g in region.get("gates", []) for side in g if side.split(":")[0] == dname}
    # gate tails are laid first, so the way to the next district is never crowded out
    order = sorted(range(len(dspec["tails"])), key=lambda i: 0 if any(sc["key"] in gate_keys for sc in dspec["tails"][i]["scenes"]) else 1)
    for i in order:
        t = dspec["tails"][i]
        cur, a = c_sq, angs[i]
        for s in t["scenes"]:
            key = s["key"]
            if s.get("env") == "int":
                door_hosts.setdefault(cur["id"], []).append((s, a if cur is c_sq else ang_of(v_sub(cur["c"], world.sq[cur.get("prev", c_sq["id"])]["c"]))))
                world.where[f"{dname}:{key}"] = ("door", cur["id"])
                continue
            r = max(R_SHOT.get(s.get("shot"), 11.0), hero_extent(s) + 4.5)
            placed = None
            for grow in range(0, 60, 6):
                for da in (0, 8, -8, 16, -16, 24, -24, 32, -32):
                    aa = a + da
                    c = v_add(cur["c"], v_mul(v_dir(aa), cur["r"] + STREET_LEN + grow + r))
                    a_end = v_add(cur["c"], v_mul(v_dir(aa), cur["r"]))
                    b_end = v_sub(c, v_mul(v_dir(aa), r))
                    if world.square_clear(c, r, ignore=(cur["id"],)) and world.street_clear(a_end, b_end, ends=(cur["id"],)):
                        placed = (c, aa)
                        break
                if placed:
                    break
            if not placed:
                world.problems.append(f"no room for {dname}:{key} ({s['name']}) off {cur['id']}")
                break
            c, aa = placed
            sq = world.add_square({"id": f"{short}.{key}", "district": dname, "scene": key, "name": s["name"], "c": [r1(c[0]), r1(c[1])],
                                   "r": r, "y": y, "win": v_dir(aa + 180.0), "prev": cur["id"], "covers": [f"{dname}:{key}"]})
            world.streets.append({"id": f"{short}.{cur['scene']}-{key}", "district": dname, "a": cur["id"], "b": sq["id"]})
            world.where[f"{dname}:{key}"] = ("square", sq["id"])
            pending.append((sq, s, False, None))
            cur, a = sq, aa
            # past a gate's square the tail turns aside, so the gate's street keeps a straight run
            if any(f"{dname}:{key}" in g for g in region.get("gates", [])):
                a = aa + 60.0
    # joins: cut-throughs when the two squares are near
    for j in dspec.get("joins", []):
        ends = []
        for k in j:
            w = world.where.get(f"{dname}:{k}")
            if w:
                ends.append(w[1])
        if len(ends) != 2 or ends[0] == ends[1]:
            continue
        sa, sb = world.sq[ends[0]], world.sq[ends[1]]
        if sa.get("prev") == sb["id"] or sb.get("prev") == sa["id"]:
            continue
        gap = v_len(v_sub(sa["c"], sb["c"])) - sa["r"] - sb["r"]
        st = {"id": f"{short}.{sa['scene']}~{sb['scene']}", "district": dname, "a": sa["id"], "b": sb["id"], "join": True}
        a_e, b_e = world.street_seg(st)
        if gap < 55.0 and world.street_clear(a_e, b_e, ends=(sa["id"], sb["id"])):
            world.streets.append(st)
        else:
            world.notes.append(f"join {dname}: {j[0]}-{j[1]} left out ({gap:.0f} m apart or blocked)")
    world.pending.append((dname, pending, door_hosts))


def finish_districts(world):
    """Dresses the generated squares and hangs the doors, once every street (gates and exits too) is known."""
    extra_all = world.hand.get("extra", {})
    for dname, pending, door_hosts in world.pending:
        for sq, scene, is_c, _ in pending:
            exits = []
            for st in world.streets:
                for e, o in ((st["a"], st["b"]), (st["b"], st["a"])):
                    if e == sq["id"]:
                        exits.append(ang_of(v_sub(world.end_xy(o), sq["c"])))
            extra = extra_all.get(f"{dname}:{scene['key']}", {})
            rng = Rng(sq["id"])
            square_defaults(sq, "plaza" if is_c and scene.get("kind") == "plaza" else scene.get("kind", "lane"), is_c, 0, sq["id"],
                            world.hand.get("crowds", {}).get(dname))
            for k in ("stroll_min", "stroll_edge"):  # a pool in the middle: villagers keep outside it, with room to pass
                if k in extra:
                    sq[k] = float(extra[k])
            if "strollers" in extra:  # 0: nobody wanders here, so the place keeps its hush
                sq["strollers"] = int(extra["strollers"])
            if "crowd" in extra:
                sq["crowd"] = list(extra["crowd"])  # a scene with its own voices (the ring-toss stall, the washing lane)
            stalls, used, skipped = dress_square(world, sq, scene, rng, exits, extra, door_hosts.get(sq["id"], []), dname)
            sq["stalls"] = max(stalls, 4 if is_c and sq["kind"] == "plaza" else 0)
            if skipped:
                world.notes.append(f"{sq['id']} props not placed: {', '.join(sorted(set(skipped)))}")


def load_hand_district(world, dname, hd):
    data = json.loads((ROOT / hd["hand"]).read_text())
    short = hd["short"]
    key_of = {}
    for s in data["squares"]:
        s = dict(s)
        s["district"] = dname
        s.setdefault("y", 0.0)
        s["covers"] = [f"{dname}:{k}" for k in s.get("covers", [])]
        s.setdefault("ring", "houses")
        s.setdefault("ground", "dirt")
        s.setdefault("lamps", True)
        s.setdefault("bunting", not s.get("sloped", False))
        s["scene"] = s["covers"][0].split(":")[1] if s["covers"] else s["id"]
        world.add_square(s)
        for k in s["covers"]:
            kk = k.split(":")[1]
            # the first key a square covers is the square itself; the rest are spots in it
            world.where[k] = ("square", s["id"])
            key_of[kk] = s["id"]
    for st in data["streets"]:
        st = dict(st)
        st["district"] = dname
        st["covers"] = [f"{dname}:{k}" for k in st.get("covers", [])]
        world.streets.append(st)
        for k in st["covers"]:
            world.where[k] = ("street", st["id"])
    for k, p in data.get("gate_points", {}).items():
        world.where[f"{dname}:{k}#gate"] = ("point", p[:2], 12.0 if p[1] < -150 else 0.0)
    world.climbs.append(data["climb"])


def wind_points(a, b, ra, rb, offsets, straight, via=()):
    """A winding line between two ends: [(point, unit tangent, metres from the first rim)], a point about every
    WIND_STEP metres. It leaves and arrives dead straight for `straight` metres (the squares' mouths face each other), and between the two swings
    out by `offsets` metres (+ is to the right walking from a to b), spread evenly along the way. `via` points (gate_via) turn the line it swings about."""
    line = [a] + [list(p) for p in via] + [b]
    legs = [v_len(v_sub(line[i + 1], line[i])) for i in range(len(line) - 1)]
    whole = sum(legs)

    def at(along, off):
        i = 0
        while i < len(legs) - 1 and along > legs[i]:
            along -= legs[i]
            i += 1
        d = v_mul(v_sub(line[i + 1], line[i]), 1.0 / legs[i])
        # a swing beside a corner leans with both legs, so the corner comes out round
        if i < len(legs) - 1 and legs[i] - along < 25.0:
            d2 = v_mul(v_sub(line[i + 2], line[i + 1]), 1.0 / legs[i + 1])
            d = v_add(v_mul(d, 0.5 + (legs[i] - along) / 50.0), v_mul(d2, 0.5 - (legs[i] - along) / 50.0))
            d = v_mul(d, 1.0 / v_len(d))
        base = v_add(line[i], v_mul(v_mul(v_sub(line[i + 1], line[i]), 1.0 / legs[i]), along))
        return v_add(base, v_mul([-d[1], d[0]], off))

    d0 = v_mul(v_sub(line[1], line[0]), 1.0 / legs[0])
    d1 = v_mul(v_sub(line[-1], line[-2]), 1.0 / legs[-1])
    s0, s1 = ra, whole - rb
    lo, hi = s0 + straight[0], s1 - straight[1]
    ctrl = [at(s0, 0.0), at(lo - 0.4 * straight[0], 0.0), at(lo, 0.0)] + [at(lo + (hi - lo) * (i + 1) / (len(offsets) + 1), o) for i, o in enumerate(offsets)] + [
        at(hi, 0.0), at(hi + 0.4 * straight[1], 0.0), at(s1, 0.0)]
    # a centripetal Catmull-Rom spline through them, finely sampled, then cut into equal steps
    ext = [v_sub(v_mul(ctrl[0], 2.0), ctrl[1])] + ctrl + [v_sub(v_mul(ctrl[-1], 2.0), ctrl[-2])]
    fine = []
    for i in range(1, len(ext) - 2):
        p = ext[i - 1:i + 3]
        t = [0.0]
        for j in range(3):
            t.append(t[-1] + math.sqrt(v_len(v_sub(p[j + 1], p[j]))))
        mix = lambda u, v, t0, t1, x: v_add(v_mul(u, (t1 - x) / (t1 - t0)), v_mul(v, (x - t0) / (t1 - t0)))
        for k in range(60):
            x = t[1] + (t[2] - t[1]) * k / 60.0
            a1, a2, a3 = (mix(p[j], p[j + 1], t[j], t[j + 1], x) for j in range(3))
            fine.append(mix(mix(a1, a2, t[0], t[2], x), mix(a2, a3, t[1], t[3], x), t[1], t[2], x))
    fine.append(ctrl[-1])
    acc = [0.0]
    for i in range(1, len(fine)):
        acc.append(acc[-1] + v_len(v_sub(fine[i], fine[i - 1])))
    n = max(2, round(acc[-1] / WIND_STEP))
    out, j = [], 0
    for i in range(n + 1):
        want = acc[-1] * i / n
        while j < len(acc) - 2 and acc[j + 1] < want:
            j += 1
        f = (want - acc[j]) / max(acc[j + 1] - acc[j], 1e-6)
        g = v_sub(fine[j + 1], fine[j])
        tan = d0 if i == 0 else d1 if i == n else v_mul(g, 1.0 / v_len(g))
        out.append((v_add(fine[j], v_mul(v_sub(fine[j + 1], fine[j]), f)), tan, want))
    return out


def link_wind(world, name, ends, wind, ya, yb, via=()):
    """A gate road that winds (hand file, gate_wind: {"swings": [metres right of the straight line], "straight": [metres at
    each end]}): one short street per step, so walking, heights, streaming, the map and
    the trail all follow the bends with nothing special, plus a `wind` record the builder draws the smooth curve from."""
    pt = lambda e: world.sq[e[1]] if e[0] == "square" else {"id": [r1(e[1][0]), r1(e[1][1])], "c": e[1], "r": 0.0}
    qa, qb = pt(ends[0]), pt(ends[1])
    pts = wind_points(qa["c"], qb["c"], qa["r"], qb["r"], wind["swings"], wind.get("straight", [WIND_STRAIGHT, WIND_STRAIGHT]), via)
    total = pts[-1][2]
    n = len(pts) - 1
    # `level`: metres at each end that keep that end's height, so the climb is done before the road runs onto a hilltop
    l0, l1 = wind.get("level", [0.0, 0.0])
    high = lambda s: ya + (yb - ya) * min(max((s - l0) / (total - l0 - l1), 0.0), 1.0)
    skip = tuple(e[1] for e in ends if e[0] == "square")
    for i in range(n):
        (p, tp, sp), (q, tq, sq) = pts[i], pts[i + 1]
        st = {"id": f"{name}#{i}", "district": "", "a": qa["id"] if i == 0 else [r1(p[0]), r1(p[1])],
              "b": qb["id"] if i == n - 1 else [r1(q[0]), r1(q[1])],
              "ya": round(high(sp), 3), "yb": round(high(sq), 3),
              "link": True, "lane": True, "gate_of": name,
              "wind": {"i": i, "n": n, "from": r1(sp), "len": r1(total), "ta": [round(v, 3) for v in tp], "tb": [round(v, 3) for v in tq]}}
        if not world.street_clear(p, q, ends=skip):
            world.problems.append(f"winding link {name} part {i} runs through a square")
        world.streets.append(st)
    line = [qa["c"]] + [list(p) for p in via] + [qb["c"]]
    before = sum(v_len(v_sub(line[i + 1], line[i])) for i in range(len(line) - 1)) - qa["r"] - qb["r"]
    world.notes.append(f"{name} winds: {total:.0f} m of road, {before:.0f} m before it did")


def link_gates(world, region):
    for g in region.get("gates", []):
        ends = []
        for side in g:
            gp = world.where.get(side + "#gate")
            w = gp or world.where.get(side)
            if w is None:
                world.problems.append(f"gate end {side} has no place")
                break
            if w[0] == "door":
                w = ("square", w[1])
            if w[0] == "street":
                world.problems.append(f"gate end {side} is a street; give it a gate point")
                break
            ends.append(w)
        if len(ends) != 2:
            continue
        def xy(w): return world.sq[w[1]]["c"] if w[0] == "square" else w[1]
        def yv(w): return world.sq[w[1]]["y"] if w[0] == "square" else w[2]
        via = world.hand.get("gate_via", {}).get(f"{g[0]}|{g[1]}") or []
        flip = False
        if not via and world.hand.get("gate_via", {}).get(f"{g[1]}|{g[0]}"):
            via = list(reversed(world.hand["gate_via"][f"{g[1]}|{g[0]}"]))
        pts = [xy(ends[0])] + [list(p) for p in via] + [xy(ends[1])]
        lens = [v_len(v_sub(pts[i + 1], pts[i])) for i in range(len(pts) - 1)]
        total = sum(lens)
        ya, yb = yv(ends[0]), yv(ends[1])
        acc = 0.0
        name = f"{g[0]}~{g[1]}"
        wind = world.hand.get("gate_wind", {}).get(f"{g[0]}|{g[1]}")
        if wind:
            link_wind(world, name, ends, wind, ya, yb, via)
            continue
        for i in range(len(pts) - 1):
            a = ends[0][1] if i == 0 and ends[0][0] == "square" else pts[i]
            b = ends[1][1] if i == len(pts) - 2 and ends[1][0] == "square" else pts[i + 1]
            y0 = ya + (yb - ya) * (acc / total)
            acc += lens[i]
            y1 = ya + (yb - ya) * (acc / total)
            st = {"id": f"{name}#{i}", "district": "", "a": a, "b": b, "ya": r1(y0), "yb": r1(y1), "link": True,
                  "lane": total > 70.0, "gate_of": name}
            seg = world.street_seg(st)
            skip = tuple(e[1] for e in ends if e[0] == "square")
            if not world.street_clear(seg[0], seg[1], ends=skip):
                world.problems.append(f"link {name} part {i} runs through a square")
            world.streets.append(st)
        _ = flip


def add_exits(world, region):
    for dspec in region["districts"]:
        dname = dspec["name"]
        for t in [{"scenes": [dspec["centre"]]}] + dspec["tails"]:
            for s in t["scenes"]:
                road = s.get("overworld")
                if not road:
                    continue
                w = world.where.get(f"{dname}:{s['key']}")
                if not w or w[0] != "square":
                    world.problems.append(f"overworld road at {dname}:{s['key']} has no square")
                    continue
                sq = world.sq[w[1]]
                ex = world.hand["exits"].get(road, {})
                prev = world.sq.get(sq.get("prev", ""), None)
                out = v_sub(sq["c"], prev["c"]) if prev else [0.0, 1.0]
                base = ang_of(out)
                done = False
                for da in (0, 30, -30, 60, -60, 90, -90):
                    d = v_dir(base + da)
                    p = v_add(sq["c"], v_mul(d, sq["r"] + 26.0))
                    if world.street_clear(v_add(sq["c"], v_mul(d, sq["r"])), p, ends=(sq["id"],)) and world.square_clear(p, 4.0, ignore=(sq["id"],)):
                        world.streets.append({"id": f"{sq['id']}>exit", "district": dname, "a": sq["id"], "b": [r1(p[0]), r1(p[1])], "yb": sq["y"],
                                              "gate_name": ex.get("label", "Road to the overworld"), "exit_to": ex.get("to", ""), "exit": road,
                                              **({"exit_needs": ex["needs"], "exit_shut": ex.get("shut", "")} if ex.get("needs") else {}),
                                              **({"lamps_need": ex["lamps_need"]} if ex.get("lamps_need") else {})})
                        done = True
                        break
                if not done:
                    world.problems.append(f"no room for the {road} road at {sq['id']}")


def street_heights(world):
    for st in world.streets:
        if isinstance(st["a"], str):
            st.setdefault("ya", world.sq[st["a"]]["y"])
        if isinstance(st["b"], str):
            st.setdefault("yb", world.sq[st["b"]]["y"])
        st.setdefault("ya", 0.0)
        st.setdefault("yb", 0.0)


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    hand = json.loads((ROOT / sys.argv[1]).read_text() if not Path(sys.argv[1]).is_absolute() else Path(sys.argv[1]).read_text())
    png = sys.argv[sys.argv.index("--png") + 1] if "--png" in sys.argv else ""
    spec = json.loads((ROOT / hand["spec"]).read_text())
    region = spec["regions"][0]
    world = World()
    world.hand = hand
    world.climbs = []
    world.origins = {}
    world.pending = []
    for dname, hd in hand["districts"].items():
        world.origins[dname] = hd.get("origin", [0.0, 0.0])
    order = [d["name"] for d in region["districts"]]
    # hand districts first, then the rest in board order
    for dname in sorted(order, key=lambda n: 0 if "hand" in hand["districts"].get(n, {}) else 1):
        hd = hand["districts"].get(dname)
        if hd is None:
            world.problems.append(f"district {dname} has no entry in the hand file")
            continue
        if "hand" in hd:
            load_hand_district(world, dname, hd)
        else:
            gen_district(world, region, next(d for d in region["districts"] if d["name"] == dname), dname, hd)
    # per-square elevation profile from the hand file ("elev": {square id: metres}); streets and gates ramp between ends
    for k, y in hand.get("elev", {}).items():
        if k not in world.sq:
            world.problems.append(f"elev names unknown square {k}")
        else:
            world.sq[k]["y"] = float(y)
    link_gates(world, region)
    add_exits(world, region)
    finish_districts(world)
    street_heights(world)
    # checks
    fails = list(world.problems)
    for i, a in enumerate(world.squares):
        for b in world.squares[i + 1:]:
            gap = v_len(v_sub(a["c"], b["c"])) - a["r"] - b["r"]
            if gap < 4.0:
                fails.append(f"squares {a['id']} and {b['id']} overlap (rim gap {gap:.1f} m)")
    covered = set()
    for s in world.squares:
        covered.update(s.get("covers", []))
        for p in s.get("place", []):
            covered.update(p.get("covers", []))
    for st in world.streets:
        covered.update(st.get("covers", []))
    all_scenes = []
    for d in region["districts"]:
        for t in [{"scenes": [d["centre"]]}] + d["tails"]:
            for s in t["scenes"]:
                all_scenes.append(f"{d['name']}:{s['key']}")
    missing = [k for k in all_scenes if k not in covered]
    exits = [st for st in world.streets if st.get("exit_to")]
    # big lakes (THE-234): "lakes": [{id, name, from, away, r, beach}] puts a lake beyond square `from`, in the direction
    # from square `away` to `from`, its waterline `beach` metres past that square's rim.
    lakes = []
    for lk in hand.get("lakes", []):
        a, b = world.sq.get(lk["away"]), world.sq.get(lk["from"])
        if a is None or b is None:
            fails.append(f"lake {lk['id']} names an unknown square")
            continue
        d = v_sub(b["c"], a["c"])
        d = v_mul(d, 1.0 / v_len(d))
        dist = b["r"] + lk.get("beach", 4.0) + lk["r"] * 0.95
        c = v_add(b["c"], v_mul(d, dist))
        for s2 in world.squares:
            if s2["id"] != b["id"] and v_len(v_sub(s2["c"], c)) - s2["r"] - lk["r"] < 6.0:
                fails.append(f"lake {lk['id']} runs into square {s2['id']}")
        b["open_arc"] = [r1(ang_of(d)), 80]   # no house ring on the lake side
        lakes.append({"id": lk["id"], "name": lk.get("name", lk["id"]), "c": [r1(c[0]), r1(c[1])], "r": lk["r"],
                      "shore": [r1(v_sub(c, v_mul(d, lk["r"] * 0.95 + 1.5))[0]), r1(v_sub(c, v_mul(d, lk["r"] * 0.95 + 1.5))[1])]})
    start = None
    for st in exits:
        if st.get("exit") == "main":
            sq = world.sq[st["a"]]
            p = st["b"]
            d = v_sub(sq["c"], p)
            start = v_add(p, v_mul(d, 6.0 / v_len(d)))
    out = {
        "_note": f"Generated by tools/district3d/layout.py from {hand['spec']} and {sys.argv[1]}. Do not edit by hand: change the hand file and run the tool again.",
        "title": hand.get("title", region["name"]),
        "region": region["name"],
        "spots_key": hand.get("spots_key", ""),
        "street_half": STREET_HALF,
        "start": [r1(start[0]), r1(start[1])] if start else [0, 0],
        "climbs": world.climbs,
        "lakes": lakes,
        "districts": [{"name": n, "short": hand["districts"][n]["short"], "origin": world.origins[n], "y": hand["districts"][n].get("y", 0)} for n in order if n in hand["districts"]],
        "squares": [{k: v for k, v in s.items() if k not in ("win", "prev")} for s in world.squares],
        "streets": world.streets,
        "board_scenes": len(all_scenes),
        "board_missing": missing,
    }
    (ROOT / hand["out"]).write_text(json.dumps(out, indent="\t") + "\n")
    xs = [s["c"][0] for s in world.squares]
    zs = [s["c"][1] for s in world.squares]
    street_m = sum(v_len(v_sub(*world.street_seg(st))) for st in world.streets)
    print(f"{region['name']}: {len(world.squares)} squares, {len(world.streets)} streets ({street_m:.0f} m), "
          f"{sum(1 for s in world.squares for p in s.get('place', []) if p['t'] == 'door')} doors, {len(exits)} exits; "
          f"spans x {min(xs):.0f}..{max(xs):.0f}, z {min(zs):.0f}..{max(zs):.0f}")
    print(f"board scenes placed: {len(all_scenes) - len(missing)} of {len(all_scenes)}" + (f" (left out: {', '.join(missing)})" if missing else ""))
    for n in world.notes:
        print("NOTE ", n)
    for f in fails:
        print("FAIL ", f)
    print("OK" if not fails else f"{len(fails)} problem(s)")
    if png:
        draw(world, png)
    sys.exit(1 if fails else 0)


def draw(world, path):
    from PIL import Image, ImageDraw
    xs = [s["c"][0] for s in world.squares]
    zs = [s["c"][1] for s in world.squares]
    x0, x1, z0, z1 = min(xs) - 60, max(xs) + 60, min(zs) - 60, max(zs) + 60
    k = 1000.0 / max(x1 - x0, z1 - z0)
    W, H = int((x1 - x0) * k), int((z1 - z0) * k)
    im = Image.new("RGB", (W, H), (88, 128, 60))
    dr = ImageDraw.Draw(im)
    P = lambda p: ((p[0] - x0) * k, (p[1] - z0) * k)
    cols = {}
    pal = [(230, 200, 120), (200, 120, 90), (120, 170, 220), (220, 150, 220), (160, 220, 160), (240, 240, 240)]
    for st in world.streets:
        a, b = world.street_seg(st)
        dr.line([P(a), P(b)], fill=(150, 120, 80) if st.get("lane") else (190, 180, 160), width=max(2, int(STREET_HALF * 2 * k)))
    for s in world.squares:
        c = cols.setdefault(s["district"], pal[len(cols) % len(pal)])
        x, z = P(s["c"])
        rr = s["r"] * k
        dr.ellipse([x - rr, z - rr, x + rr, z + rr], fill=c, outline=(40, 30, 20))
        for p in s.get("place", []):
            if p["t"] == "door":
                q = P(v_add(s["c"], p["at"]))
                dr.ellipse([q[0] - 3, q[1] - 3, q[0] + 3, q[1] + 3], fill=(150, 90, 255))
        dr.text((x - 10, z - 5), s["id"], fill=(0, 0, 0))
    for st in world.streets:
        if st.get("exit_to"):
            q = P(st["b"])
            dr.rectangle([q[0] - 6, q[1] - 6, q[0] + 6, q[1] + 6], fill=(255, 40, 40))
    im.save(path)
    print("drew", path)


if __name__ == "__main__":
    main()
