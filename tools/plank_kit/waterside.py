"""What stands round a Tidesend town besides its houses (THE-354): the trees with their hanging moss, the tide bell's tower, the Jammed
Gate, and small things for the water's edge. scripts/towns/tidesend_town.gd puts them out. Metres, z up, fronts face -y."""
import math
from mathutils import Vector
from kit import Kit

V = Vector
GATE_LONG, GATE_WIDE, GATE_RISE = 25.0, 10.0, 0.7     # one leaf of the gate: hinge to tip, across, and how far the bridge arches
TOWER = 38.0


# --- Trees

def ribbon(k, p, length, wide, way):
    """One hank of hanging moss as a flat strip seen from both sides, with no ink: cheap enough for a whole tree of it."""
    p, s = V(p), V(way).normalized() * wide / 2
    drift = V((k.r.uniform(-0.12, 0.12), k.r.uniform(-0.12, 0.12), 0))
    pts = [(p, 1.0), (p + V((0, 0, -length * 0.55)) + drift, 0.85), (p + V((0, 0, -length)) + drift * 1.5, 0.12)]
    base = k.mark()
    for q, w in pts:
        k.verts += [q - s * w, q + s * w]
    u = k.r.uniform(0, 0.8)
    for i in range(2):
        a = base + i * 2
        uv = [k.uv("moss", u + 0.09 * i, 0.1), k.uv("moss", u + 0.09 * i, 0.9), k.uv("moss", u + 0.09 * (i + 1), 0.9), k.uv("moss", u + 0.09 * (i + 1), 0.1)]
        k.bare |= {len(k.faces), len(k.faces) + 1}
        k.quad((a, a + 1, a + 3, a + 2), uv)
        k.quad((a + 1, a, a + 2, a + 3), [uv[1], uv[0], uv[3], uv[2]])


def pad(k, c, wide, tall, sides=9, mat="leaf"):
    """A cushion of leaves: a lumpy flat dome with a ragged skirt, darker underneath."""
    c, base = V(c), k.mark()
    lump = [k.r.uniform(0.82, 1.16) for _ in range(sides)]
    rings = [(-0.30, 0.62), (0.0, 1.0), (0.42, 0.82), (0.8, 0.42)]
    for z, r in rings:
        for i in range(sides):
            a = math.tau * (i + 0.5 * (rings.index((z, r)) % 2)) / sides
            q = wide * r * lump[i] * k.r.uniform(0.94, 1.06)
            k.verts.append(c + V((math.cos(a) * q, math.sin(a) * q, tall * (z + k.r.uniform(-0.07, 0.07)))))
    top, low = len(k.verts), len(k.verts) + 1
    k.verts += [c + V((0, 0, tall)), c - V((0, 0, tall * 0.18))]
    for j in range(len(rings) - 1):
        m = "moss" if j == 0 else mat
        for i in range(sides):
            n = (i + 1) % sides
            a, b = base + j * sides, base + (j + 1) * sides
            u, v = k.r.uniform(0, 0.9), 0.25 * j
            k.quad((a + i, a + n, b + n, b + i), [k.uv(m, u, v), k.uv(m, u + 0.05, v), k.uv(m, u + 0.05, v + 0.25), k.uv(m, u, v + 0.25)])
    a = base + (len(rings) - 1) * sides
    for i in range(sides):
        n = (i + 1) % sides
        u = k.r.uniform(0, 0.9)
        k.quad((a + i, a + n, top), [k.uv(mat, u, 0.8), k.uv(mat, u + 0.05, 0.8), k.uv(mat, u + 0.02, 0.95)])
        k.quad((base + n, base + i, low), [k.uv("dark", u, 0.3)] * 3)
    for i in range(sides):                                           # loose sprays round the rim, so its edge isn't a line
        a = math.tau * (i + k.r.random()) / sides
        r = wide * lump[i] * 0.93
        k.leaf(c + V((math.cos(a) * r, math.sin(a) * r, tall * k.r.uniform(-0.05, 0.3))), (math.cos(a), math.sin(a), k.r.uniform(-0.35, 0.3)), wide * k.r.uniform(0.26, 0.42), 0.5, mat)


