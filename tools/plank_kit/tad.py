"""Tad Fairweather's things (THE-362): the Second Opinion, his red biplane; the inside of his upturned boat; the little bed he makes
for Pip, and Firefly's shelf. Who he is: docs/plans/pilot-mentor.md. `build.py tad` puts them in assets/houses/tad/, and
scripts/kart/tad_plane.gd and tad_home.gd stand them up.
Written in the game's own axes through G (x, up, towards you), so places here are the same as in those scripts. The plane flies towards +z.
His colours are brown, cream and brick red. Yellow and blue are the cousins', and purple is the murk's."""
import math
from mathutils import Vector
from kit import Kit
from parts import porthole

V = Vector
HALF, HIGH, NEAR, FAR = 4.4, 4.3, 5.5, -9.5          # the boat's inside: half its width, its height, and its two ends
OPEN_W, OPEN_H = 3.0, 2.95                           # the great doors in the far end: half the way through, and how high
QUILT = ["red", "cream", "green", "coral", "tan", "cream", "brown"]


def G(x, y, z):
    return V((x, -z, y))


UP = V((0, 0, 1))


def loft(k, rings, mats, inside=False, closed=True, skip=(), lift=0.0):
    """A skin over rings of points, each strip between two neighbours a board of its own. mats: one a strip, or one for all.
    skip: (ring, strip) pairs to leave open. lift: for a cloth laid nearly flat, how much its outside is up as well as out."""
    n, base = len(rings[0]), k.mark()
    mids = [sum((V(p) for p in r), V()) / n for r in rings]
    for r in rings:
        k.verts += [V(p) for p in r]
    run = [0.0]
    for a, b in zip(mids, mids[1:]):
        run.append(run[-1] + (b - a).length)
    for s in range(n if closed else n - 1):
        mat = k.row(mats[s % len(mats)] if isinstance(mats, (list, tuple)) else mats)
        u0 = k.r.uniform(0, max(0.0, 0.98 - run[-1] / 5.2))
        for i in range(len(rings) - 1):
            if (i, s) in skip:
                continue
            m = (s + 1) % n
            idx = [base + i * n + s, base + i * n + m, base + (i + 1) * n + m, base + (i + 1) * n + s]
            uv = [k.uv(mat, u0 + run[i] / 5.2, 0), k.uv(mat, u0 + run[i] / 5.2, 1), k.uv(mat, u0 + run[i + 1] / 5.2, 1), k.uv(mat, u0 + run[i + 1] / 5.2, 0)]
            p = [k.verts[q] for q in idx]
            way = (p[2] - p[0]).cross(p[3] - p[1])
            out = sum(p, V()) / 4 - (mids[i] + mids[i + 1]) / 2 + UP * lift
            if (way.dot(out) < 0) != inside:
                idx, uv = idx[::-1], uv[::-1]
            k.quad(idx, uv)


def ring_line(mid, across, up, r, n=12, flat=1.0):
    return [mid + across * math.cos(math.tau * i / n) * r + up * math.sin(math.tau * i / n) * r * flat for i in range(n + 1)]


def tyre(k, c, r, thick, hub, spokes=0):
    """A wheel standing on its edge, its axle along x."""
    c = V(c)
    k.tube(ring_line(c, G(0, 0, 1), UP, r - thick, 12), thick, "dark", sides=6, caps=False)
    if spokes:
        for i in range(spokes):
            a = math.tau * i / spokes + 0.3
            k.tube([c, c + (G(0, 0, 1) * math.cos(a) + UP * math.sin(a)) * (r - thick)], 0.014, "cream_dot", sides=3, caps=False)
        k.tube([c - V((0.06, 0, 0)), c + V((0.06, 0, 0))], 0.05, hub, sides=8, cap=hub)
    else:
        k.tube([c - V((0.045, 0, 0)), c + V((0.045, 0, 0))], r - thick, hub, sides=12, cap=hub)
        k.tube([c - V((0.07, 0, 0)), c + V((0.07, 0, 0))], 0.05, "iron", sides=6)


