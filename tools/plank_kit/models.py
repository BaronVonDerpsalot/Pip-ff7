"""Tidesend's first models: a shack put together from kit parts, a skiff and dock props. Every part is its own function, so
another house is the same parts in another order, and colours live in SKINS, apart from the shapes."""
import math
from mathutils import Vector
from kit import Kit

V = Vector
SKINS = {
    "grey": {"wall": ["grey", "grey", "grey2"], "odd": ["teal", "brown", "tan"], "trim": "brown", "door": "teal", "shutter": "mustard",
             "deck": ["brown", "brown", "tan"], "roof": ["rust", "rust", "rust", "tin"], "patch": "tealtin", "cloth_a": "coral", "cloth_b": "cloth"},
    "teal": {"wall": ["teal", "teal", "teal", "grey"], "odd": ["grey", "brown"], "trim": "tan", "door": "coral", "shutter": "cream",
             "deck": ["grey", "grey2"], "roof": ["tin", "tin", "rust"], "patch": "rust", "cloth_a": "mustard", "cloth_b": "cloth"},
    "mustard": {"wall": ["mustard", "mustard", "mustard", "tan"], "odd": ["brown", "grey"], "trim": "brown", "door": "teal", "shutter": "teal",
                "deck": ["grey2", "brown"], "roof": ["tealtin", "tealtin", "tin"], "patch": "rust", "cloth_a": "coral", "cloth_b": "cloth"},
}

SHAPES = {                                        # other main sizes for the same parts
    "shack": {},
    "tall": {"w": 1.6, "ridge_x": 0.3, "left": 3.95, "right": 4.25, "ridge": 5.7, "lean": -1},
    "wide": {"w": 2.25, "ridge_x": -0.8, "left": 3.7, "right": 3.3, "ridge": 4.65, "back": 1.4},
}


# --- House parts. A house is a dict of its main sizes, so every part knows where the walls and the roof are.

def roof_z(h, x):
    """How high the roof is over x: a ridge off to one side, and one eave lower than the other."""
    if x < h["ridge_x"]:
        return h["left"] + (h["ridge"] - h["left"]) * (x + h["w"]) / (h["ridge_x"] + h["w"])
    return h["right"] + (h["ridge"] - h["right"]) * (h["w"] - x) / (h["w"] - h["ridge_x"])


def stilts(k, h, foot=0.0):
    xs, ys = (-h["w"] - 0.45, 0.0, h["w"] + 0.45), (h["front"] - h["porch"] + 0.25, h["front"] + 0.3, h["back"] - 0.1)
    for x in xs:
        for y in ys:
            top = V((x, y, h["deck"] - 0.12))
            low = V((x * 1.06 + k.j(0.16), y + k.j(0.16), foot))
            mid = low.lerp(top, 0.5) + V((k.j(0.07), k.j(0.07), 0))
            k.tube([low, mid, top], [0.15, 0.125, 0.13], "tide", sides=6, tide=True)
    f = ys[0] - 0.13
    for a, b in ((0, 1), (1, 2)):                                    # braces along the front, one pair each side
        k.beam((xs[a], f, foot + 0.75 + k.j(0.1)), (xs[b], f, h["deck"] - 0.3), 0.13, 0.05, "trim")
    k.beam((xs[0] - 0.1, ys[0], foot + 0.8), (xs[0] - 0.1, ys[2], h["deck"] - 0.35), 0.13, 0.05, "trim", face=(-1, 0, 0))
    k.beam((xs[2] + 0.1, ys[2], foot + 0.8), (xs[2] + 0.1, ys[0], h["deck"] - 0.35), 0.13, 0.05, "trim", face=(1, 0, 0))


def deck(k, h):
    x0, x1, y0, y1, z = -h["w"] - 0.7, h["w"] + 0.7, h["front"] - h["porch"], h["back"] + 0.2, h["deck"]
    for y in (y0 + 0.25, h["front"] + 0.3, y1 - 0.3):
        k.beam((x0 + 0.05, y, z - 0.13), (x1 - 0.05, y, z - 0.13), 0.16, 0.14, "trim")
    x = x0
    while x < x1 - 0.1:
        w = k.r.uniform(0.24, 0.34)
        if x1 - x - w < 0.15:
            w = x1 - x
        k.beam((x + w / 2, y0 + k.j(0.13), z + k.j(0.012)), (x + w / 2, y1 + k.j(0.08), z + k.j(0.012)), w - 0.02, 0.07, "deck",
               face=(0, 0, 1), segs=2, bow=0.004, skip="b")
        x += w


def shell(k, h):
    """A dark box just inside the planks, so the gaps between them read as shadow."""
    i, y0, y1, z = 0.06, h["front"] + 0.06, h["back"] - 0.06, h["deck"]
    w = h["w"] - i
    pts = [(-w, z), (w, z), (w, roof_z(h, w) - 0.08), (h["ridge_x"], h["ridge"] - 0.12), (-w, roof_z(h, -w) - 0.08)]
    k.poly([(x, y0, q) for x, q in pts], "ink", towards=(0, -1, 0))
    k.poly([(x, y1, q) for x, q in pts], "ink", towards=(0, 1, 0))
    for sx, a in ((-1, pts[4]), (1, pts[2])):
        k.poly([(sx * w, y0, z), (sx * w, y1, z), (sx * w, y1, a[1]), (sx * w, y0, a[1])], "ink", towards=(sx, 0, 0))