def hang(k, c, wide, n, long):
    for i in range(n):
        a = math.tau * (i + k.r.uniform(0, 0.8)) / n
        r = wide * k.r.uniform(0.55, 0.95)
        for i in range(3):   # a few thin strands together read as moss, one wide one as a leaf
            o = V((k.r.uniform(-0.3, 0.3), k.r.uniform(-0.3, 0.3), 0)) if i else V((0, 0, 0))
            ribbon(k, V(c) + V((math.cos(a) * r, math.sin(a) * r, 0.05)) + o, long * k.r.uniform(0.45, 1.2), k.r.uniform(0.1, 0.19), (-math.sin(a), math.cos(a), 0))


def cypress(seed=1, crook=1.0, tall=12.5):
    """A bald cypress with its feet in the water: a flared trunk, knees round it, flat shelves of leaves and long moss."""
    k = Kit(seed, crook, {})
    bow = lambda f: V((0.55 * crook * math.sin(f * 3.4 + seed), 0.4 * crook * math.sin(f * 2.6 + seed * 2), 0))
    fs = [0, 0.05, 0.13, 0.26, 0.5, 0.78, 1.0]
    pts = [V((0, 0, -3.0)) if i == 0 else bow(f) + V((0, 0, tall * f)) for i, f in enumerate(fs)]
    k.tube(pts, [1.25, 0.95, 0.56, 0.42, 0.31, 0.19, 0.05], "grey2", sides=8, caps=False)
    for i in range(5):                                               # knees
        a, r = math.tau * (i + k.r.uniform(0, 0.7)) / 5, k.r.uniform(1.3, 2.3)
        x, y, h = math.cos(a) * r, math.sin(a) * r, k.r.uniform(0.35, 0.95)
        k.tube([(x, y, -2.6), (x * 0.99, y, h * 0.4), (x * 0.96, y * 0.96, h)], [0.26, 0.17, 0.05], "grey2", sides=5, caps=False)
    shelves = 6
    for i in range(shelves):
        f = 0.42 + 0.53 * i / (shelves - 1)
        a = seed + i * 2.4 + k.r.uniform(-0.3, 0.3)
        root = bow(f) + V((0, 0, tall * f))
        out = (1 - f) * 3.6 + 0.7
        tip = root + V((math.cos(a) * out, math.sin(a) * out, k.r.uniform(0.1, 0.6)))
        k.tube([root - V((0, 0, 0.3)), root.lerp(tip, 0.55) - V((0, 0, 0.1)), tip], [0.14, 0.1, 0.05], "grey2", sides=5, caps=False)
        wide = (1 - f) * 2.5 + 1.05
        pad(k, tip + V((0, 0, 0.05)), wide, wide * 0.42, 8)
        hang(k, tip, wide, 7, 1.0 + (1 - f) * 2.6)
    pad(k, pts[-1] - V((0, 0, 0.5)), 1.0, 1.3, 7)
    return k


def moss_oak(seed=1, crook=1.0):
    """A low wide tree for dry land: a short bent trunk, three great arms, and moss down to where Pip can nearly reach it."""
    k = Kit(seed, crook, {})
    fork = V((0.35 * crook, 0.1, 2.3))
    k.tube([(0, 0, -1.6), (0.02, 0, 0.12), (0.18 * crook, 0.05, 1.1), fork], [0.95, 0.66, 0.46, 0.42], "brown", sides=8, caps=False)
    for i in range(4):
        a = seed * 1.3 + math.tau * i / 4 + k.r.uniform(-0.25, 0.25)
        out, up = k.r.uniform(2.3, 3.3), k.r.uniform(1.5, 2.7)
        tip = fork + V((math.cos(a) * out, math.sin(a) * out, up))
        k.tube([fork - V((0, 0, 0.15)), fork.lerp(tip, 0.5) + V((0, 0, -0.25 * crook)), tip], [0.36, 0.23, 0.12], "brown", sides=6, caps=False)
        pad(k, tip, k.r.uniform(1.9, 2.5), k.r.uniform(1.1, 1.45), 9)
        hang(k, tip, 2.0, 8, 1.7)
    pad(k, fork + V((0, 0, 3.0)), 2.5, 1.7, 9)
    hang(k, fork + V((0, 0, 3.0)), 2.2, 5, 1.6)
    return k