def patch(k, c, face, along, w, h, mat, lift=0.012):
    """A square of somebody's old something, sewn on with big stitches."""
    c, f = V(c), V(face).normalized()
    a = (V(along) - f * V(along).dot(f)).normalized()
    b = f.cross(a)
    q = [c + a * sx * w / 2 * (1 + k.j(0.08)) + b * sy * h / 2 * (1 + k.j(0.08)) + f * lift for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    start = len(k.faces)
    k.poly(q, mat, towards=f)
    for i in range(4):
        p, r = q[i], q[(i + 1) % 4]
        for t in (0.25, 0.7):
            m, d = p.lerp(r, t), (r - p).normalized()
            s = f.cross(d)
            k.beam(m - s * 0.035 + f * 0.006, m + s * 0.035 + f * 0.006, 0.012, 0.004, "ink", face=f, segs=1, bow=0, skip="bse")
    k.bare |= set(range(start, len(k.faces)))


# --- The Second Opinion --------------------------------------------------------------------------------------------------------------

AXIS = 1.35                                          # how high the propeller's shaft is, and what she rolls about
# the skin of her body: z, half as wide, half as high, how far its middle is over AXIS
RINGS = [(1.72, 0.30, 0.30, 0.0), (1.62, 0.41, 0.42, 0.0), (1.1, 0.47, 0.49, 0.0), (0.42, 0.49, 0.51, 0.0), (-0.28, 0.48, 0.50, 0.01),
         (-0.62, 0.46, 0.48, 0.02), (-1.62, 0.385, 0.41, 0.065), (-2.1, 0.27, 0.31, 0.12), (-2.95, 0.10, 0.19, 0.2)]
SIDES = 10
SEATS = {"front": (3, 0.07, 0.05), "back": (5, -1.20, 0.13)}     # the ring each opening starts at, the z of its middle, and its bench over AXIS


def biplane(seed=31, crook=1.0):
    """All of her but the propeller. Two open seats: Pip's in front, Tad's behind."""
    k = Kit(seed, crook, {"skin": ["red"] * 9 + ["coral"]})

    def ring(z, w, h, up, grow=0.0):
        return [G(math.sin(a) * (w + grow), AXIS + up + math.cos(a) * (h + grow), z) for a in [math.tau * (i - 0.5) / SIDES for i in range(SIDES)]]

    holes = {(r, s % SIDES) for r, _, _ in SEATS.values() for s in (-1, 0, 1)}
    mats = [k.row("skin") for _ in range(SIDES)]
    mats[3], mats[7] = "cream", "cream"                                      # one board along each side
    loft(k, [ring(*r) for r in RINGS], mats, skip=holes)
    nose = ring(*RINGS[0])
    k.poly(nose, "iron", towards=G(0, 0, 1))
    for r, mid, sit in SEATS.values():                                          # inside each seat: a dark tub with a bench across it
        a, b = RINGS[r], RINGS[r + 1]
        tub = [ring(*a, grow=-0.05), ring(*b, grow=-0.05)]
        loft(k, tub, "dark", inside=True, skip={(0, s % SIDES) for s in (-1, 0, 1)})
        k.poly(tub[0], "dark", towards=G(0, 0, -1))
        k.poly(tub[1], "dark", towards=G(0, 0, 1))
        k.beam(G(-0.36, AXIS + sit - 0.04, mid - 0.14), G(0.36, AXIS + sit - 0.04, mid - 0.14), 0.3, 0.08, "tan", face=UP, segs=1)
        k.beam(G(-0.34, AXIS + sit + 0.18, mid - 0.28), G(0.34, AXIS + sit + 0.18, mid - 0.28), 0.42, 0.06, "brown", face=G(0, 0, 1), segs=1)
        rim = []                                                             # the padded edge
        lo, hi = ring(*a), ring(*b)
        for p in (lo[SIDES - 1], lo[0], lo[1], lo[2], hi[2], hi[1], hi[0], hi[SIDES - 1], lo[SIDES - 1]):
            rim.append(p + UP * 0.015)
        k.tube(rim, 0.045, "brown", sides=5, caps=False)
        top = AXIS + a[3] + a[2]                                             # a windscreen: a kitchen window that has lost its glass
        q = [G(-0.24, top - 0.03, a[0] + 0.05), G(0.24, top - 0.03, a[0] + 0.05), G(0.19, top + 0.24, a[0] - 0.08), G(-0.19, top + 0.24, a[0] - 0.08)]
        k.tube(q + [q[0]], 0.022, "cork", sides=4, caps=False)
        k.tube([(q[0] + q[1]) / 2, (q[2] + q[3]) / 2], 0.012, "cork", sides=4, caps=False)
        k.tube([(q[0] + q[3]) / 2, (q[1] + q[2]) / 2], 0.012, "cork", sides=4, caps=False)

    # the engine: five pots round a drum, no two the same
    k.tube([G(0, AXIS, 1.7), G(0, AXIS, 1.86)], [0.24, 0.17], "iron", sides=10)
    for i, m in enumerate(("tin", "iron", "rust", "iron", "tin")):
        a = math.tau * i / 5
        d = G(math.sin(a), math.cos(a), 0)
        c = G(0, AXIS, 1.74)
        long = 0.42 + k.j(0.03)
        k.tube([c + d * 0.16, c + d * long], 0.085, m, sides=7, cap="iron")
        k.tube([c + d * (long - 0.12), c + d * (long - 0.08)], 0.115, "iron", sides=7)
        k.tube([c + d * long, c + d * (long + 0.05)], 0.035, "cork", sides=5)
    pipe = [G(0.34, AXIS - 0.2, 1.7), G(0.46, AXIS - 0.42, 1.45), G(0.45, AXIS - 0.5, 0.6), G(0.46, AXIS - 0.5, -0.3), G(0.54, AXIS - 0.44, -0.5)]
    k.tube(pipe, [0.05, 0.055, 0.055, 0.06, 0.12], "iron", sides=7, cap="ink")

    # four wings, of boards laid the long way, with cream bands and rounded ends
    def wing(side, y, z, reach, chord, root, rise):
        at = lambda x, f=0.0, lift=0.0: G(side * x, y + rise * x / reach + lift, z + f * chord)
        n = 4
        for i in range(n):
            f = (i + 0.5) / n - 0.5
            tip = reach - (0.16 if i in (0, n - 1) else 0.0)
            k.beam(at(root, f), at(tip, f), chord / n + 0.005, 0.075, "skin", face=UP, segs=3, bow=0.003, taper=0.01, ends=0.03)
        k.tube([at(root, 0.5), at(reach - 0.2, 0.5), at(reach - 0.02, 0.3)], [0.055, 0.055, 0.03], "red", sides=6)
        for x in [root + 0.35 + q * 0.62 for q in range(int((reach - root) / 0.62))]:   # ribs
            for top in (1, -1):
                k.beam(at(x, -0.49, 0.045 * top), at(x, 0.47, 0.045 * top), 0.04, 0.02, "coral", face=UP * top, segs=1, bow=0, skip="be")
        x = reach - 0.62
        k.beam(at(x, -0.505), at(x, 0.53), 0.3, 0.1, "cream", face=UP, segs=1, bow=0, taper=0, ends=0)
        return at

    top = {s: wing(s, 2.48, 0.92, 2.85, 1.02, 0.0, 0.10) for s in (-1, 1)}
    low = {s: wing(s, 1.0, 0.80, 2.55, 0.94, 0.40, 0.16) for s in (-1, 1)}
    for s in (-1, 1):
        for f in (-0.32, 0.34):
            k.beam(low[s](1.95, f), top[s](1.98, f), 0.085, 0.045, "tan", face=G(1, 0, 0), segs=2, bow=0.008)
            k.beam(G(s * 0.36, AXIS + 0.33, 0.92 + f * 0.9), top[s](0.52, f), 0.075, 0.045, "tan", face=G(1, 0, 0), segs=1, bow=0.008)
        k.tube([low[s](0.45, 0.34), top[s](1.95, 0.34)], 0.009, "iron", sides=3, caps=False)
        k.tube([low[s](1.92, 0.34), top[s](0.55, 0.34)], 0.009, "iron", sides=3, caps=False)
    patch(k, top[-1](1.25, -0.05, 0.045), UP, G(1, 0, 0.2), 0.42, 0.34, "green")
    patch(k, top[1](0.72, 0.14, 0.045), UP, G(1, 0, -0.3), 0.32, 0.30, "tan")
    patch(k, low[1](1.35, -0.1, 0.045), UP, G(1, 0, 0.1), 0.34, 0.36, "cream")
    patch(k, low[-1](0.95, 0.02, -0.045), -UP, G(1, 0, 0.1), 0.36, 0.34, "green")

    # her tail: the rudder was a shop sign, and one side of the tailplane was a door
    y, z = AXIS + 0.3, -2.62
    for s in (-1, 1):
        q = [G(s * 0.05, y, z + 0.36), G(s * 0.72, y, z + 0.12), G(s * 0.88, y, z - 0.1), G(s * 0.80, y, z - 0.36), G(s * 0.05, y, z - 0.36)]
        k.poly(q, "red" if s < 0 else "coral", thick=0.05, towards=UP, edge="red")
        k.poly([p - UP * 0.05 for p in q], "red", towards=-UP)
        k.beam(G(s * 0.08, y + 0.02, z - 0.13), G(s * 0.82, y + 0.02, z - 0.13), 0.04, 0.02, "cream", face=UP, segs=1, bow=0, skip="be")
    fin = [(0.42, 0.0), (0.12, 0.44), (-0.12, 0.74), (-0.38, 0.80), (-0.52, 0.56), (-0.52, 0.02)]
    for t in (-1, 1):
        k.poly([G(t * 0.03, y + h, z + f) for f, h in fin], "cream", towards=G(t, 0, 0))
        k.poly([G(t * 0.036, y + h, z + f) for f, h in ((-0.1, 0.02), (-0.1, 0.745), (-0.26, 0.77), (-0.26, 0.02))], "red", towards=G(t, 0, 0))
    edge = [G(0, y + h, z + f) for f, h in fin]
    k.tube(edge, 0.036, "cream", sides=5)
    k.beam(G(0, AXIS + 0.05, -2.62), G(0, AXIS - 0.48, -2.86), 0.07, 0.06, "tan", face=G(1, 0, 0), segs=1)

    # what she stands on: one wheel off a pram and one off something else
    for s in (-1, 1):
        for f in (0.62, 1.18):
            k.beam(G(s * 0.34, AXIS - 0.36, f), G(s * 0.70, 0.36, 0.95), 0.07, 0.045, "tan", face=G(1, 0, 0), segs=1)
    k.tube([G(-0.86, 0.36, 0.95), G(0.86, 0.36, 0.95)], 0.035, "iron", sides=6)
    tyre(k, G(-0.80, 0.36, 0.95), 0.36, 0.055, "red_dot", spokes=10)
    tyre(k, G(0.80, 0.36, 0.95), 0.36, 0.09, "cream_dot")

    # her three lamps, that Firefly puts to shame
    k.jar(low[-1](2.2, 0.2, -0.02), 0.13)
    k.jar(low[1](2.2, 0.2, -0.02), 0.13)
    k.tube([G(0, y + 0.72, z - 0.42), G(0, y + 0.92, z - 0.5), G(0, y + 0.92, z - 0.66)], 0.018, "iron", sides=4)
    k.jar(G(0, y + 0.93, z - 0.66), 0.12)
    k.bend(0, lambda p: (p.x, p.y, p.z + 0.02 * crook * p.x + 0.012 * crook * math.sin(p.x * 2.3)))     # one side hangs lower
    return k


def propeller(seed=32, crook=1.0):
    """Hers, round the shaft: it turns about z. One blade is newer than the other."""
    k = Kit(seed, crook, {})
    for s, m in ((1, "tan"), (-1, "brown")):
        pts = [(0.05, 0.11, 0.9), (0.35, 0.19, 0.65), (0.75, 0.20, 0.4), (1.02, 0.13, 0.28)]
        rings = []
        for y, w, a in pts:
            c, d = G(0, s * y, 0), G(math.cos(a) * s, 0, math.sin(a))
            t = d.cross(UP).normalized()
            rings.append([c + d * w / 2 + t * 0.012, c + t * 0.03, c - d * w / 2 + t * 0.012, c - d * w / 2 - t * 0.012, c - t * 0.03, c + d * w / 2 - t * 0.012])
        loft(k, rings[:3], m)
        loft(k, rings[2:], "cream")
        k.poly(rings[-1], "cream", towards=G(0, s, 0))
    k.tube([G(0, 0, -0.07), G(0, 0, 0.06), G(0, 0, 0.17), G(0, 0, 0.24)], [0.13, 0.13, 0.09, 0.02], "red", sides=9, cap="red_dot")
    return k


# --- The inside of the upturned boat ----------------------------------------------------------------------------------------------------

def arch(a, z, inn=0.0):
    """On the hull, `a` round from the left foot (0) over the keel to the right one (pi)."""
    return G(-math.cos(a) * (HALF - inn), math.sin(a) ** 0.75 * (HIGH - inn), z)


def wall(y, z, side, inn=0.0):
    """The spot on the hull that is y up, and the way it faces there."""
    a = math.asin(min(1.0, (y / HIGH) ** (1 / 0.75)))
    b = a if side < 0 else math.pi - a
    n = (arch(b + 0.02, z) - arch(b - 0.02, z)).cross(G(0, 0, 1)).normalized()
    if n.dot(G(0, 1.5, z) - arch(b, z)) < 0:
        n = -n
    return arch(b, z) + n * inn, n


def boat_hull(seed=33, crook=1.0):
    """Her planks, ribs, floor and the end with the great doors' opening. Only what faces in is drawn, so she can be looked into from outside."""
    k = Kit(seed, crook, {"hull": ["brown"] * 6 + ["tan"], "floor": ["tan", "tan", "brown", "grey"]})
    n, long = 16, (NEAR - FAR) / 4
    for i in range(n):
        a, b = math.pi * i / n, math.pi * (i + 1) / n
        for q in range(-1, 4):
            z0 = FAR + long * (q + (0.5 if i % 2 else 0.0))
            z1 = min(z0 + long, NEAR)
            z0 = max(z0, FAR)
            if z1 - z0 < 0.1:
                continue
            m0, m1 = (arch(a, z0) + arch(b, z0)) / 2, (arch(a, z1) + arch(b, z1)) / 2
            inn = (G(0, 1.2, z0) - m0).normalized()
            k.beam(m0, m1, (arch(b, 0) - arch(a, 0)).length + 0.05, 0.03, "hull", face=inn, segs=2, bow=0.003, taper=0.02, ends=0, skip="bse", shade=i in (5, 6, 7, 8, 9, 10))
    z = FAR + 0.35
    while z < NEAR:                                                          # ribs
        for i in range(12):
            a, b = arch(math.pi * i / 12, z, 0.09), arch(math.pi * (i + 1) / 12, z, 0.09)
            d = (b - a).normalized()
            k.beam(a - d * 0.03, b + d * 0.03, 0.17, 0.16, "brown", face=(G(0, 1.2, z) - (a + b) / 2).normalized(), segs=1, bow=0, ends=0, taper=0.03, skip="be", shade=True)
        z += 1.85
    k.beam(G(0, HIGH - 0.16, FAR), G(0, HIGH - 0.16, NEAR), 0.34, 0.2, "tan", face=-UP, segs=4, bow=0.001, skip="be")
    for z, sag in ((-3.35, 0.02), (1.2, -0.03)):                             # her own benches, over your head now
        w = wall(3.25, z, 1)[0].x - 0.06
        for q in (0, 1):
            k.beam(G(-w, 3.25 + sag, z + q * 0.27), G(w, 3.25 - sag, z + q * 0.27), 0.26, 0.08, "tan", face=UP, segs=3, bow=0.004)
    x, w = -HALF + 0.02, (HALF * 2 - 0.04) / 18
    for i in range(18):                                                      # the floor
        cut = [FAR] + sorted(k.r.uniform(FAR + 2 + q * 5, FAR + 5 + q * 5) for q in range(3)) + [NEAR]
        for a, b in zip(cut, cut[1:]):
            k.beam(G(x + (i + 0.5) * w, -0.02, a), G(x + (i + 0.5) * w, -0.02, b), w - 0.012, 0.04, "floor", face=UP, segs=2, bow=0, taper=0.0, ends=0, skip="bse")
    k.poly([G(-HALF, -0.05, FAR), G(HALF, -0.05, FAR), G(HALF, -0.05, NEAR), G(-HALF, -0.05, NEAR)], "ink", towards=UP)
    # the far end: upright planks round the opening
    w = 0.44
    for i in range(20):
        x = -HALF + w * (i + 0.5)
        roof = HIGH * max(0.0, 1 - (abs(x) / HALF) ** 2) ** 0.375
        foot = 0.0 if abs(x) > OPEN_W else OPEN_H
        if roof - foot > 0.1:
            k.beam(G(x, foot, FAR + 0.05), G(x, roof, FAR + 0.05), w, 0.05, "hull", face=G(0, 0, 1), segs=1, bow=0, taper=0, ends=0, skip="bse", shade=foot > 0)
    for s in (-1, 1):
        k.beam(G(s * (OPEN_W + 0.08), 0, FAR + 0.12), G(s * (OPEN_W + 0.08), OPEN_H + 0.1, FAR + 0.12), 0.2, 0.18, "tan", face=G(0, 0, 1), segs=1, bow=0.004)
    k.beam(G(-OPEN_W - 0.25, OPEN_H + 0.1, FAR + 0.14), G(OPEN_W + 0.25, OPEN_H + 0.1, FAR + 0.14), 0.24, 0.2, "tan", face=G(0, 0, 1), segs=2, bow=0.004)
    k.bare = set(range(len(k.faces)))                                        # its one-sided boards would show their line from behind
    return k


def boat_door(seed=34, crook=1.0):
    """One of the great doors, hung on its left edge: x runs from the hinge to the middle."""
    k = Kit(seed, crook, {"skin": ["red"] * 5 + ["coral"]})
    n = 7
    w = (OPEN_W - 0.03) / n
    for i in range(n):
        k.beam(G(w * (i + 0.5), 0.05, 0), G(w * (i + 0.5), OPEN_H - 0.04 + k.j(0.02), 0), w - 0.01, 0.06, "skin", face=G(0, 0, 1), segs=1, bow=0.002, up=True)
    for f in (1, -1):
        for y in (0.5, 2.4):
            k.beam(G(0.08, y, 0.05 * f), G(OPEN_W - 0.12, y, 0.05 * f), 0.2, 0.05, "cream", face=G(0, 0, f), segs=1, bow=0.002)
        k.beam(G(0.2, 0.58, 0.05 * f), G(OPEN_W - 0.25, 2.3, 0.05 * f), 0.17, 0.045, "cream", face=G(0, 0, f), segs=1, bow=0.002)
    k.tube([G(OPEN_W - 0.3, 1.25, 0.07), G(OPEN_W - 0.3, 1.25, 0.16), G(OPEN_W - 0.3, 1.0, 0.16), G(OPEN_W - 0.3, 1.0, 0.07)], 0.02, "iron", sides=5)
    return k


BED = (-3.60, -4.15)                                 # the middle of Pip's bed: x, z. Its head is at the far end
STOVE = (-3.62, 1.35)


def boat_things(seed=35, crook=1.0):
    """What Tad lives with, down the left, and what he builds with, down the right. The middle is kept clear, to walk in. None of it is a
    part Pip can win for his kart."""
    k = Kit(seed, crook, {"box": ["tan", "brown", "grey"], "trim": "red"})

    def box(x, y, z, w, h, d, turn=0.0, mat="box"):
        c, a, b = G(x, y, z), G(math.cos(turn), 0, math.sin(turn)), G(-math.sin(turn), 0, math.cos(turn))
        k.poly([c + a * p * w * 0.46 + b * q * d * 0.46 + UP * (h - 0.03) for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))], "ink", towards=UP)
        for f, s, wide, deep in ((a, b, d, w), (-a, b, d, w), (b, a, w, d), (-b, a, w, d)):
            for i in range(3):
                y0 = h * (i + 0.5) / 3
                k.beam(c + f * deep / 2 - s * wide / 2 + UP * y0, c + f * deep / 2 + s * wide / 2 + UP * y0, h / 3 - 0.012, 0.03, mat, face=f, segs=1, bow=0.002, skip="b")

    def pot(x, y, z, r, h, mat, lip=1.0):
        k.tube([G(x, y, z), G(x, y + h, z)], [r, r * lip], mat, sides=9, cap="ink" if lip >= 1 else None)

    # --- the workbench, on the right
    for i in range(3):
        k.beam(G(3.28 + i * 0.3, 0.93, -2.6), G(3.28 + i * 0.3, 0.93 + k.j(0.01), 0.9), 0.29, 0.08, "tan", face=UP, segs=2, bow=0.002)
    for z in (-2.35, 0.65):
        for x in (3.25, 3.85):
            k.beam(G(x, 0, z), G(x, 0.9, z), 0.13, 0.11, "brown", face=G(-1, 0, 0), segs=1)
    k.beam(G(3.25, 0.32, -2.35), G(3.25, 0.32, 0.65), 0.14, 0.05, "brown", face=G(-1, 0, 0), segs=1)
    box(3.65, 0.0, -1.7, 0.6, 0.5, 0.75, 0.1)
    box(3.60, 0.0, -0.55, 0.55, 0.42, 0.6, -0.12)
    k.tube([G(3.3, 0.97, 0.45), G(3.3, 1.2, 0.45)], 0.075, "iron", sides=6)                   # a vice, holding a boot
    k.beam(G(3.18, 1.2, 0.36), G(3.18, 1.2, 0.54), 0.14, 0.07, "iron", face=G(-1, 0, 0), segs=1, bow=0)
    k.beam(G(3.42, 1.2, 0.36), G(3.42, 1.2, 0.54), 0.14, 0.07, "iron", face=G(1, 0, 0), segs=1, bow=0)
    k.tube([G(3.0, 1.14, 0.45), G(3.18, 1.14, 0.45)], 0.02, "iron", sides=5)
    k.tube([G(3.3, 1.2, 0.45), G(3.3, 1.5, 0.45)], [0.055, 0.075], "brown", sides=7, cap="ink")
    k.tube([G(3.3, 1.22, 0.45), G(3.12, 1.26, 0.5)], [0.065, 0.05], "brown", sides=7)
    for z, r, h, m in ((-2.3, 0.10, 0.2, "green"), (-2.02, 0.085, 0.26, "cream"), (-1.75, 0.11, 0.17, "coral"), (-1.52, 0.07, 0.22, "tin")):
        pot(3.72, 0.97, z, r, h, m)
    for q in range(3):
        k.tube([G(3.72 + (q - 1) * 0.03, 1.1, -2.02), G(3.72 + (q - 1) * 0.09, 1.42 + 0.04 * q, -2.02 + (q - 1) * 0.05)], 0.014, "tan", sides=4)
    k.beam(G(3.35, 1.0, -1.1), G(3.6, 1.0, -0.6), 0.09, 0.05, "iron", face=UP, segs=1, bow=0)      # a plane, for planes
    k.beam(G(3.42, 1.05, -0.98), G(3.52, 1.05, -0.76), 0.06, 0.07, "coral", face=UP, segs=1, bow=0)
    k.coil(G(3.6, 0.98, 0.05), 0.15, 2, 0.025)
    # tools on hooks, on two battens above it
    for y in (1.75, 2.35):
        (a, na), (b, _) = wall(y, -2.7, 1, 0.10), wall(y, 0.8, 1, 0.10)
        k.beam(a, b, 0.12, 0.05, "tan", face=na, segs=2, bow=0.002)

    def hung(y, z, shape, mat, thick=0.03):
        c, nn = wall(y, z, 1, 0.16)
        s, u = G(0, 0, 1), nn.cross(G(0, 0, 1))
        u = u if u.z > 0 else -u
        k.poly([c + s * p + u * q for p, q in shape], mat, thick=thick, towards=nn, edge=mat)

    spanner = lambda l: [(-0.03, 0), (0.03, 0), (0.03, -l), (0.08, -l - 0.07), (0.05, -l - 0.15), (0.02, -l - 0.09), (-0.02, -l - 0.09), (-0.05, -l - 0.15), (-0.08, -l - 0.07), (-0.03, -l)]
    for i, l in enumerate((0.2, 0.27, 0.34)):
        hung(2.36, -2.45 + i * 0.24, spanner(l), "iron")
    hung(2.40, -1.55, [(0, 0), (0.09, 0), (0.09, -0.14), (0, -0.14)], "coral")                 # a saw
    hung(2.36, -1.45, [(0, 0), (0.62, -0.05), (0.62, -0.09), (0, -0.2)], "tin", 0.015)
    hung(2.38, -0.45, [(-0.02, 0), (0.02, 0), (0.02, -0.4), (-0.02, -0.4)], "tan")             # a mallet
    hung(2.02, -0.45, [(-0.12, 0), (0.12, 0), (0.12, -0.13), (-0.12, -0.13)], "brown", 0.09)
    c, nn = wall(2.28, 0.15, 1, 0.18)
    k.tube(ring_line(c, G(0, 0, 1), nn.cross(G(0, 0, 1)), 0.2, 12), 0.03, "rope", sides=5, caps=False)
    k.tube(ring_line(c + nn * 0.05, G(0, 0, 1), nn.cross(G(0, 0, 1)), 0.17, 12), 0.03, "rope", sides=5, caps=False)

    # --- the heap, further back on the right, and along the end wall
    for i in range(4):
        r = 0.42 - i * 0.035
        c = G(3.45 + k.j(0.03), 0.11 + i * 0.2, 1.75 + k.j(0.03))
        k.tube(ring_line(c, V((1, 0, 0)), V((0, 1, 0)), r - 0.1), 0.1, "dark", sides=6, caps=False)
        k.tube([c - UP * 0.05, c + UP * 0.05], r - 0.12, "cream", sides=9)
    box(3.55, 0.0, -8.6, 0.9, 0.7, 0.8, 0.2)
    box(3.65, 0.7, -8.55, 0.6, 0.5, 0.6, -0.15)
    box(-3.55, 0.0, -8.6, 0.85, 0.75, 0.9, -0.12)
    pot(-3.7, 0.75, -8.55, 0.2, 0.32, "rust")
    a, _ = wall(2.6, -8.2, -1, 0.25)                                                          # a spare blade, and planks
    k.beam(G(-3.55, 0.02, -7.75), a, 0.2, 0.06, "tan", face=G(1, 0, 0), segs=3, taper=0.25)
    for i in range(4):
        a, _ = wall(2.5 + 0.12 * i, -7.4 + i * 0.22, 1, 0.12)
        k.beam(G(3.35 + 0.05 * i, 0.02, -7.4 + i * 0.22), a, 0.2, 0.05, "box", face=G(-1, 0, 0), segs=2)
    k.tube([G(-1.9, 3.4, -3.2), G(1.7, 3.38, -3.25)], 0.035, "tan", sides=6)                 # oars, up on the bench
    k.beam(G(1.4, 3.39, -3.25), G(2.4, 3.37, -3.26), 0.2, 0.035, "red", face=UP, segs=1)
    box(-1.2, 3.31, -3.2, 0.5, 0.35, 0.42, 0.2)
    k.coil(G(0.4, 3.31, -3.15), 0.2, 3)

    # --- home, on the left: a stove and its pipe
    x, z = STOVE
    k.tube([G(x, 0.14, z), G(x, 0.2, z), G(x, 0.78, z), G(x, 0.84, z)], [0.30, 0.34, 0.34, 0.38], "iron", sides=10)
    for q in range(3):
        a = math.tau * q / 3
        k.tube([G(x + math.cos(a) * 0.25, 0, z + math.sin(a) * 0.25), G(x + math.cos(a) * 0.22, 0.16, z + math.sin(a) * 0.22)], 0.035, "iron", sides=4)
    k.beam(G(x + 0.33, 0.34, z), G(x + 0.33, 0.62, z), 0.26, 0.05, "rust", face=G(1, 0, 0), segs=1, bow=0)
    k.beam(G(x + 0.36, 0.40, z), G(x + 0.36, 0.56, z), 0.16, 0.02, "glow", face=G(1, 0, 0), segs=1, bow=0)
    end, nn = wall(3.0, z, -1, -0.1)
    k.tube([G(x - 0.12, 0.84, z), G(x - 0.10, 2.3, z), G(x + 0.02, 2.75, z), end], 0.085, "iron", sides=7)
    pot(x + 0.1, 0.85, z + 0.06, 0.19, 0.2, "coral", 1.05)                                  # tonight's supper, with a spoon in it
    k.tube([G(x + 0.1, 0.92, z + 0.06), G(x + 0.28, 1.28, z + 0.1)], 0.016, "tan", sides=4)
    # a barrel for a table: lemonade, two glasses, and a third the size of a thimble
    x, z = -3.62, 0.2
    k.tube([G(x, 0, z), G(x, 0.35, z), G(x, 0.7, z)], [0.27, 0.33, 0.27], "brown", sides=10)
    for y in (0.13, 0.57):
        k.tube([G(x, y - 0.03, z), G(x, y + 0.03, z)], 0.32, "iron", sides=10, caps=False)
    k.tube([G(x, 0.7, z), G(x, 0.75, z)], 0.42, "tan", sides=12)
    k.tube([G(x - 0.08, 0.75, z - 0.1), G(x - 0.08, 0.9, z - 0.1), G(x - 0.08, 1.04, z - 0.1), G(x - 0.08, 1.1, z - 0.1)], [0.10, 0.12, 0.07, 0.09], "cream", sides=8, cap="glow")
    k.tube([G(x - 0.19, 1.05, z - 0.1), G(x - 0.27, 1.0, z - 0.1), G(x - 0.27, 0.88, z - 0.1), G(x - 0.19, 0.83, z - 0.1)], 0.018, "cream", sides=4, caps=False)
    for p, q, r in ((0.18, 0.06, 0.045), (0.06, 0.24, 0.045), (0.24, -0.12, 0.018)):
        k.tube([G(x + p, 0.75, z + q), G(x + p, 0.75 + r * 2.6, z + q)], [r * 0.8, r], "cloth", sides=7, cap="glow")
    # his map, with one corner folded under
    c, nn = wall(1.85, -1.1, -1, 0.13)
    s, u = G(0, 0, 1), UP
    u = (u - nn * u.dot(nn)).normalized()
    s = u.cross(nn)
    if s.dot(G(0, 0, -1)) < 0:                                                               # s runs to the right as you look at it
        s = -s
    at = lambda p, q, out=0.0: c + s * p + u * q + nn * out
    k.poly([at(-0.72, -0.5, -0.02), at(0.72, -0.5, -0.02), at(0.72, 0.5, -0.02), at(-0.72, 0.5, -0.02)], "brown", thick=0.04, towards=nn)
    k.poly([at(-0.64, -0.42), at(0.36, -0.42), at(0.64, -0.14), at(0.64, 0.42), at(-0.64, 0.42)], "cream", towards=nn)
    k.poly([at(0.36, -0.42, 0.012), at(0.64, -0.14, 0.012), at(0.40, -0.17, 0.05)], "tan", towards=nn)
    marks = len(k.faces)
    for line, m, r in (([(-0.6, 0.1), (-0.35, 0.16), (-0.1, 0.02), (0.15, 0.08), (0.42, -0.1), (0.5, -0.2)], "green", 0.022),
                       ([(-0.5, -0.3), (-0.3, -0.12), (-0.1, 0.02), (0.1, 0.3)], "red", 0.009), ([(0.1, 0.3), (0.45, 0.26)], "red", 0.009)):
        for a, b in zip(line, line[1:]):
            k.beam(at(*a, 0.008), at(*b, 0.008), r * 2, 0.004, m, face=nn, segs=1, bow=0, taper=0, ends=0, skip="bse")
    for p, q in ((-0.5, -0.3), (-0.1, 0.02), (0.1, 0.3), (0.45, 0.26)):
        k.tube([at(p, q, 0.0), at(p, q, 0.02)], 0.032, "red_dot", sides=7)
    k.bare |= set(range(marks, len(k.faces)))
    for p, q in ((-0.6, 0.38), (0.6, 0.38), (-0.6, -0.38)):
        k.tube([at(p, q, 0.0), at(p, q, 0.035)], 0.022, "iron", sides=6)
    # windows over the bed and the table, and a photograph of somebody green
    for z in (-4.65, 0.55):
        c, nn = wall(1.95, z, -1, 0.05)
        porthole(k, c, nn, 0.33)
    c, nn = wall(2.45, -2.1, -1, 0.12)
    s = UP.cross(nn).normalized()
    u = nn.cross(s)
    at2 = lambda p, q, out=0.0: c + s * p + u * q + nn * out
    k.poly([at2(-0.2, -0.25), at2(0.2, -0.25), at2(0.2, 0.25), at2(-0.2, 0.25)], "cork", thick=0.04, towards=nn)
    k.poly([at2(-0.15, -0.2, 0.01), at2(0.15, -0.2, 0.01), at2(0.15, 0.2, 0.01), at2(-0.15, 0.2, 0.01)], "cream", towards=nn)
    k.poly([at2(math.cos(a) * 0.1, math.sin(a) * 0.075 - 0.02, 0.016) for a in [math.tau * i / 10 for i in range(10)]], "leaf", towards=nn)
    for p in (-0.055, 0.055):
        k.poly([at2(p + math.cos(a) * 0.035, 0.055 + math.sin(a) * 0.035, 0.02) for a in [math.tau * i / 8 for i in range(8)]], "cream_dot", towards=nn)
        k.poly([at2(p + math.cos(a) * 0.014, 0.055 + math.sin(a) * 0.014, 0.024) for a in [math.tau * i / 6 for i in range(6)]], "ink", towards=nn)
    # the crate his lamp stands on, between the bed and his chair
    box(-3.72, 0.0, -2.8, 0.5, 0.58, 0.5, 0.08)
    # rag rug
    for i, m in enumerate(("red", "cream", "green", "cream", "coral")):
        r = 0.78 - i * 0.15
        start = len(k.faces)
        k.poly([G(-2.62 + math.cos(a) * r * 1.0, 0.012 + i * 0.006, -0.75 + math.sin(a) * r) for a in [math.tau * q / 18 for q in range(18)]], m, towards=UP)
        k.bare |= set(range(start, len(k.faces)))
    return k