def gable_wall(k, h, y, out):
    """Upright planks up to the roof line; about one in seven came from somewhere else."""
    x = -h["w"]
    while x < h["w"] - 0.05:
        w = k.r.uniform(0.22, 0.36)
        if h["w"] - x - w < 0.15:
            w = h["w"] - x
        c = x + w / 2
        mat = "odd" if k.r.random() < 0.14 else "wall"
        top = min(roof_z(h, x + 0.03), roof_z(h, x + w - 0.03))
        k.beam((c + k.j(0.015), y, h["deck"] + 0.02 - k.r.uniform(0, 0.06) * k.crook), (c + k.j(0.03), y, top - 0.03), w - 0.012, 0.07, mat,
               face=(0, out, 0), segs=2, bow=0.006, skip="b", ends=0.02)
        x += w


def side_wall(k, h, side):
    """Lapped boards along the side, each leaning on the one below."""
    z, top, x = h["deck"] + 0.02, roof_z(h, side * h["w"]), side * h["w"]
    while z < top - 0.06:
        t = min(k.r.uniform(0.24, 0.32), top - z)
        mat = "odd" if k.r.random() < 0.12 else "wall"
        a, b = h["front"] - k.r.uniform(-0.02, 0.05), h["back"] + k.r.uniform(-0.02, 0.05)
        if k.r.random() < 0.45:                                      # two short boards instead of one long one
            m = a + (b - a) * k.r.uniform(0.35, 0.65)
            runs = [(a, m - 0.012), (m + 0.012, b)]
        else:
            runs = [(a, b)]
        for p, q in runs:
            k.beam((x, p, z + t / 2 + k.j(0.025)), (x, q, z + t / 2 + k.j(0.025)), t + 0.02, 0.07, mat if len(runs) == 1 else ("odd" if k.r.random() < 0.2 else "wall"),
                   face=(side, 0, -0.16), segs=2, bow=0.004, skip="b")
        z += t - 0.01


def corners(k, h):
    for sx in (-1, 1):
        for y, o in ((h["front"], -1), (h["back"], 1)):
            x = sx * h["w"]
            k.beam((x + sx * 0.02, y + o * 0.02, h["deck"] - 0.02), (x + sx * 0.02, y + o * 0.02, roof_z(h, x) - 0.02), 0.17, 0.17, "trim", face=(0, o, 0), bow=0.008)


def door(k, h, x, w=0.85, tall=1.62):
    y, z, t = h["front"] - 0.05, h["deck"] + 0.04, k.j(0.05)
    for i in range(4):
        c = x - w / 2 + w * (i + 0.5) / 4
        k.beam((c, y - 0.02, z), (c + t, y - 0.02, z + tall + k.j(0.04)), w / 4 - 0.01, 0.06, "door", skip="b", bow=0.003)
    for q in (0.3, 1.25):
        k.beam((x - w * 0.46, y - 0.07, z + q), (x + w * 0.46, y - 0.07, z + q + k.j(0.06)), 0.13, 0.04, "door", segs=1)
    for sx in (-1, 1):
        k.beam((x + sx * (w / 2 + 0.05), y - 0.05, z - 0.03), (x + sx * (w / 2 + 0.05) + t, y - 0.05, z + tall + 0.05), 0.13, 0.1, "trim", bow=0.01)
    k.beam((x - w / 2 - 0.2, y - 0.07, z + tall + 0.1 + k.j(0.05)), (x + w / 2 + 0.2, y - 0.07, z + tall + 0.1 + k.j(0.05)), 0.16, 0.12, "trim")
    k.tube([(x + w * 0.3, y - 0.07, z + 0.78), (x + w * 0.3, y - 0.15, z + 0.78)], 0.045, "iron", sides=6)


def window(k, c, out, w=0.72, tall=0.62, shutters=2):
    """A window in any wall: c its middle, out the way it faces. A shutter may hang by one hinge."""
    c, o = V(c), V(out).normalized()
    s, up = V((0, 0, 1)).cross(o).normalized(), V((0, 0, 1))
    tilt = k.j(0.07)
    s, up = s + up * tilt, up - s * tilt
    at = lambda a, b, d=0.0: c + s * a + up * b + o * d
    k.poly([at(-w / 2, -tall / 2, 0.05), at(w / 2, -tall / 2, 0.05), at(w / 2, tall / 2, 0.05), at(-w / 2, tall / 2, 0.05)], "glass", towards=o)
    k.poly([at(-w / 2, -tall / 2, 0.055), at(-w * 0.05, -tall / 2, 0.055), at(-w / 2, tall * 0.15, 0.055)], "glow", towards=o)
    for a, b, p, q in ((-w / 2, -tall / 2, -w / 2, tall / 2), (w / 2, -tall / 2, w / 2, tall / 2), (-w / 2 - .08, tall / 2, w / 2 + .08, tall / 2)):
        k.beam(at(a, b, 0.07), at(p, q, 0.07), 0.1, 0.09, "trim", face=o, segs=1)
    k.beam(at(-w / 2 - 0.13, -tall / 2, 0.11), at(w / 2 + 0.13, -tall / 2, 0.11), 0.1, 0.18, "trim", face=o, segs=1)
    k.beam(at(0, -tall / 2, 0.07), at(0, tall / 2, 0.07), 0.05, 0.05, "trim", face=o, segs=1, skip="be")
    k.beam(at(-w / 2, 0, 0.07), at(w / 2, 0, 0.07), 0.05, 0.05, "trim", face=o, segs=1, skip="be")
    for i in range(shutters):
        sx = (-1, 1)[i]
        droop = sx * -k.crook * (0.22 if i == 1 else 0.03)
        for q in range(2):
            m = sx * (w / 2 + 0.16 + q * 0.17)
            dz = -abs(droop) * (0.16 + q * 0.17) * 1.2
            k.beam(at(m + droop * tall / 2, -tall / 2 + dz, 0.08), at(m - droop * tall / 2, tall / 2 + dz, 0.08), 0.165, 0.05, "shutter", face=o, segs=1)
        m = sx * (w / 2 + 0.245)
        k.beam(at(m - 0.15, 0.12, 0.12), at(m + 0.15, 0.12 + droop * 0.3, 0.12), 0.08, 0.03, "shutter", face=o, segs=1)