# --- The tide bell

def bell_tower(seed=3, crook=1.0):
    """The tide bell's tower: seven crooked storeys, each a little askew of the one below, an open belfry and a tin hat. Seen from every
    district, so what counts is its outline; its boards are few and wide."""
    k = Kit(seed, crook, {"wall": ["grey", "grey", "grey2", "tan"], "trim": "brown"})
    k.thrift = True
    belfry = TOWER - 9.5
    half = lambda z: 3.7 - 1.35 * min(z, belfry) / belfry
    floors, z = 6, 0.0
    tall = belfry / floors
    for f in range(floors):
        mark, a, b, z1 = k.mark(), half(z), half(z + tall), z + tall
        for sx, sy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
            o, s = V((sx, sy, 0)), V((-sy, sx, 0))
            k.poly([o * (a - .12) - s * (a - .12) + V((0, 0, z)), o * (a - .12) + s * (a - .12) + V((0, 0, z)), o * (b - .12) + s * (b - .12) + V((0, 0, z1)), o * (b - .12) - s * (b - .12) + V((0, 0, z1))], "ink", towards=o)
            n = 10
            for i in range(n):
                t = (i + 0.5) / n * 2 - 1
                paint = "teal" if (f * 7 + i * 3 + int(sx * 2 + sy)) % 23 == 0 else "wall"
                k.beam(o * a + s * a * t + V((0, 0, z - 0.1)), o * b + s * b * t + V((0, 0, z1 - k.r.uniform(0, 0.25))), a * 2 / n - 0.03, 0.09, paint, face=o, segs=1, bow=0, skip="bse", up=True)
            k.beam(o * (a + .1) - s * (a + .25) + V((0, 0, z + 0.1)), o * (a + .1) + s * (a + .25) + V((0, 0, z + 0.1 + k.j(0.12))), 0.42, 0.2, "trim", face=o, segs=1)
            if (f + (sx + 2 * sy)) % 2 == 0 and f:                   # a window, lit, with one shutter
                c = o * ((a + b) / 2 + 0.06) + s * k.r.uniform(-0.7, 0.7) + V((0, 0, z + tall * 0.55))
                k.beam(c - V((0, 0, 0.75)), c + V((0, 0, 0.75)), 1.15, 0.06, "glow" if f % 2 else "glass", face=o, segs=1, bow=0, skip="b")
                for e in (-1, 1):
                    k.beam(c + s * e * 0.64 - V((0, 0, 0.9)), c + s * e * 0.64 + V((0, 0, 0.9)), 0.17, 0.16, "cream", face=o, segs=1, skip="b")
                    k.beam(c - s * 0.78 + V((0, 0, e * 0.82)), c + s * 0.78 + V((0, 0, e * 0.82 + k.j(0.05))), 0.17, 0.2, "cream", face=o, segs=1, skip="b")
                k.beam(c + s * 1.12 + o * 0.12 - V((0, 0, 0.78)), c + s * 1.16 + o * 0.12 + V((0, 0, 0.75)), 0.72, 0.07, "teal", face=o, segs=1)
        for sx in (-1, 1):
            for sy in (-1, 1):
                k.tube([(sx * a, sy * a, z - (4.0 if f == 0 else 0.2)), (sx * b, sy * b, z1 + 0.15)], [0.26, 0.24], "trim", sides=6, caps=False)
        if f == 3:                                                   # a walkway half way up, held on braces
            w = half(z) + 1.2
            for sx, sy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
                o, s = V((sx, sy, 0)), V((-sy, sx, 0))
                k.beam(o * (w - 0.6) - s * w + V((0, 0, z)), o * (w - 0.6) + s * w + V((0, 0, z + k.j(0.1))), 1.3, 0.14, "tan", face=(0, 0, 1), segs=2)
                k.beam(o * w - s * w + V((0, 0, z + 1.0)), o * w + s * w + V((0, 0, z + 1.0 + k.j(0.1))), 0.13, 0.1, "trim", face=o, segs=1)
                for i in range(-2, 3):
                    k.beam(o * w + s * w * i / 2 + V((0, 0, z)), o * w + s * w * i / 2 + V((0, 0, z + 1.05)), 0.12, 0.1, "trim", face=o, segs=1, bow=0)
                for e in (-0.6, 0.6):
                    k.beam(o * (w - 1.2) + s * w * e + V((0, 0, z - 1.5)), o * (w - 0.1) + s * w * e + V((0, 0, z - 0.1)), 0.18, 0.15, "trim", face=o, segs=1, bow=0)
                k.jar(o * (w + 0.05) + s * w * 0.35 + V((0, 0, z)), 0.42)
                k.moss(o * (w + 0.05) - s * w * 0.4 + V((0, 0, z - 0.05)), 1.6, o)
        ox, oy = [(0, 0), (.28, .1), (-.2, .22), (.24, -.16), (-.14, -.2), (.2, .1)][f]
        k.bend(mark, lambda p, ox=ox, oy=oy: (p.x + ox * crook, p.y + oy * crook, p.z))
        z = z1
    mark, b = k.mark(), half(belfry)
    e = b + 0.55
    for i in range(6):                                               # the belfry's floor
        y = -e + e * 2 * (i + 0.5) / 6
        k.beam((-e + k.j(0.15), y, z + 0.1), (e + k.j(0.15), y, z + 0.1), e / 3 - 0.03, 0.16, "tan", face=(0, 0, 1), segs=1)
    up = z + 4.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.tube([(sx * b, sy * b, z), (sx * (b - 0.1) + k.j(0.12), sy * b, z + 2.2), (sx * (b - 0.12), sy * (b - 0.1), up + 0.1)], [0.25, 0.21, 0.2], "trim", sides=6)
    for sx, sy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        o, s = V((sx, sy, 0)), V((-sy, sx, 0))
        k.beam(o * b - s * b + V((0, 0, z + 1.1)), o * b + s * b + V((0, 0, z + 1.1 + k.j(0.1))), 0.18, 0.12, "trim", face=o, segs=1)
        for q in (-1, 1):
            k.beam(o * b + s * q * b + V((0, 0, up - 1.2)), o * b + s * q * (b - 1.2) + V((0, 0, up - 0.05)), 0.2, 0.14, "trim", face=o, segs=1, bow=0)
        k.beam(o * b - s * (b + .3) + V((0, 0, up)), o * b + s * (b + .3) + V((0, 0, up)), 0.3, 0.24, "trim", face=o, segs=1)
    k.beam((-b, 0, up - 0.1), (b, 0, up - 0.1), 0.34, 0.34, "trim", segs=1)
    top = up - 0.4                                                   # the bell, big enough to be made out from the Landing
    k.tube([(0, 0, top + 0.3), (0, 0, top)], 0.12, "iron", sides=6)
    k.tube([(0, 0, top), (0, 0, top - 0.35), (0, 0, top - 1.2), (0, 0, top - 1.85), (0, 0, top - 2.15)], [0.35, 0.78, 0.98, 1.28, 1.55], "mustard", sides=12, cap="ink")
    k.tube([(0, 0, top - 2.0), (0.05, 0, top - 2.55)], [0.16, 0.26], "iron", sides=6)
    k.tube([(0.1, 0, top - 2.5), (0.5, -0.3, top - 4.0)], 0.05, "rope", sides=4, caps=False)
    r = b + 1.35                                                     # the hat: four slopes of tin, one patched, sagging at the eaves
    peak = V((0.35 * crook, 0.2 * crook, TOWER))
    for i, (sx, sy) in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0))):
        o, s = V((sx, sy, 0)), V((-sy, sx, 0))
        rows = [(r, up - 0.25), (r * 0.62, up + 1.35), (0.0, TOWER)]
        for j in range(2):
            (r0, z0), (r1, z1) = rows[j], rows[j + 1]
            shift = lambda zz: V((peak.x, peak.y, 0)) * max(0.0, (zz - up) / (TOWER - up))
            for n in range(4 if j == 0 else 3):
                m = 4 if j == 0 else 3
                t0, t1 = n / m * 2 - 1, (n + 1) / m * 2 - 1
                lift = k.r.uniform(0, 0.1)
                q = [o * (r0 + .02) + s * r0 * t0 + V((0, 0, z0 + lift)) + shift(z0), o * (r0 + .02) + s * r0 * t1 + V((0, 0, z0 + k.r.uniform(-0.12, 0.08))) + shift(z0),
                     o * r1 + s * r1 * t1 + V((0, 0, z1)) + shift(z1), o * r1 + s * r1 * t0 + V((0, 0, z1)) + shift(z1)]
                if r1 == 0:
                    q = q[:3]
                k.poly(q, "tin" if (i * 4 + n + j) % 7 == 3 else "rust", thick=0.06, towards=(o + V((0, 0, 1))))
        k.poly([o * r - s * r + V((0, 0, up - 0.33)), o * r + s * r + V((0, 0, up - 0.33)), V((0, 0, up + 0.4))], "dark", towards=(0, 0, -1))
        k.moss(o * (r - 0.1) + s * 0.8 + V((0, 0, up - 0.3)), 1.7, o)
        k.jar(o * (r - 0.25) - s * (r - 0.3) + V((0, 0, up - 0.3)), 0.45)
    k.tube([peak - V((0, 0, 0.4)), peak + V((0.05, 0, 1.6))], 0.07, "iron", sides=5)
    k.poly([(peak.x - 1.0, peak.y, TOWER + 1.25), (peak.x - 0.45, peak.y, TOWER + 1.6), (peak.x + 0.5, peak.y, TOWER + 1.3), (peak.x + 1.0, peak.y, TOWER + 1.65), (peak.x + 0.95, peak.y, TOWER + 0.95), (peak.x + 0.5, peak.y, TOWER + 1.2), (peak.x - 0.45, peak.y, TOWER + 0.95)], "coral", thick=0.08)
    k.bend(0, lambda p: (p.x + 1.1 * crook * math.sin(max(p.z, 0) / TOWER * 2.6), p.y + 0.5 * crook * math.sin(max(p.z, 0) / TOWER * 4.0), p.z))
    return k