def chair(seed=36, crook=1.0):
    """Tad's: a seat out of an aeroplane that never needed one, on rockers. It faces +z."""
    k = Kit(seed, crook, {})
    for s in (-1, 1):
        k.tube([G(s * 0.3, 0.13, -0.52), G(s * 0.3, 0.04, -0.2), G(s * 0.3, 0.04, 0.2), G(s * 0.3, 0.11, 0.48)], 0.035, "brown", sides=5)
        k.beam(G(s * 0.3, 0.06, 0.24), G(s * 0.31, 0.68, 0.27), 0.08, 0.06, "tan", face=G(1, 0, 0), segs=1)
        k.beam(G(s * 0.3, 0.06, -0.24), G(s * 0.29, 1.28, -0.42), 0.09, 0.06, "tan", face=G(1, 0, 0), segs=2)
        k.beam(G(s * 0.32, 0.70, -0.3), G(s * 0.32, 0.68, 0.34), 0.1, 0.045, "tan", face=UP, segs=1)
    for i in range(3):
        k.beam(G(-0.31, 0.42, -0.2 + i * 0.2), G(0.31, 0.42, -0.2 + i * 0.2), 0.19, 0.05, "brown", face=UP, segs=1)
    for i in range(4):
        x = -0.2 + i * 0.133
        k.beam(G(x, 0.45, -0.27), G(x, 1.22, -0.40), 0.10, 0.03, "tan", face=G(0, 0, 1), segs=1)
    k.beam(G(-0.33, 1.25, -0.41), G(0.33, 1.25 + 0.02 * crook, -0.41), 0.15, 0.06, "red", face=G(0, 0, 1), segs=2)
    pad = lambda y, w, d: [G(math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)) * w, y, math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a)) * d) for a in [math.tau * (i + 0.5) / 12 for i in range(12)]]
    loft(k, [pad(0.45, 0.25, 0.25), pad(0.50, 0.29, 0.29), pad(0.55, 0.24, 0.24)], "red")
    k.poly(pad(0.55, 0.24, 0.24), "red", towards=UP)
    return k