def roof(k, h, over=0.5):
    """Boards underneath, then sheets of tin laid by somebody in a hurry, lowest row first."""
    y0, y1 = h["front"] - over - 0.12, h["back"] + over
    ridge = V((h["ridge_x"], 0, h["ridge"] + 0.06))
    for side in (-1, 1):
        ex = side * h["w"]
        slope = (V((ex, 0, roof_z(h, ex) + 0.06)) - ridge)
        d = slope.normalized()
        slope = slope + d * 0.42
        n = V((-d.z, 0, d.x)) if side > 0 else V((d.z, 0, -d.x))
        if n.z < 0:
            n = -n
        boards = 4
        for i in range(boards):
            f = (i + 0.5) / boards
            p = ridge + slope * f
            k.beam((p.x, y0 + 0.05 + k.j(0.05), p.z), (p.x, y1 - 0.05 + k.j(0.05), p.z), slope.length / boards, 0.06, "dark", face=-n, segs=3, bow=0.0, skip="s")
        for y in (y0, y1):                                           # the boards that close the gable ends
            a = ridge + V((0, y, -0.03))
            k.beam(a - d * 0.1, a + slope * 1.02 + V((0, 0, k.j(0.05))), 0.2, 0.07, "trim", face=(0, -1 if y == y0 else 1, 0), segs=2, bow=0.008)
        for row in (1, 0):
            y, count = y0 - 0.06, 0
            while y < y1 - 0.05:
                w = k.r.uniform(0.78, 0.95)
                w = min(w, y1 + 0.08 - y)
                if w < 0.35:
                    break
                start = 0.0 if row == 0 else 0.47 + k.j(0.04)
                ln = slope.length * (0.56 if row == 0 else 0.55) + k.j(0.1)
                turn = k.j(0.055)
                a = (d + V((0, turn, 0))).normalized() * ln
                c = V((0, 1, turn * side * -0.3)) * w
                lift = 0.075 + (0.045 if row == 0 else 0.0) + (count % 2) * 0.022
                k.sheet(ridge + slope * start + V((0, y, 0)) + n * lift, a, c, "patch" if k.r.random() < 0.1 else "roof", waves=4, segs=2)
                y += w - 0.1
                count += 1
    y = y0 - 0.1                                                     # the ridge, capped in short bent lengths
    while y < y1:
        ln = min(k.r.uniform(0.9, 1.2), y1 + 0.12 - y)
        for side in (-1, 1):
            ex = side * h["w"]
            d = (V((ex, 0, roof_z(h, ex))) - V((h["ridge_x"], 0, h["ridge"]))).normalized()
            m = V((h["ridge_x"], 0, h["ridge"] + 0.23)) + d * 0.13
            n = V((-d.z, 0, d.x)) if V((-d.z, 0, d.x)).z > 0 else V((d.z, 0, -d.x))
            k.beam(m + V((0, y, k.j(0.02))), m + V((0, y + ln, k.j(0.02))), 0.3, 0.025, "tin", face=n, segs=1, bow=0.0)
        y += ln - 0.08


def awning(k, h, x, w=1.5, out=0.95):
    z = h["deck"] + 2.02
    y = h["front"]
    k.sheet((x - w / 2, y - 0.02, z + 0.12), V((k.j(0.08), -out, -0.38)), V((w * 0.55, 0, k.j(0.08))), "roof", waves=4)
    k.sheet((x - w / 2 + w * 0.47, y - 0.02, z + 0.14), V((k.j(0.08), -out * 0.94, -0.36)), V((w * 0.55, 0, k.j(0.08))), "patch", waves=4)
    for sx in (-1, 1):
        k.beam((x + sx * w * 0.42 + k.j(0.1), y - out * 0.86, h["deck"]), (x + sx * w * 0.42, y - out * 0.8, z - 0.24), 0.1, 0.1, "trim", bow=0.03)


def stovepipe(k, h, x, y):
    z = roof_z(h, x)
    a = V((x, y, z - 0.1))
    b = a + V((0.02, 0, 0.62))
    c = b + V((0.16 * k.crook, 0.02, 0.32))
    d = c + V((0.05 - 0.08 * k.crook, 0, 0.42))
    k.tube([a, b, c, d], [0.13, 0.13, 0.125, 0.12], "iron", sides=8)
    k.tube([b - V((0, 0, 0.05)), b + V((0, 0, 0.05))], 0.155, "tin", sides=8)
    k.tube([d + V((0, 0, 0.06)), d + V((0.03 * k.crook, 0, 0.24))], [0.25, 0.03], "rust", sides=8, cap="iron")