# --- The Jammed Gate

def gate_leaf(seed=4, crook=1.0):
    """Half of the great gate, lying flat: hinged at the origin, its tip at +x. Its deck is at 0 by the hinge and arches as the bridge does."""
    k = Kit(seed, crook, {"deck": ["tan", "brown", "grey", "grey2", "brown"], "trim": "brown"})
    k.thrift = True
    L, w = GATE_LONG, GATE_WIDE / 2
    for y in (-w + 0.5, -w / 3, w / 3, w - 0.5):
        k.beam((0.1, y, -0.42), (L - 0.3, y, -0.42), 0.34, 0.5, "trim", face=(0, y or 1, 0), segs=2, bow=0)
    x = 0.0
    while x < L - 0.2:
        b = min(k.r.uniform(0.46, 0.68), L - x)
        k.beam((x + b / 2, -w + k.j(0.22), -0.04 + k.j(0.012)), (x + b / 2, w + k.j(0.22), -0.04 + k.j(0.012)), b - 0.03, 0.09, "deck", face=(0, 0, 1), segs=1, bow=0)
        x += b
    for y in (-w, w):                                                # low rails, and the stubs the jars hang on
        for i in range(6):
            x = 1.6 + i * (L - 3.0) / 5
            k.beam((x, y, -0.5), (x + k.j(0.12), y * 1.01, 1.0), 0.2, 0.18, "trim", face=(0, y, 0), segs=1)
        k.beam((1.2, y, 0.62), (L - 0.8, y, 0.62 + k.j(0.1)), 0.2, 0.09, "tan", face=(0, y, 0), segs=2)
    for i in range(3):                                               # iron straps and braces, seen while it stands up
        x = 3.5 + i * 8.5
        k.beam((x, -w + 0.1, -0.72), (x, w - 0.1, -0.72), 0.45, 0.08, "iron", face=(0, 0, -1), segs=1, bow=0)
    k.beam((1.0, -w + 0.8, -0.76), (L - 1.2, w - 0.8, -0.76), 0.5, 0.12, "trim", face=(0, 0, -1), segs=2, bow=0)
    k.beam((L - 0.12, -w, -0.3), (L - 0.12, w, -0.3), 0.6, 0.2, "iron", face=(1, 0, 0), segs=1, bow=0)
    for y in (-w * 0.6, 0.4, w * 0.7):
        k.moss((L - 0.1, y, -0.5), 1.4, (1, 0, 0))
    k.bend(0, lambda p: (p.x, p.y, p.z + GATE_RISE * math.sin(max(0.0, min(1.0, p.x / L)) * math.pi / 2)))
    return k