# --- Pip's bed, and Firefly's shelf ---------------------------------------------------------------------------------------------------------

BED_LONG, BED_WIDE, BED_HIGH = 1.62, 0.92, 0.36      # Pip is 1.15 m


def bed(seed=37, crook=1.0):
    """A wing off the first plane Tad built, which never flew, on four odd legs, with a mattress and a fat pillow. The head is at -z."""
    k = Kit(seed, crook, {"skin": ["red"] * 5 + ["coral"]})
    L, W, H = BED_LONG, BED_WIDE, BED_HIGH
    n = 4
    for i in range(n):                                                       # its rounded end sticks out past the foot
        x = W * ((i + 0.5) / n - 0.5) * 1.12
        k.beam(G(x, H - 0.09, -L / 2 - 0.05), G(x, H - 0.09, L / 2 + (0.24 if i in (1, 2) else 0.14)), W * 1.12 / n + 0.004, 0.09, "skin", face=UP, segs=2, bow=0.003, taper=0.01)
    k.tube([G(-W * 0.56, H - 0.09, -L / 2), G(-W * 0.56, H - 0.09, L / 2 + 0.1), G(-W * 0.4, H - 0.09, L / 2 + 0.24)], [0.06, 0.06, 0.04], "red", sides=6)
    k.beam(G(-W * 0.57, H - 0.09, L / 2 + 0.06), G(W * 0.57, H - 0.09, L / 2 + 0.06), 0.1, 0.11, "cream", face=UP, segs=1, bow=0, taper=0, ends=0)
    legs = ((-1, -1, "brown", 0.055), (1, -1, "tan", 0.05), (1, 1, "red", 0.06), (-1, 1, "grey", 0.05))
    for sx, sz, m, r in legs:
        k.tube([G(sx * W * 0.46, 0, sz * L * 0.42), G(sx * W * 0.42, H - 0.12, sz * L * 0.41)], [r * 0.7, r], m, sides=7)
    pad = lambda y, g, up=0.0: [G(math.copysign(abs(math.cos(a)) ** 0.35, math.cos(a)) * (W / 2 - g), y, math.copysign(abs(math.sin(a)) ** 0.35, math.sin(a)) * (L / 2 - g)) for a in [math.tau * (i + 0.5) / 16 for i in range(16)]]
    loft(k, [pad(H - 0.05, 0.05), pad(H + 0.02, 0.0), pad(H + 0.11, 0.0), pad(H + 0.16, 0.05)], "cream")
    k.poly(pad(H + 0.16, 0.05), "cream", towards=UP)
    for z in (-0.3, 0.1, 0.5):
        k.tube([G(-0.03, H + 0.165, z), G(0.03, H + 0.165, z)], 0.02, "red_dot", sides=5)
    rows = []                                                                # the pillow, fat in the middle
    for y, g in ((0.0, 0.72), (0.05, 0.95), (0.11, 1.0), (0.17, 0.92), (0.22, 0.6)):
        rows.append([G(math.copysign(abs(math.cos(a)) ** 0.6, math.cos(a)) * 0.35 * g, H + 0.15 + y, -L / 2 + 0.27 + math.copysign(abs(math.sin(a)) ** 0.6, math.sin(a)) * 0.2 * g) for a in [math.tau * (i + 0.5) / 14 for i in range(14)]])
    loft(k, rows, "cloth")
    k.poly(rows[-1], "cloth", towards=UP)
    # the headboard: the tip of the other wing, with a carved frog-or-possibly-a-star
    head = [(-0.5, 0.2), (-0.5, 0.78), (-0.4, 0.94), (-0.2, 1.03), (0.0, 1.05), (0.2, 1.02), (0.4, 0.92), (0.5, 0.76), (0.5, 0.2)]
    k.poly([G(x, y, -L / 2 - 0.06) for x, y in head], "red", thick=0.07, towards=G(0, 0, 1), edge="red")
    k.poly([G(-x, y, -L / 2 - 0.131) for x, y in head], "red", towards=G(0, 0, -1))
    k.tube([G(x, y, -L / 2 - 0.095) for x, y in head[1:-1]], 0.045, "cream", sides=6)
    k.poly([G(math.sin(a) * r, 0.80 + math.cos(a) * r, -L / 2 - 0.05) for a, r in [(math.tau * i / 10, 0.13 if i % 2 == 0 else 0.058) for i in range(10)]], "cream_dot", towards=G(0, 0, 1))
    return k