def steps(k, h, x):
    """A ladder from the deck down to the water."""
    y = h["front"] - h["porch"] - 0.05
    lean = 0.75
    for sx in (-0.3, 0.3):
        k.beam((x + sx + k.j(0.06), y - lean, 0.15), (x + sx, y, h["deck"] + 0.2), 0.1, 0.08, "trim", bow=0.012)
    for i in range(5):
        f = (i + 0.7) / 5.4
        k.beam((x - 0.38, y - lean * (1 - f) - 0.05, 0.15 + f * h["deck"] + k.j(0.035)), (x + 0.38, y - lean * (1 - f) - 0.05, 0.15 + f * h["deck"] + k.j(0.035)),
               0.13, 0.06, "deck", face=(0, -0.5, 1), segs=1)


def railing(k, h, x0, x1):
    y, z = h["front"] - h["porch"] + 0.1, h["deck"]
    n = max(2, round((x1 - x0) / 0.8) + 1)
    for i in range(n):
        x = x0 + (x1 - x0) * i / (n - 1)
        k.beam((x, y, z - 0.1), (x + k.j(0.07), y + k.j(0.05), z + 0.78 + k.j(0.05)), 0.1, 0.1, "trim", bow=0.01)
    k.beam((x0 - 0.12, y - 0.02, z + 0.72 + k.j(0.06)), (x1 + 0.12, y - 0.02, z + 0.72 + k.j(0.06)), 0.11, 0.08, "deck", segs=3, bow=0.018)
    k.beam((x0 - 0.05, y - 0.05, z + 0.4 + k.j(0.06)), (x1 + 0.05, y - 0.05, z + 0.4 + k.j(0.06)), 0.09, 0.05, "deck", segs=2, bow=0.018)


def net(k, a, b, drop, strands=6):
    """A fishing net thrown over a rail, with cork floats along its top."""
    a, b = V(a), V(b)
    top = lambda f: a.lerp(b, f) - V((0, 0, 0.05 * math.sin(f * 9)))
    low = lambda f: a.lerp(b, 0.08 + f * 0.8) - V((0, 0.03, drop * (0.72 + 0.28 * math.sin(f * math.pi))))
    for i in range(strands + 1):
        f = i / strands
        for g in (f - 0.32, f + 0.32):
            if -0.01 <= g <= 1.01:
                p, q = top(f), low(g)
                k.tube([p, p.lerp(q, 0.5) + V((0, -0.05, 0)), q], 0.013, "rope", sides=3, caps=False)
    k.tube([low(i / 5) for i in range(6)], 0.02, "rope", sides=4, caps=False)
    for i in range(5):
        p = top((i + 0.5) / 5) + V((0, -0.07, -0.02))
        k.tube([p - V((0.06, 0, 0)), p + V((0.06, 0, 0))], 0.055, "red" if i % 2 else "cork", sides=6)


def washing(k, a, b):
    pts = k.drape(a, b, 0.13, 0.012)
    for i, (mat, w, ln) in enumerate((("cloth_a", 0.42, 0.5), ("cloth_b", 0.34, 0.62))):
        p = pts[1 + i * 2]
        d = (V(b) - V(a)).normalized()
        o = d.cross(V((0, 0, 1)))
        c = [p, p + d * w, p + d * (w + k.j(0.05)) - V((0, 0, ln)) + o * 0.05, p + d * k.j(0.05) - V((0, 0, ln * 0.93)) + o * 0.08]
        k.poly(c, mat, thick=0.02, towards=o)


def fish_sign(k, c, size, mat="mustard", towards=(0, -1, 0)):
    """A hand-cut wooden fish."""
    c, t = V(c), V(towards).normalized()
    s = V((0, 0, 1)).cross(t).normalized()
    out = [(-1, 0.02), (-0.72, 0.3), (-0.2, 0.42), (0.32, 0.26), (0.62, 0.06), (1.0, 0.36), (0.88, 0.0), (1.02, -0.34), (0.62, -0.08), (0.3, -0.27), (-0.25, -0.38), (-0.75, -0.24)]
    k.poly([c + s * x * size + V((0, 0, z * size)) for x, z in out], mat, thick=0.06, towards=t)
    e = c + s * -0.66 * size + V((0, 0, 0.08 * size)) + t * 0.01
    k.tube([e, e + t * 0.02], 0.09 * size, "cream", sides=8)
    k.tube([e + t * 0.02, e + t * 0.03], 0.045 * size, "ink", sides=6)


def lean(k, start, h, amount=1.0):
    """What the years did to it: the house leans, swells towards the top, twists, and its ridge sags."""
    c, z0, tall = k.crook * amount, h["deck"], h["ridge"] - h["deck"]
    ym, yl = (h["front"] + h["back"]) / 2, (h["back"] - h["front"]) / 2 + 0.5
    side = k.r.choice([-1, 1]) if "lean" not in h else h["lean"]

    def fn(p):
        f = max(0.0, (p.z - z0) / tall)
        swell = 1 + 0.09 * c * min(f, 1.0)
        a = 0.08 * c * f * side
        x, y = p.x * swell, ym + (p.y - ym) * swell
        x, y = x * math.cos(a) - (y - ym) * math.sin(a), ym + x * math.sin(a) + (y - ym) * math.cos(a)
        x += side * c * (0.27 * f + 0.15 * math.sin(f * 3.0))
        y -= 0.07 * c * f
        end = min(1.0, abs(p.y - ym) / yl)
        z = p.z - c * 0.26 * max(0.0, f - 0.35) * (1 - end * end) + c * 0.05 * f * p.x * side * -0.5
        return (x, y, z)
    k.bend(start, fn)