def gate_post(seed=5, crook=1.0):
    """One of the gate's two tall crooked posts: a whole tree set in the bank, propped, banded, with an arm out over the road (+x)."""
    k = Kit(seed, crook, {"trim": "brown"})
    pts = [V((0, 0, -4)), V((0.1, 0, 0.0)), V((-0.55 * crook, 0.12, 6)), V((0.25 * crook, -0.2, 12)), V((-0.35 * crook, 0, 17.5)), V((0.15 * crook, 0, 20.5))]
    k.tube(pts, [1.0, 0.92, 0.74, 0.62, 0.5, 0.4], "grey2", sides=9)
    for x, y in ((-2.7, 1.4), (-2.6, -1.5), (0.4, 2.9)):
        k.tube([(x, y, -2.5), (x * 0.18 - 0.35, y * 0.18, 6.6)], [0.3, 0.22], "trim", sides=6)
    for z, r in ((1.4, 0.98), (5.9, 0.86), (11.6, 0.73), (17.2, 0.62)):
        i = max(1, sum(p.z <= z for p in pts) - 1)
        c = pts[i].lerp(pts[i + 1], (z - pts[i].z) / (pts[i + 1].z - pts[i].z))
        k.tube([c - V((0, 0, 0.22)), c + V((0, 0, 0.22))], r, "iron", sides=9)
    a, b = pts[4] + V((-1.6, 0, 0.2)), pts[4] + V((4.6, 0, 1.0))     # the arm the gate's ropes run over
    k.beam(a, b, 0.55, 0.5, "trim", segs=2, bow=0.02)
    k.beam(pts[4] - V((0, 0, 3.2)), pts[4] + V((3.0, 0, 0.6)), 0.34, 0.3, "trim", segs=1, bow=0)
    k.tube([b + V((-0.35, -0.35, -0.35)), b + V((-0.35, 0.35, -0.35))], 0.5, "iron", sides=10)
    for x, s in ((1.4, 0.55), (2.7, 0.42)):
        k.jar(pts[4] + V((x, 0, 0.1 + x * 0.13)), s)
    for x in (-1.2, 0.8, 3.6):
        k.moss(pts[4] + V((x, 0, 0.3)), 2.1)
    k.coil(pts[1] + V((1.5, -1.0, 0.05)), 0.62, 4, 0.09)
    k.vine([(0.8, -0.75, 0), (0.5, -0.9, 1.8), (0.35, -0.85, 3.6), (0.0, -0.8, 5.2)], 0.22, 0.42)
    top = pts[-1]                                                    # a fish on top, for the wind
    k.poly([top + V(q) for q in ((-0.95, 0, 0.55), (-0.4, 0, 0.95), (0.45, 0, 0.6), (0.95, 0, 0.95), (0.95, 0, 0.2), (0.45, 0, 0.5), (-0.4, 0, 0.2))], "teal", thick=0.1)
    k.tube([top, top + V((0, 0, 0.6))], 0.06, "iron", sides=5)
    return k