def draped(k, y_top, half_w, z0, z1, drop, mats, cols, rows, hem=0.0, flare=0.05, hump=None):
    """A cloth over a box: a grid across the top and down the sides, a patch to a square. drop: (sides, near end, far end)."""
    side, near, far = drop
    xs, zs = [], []
    n = cols - 2 * (1 if side else 0)
    xs = ([(-half_w - flare, -side)] if side else []) + [(-half_w + 2 * half_w * i / n, 0.0) for i in range(n + 1)] + ([(half_w + flare, -side)] if side else [])
    m = rows - (1 if near else 0) - (1 if far else 0)
    zs = ([(z0 - flare, -far)] if far else []) + [(z0 + (z1 - z0) * i / m, 0.0) for i in range(m + 1)] + ([(z1 + flare, -near)] if near else [])
    grid = {}
    for i, (x, dx) in enumerate(xs):
        for j, (z, dz) in enumerate(zs):
            y = y_top + min(dx, dz) + (hump(x, z) if hump and dx == 0 and dz == 0 else 0.0) + k.j(0.012)
            low = dx < 0 or dz < 0
            grid[i, j] = k.mark()
            k.verts.append(G(x + k.j(0.018), y + (k.j(hem) if low else 0.0), z + k.j(0.018)))
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            mat = mats(i, j)
            q = [grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]]
            c = [k.verts[v] for v in q]
            out = V((sum(p.x for p in c) / 4, sum(p.y for p in c) / 4 + (z0 + z1) / 2, 0)) * 0.35 + UP
            nn = (c[2] - c[0]).cross(c[3] - c[1])
            if nn.dot(out) < 0:
                q.reverse()
            u = k.r.uniform(0, 0.8)
            w = (c[1] - c[0]).length / 4
            uv = [k.uv(mat, u, 0), k.uv(mat, u + w, 0), k.uv(mat, u + w, 1), k.uv(mat, u, 1)]
            k.quad(q, uv)
            k.bare.add(len(k.faces))                                         # and its underside, where it hangs
            b = k.mark()
            k.verts += [k.verts[v] - nn.normalized() * (0.004 if nn.dot(out) >= 0 else -0.004) for v in q[::-1]]
            k.quad(range(b, b + 4), uv[::-1])
    return grid