# --- The models

def shack(seed=3, crook=1.0, skin="grey", shape="shack"):
    k = Kit(seed, crook, SKINS[skin])
    h = {"w": 1.75, "front": -1.15, "back": 1.75, "porch": 1.35, "deck": 1.55, "ridge_x": -0.35, "left": 3.6, "right": 3.25, "ridge": 4.75, "lean": 1}
    h.update(SHAPES[shape])
    stilts(k, h)
    deck(k, h)
    steps(k, h, 1.0)
    railing(k, h, -h["w"] - 0.55, 0.35)
    net(k, (-1.95, h["front"] - h["porch"] + 0.03, h["deck"] + 0.76), (-0.35, h["front"] - h["porch"] + 0.03, h["deck"] + 0.76), 0.95)
    start = k.mark()
    shell(k, h)
    gable_wall(k, h, h["front"], -1)
    gable_wall(k, h, h["back"], 1)
    side_wall(k, h, -1)
    side_wall(k, h, 1)
    corners(k, h)
    door(k, h, 0.75)
    awning(k, h, 0.75)
    window(k, (-0.8, h["front"] - 0.03, h["deck"] + 1.15), (0, -1, 0))
    window(k, (h["w"] + 0.03, 0.35, h["deck"] + 0.98), (1, 0, 0))
    window(k, (-h["w"] - 0.03, 0.2, h["deck"] + 1.1), (-1, 0, 0), shutters=1)
    roof(k, h)
    stovepipe(k, h, 0.75, 0.9)
    fish_sign(k, (h["ridge_x"] + 0.02, h["front"] - 0.09, h["deck"] + 2.36), 0.4, "coral" if skin != "teal" else "mustard")
    eave = h["front"] - 0.62
    k.jar((-h["w"] - 0.1, eave, roof_z(h, -h["w"]) - 0.1))
    k.beam((-h["w"] - 0.1, h["front"], roof_z(h, -h["w"]) - 0.14), (-h["w"] - 0.1, eave - 0.05, roof_z(h, -h["w"]) - 0.09), 0.07, 0.07, "trim", face=(0, 0, 1), segs=1)
    for y in (-0.95, 1.3, 1.95):                                     # clear of the side windows
        k.moss((h["w"] + 0.33, y, roof_z(h, h["w"]) - 0.16), 0.55 + k.r.uniform(0, 0.3), (1, 0, 0))
        k.moss((-h["w"] - 0.33, y, roof_z(h, -h["w"]) - 0.18), 0.5 + k.r.uniform(0, 0.3), (-1, 0, 0))
    lean(k, start, h)
    p = V((h["w"] + 0.6, h["front"] - h["porch"] + 0.15, h["deck"]))
    k.beam(p, p + V((0.1 * crook, 0, 1.75)), 0.1, 0.1, "trim", bow=0.02)
    washing(k, p + V((0.09 * crook, 0, 1.65)), (h["w"] + 0.12 + 0.12 * crook, h["front"] - 0.05, h["deck"] + 1.62))
    return k