def gate_wheel(seed=6, crook=1.0):
    """The great wheel that lowers it, 7 m across, turning about y at the origin."""
    k = Kit(seed, crook, {"trim": "brown"})
    R, n = 3.4, 14
    ring = lambda r, i, y: V((math.cos(math.tau * i / n) * r, y, math.sin(math.tau * i / n) * r))
    for i in range(n):
        for y in (-0.32, 0.32):
            k.beam(ring(R, i - 0.03, y), ring(R, i + 1.03, y), 0.42, 0.13, ["tan", "brown", "grey"][i % 3], face=(0, y, 0), segs=1, bow=0)
        k.beam(ring(R - 0.05, i + 0.5, -0.4), ring(R - 0.05, i + 0.5, 0.4), 0.3, 0.22, "coral" if i % 7 == 2 else "tan", face=ring(1, i + 0.5, 0), segs=1, bow=0)
        k.tube([ring(R + 0.05, i, 0), ring(R + 0.62, i, 0)], [0.1, 0.075], "trim", sides=5)
    for i in range(4):
        a, b = ring(R - 0.1, i * n / 8, 0), ring(R - 0.1, i * n / 8 + n / 2, 0)
        k.beam(a, b, 0.3, 0.2, "trim", face=(0, -1, 0), segs=1)
    k.tube([(0, -0.7, 0), (0, 0.7, 0)], 0.5, "iron", sides=10)
    k.tube([(0, 0.7, 0), (0, 1.9, 0)], 0.24, "iron", sides=8)
    return k