def blanket(seed=38, crook=1.0):
    """The patchwork blanket, as it lies on the bed. It is a model of its own, because Tad takes it off to put over Pip."""
    k = Kit(seed, crook, {})
    last = {}

    def mats(i, j):
        free = [m for m in QUILT if m not in (last.get((i - 1, j)), last.get((i, j - 1)), last.get((i - 1, j - 1)))]
        last[i, j] = k.r.choice(free)
        return last[i, j]

    L, W, H = BED_LONG, BED_WIDE, BED_HIGH
    draped(k, H + 0.195, W / 2 + 0.03, -L / 2 + 0.62, L / 2 - 0.03, (0.27, 0, 0), mats, 6, 4, hem=0.02, hump=lambda x, z: 0.03 * math.cos(x * 3.2))
    k.beam(G(-W / 2 - 0.02, H + 0.225, -L / 2 + 0.62), G(W / 2 + 0.02, H + 0.225, -L / 2 + 0.62), 0.16, 0.05, "cream", face=UP, segs=3, bow=0.004)   # turned down at the top
    return k


def dust_sheet(seed=39, crook=1.0):
    """The sheet over "the shelf". It hides nothing from anybody but Pip."""
    k = Kit(seed, crook, {})
    L, W, H = BED_LONG, BED_WIDE, BED_HIGH
    n, rings = 36, []
    a_of = [math.tau * (i + 0.5) / n for i in range(n)]
    sq = lambda v, p: math.copysign(abs(v) ** p, v)
    high = lambda z: H + 0.24 + 0.17 * math.exp(-((z + L / 2 - 0.27) / 0.24) ** 2) + 0.42 * math.exp(-((z + L / 2 + 0.07) / 0.12) ** 2)
    for f, p in ((0.3, 0.8), (0.65, 0.6), (0.95, 0.42)):
        rings.append([G(sq(math.cos(a), p) * W / 2 * f * 1.08, high(sq(math.sin(a), p) * (L / 2 + 0.12) * f), sq(math.sin(a), p) * (L / 2 + 0.12) * f) for a in a_of])
    for down, out in ((0.35, 0.06), (0.75, 0.11), (1.0, 0.17)):
        ring = []
        for i, a in enumerate(a_of):
            z = sq(math.sin(a), 0.4) * (L / 2 + 0.14)
            x = sq(math.cos(a), 0.4) * (W / 2 + 0.04)
            fold = (0.045 if i % 2 else -0.03) * down
            top = high(z * 0.95)
            d = G(math.cos(a), 0, math.sin(a))
            ring.append(G(x, top * (1 - down) + 0.03 + k.j(0.015), z) + d * (out + fold))
        rings.append(ring)
    loft(k, rings[:4], "cloth", lift=3.0)
    loft(k, rings[3:], "cloth")
    k.poly(rings[0], "cloth", towards=UP)
    return k