def skiff(seed=2, crook=1.0, paint="teal"):
    """A flat-bottomed bayou skiff: three lapped boards a side, a proud nose, oars and a jar on a stick."""
    k = Kit(seed, crook, {"paint": paint, "trim": "brown"})
    N, L = 8, 3.7
    beam = lambda t: (0.52 + 0.28 * math.sin(min(t / 0.45, 1) * math.pi / 2)) * (1 - max(0.0, (t - 0.42) / 0.58) ** 2.1) + 0.035
    keel = lambda t: 0.02 + 0.42 * max(0.0, (t - 0.45) / 0.55) ** 2.2 + 0.1 * max(0.0, 0.2 - t)
    sheer = lambda t: 0.55 + 0.52 * t ** 3 + 0.09 * (1 - t) ** 2

    def at(t, s, side, out=0.0):
        z = keel(t) + (sheer(t) - keel(t)) * s
        return V(((t - 0.5) * L + 0.12 * s * (t - 0.4), side * (beam(t) * (0.66 + 0.34 * s ** 0.8) + out), z))

    strakes = ["grey2", "grey", "paint"]
    for side in (-1, 1):
        for q, mat in enumerate(strakes):
            s0, s1 = q / 3 - (0.03 if q else 0), (q + 1) / 3
            m, u0, base = k.row(mat), k.r.uniform(0, 0.05), k.mark()
            for i in range(N + 1):
                t = i / N
                wob = k.j(0.012)
                k.verts += [at(t, s0, side, 0.045) + V((0, 0, wob)), at(t, s1, side, 0.02) + V((0, 0, wob)), at(t, s1, side, -0.03), at(t, s0, side, -0.03)]
            for i in range(N):
                a, b = base + i * 4, base + i * 4 + 4
                ua, ub = u0 + L / 4 * i / N, u0 + L / 4 * (i + 1) / N
                for e, f, v0, v1, mm in ((0, 1, 1, 0, m), (1, 2, 0.3, 0.1, m), (2, 3, 0, 1, "brown"), (3, 0, 0.1, 0.3, m)):
                    idx = (a + e, b + e, b + f, a + f)
                    uv = [k.uv(mm, ua, v0), k.uv(mm, ub, v0), k.uv(mm, ub, v1), k.uv(mm, ua, v1)]
                    if side > 0:
                        idx, uv = idx[::-1], uv[::-1]
                    k.quad(idx, uv)
        for i in range(N):                                           # the rail along the top
            a, b = at(i / N, 1, side, 0.0), at((i + 1) / N, 1, side, 0.0)
            k.beam(a - (b - a) * 0.02, b, 0.13, 0.065, "tan", face=(0, 0, 1), segs=1, bow=0, taper=0, ends=0, skip="" if i in (0, N - 1) else "e")
    for i in range(N):                                               # the floor, seen from above and below
        q = [at(i / N, 0, -1), at((i + 1) / N, 0, -1), at((i + 1) / N, 0, 1), at(i / N, 0, 1)]
        k.poly([p + V((0, 0, 0.05)) for p in q], "brown", towards=(0, 0, 1))
        k.poly(q, "dark", towards=(0, 0, -1))
    z0, z1, b0 = keel(0), sheer(0), beam(0)
    for i in range(3):                                               # the stern
        s = (i + 0.5) / 3
        p = at(0, s, 1)
        k.beam((p.x + 0.01, -p.y, p.z), (p.x + 0.01, p.y, p.z + k.j(0.015)), (z1 - z0) / 3 + 0.01, 0.07, ["grey2", "grey", "paint"][i], face=(-1, 0, 0), segs=1)
    nose = at(1, 1, 0)
    k.tube([at(0.93, 0, 0) - V((0, 0, 0.03)), at(1, 0.4, 0) + V((0.06, 0, 0)), nose + V((0.07, 0, 0.05)), nose + V((0.05, 0, 0.27)), nose + V((-0.05, 0, 0.36))],
           [0.055, 0.07, 0.075, 0.07, 0.04], "brown", sides=6)
    for t in (0.14, 0.42, 0.7):                                      # benches
        p = at(t, 0.72, 1)
        k.beam((p.x, -p.y - 0.0, p.z + k.j(0.02)), (p.x, p.y, p.z + k.j(0.02)), 0.3, 0.06, "tan", face=(0, 0, 1), segs=2, bow=0.008)
    k.coil(at(0.83, 0, 0) + V((0, 0, 0.22)), 0.17)
    for side, turn in ((1, 0.12), (-1, -0.05)):                      # oars, one stowed badly
        a, b = V((-1.95, side * 0.34, 0.78)), V((0.95, side * (0.28 + turn), 0.66))
        k.tube([a.lerp(b, 0.24), b], 0.03, "tan", sides=6)
        k.beam(a, a.lerp(b, 0.27), 0.17, 0.035, "coral" if side > 0 else "tan", face=(0, 0.3, 1), segs=2, taper=0.2)
    m = at(0.14, 0.7, 0) + V((-0.12, 0.3, 0))                        # the lamp on its bent stick
    tip = m + V((-0.1, 0.05 * crook, 1.2))
    k.tube([m - V((0, 0, 0.3)), m + V((0.03, 0, 0.6)), tip, tip + V((-0.18, 0, 0.08))], 0.03, "brown", sides=5)
    k.jar(tip + V((-0.18, 0, 0.08)), 0.15)
    p = [at(0.36, 0.45, -1, 0.05), at(0.5, 0.48, -1, 0.05), at(0.5, 0.82, -1, 0.045), at(0.37, 0.79, -1, 0.045)]
    k.poly(p, "tin", thick=0.02, towards=(0, -1, -0.2))              # a tin patch over yesterday's rock
    k.bend(0, lambda q: (q.x, q.y + 0.1 * crook * math.sin(q.x * 1.1) * 0.8 + 0.05 * crook * (q.z - 0.3), q.z + 0.035 * crook * q.y))
    return k