def weir(seed=7, crook=1.0):
    """6 m of what is under the gate: piles in the bed, and the boards that hold the water back. Its middle is the middle tide."""
    k = Kit(seed, crook, {})
    for i in range(4):
        x = -2.4 + i * 1.6 + k.j(0.15)
        k.tube([(x + k.j(0.1), k.j(0.1), -2.7), (x, 0, -0.8), (x + k.j(0.12), k.j(0.12), 0.75 + k.r.uniform(0, 0.4))], [0.24, 0.21, 0.19], "tide", sides=6, tide=True)
    for i in range(4):
        z = -1.0 + i * 0.36
        k.beam((-3.05, 0.02, z + k.j(0.03)), (3.05, 0.02, z + k.j(0.04)), 0.34, 0.12, ["moss", "grey2", "grey2", "grey"][i], segs=1)
    return k


# --- Small things

def stake(seed=8, crook=1.0):
    """A mooring pole beside a path over water: green to the high-tide line, a rope round it."""
    k = Kit(seed, crook, {})
    k.tube([(0.05, 0, -2.7), (0, 0, -0.6), (-0.08 * crook, 0.03, 0.8), (0.05 * crook, 0, 1.95)], [0.14, 0.12, 0.11, 0.09], "tide", sides=6, tide=True)
    k.tube([(-0.05, 0, 1.2), (-0.03, 0, 1.38)], 0.14, "rope", sides=6)
    return k


def rail_post(seed=9, crook=1.0):
    k = Kit(seed, crook, {})
    k.beam((0, 0, -0.35), (0.03 * crook, 0, 0.8), 0.13, 0.12, "brown", segs=1)
    return k


def jar_lamp(seed=10, crook=1.0):
    """A jar to hang by the dozen: 40 triangles."""
    k = Kit(seed, crook, {})
    k.tube([(0, 0, 0), (0, 0, -0.09)], 0.05, "iron", sides=4, caps=False)
    k.tube([(0, 0, -0.08), (0, 0, -0.16), (0, 0, -0.34), (0, 0, -0.4)], [0.06, 0.115, 0.115, 0.08], "glow", sides=5, caps=False)
    return k


def net_rack(seed=11, crook=1.0):
    """A fishing net hung out to dry between two crossed pairs of poles, with its floats."""
    k = Kit(seed, crook, {})
    for x in (-1.7, 1.7):
        for s in (-1, 1):
            k.tube([(x + k.j(0.06), s * 0.62, -0.5), (x + k.j(0.08), -s * 0.16, 2.25)], [0.07, 0.055], "brown", sides=5)
    k.tube([(-2.05, 0, 1.96), (0, 0, 1.9), (2.05, 0, 1.98)], 0.055, "tan", sides=5)
    side = lambda t, f, s: V((-1.6 + 3.2 * t, s * (0.06 + 0.5 * f), 1.92 - 1.5 * f - 0.22 * math.sin(math.pi * t) * f))
    for s in (-1, 1):
        for i in range(9):
            for d in (-1, 1):
                a, b = i / 8, i / 8 + d * 0.36
                f = 1.0 if 0 <= b <= 1 else (((0 if b < 0 else 1) - a) / (b - a))
                if f > 0.05:
                    k.tube([side(a, 0, s), side(a + (b - a) * f, f, s)], 0.014, "rope", sides=3, caps=False)
        for i in range(5):
            p = side(0.1 + i * 0.2, 1.0, s)
            k.tube([p - V((0.07, 0, 0)), p + V((0.07, 0, 0))], 0.07, ["cork", "red_dot", "cork"][i % 3], sides=5)
    return k