def shelf(seed=40, crook=1.0, cushion=True):
    """Firefly's: a real shelf, so Tad wasn't fibbing, with a cushion, a thimble and a rail so she can't roll off. The wall is at -z."""
    k = Kit(seed, crook, {})
    k.beam(G(-0.34, 0, 0.13), G(0.34, 0.012 * crook, 0.13), 0.26, 0.045, "tan", face=UP, segs=2, bow=0.004)
    for x in (-0.24, 0.24):
        k.poly([G(x, -0.02, 0.01), G(x, -0.02, 0.21), G(x, -0.09, 0.15), G(x, -0.22, 0.01)], "red", thick=0.035, towards=G(1, 0, 0), edge="red")
    for x in (-0.32, 0.0, 0.32):
        k.tube([G(x, 0.02, 0.245), G(x, 0.1, 0.245)], 0.012, "red_dot", sides=5)
    k.tube([G(-0.33, 0.1, 0.245), G(0.33, 0.105, 0.245)], 0.012, "cream", sides=4)
    if cushion:
        c = lambda y, r: [G(-0.06 + math.cos(a) * r, y, 0.125 + math.sin(a) * r * 0.72) for a in [math.tau * i / 12 for i in range(12)]]
        loft(k, [c(0.025, 0.11), c(0.055, 0.15), c(0.085, 0.15), c(0.11, 0.10)], ["green", "cream"])
        k.poly(c(0.11, 0.10), "green", towards=UP)
        k.tube([G(-0.06, 0.10, 0.125), G(-0.06, 0.12, 0.125)], 0.018, "red_dot", sides=6)
        k.tube([G(0.2, 0.025, 0.12), G(0.2, 0.09, 0.12)], [0.032, 0.026], "tin", sides=7)
        k.sprig(G(0.2, 0.09, 0.12), G(0.1, 1, 0.1), 0.13, 2, 0.05)
        k.blossom(G(0.215, 0.235, 0.135), 0.022, "cream_dot")
    return k