def barrel(seed=5, crook=1.0):
    k = Kit(seed, crook, {"stave": ["brown", "brown", "tan", "grey2"]})
    H, R, n = 0.95, 0.36, 12
    bulge = lambda f: R * (0.82 + 0.2 * math.sin(f * math.pi))
    for i in range(n):
        a0, a1 = math.tau * i / n + 0.012, math.tau * (i + 1) / n - 0.012
        top, m, base = H + k.j(0.05), k.row("stave"), k.mark()
        u = k.r.uniform(0, 0.7)
        rows = [0, 0.3, 0.7, 1]
        for f in rows:
            z = top * f
            for a, r in ((a0, bulge(f)), (a1, bulge(f)), (a1, bulge(f) - 0.05), (a0, bulge(f) - 0.05)):
                k.verts.append(V((math.cos(a) * r, math.sin(a) * r, z)))
        for q in range(3):
            a, b = base + q * 4, base + q * 4 + 4
            for e, (v0, v1) in enumerate(((0, 1), (0.1, 0.3), (1, 0), (0.3, 0.1))):
                g = (e + 1) % 4
                k.quad((a + e, a + g, b + g, b + e), [k.uv(m, u + rows[q] / 4, v0), k.uv(m, u + rows[q] / 4, v1), k.uv(m, u + rows[q + 1] / 4, v1), k.uv(m, u + rows[q + 1] / 4, v0)])
        a = base + 12
        k.quad((a, a + 1, a + 2, a + 3), [k.uv("end", 0, 0)] * 4)
    for f in (0.13, 0.36, 0.68, 0.9):
        t, d = k.j(0.02), 0.035
        base, s = k.mark(), 16
        for z, rr in ((f - d, 0.0), (f - d, 0.022), (f + d, 0.022), (f + d, 0.0)):
            for q in range(s):
                a = math.tau * q / s
                r = bulge(z) + rr
                k.verts.append(V((math.cos(a) * r, math.sin(a) * r, z * H + t * math.cos(a))))
        for q in range(3):
            for i in range(s):
                m, a, b = (i + 1) % s, base + q * s, base + (q + 1) * s
                k.quad((a + i, a + m, b + m, b + i), [k.uv("iron", i / s, 0.1), k.uv("iron", (i + 1) / s, 0.1), k.uv("iron", (i + 1) / s, 0.9), k.uv("iron", i / s, 0.9)])
    for i in range(4):                                               # the lid, set a little low
        y = -0.27 + 0.18 * i
        x = math.sqrt(max(0.0, 0.3 ** 2 - y * y)) + 0.02
        k.beam((-x, y, H - 0.09 + k.j(0.012)), (x, y, H - 0.09 + k.j(0.012)), 0.175, 0.03, "tan", face=(0, 0, 1), segs=1, bow=0, skip="b")
    k.poly([(math.cos(a) * 0.28, math.sin(a) * 0.28, 0.01) for a in [math.tau * i / 12 for i in range(12)]], "dark", towards=(0, 0, -1))
    k.bend(0, lambda p: (p.x + 0.07 * crook * p.z, p.y - 0.02 * crook * p.z, p.z))
    return k


def crate(seed=4, crook=1.0):
    k = Kit(seed, crook, {"slat": ["tan", "tan", "brown", "mustard"], "frame": "brown"})
    S, H = 0.42, 0.78
    k.poly([(-S + .06, -S + .06, H - .1), (S - .06, -S + .06, H - .1), (S - .06, S - .06, H - .1), (-S + .06, S - .06, H - .1)], "ink", towards=(0, 0, 1))
    for o in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        f, s = V((o[0], o[1], 0)), V((-o[1], o[0], 0))
        k.poly([f * (S - .05) + s * a * (S - .05) + V((0, 0, z)) for a, z in ((-1, .03), (1, .03), (1, H - .04), (-1, H - .04))], "ink", towards=f)
        for i in range(4):
            z = 0.1 + i * (H - 0.18) / 3.05
            k.beam(f * (S - 0.02) - s * S + V((0, 0, z + k.j(0.018))), f * (S - 0.02) + s * S + V((0, 0, z + k.j(0.018))), 0.165, 0.045, "slat", face=f, segs=1, skip="b", bow=0)
        for a in (-1, 1):
            k.beam(f * (S + 0.02) + s * a * (S - 0.05) + V((0, 0, 0)), f * (S + 0.02) + s * a * (S - 0.05 + k.j(0.02)) + V((0, 0, H + 0.02)), 0.13, 0.05, "frame", face=f, segs=1, bow=0)
        if o in ((0, -1), (1, 0)):
            k.beam(f * (S + 0.025) - s * (S - 0.12) + V((0, 0, 0.1)), f * (S + 0.025) + s * (S - 0.12) + V((0, 0, H - 0.1)), 0.11, 0.04, "frame", face=f, segs=1, bow=0)
    for i in range(4):
        x = -S + 0.105 + i * 0.21
        if i != 2:
            k.beam((x, -S - 0.03 + k.j(0.03), H + 0.02), (x + k.j(0.05), S + 0.03, H + 0.02 + k.j(0.02)), 0.19, 0.04, "slat", face=(0, 0, 1), segs=1)
    k.beam((-S + 0.5, -S - 0.1, H + 0.03), (-S + 0.72, S - 0.12, H + 0.14 * max(crook, 0.2)), 0.18, 0.04, "slat", face=(0, 0, 1), segs=1)       # the one that sprang
    k.bend(0, lambda p: (p.x + 0.09 * crook * p.z, p.y, p.z + 0.03 * crook * p.x * p.z))
    return k


def lamp_post(seed=6, crook=1.0):
    k = Kit(seed, crook, {})
    b = 0.16 * crook
    pts = [V((0, 0, -0.9)), V((b * 0.8, 0, 0.3)), V((-b * 0.4, 0.02, 1.4)), V((b * 0.5, 0, 2.35))]
    k.tube(pts, [0.12, 0.105, 0.09, 0.07], "tide", sides=6, tide=True)
    top = pts[3] - V((0, 0, 0.18))
    k.beam(top - V((0.22, 0, 0.0)), top + V((0.78, 0, 0.14)), 0.09, 0.09, "brown", bow=0.03)
    k.beam(top + V((0, 0, -0.42)), top + V((0.42, 0, 0.05)), 0.07, 0.06, "brown", segs=1)
    k.jar(top + V((0.7, 0, 0.1)), 0.24)
    k.jar(top + V((-0.17, 0, -0.03)), 0.15)
    for i in range(4):
        z = 0.5 + i * 0.055
        c = pts[1].lerp(pts[2], (z - 0.3) / 1.1)
        k.tube([(c.x + math.cos(a) * 0.125, c.y + math.sin(a) * 0.125, z + k.j(0.01)) for a in [math.tau * j / 8 for j in range(9)]], 0.03, "rope", sides=4, caps=False)
    k.moss(top + V((0.4, 0, 0.02)), 0.4)
    return k