def wash_mast(seed=12, crook=1.0):
    """A tall pole for washing lines, with rungs."""
    k = Kit(seed, crook, {})
    k.tube([(0, 0, -1.0), (0.1 * crook, 0, 3), (-0.12 * crook, 0.05, 6.5), (0.05, 0, 9.6)], [0.17, 0.14, 0.12, 0.08], "grey2", sides=6)
    for i in range(8):
        k.beam((-0.32, -0.1, 1.0 + i * 0.95), (0.32, -0.1, 1.0 + i * 0.95 + k.j(0.05)), 0.08, 0.07, "brown", segs=1)
    k.tube([(0.05, 0, 9.55), (0.05, 0, 9.85)], 0.17, "coral", sides=6)
    return k


def bench(seed=13, crook=1.0):
    k = Kit(seed, crook, {})
    for x in (-0.65, 0.65):
        k.beam((x, 0.1, -0.2), (x + k.j(0.04), 0.1, 0.42), 0.34, 0.12, "brown", face=(1, 0, 0), segs=1)
    for y in (-0.08, 0.2):
        k.beam((-0.95, y, 0.45), (0.95, y, 0.45 + k.j(0.04)), 0.25, 0.07, "tan", face=(0, 0, 1), segs=2)
    k.beam((-0.9, 0.38, 0.85), (0.9, 0.4, 0.85 + k.j(0.08)), 0.24, 0.06, "teal", face=(0, -1, 0.2), segs=2)
    for x in (-0.65, 0.65):
        k.beam((x, 0.34, 0.3), (x, 0.42, 0.95), 0.1, 0.07, "brown", segs=1)
    return k


def flower_boat(seed=14, crook=1.0):
    """A stove-in rowing boat somebody has planted up, for a corner nobody uses."""
    k = Kit(seed, crook, {})
    wide = lambda t: 0.62 * math.sin(math.pi * min(1, t * 0.86 + 0.14)) ** 0.7
    n = 6
    for s in (-1, 1):
        for i in range(n):
            a, b = i / n, (i + 1) / n
            for j, m in enumerate(("grey2", "coral")):
                p = [(-1.3 + 2.6 * a, s * wide(a) * (0.75 + 0.2 * j), 0.05 + 0.24 * j), (-1.3 + 2.6 * b, s * wide(b) * (0.75 + 0.2 * j), 0.05 + 0.24 * j),
                     (-1.3 + 2.6 * b, s * wide(b) * (0.95 + 0.12 * j), 0.29 + 0.24 * j), (-1.3 + 2.6 * a, s * wide(a) * (0.95 + 0.12 * j), 0.29 + 0.24 * j)]
                k.poly(p, m, thick=0.05, towards=(0, s, -0.3))
    for i in range(n):
        a, b = i / n, (i + 1) / n
        k.poly([(-1.3 + 2.6 * a, -wide(a), 0.4), (-1.3 + 2.6 * b, -wide(b), 0.4), (-1.3 + 2.6 * b, wide(b), 0.4), (-1.3 + 2.6 * a, wide(a), 0.4)], "dark", towards=(0, 0, 1))
    for i in range(9):
        x, y = k.r.uniform(-0.95, 0.95), k.r.uniform(-0.3, 0.3)
        k.sprig((x, y, 0.38), (k.r.uniform(-0.3, 0.3), k.r.uniform(-0.3, 0.3), 1), k.r.uniform(0.35, 0.65), 3, 0.2)
        k.blossom((x + 0.05, y, k.r.uniform(0.75, 1.0)), 0.075, ["red_dot", "cream_dot", "glow"][i % 3])
    for x in (-1.1, 0.0, 1.1):
        k.tuft((x, -0.68, 0), 0.4, 5)
    return k


TREES = {"cypress": cypress, "moss_oak": moss_oak}
WATERSIDE = {**TREES, **{f.__name__: f for f in (bell_tower, gate_leaf, gate_post, gate_wheel, weir, stake, rail_post, jar_lamp, net_rack, wash_mast, bench, flower_boat)}}