def shelf_bare():
    """The same shelf before the cushion goes on, while the bed is still under its sheet."""
    return shelf(cushion=False)


def table_lamp(seed=41, crook=1.0):
    """The lamp Tad turns down, and never off. Its flame is the game's own (tad_home.gd)."""
    k = Kit(seed, crook, {})
    k.tube([G(0, 0, 0), G(0, 0.03, 0), G(0, 0.06, 0), G(0, 0.13, 0), G(0, 0.16, 0)], [0.11, 0.11, 0.05, 0.085, 0.045], "red", sides=9)
    k.tube([G(0, 0.16, 0), G(0, 0.185, 0)], 0.055, "iron", sides=8)
    for i in range(4):
        a = math.tau * i / 4 + 0.4
        k.tube([G(math.cos(a) * 0.055, 0.18, math.sin(a) * 0.055), G(math.cos(a) * 0.085, 0.27, math.sin(a) * 0.085), G(math.cos(a) * 0.045, 0.40, math.sin(a) * 0.045)], 0.006, "iron", sides=3, caps=False)
    k.tube([G(0, 0.40, 0), G(0, 0.43, 0)], [0.055, 0.04], "iron", sides=8)
    k.tube(ring_line(G(0, 0.47, 0), V((1, 0, 0)), UP, 0.045, 8), 0.007, "iron", sides=3, caps=False)
    return k


TAD = {f.__name__: f for f in (biplane, propeller, boat_hull, boat_door, boat_things, chair, bed, blanket, dust_sheet, shelf, shelf_bare, table_lamp)}