def signpost(seed=8, crook=1.0):
    k = Kit(seed, crook, {})
    top = V((0.12 * crook, 0, 2.05))
    k.tube([(0, 0, -0.9), (-0.06 * crook, 0, 0.7), top], [0.11, 0.095, 0.08], "tide", sides=6, tide=True)
    fish_sign(k, (0.06, -0.13, 1.72), 0.62, "mustard")
    for z, d, m, tilt in ((1.22, 1, "teal", 0.09), (0.9, -1, "coral", -0.12)):
        w, q = 0.62, tilt * crook
        pts = [(-0.4, -0.12), (w - 0.2, -0.12), (w, 0.0), (w - 0.2, 0.12), (-0.4, 0.12)]
        k.poly([(d * x, -0.12, z + y + d * x * q) for x, y in pts], m, thick=0.05)
        for i in range(3):                                           # letters only a frog could read
            x = d * (-0.2 + i * 0.2)
            k.beam((x, -0.13, z - 0.055 + x * q), (x + k.j(0.05), -0.13, z + 0.055 + x * q), 0.03, 0.02, "cream", segs=1, skip="be")
    return k


def crab_pot(seed=9, crook=1.0):
    """A pot of bent sticks and net, with its float and a coil of rope."""
    k = Kit(seed, crook, {})
    W, D, H = 0.45, 0.32, 0.5
    for y in (-D, 0, D):
        pts = [(math.cos(a) * W, y + k.j(0.02), math.sin(a) * H + 0.05) for a in [math.pi * i / 6 for i in range(7)]]
        k.tube(pts, 0.03, "brown", sides=5)
    for a in [math.pi * i / 6 for i in range(7)]:
        x, z = math.cos(a) * W, math.sin(a) * H + 0.05
        k.beam((x, -D - 0.06, z), (x + k.j(0.03), D + 0.06, z), 0.06, 0.03, "tan", face=(math.cos(a), 0, math.sin(a) + 0.01), segs=1)
    for i in range(4):
        x = -0.33 + i * 0.22
        k.beam((x, -D - 0.06, 0.04), (x, D + 0.06, 0.04), 0.16, 0.04, "grey", face=(0, 0, 1), segs=1)
    for y in (-D, D):
        for i in range(-3, 4):
            for s in (-1, 1):
                x0, x1 = i * 0.13, i * 0.13 + s * 0.42
                ends = []
                for f in [q / 10 for q in range(11)]:
                    x, z = x0 + (x1 - x0) * f, 0.05 + H * f
                    if (x / W) ** 2 + ((z - 0.05) / H) ** 2 < 0.98:
                        ends.append((x, y, z))
                if len(ends) > 2:
                    k.tube([ends[0], ends[-1]], 0.012, "rope", sides=3, caps=False)
    k.coil((0.85, -0.1, 0), 0.2, 3)
    k.tube([(0.85, -0.1, 0.17), (0.87, -0.12, 0.3), (0.89, -0.13, 0.42)], [0.1, 0.13, 0.08], "red", sides=8)
    k.tube([(0.87, -0.12, 0.27), (0.878, -0.123, 0.34)], 0.137, "cream", sides=8, caps=False)
    return k


def jetty(seed=11, crook=1.0, length=4.0):
    """One length of jetty; they join end to end. Planks run across, one is missing, one has slid."""
    k = Kit(seed, crook, {"plank": ["grey", "grey", "grey2", "brown"]})
    for x in (-0.62, 0.62):
        for y in (-length / 2 + 0.4, length / 2 - 0.4):
            up = 0.55 if (x > 0) == (y > 0) else 0.1
            k.tube([(x * 1.12 + k.j(0.08), y + k.j(0.08), -1.55), (x * 1.08, y, -0.4), (x * 1.08 + k.j(0.07), y, up)], [0.12, 0.11, 0.105], "tide", sides=6, tide=True)
        k.beam((x * 0.86, -length / 2, -0.13), (x * 0.86, length / 2, -0.13), 0.13, 0.14, "brown", face=(x, 0, 0), bow=0.004)
    y, i = -length / 2, 0
    while y < length / 2 - 0.08:
        w = min(k.r.uniform(0.2, 0.3), length / 2 - y)
        gone, slid = i == 5 and crook > 0.3, 0.2 * crook if i == 9 else 0.0
        if not gone:
            k.beam((-0.8 + k.j(0.09) + slid, y + w / 2 + k.j(0.012), k.j(0.015)), (0.8 + k.j(0.09) + slid, y + w / 2 + k.j(0.03), k.j(0.02)), w - 0.02, 0.06, "plank", face=(0, 0, 1), segs=2, bow=0.008)
        y += w
        i += 1
    k.bend(0, lambda p: (p.x, p.y, p.z + 0.05 * crook * math.sin(p.y * 2.2) * min(1.0, max(0.0, p.z + 0.6))))
    return k


MODELS = {"shack": shack, "skiff": skiff, "barrel": barrel, "crate": crate, "lamp_post": lamp_post, "signpost": signpost, "crab_pot": crab_pot, "jetty": jetty}
