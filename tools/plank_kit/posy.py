"""Posy Pockett's shop on wheels, and what she sells to wear (THE-382, docs/recipes/posy-shop.md). Written in the game's axes, as tad.py is:
G(x, up, towards you). The cart is in metres. What Pip wears is in his own model's units (pip_live.glb stands 4.8 tall: the brim of a hat
is at 4.2, and his ears come out at 0.8 to each side just above it), so a piece needs no fitting in the game."""
import math
from mathutils import Vector
from kit import Kit
from tad import G, UP, loft, patch, ring_line

V = Vector
FLOOR, COUNTER, EAVE = 0.44, 0.88, 1.92               # the cart's floor, its counter and the edge of its roof
LONG, DEEP = 1.45, 0.62                               # half of each


def round_(y, r, n=16, z=0.0, frill=0.0, squash=1.0):
    """A level ring round Pip's head, `frill` in and out by turns."""
    return [G(math.sin(math.tau * i / n) * r * (1 + frill * (-1) ** i), y, z + math.cos(math.tau * i / n) * r * squash * (1 + frill * (-1) ** i)) for i in range(n)]


def lid(k, y, r, mat, n=16, up=True):
    k.poly(round_(y, r, n), mat, towards=(0, 0, 1 if up else -1))


def ball(k, c, r, mat, tall=1.0, sides=10):
    c = V(c)
    a = [math.pi * i / 6 for i in range(7)]
    k.tube([c - UP * math.cos(q) * r * tall for q in a], [max(0.01, math.sin(q) * r) for q in a], mat, sides=sides, caps=False)


# --- The shop --------------------------------------------------------------------------------------------------------------------------

def cart(seed=51, crook=1.0):
    k = Kit(seed, crook, {"wall": ["teal", "teal", "green"], "trim": "cream"})
    for x in (-0.95, 0.95):                                          # four wheels, no two quite upright
        for z in (-DEEP - 0.1, DEEP + 0.1):
            c, lean = G(x, 0.4, z), k.j(0.05)
            across = G(1, 0, lean).normalized()
            k.tube(ring_line(c, across, UP, 0.35, 14), 0.055, "brown", sides=6, caps=False)
            for i in range(6):
                a = math.tau * i / 6 + x
                k.beam(c, c + (across * math.cos(a) + UP * math.sin(a)) * 0.34, 0.06, 0.04, "mustard", face=G(0, 0, 1), segs=1, bow=0)
            k.tube([c - G(0, 0, 0.09), c + G(0, 0, 0.09)], 0.08, "iron", sides=8)
        k.tube([G(x, 0.4, -DEEP - 0.1), G(x, 0.4, DEEP + 0.1)], 0.04, "iron", sides=6)
    for z in (-0.4, 0.4):                                            # the shafts she pulls it by
        k.beam(G(LONG - 0.3, FLOOR - 0.03, z), G(LONG + 1.15, FLOOR + 0.12 + k.j(0.05), z * 0.8), 0.1, 0.07, "tan", face=G(0, 1, 0), segs=2)
    k.beam(G(LONG + 1.0, FLOOR + 0.12, -0.36), G(LONG + 1.0, FLOOR + 0.12, 0.36), 0.07, 0.07, "tan", face=G(0, 1, 0), segs=1)
    for i in range(5):                                               # the floor
        z = -DEEP + (i + 0.5) * DEEP * 2 / 5
        k.beam(G(-LONG, FLOOR, z), G(LONG, FLOOR, z), DEEP * 0.4 - 0.01, 0.07, "brown", face=G(0, 1, 0), segs=1, bow=0.004)

    def boards(a, b, y0, y1, face, mat="wall", n=None):              # upright boards from a to b, each (x, z)
        long = math.hypot(b[0] - a[0], b[1] - a[1])
        n = n or max(2, round(long / 0.24))
        for i in range(n):
            f = (i + 0.5) / n
            x, z = a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f
            k.beam(G(x, y0, z), G(x + k.j(0.012), y1 + k.j(0.015), z), long / n - 0.008, 0.05, mat, face=face, segs=1, bow=0.004)

    boards((-LONG, -DEEP), (LONG, -DEEP), FLOOR, EAVE, G(0, 0, -1))
    boards((-LONG, -DEEP), (-LONG, DEEP), FLOOR, EAVE, G(-1, 0, 0))
    boards((LONG, -DEEP), (LONG, DEEP), FLOOR, EAVE, G(1, 0, 0))
    boards((-0.52, DEEP), (LONG, DEEP), FLOOR, COUNTER, G(0, 0, 1))  # under the counter
    for sx in (-LONG, LONG):
        for z in (-DEEP, DEEP):
            k.beam(G(sx, FLOOR - 0.06, z), G(sx + k.j(0.02), EAVE + 0.03, z), 0.12, 0.12, "trim", face=G(0, 0, 1), segs=1)
    k.beam(G(-0.52, FLOOR, DEEP + 0.01), G(-0.52, EAVE, DEEP + 0.01), 0.1, 0.1, "trim", face=G(0, 0, 1), segs=1)
    boards((-1.38, DEEP + 0.02), (-0.58, DEEP + 0.02), FLOOR + 0.03, 1.72, G(0, 0, 1), "coral", 4)   # the door
    for y in (0.72, 1.46):
        k.beam(G(-1.36, y, DEEP + 0.06), G(-0.6, y + k.j(0.03), DEEP + 0.06), 0.11, 0.03, "coral", face=G(0, 0, 1), segs=1)
    k.tube([G(-0.7, 1.08, DEEP + 0.05), G(-0.7, 1.08, DEEP + 0.13)], 0.04, "iron", sides=6)
    k.beam(G(-LONG, 1.8, DEEP + 0.02), G(-0.5, 1.8, DEEP + 0.02), 0.16, 0.07, "trim", face=G(0, 0, 1), segs=1)
    k.beam(G(-1.35, 0.2, DEEP + 0.3), G(-0.62, 0.2, DEEP + 0.3), 0.26, 0.05, "tan", face=G(0, 1, 0), segs=1)               # a step
    k.beam(G(-0.62, COUNTER, DEEP + 0.13), G(LONG + 0.1, COUNTER + k.j(0.02), DEEP + 0.13), 0.42, 0.06, "tan", face=G(0, 1, 0), segs=2, bow=0.004)
    for y, z in ((1.16, -0.34), (1.48, -0.42)):                       # two shelves along the back
        k.beam(G(-0.5, y, z), G(LONG - 0.03, y + k.j(0.02), z), 0.34, 0.04, "tan", face=G(0, 1, 0), segs=1, bow=0.004)
    # the roof: a barrel of thin boards, with its two ends filled in
    arc = lambda f, out=0.0: ((DEEP + 0.16 + out) * math.sin((f - 0.5) * math.pi * 0.98), EAVE - 0.02 + (0.46 + out) * math.cos((f - 0.5) * math.pi * 0.98))
    N = 9
    for i in range(N):
        (z0, y0), (z1, y1) = arc(i / N), arc((i + 1) / N)
        n = G(0, z1 - z0, -(y1 - y0)).normalized()
        c = ((z0 + z1) / 2, (y0 + y1) / 2)
        k.beam(G(-LONG - 0.2 + k.j(0.04), c[1], c[0]), G(LONG + 0.2 + k.j(0.04), c[1], c[0]), math.hypot(z1 - z0, y1 - y0) + 0.03, 0.045, "mustard" if i % 2 else "cream", face=n, segs=2, bow=0.004)
    for sx in (-1, 1):
        pts = [G(sx * LONG, arc(i / 8)[1] - 0.02, arc(i / 8)[0] * 0.86) for i in range(9)]
        k.poly(pts, "coral", thick=0.04, towards=G(sx, 0, 0))
    # the awning over the counter, in stripes, with a scalloped edge
    for i in range(8):
        x0, x1 = -0.5 + i * 0.25, -0.25 + i * 0.25
        mat = "red_dot" if i % 2 else "cream_dot"
        a = [G(x0, EAVE - 0.04, DEEP + 0.1), G(x1, EAVE - 0.04, DEEP + 0.1), G(x1, EAVE - 0.2, DEEP + 0.74), G(x0, EAVE - 0.2, DEEP + 0.74)]
        k.poly(a, mat, thick=0.012, towards=G(0, 1, 0.2), edge="cream_dot")
        k.poly([G(x0, EAVE - 0.2, DEEP + 0.74), G(x1, EAVE - 0.2, DEEP + 0.74), G(x1 - 0.04, EAVE - 0.3, DEEP + 0.75), G((x0 + x1) / 2, EAVE - 0.33, DEEP + 0.75), G(x0 + 0.04, EAVE - 0.3, DEEP + 0.75)],
               mat, thick=0.012, towards=G(0, 0, 1), edge="cream_dot")
    for x in (-0.48, 1.46):
        k.tube([G(x, EAVE - 0.24, DEEP + 0.7), G(x, 1.3, DEEP + 0.04)], 0.018, "iron", sides=4)
    k.jar(G(-0.52, EAVE - 0.2, DEEP + 0.62), 0.13)
    k.jar(G(LONG + 0.12, EAVE - 0.04, DEEP + 0.06), 0.13)
    # a stovepipe, and what wouldn't fit inside
    k.tube([G(1.0, EAVE + 0.35, -0.3), G(1.0, EAVE + 0.75, -0.3), G(1.06, EAVE + 0.85, -0.3)], 0.07, "iron", sides=8)
    k.tube([G(1.06, EAVE + 0.9, -0.3), G(1.06, EAVE + 0.98, -0.3)], [0.15, 0.02], "iron", sides=8)
    k.tube([G(LONG + 0.06, 0.98, -0.25), G(LONG + 0.18, 0.98, -0.25)], 0.2, "tin", sides=12)                               # a frying pan on its nail
    k.tube([G(LONG + 0.1, 1.17, -0.25), G(LONG + 0.1, 1.5, -0.25)], 0.025, "iron", sides=5)
    k.coil(G(LONG + 0.45, FLOOR + 0.1, 0), 0.2)
    # jars and pots on the shelves
    for x, y, z, r, h, mat in ((-0.36, 1.18, -0.36, 0.07, 0.2, "teal"), (-0.18, 1.18, -0.34, 0.06, 0.15, "glow"), (1.3, 1.18, -0.36, 0.08, 0.22, "cork"),
                               (-0.36, 1.5, -0.42, 0.09, 0.12, "red_dot"), (1.3, 1.5, -0.42, 0.06, 0.18, "glass"), (1.14, 1.18, -0.38, 0.05, 0.13, "red_dot")):
        k.tube([G(x, y, z), G(x, y + h * 0.7, z), G(x, y + h, z)], [r, r * 1.08, r * 0.6], mat, sides=8, cap="cork")
    patch(k, G(LONG + 0.03, 1.45, 0.25), G(1, 0, 0), G(0, 0.1, 1), 0.36, 0.3, "cloth")
    k.bend(0, lambda q: (q.x + 0.05 * crook * (q.z - 0.5), q.y, q.z + 0.018 * crook * q.x))       # it has leaned a little for years
    return k


# --- To wear ------------------------------------------------------------------------------------------------------------------------------

def tea_cosy(seed=61, crook=1.0):
    """Knitted in stripes, with a hole each side for the spout and the handle: his ears come out of those."""
    k = Kit(seed, crook)
    at = [(4.10, 1.04), (4.18, 1.14), (4.45, 1.14), (4.75, 1.03), (5.02, 0.78), (5.2, 0.46), (5.28, 0.14)]
    stripes = ["coral", "coral", "cream", "cream", "teal", "teal", "cream", "cream"]
    loft(k, [round_(y, r, 32, frill=0.022) for y, r in at], stripes)
    loft(k, [round_(4.10, 1.04, 32, frill=0.022), round_(4.2, 0.9, 32)], "coral", inside=True)
    k.tube(ring_line(G(0, 4.14, 0), G(1, 0, 0), G(0, 0, 1), 1.1, 24), 0.075, "mustard", sides=6, caps=False)
    ball(k, G(0.04, 5.42, 0), 0.25, "mustard")
    for i in range(14):                                              # the pompom's loose ends
        a, up = math.tau * i / 14, 0.9 * math.sin(i * 2.4)
        d = G(math.cos(a), up, math.sin(a)).normalized()
        k.tube([G(0.04, 5.42, 0) + d * 0.2, G(0.04, 5.42, 0) + d * 0.34], [0.05, 0.02], "mustard", sides=4)
    k.bend(0, lambda q: (q.x + 0.10 * max(0, q.z - 4.2), q.y, q.z))
    return k


def saucepan(seed=62, crook=1.0):
    k = Kit(seed, crook)
    loft(k, [round_(4.18, 1.08), round_(4.26, 1.08), round_(4.28, 1.0), round_(5.0, 0.94), round_(5.08, 0.86)], "tin")
    loft(k, [round_(4.18, 1.08), round_(4.3, 0.9)], "iron", inside=True)
    lid(k, 5.08, 0.86, "iron")
    k.tube([G(0.62, 4.62, 0.68), G(0.92, 4.7, 1.0), G(1.55, 4.86, 1.68)], [0.07, 0.085, 0.11], "brown", sides=8)
    k.tube([G(0.58, 4.61, 0.64), G(0.84, 4.68, 0.92)], 0.12, "iron", sides=8)
    k.bend(0, lambda q: (q.x, q.y, q.z + 0.10 * q.x))
    return k


def duck_hat(seed=63, crook=1.0):
    k = Kit(seed, crook)
    loft(k, [round_(4.24, 0.9, 20), round_(4.2, 1.52, 20), round_(4.27, 1.54, 20), round_(4.32, 0.98, 20), round_(4.66, 0.92, 20), round_(4.7, 0.84, 20)], "tan")
    lid(k, 4.7, 0.84, "tan", 20)
    loft(k, [round_(4.33, 1.0, 20), round_(4.5, 0.975, 20)], "teal")
    y = 4.68                                                         # and the duck, who is not for sale
    body = [(-0.62, 0.03, 0.42), (-0.5, 0.12, 0.34), (-0.2, 0.32, 0.27), (0.15, 0.36, 0.28), (0.4, 0.24, 0.34), (0.5, 0.05, 0.38)]
    loft(k, [[G(math.cos(math.tau * i / 10) * r, y + up + math.sin(math.tau * i / 10) * r * 0.78, z) for i in range(10)] for z, r, up in body], "mustard")
    for sx in (-1, 1):
        loft(k, [[G(sx * (0.3 + 0.06 * math.cos(math.tau * i / 6)) , y + 0.33 + math.sin(math.tau * i / 6) * r, z) for i in range(6)] for z, r in ((-0.42, 0.02), (-0.2, 0.15), (0.12, 0.17), (0.24, 0.05))], "cream")
    ball(k, G(0, y + 0.78, 0.34), 0.25, "mustard")
    loft(k, [[G(math.cos(math.tau * i / 6) * w, y + 0.74 + math.sin(math.tau * i / 6) * h, z) for i in range(6)] for z, w, h in ((0.52, 0.12, 0.07), (0.68, 0.13, 0.04), (0.78, 0.08, 0.02))], "coral")
    for sx in (-1, 1):
        ball(k, G(sx * 0.15, y + 0.87, 0.5), 0.045, "ink", sides=6)
    k.bend(0, lambda q: (q.x, q.y, q.z - 0.05 * q.x))
    return k


def magnificent_hat(seed=64, crook=1.0):
    k = Kit(seed, crook)
    curl = lambda i, r: 0.22 * abs(math.sin(math.tau * i / 24)) ** 2 * (r - 0.95)      # the brim sweeps up at the sides
    brim = lambda y, r: [p + UP * curl(i, r) * 1.6 for i, p in enumerate(round_(y, r, 24))]
    loft(k, [brim(4.2, 0.92), brim(4.2, 1.7), brim(4.28, 1.74), brim(4.3, 1.0)], "red")
    k.tube([p for p in brim(4.25, 1.73)] + [brim(4.25, 1.73)[0]], 0.05, "glow", sides=6, caps=False)
    tall = [(4.28, 0.99), (4.6, 0.93), (5.2, 0.9), (5.8, 0.98), (6.25, 1.12)]
    loft(k, [round_(y, r, 24) for y, r in tall], "red")
    lid(k, 6.25, 1.12, "red", 24)
    k.tube(ring_line(G(0, 6.25, 0), G(1, 0, 0), G(0, 0, 1), 1.12, 24), 0.05, "glow", sides=6, caps=False)
    loft(k, [round_(4.32, 1.03, 24), round_(4.72, 0.96, 24)], "teal")
    q = lambda s: [G(x * s, 4.52 + y * s, 1.03) for x, y in ((-0.27, -0.21), (0.27, -0.21), (0.27, 0.21), (-0.27, 0.21))]
    k.poly(q(1.0), "glow", thick=0.05, towards=G(0, 0, 1), edge="glow")
    k.poly([p + G(0, 0, 0.012) for p in q(0.55)], "teal", towards=G(0, 0, 1))
    for i, (mat, lean, long) in enumerate((("cream_dot", 0.55, 1.75), ("coral", 0.85, 1.5), ("teal", 0.25, 1.35))):          # three great feathers
        foot = G(0.86, 4.55, 0.35 - i * 0.22)
        way = G(lean, 1.0, -0.35 - 0.15 * i).normalized()
        side = G(way.x and 1.0, -way.x / way.z, 0).normalized()          # broad side to the front, curling over at the tip
        for sx in (-1, 1):
            line = [(0.0, 0.03), (0.2, 0.17), (0.5, 0.25), (0.8, 0.2), (1.0, 0.02)]
            at = lambda f, w: foot + way * long * f + side * (sx * w + 0.45 * f * f) + G(0, 0, -0.05 * abs(w))
            for (f0, w0), (f1, w1) in zip(line, line[1:]):
                k.poly([at(f0, 0), at(f0, w0), at(f1, w1), at(f1, 0)], mat, thick=0.03, towards=G(0, 0, 1), edge=mat)
    ball(k, G(0.88, 4.56, 0.24), 0.14, "glow")
    k.bend(0, lambda q: (q.x + 0.07 * max(0, q.z - 4.3) ** 1.4, q.y, q.z))
    return k


def bow_tie(seed=65, crook=1.0):
    """Made for a horse."""
    k = Kit(seed, crook)
    k.tube([G(math.sin(math.tau * i / 16) * 0.68, 2.78, 0.1 + math.cos(math.tau * i / 16) * 0.56) for i in range(17)], 0.05, "coral", sides=5, caps=False)
    for sx in (-1, 1):
        rings = []
        for t, h, d in ((0.06, 0.12, 0.10), (0.35, 0.30, 0.17), (0.75, 0.47, 0.19), (1.12, 0.56, 0.13), (1.18, 0.55, 0.05)):
            rings.append([G(sx * t, 2.66 + math.sin(math.tau * i / 12) * h, 0.86 + math.cos(math.tau * i / 12) * d - 0.1 * t) for i in range(12)])
        loft(k, rings, "coral")
        k.poly(rings[-1], "red", towards=G(sx, 0, 0))
        for t, y in ((0.42, 0.12), (0.5, -0.16), (0.82, 0.3), (0.84, -0.02), (0.88, -0.33), (1.08, 0.14), (1.06, -0.2)):     # spots
            c = G(sx * t, 2.66 + y, 0.86 + 0.20 - 0.1 * t - 0.28 * max(0, abs(y) - 0.1) ** 1.2 - (0.05 if t > 1 else 0.0))
            k.poly([c + G(math.cos(a) * 0.07, math.sin(a) * 0.07, 0) for a in [math.tau * i / 8 for i in range(8)]], "cream_dot", thick=0.02, towards=G(0, 0, 1), edge="cream_dot")
    ball(k, G(0, 2.66, 0.93), 0.17, "red", 1.1)
    return k


# --- To eat ---------------------------------------------------------------------------------------------------------------------------------

def ice_lolly(seed=66, crook=1.0):
    k = Kit(seed, crook)
    k.beam(G(0, 0, 0), G(0, 0.4, 0), 0.07, 0.03, "tan", face=G(0, 0, 1), segs=1, bow=0)
    at = [(0.3, 0.14), (0.34, 0.16), (0.72, 0.15), (0.84, 0.10), (0.88, 0.03)]
    loft(k, [[G(math.cos(math.tau * i / 10) * r, y, math.sin(math.tau * i / 10) * r * 0.55) for i in range(10)] for y, r in at], ["coral"] * 5 + ["mustard"] * 5)
    k.poly([G(math.cos(math.tau * i / 10) * 0.14, 0.3, math.sin(math.tau * i / 10) * 0.077) for i in range(10)], "coral", towards=G(0, -1, 0))
    return k


def ice_cream(seed=67, crook=1.0):
    k = Kit(seed, crook)
    k.tube([G(0, 0, 0), G(0, 0.45, 0)], [0.015, 0.17], "cork", sides=10, cap="cork")
    ball(k, G(0, 0.56, 0), 0.21, "cream_dot")
    ball(k, G(0.03, 0.8, 0.02), 0.06, "red_dot", sides=8)
    return k


# --- Gear (THE-384, docs/recipes/gear.md) ---------------------------------------------------------------------------------------------
# Things to bonk with are made where his right hand is in the model's rest pose (arms out: x -1.6, up 2.58). `LONG_WAY` is the rest-pose
# direction that comes out as up and forward once his arm is down (worked out from hand.R in pip_idle: scratch/gear/pose.gd).

GRIP = V((-1.6, 2.58, -0.03))                                             # as x, up, towards you
LONG_WAY = V((0.165, 0.534, 0.829)).normalized()
ACROSS = V((0, 1, 0)).cross(LONG_WAY).normalized()
THICK = LONG_WAY.cross(ACROSS).normalized()


def held(z, up=0.0, x=0.0):
    """`z` along the thing, `up` through its thickness, `x` across it."""
    p = GRIP + LONG_WAY * z + THICK * up + ACROSS * x
    return G(p.x, p.y, p.z)


def across():
    """The way across it, for a face or a flat side."""
    return G(ACROSS.x, ACROSS.y, ACROSS.z)


def thick():
    return G(THICK.x, THICK.y, THICK.z)


def wet_fish(seed=71, crook=1.0):
    k = Kit(seed, crook)
    at = [(-0.35, 0.02, 0.3), (-0.15, 0.07, 0.1), (0.25, 0.09, 0.14), (0.75, 0.2, 0.36), (1.25, 0.21, 0.4), (1.7, 0.14, 0.28), (1.9, 0.03, 0.08)]
    lift = lambda z: 0.0
    loft(k, [[held(z, lift(z) + math.sin(math.tau * i / 10) * h, math.cos(math.tau * i / 10) * w) for i in range(10)] for z, w, h in at], "teal")
    for sy in (-1, 1):                                                       # the tail, and a fin
        k.poly([held(-0.3, lift(-0.3)), held(-0.75, sy * 0.45), held(-0.55, sy * 0.04)], "coral", thick=0.05, towards=across())
    k.poly([held(0.7, 0.5), held(1.05, 0.82), held(1.35, 0.66)], "coral", thick=0.04, towards=across())
    for sx in (-1, 1):
        ball(k, held(1.58, 0.47, sx * 0.15), 0.09, "cream", sides=8)
        ball(k, held(1.6, 0.48, sx * 0.22), 0.045, "ink", sides=6)
    return k


def frying_pan(seed=72, crook=1.0):
    k = Kit(seed, crook)
    k.tube([held(-0.3, -0.04), held(0.75, 0.16)], [0.11, 0.09], "brown", sides=8)
    k.tube([held(0.7, 0.15), held(0.98, 0.2)], 0.07, "iron", sides=6)
    ring = lambda up, r: [held(1.6 + math.cos(math.tau * i / 16) * r, 0.3 + up + math.cos(math.tau * i / 16) * r * 0.2, math.sin(math.tau * i / 16) * r) for i in range(16)]
    loft(k, [ring(-0.09, 0.56), ring(0.11, 0.68)], "iron")
    loft(k, [ring(0.11, 0.68), ring(0.0, 0.52)], "tin", inside=True)
    k.poly(ring(0.0, 0.52), "iron", towards=thick())
    k.poly(ring(-0.09, 0.56), "iron", towards=-thick())
    return k


def wooden_sword(seed=73, crook=1.0):
    k = Kit(seed, crook)
    k.tube([held(-0.45, -0.1), held(0.2, 0.04)], 0.1, "brown", sides=8)
    ball(k, held(-0.52, -0.11), 0.15, "mustard", sides=8)
    k.beam(held(0.24, 0.05, -0.5), held(0.24, 0.05, 0.5), 0.14, 0.14, "mustard", face=thick(), segs=1, bow=0)
    k.beam(held(0.28, 0.06), held(2.0, 0.44), 0.3, 0.09, "tan", face=across(), segs=2, bow=0.004, taper=0.02)
    k.poly([held(1.99, 0.29), held(2.38, 0.53), held(1.99, 0.59)], "tan", thick=0.08, towards=across())
    return k


def stop_sign(seed=79, crook=1.0):
    """The toll keeper's, from the crate in the hollow on the Strand road (strand_road.gd). Not for sale."""
    k = Kit(seed, crook)
    k.tube([held(-0.5, -0.1), held(1.35, 0.3)], 0.08, "cream", sides=8)
    at = lambda z, up, x: held(1.95 + z, 0.42 + 0.2 * z + up, x)
    ring = lambda r, up, n=14: [at(math.cos(math.tau * i / n) * r, up, math.sin(math.tau * i / n) * r) for i in range(n)]
    k.poly(ring(0.72, 0.0), "cream", thick=0.1, towards=thick())
    for side in (-1, 1):                                                    # red on both faces, with a bar across
        k.poly(ring(0.62, 0.06 * side), "red", thick=0.04, towards=thick() * side)
        k.beam(at(0, 0.1 * side, -0.42), at(0, 0.1 * side, 0.42), 0.2, 0.04, "cream", face=thick() * side, segs=1, bow=0)
    return k


def muffler(seed=74, crook=1.0):
    k = Kit(seed, crook)
    for i, mat in enumerate(("green", "mustard", "green")):                  # three turns of it
        y = 2.56 + 0.16 * i
        k.tube([G(math.sin(math.tau * a / 16) * 0.72, y + k.j(0.03), 0.08 + math.cos(math.tau * a / 16) * 0.62) for a in range(17)], 0.13, mat, sides=6, caps=False)
    for x, long in ((0.28, 1.0), (0.55, 0.75)):                             # and the two ends
        for n in range(4):
            a, b = n / 4, (n + 1) / 4
            k.beam(G(x + 0.14 * a, 2.62 - long * a, 0.72 + 0.16 * a), G(x + 0.14 * b, 2.62 - long * b, 0.72 + 0.16 * b), 0.3, 0.09, "mustard" if n % 2 else "green", face=G(0, 0, 1), segs=1, bow=0)
    return k


def colander(seed=75, crook=1.0):
    k = Kit(seed, crook)
    at = [(4.2, 1.2), (4.3, 1.2), (4.32, 1.02), (4.65, 0.98), (4.95, 0.76), (5.12, 0.4)]
    loft(k, [round_(y, r, 18) for y, r in at], "tin")
    lid(k, 5.12, 0.4, "tin", 18)
    loft(k, [round_(4.2, 1.2, 18), round_(4.34, 0.94, 18)], "iron", inside=True)
    for y, r, n in ((4.55, 1.0, 12), (4.85, 0.85, 9)):                        # the holes
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            ball(k, G(math.sin(a) * r, y, math.cos(a) * r), 0.075, "ink", sides=6)
    for sx in (-1, 1):
        k.tube([G(sx * 1.0, 4.5, 0.3), G(sx * 1.34, 4.6, 0.15), G(sx * 1.34, 4.6, -0.15), G(sx * 1.0, 4.5, -0.3)], 0.06, "tin", sides=5)
    k.bend(0, lambda q: (q.x, q.y, q.z + 0.07 * q.x))
    return k


def coal_scuttle(seed=76, crook=1.0):
    k = Kit(seed, crook)
    at = [(4.12, 1.2), (4.24, 1.2), (4.3, 1.04), (4.9, 1.0), (5.45, 1.1), (5.52, 1.12)]
    loft(k, [round_(y, r, 16) for y, r in at], "iron")
    loft(k, [round_(4.12, 1.2, 16), round_(4.34, 0.94, 16)], "iron", inside=True)
    lid(k, 5.52, 1.12, "tin", 16)
    for y, r in ((4.45, 1.05), (5.3, 1.09)):
        k.tube(ring_line(G(0, y, 0), G(1, 0, 0), G(0, 0, 1), r, 16), 0.055, "rust", sides=5, caps=False)
    k.tube([G(math.cos(math.pi * i / 8) * 1.06, 4.95 + math.sin(math.pi * i / 8) * 1.05, 0) for i in range(9)], 0.05, "brown", sides=5)
    k.bend(0, lambda q: (q.x, q.y, q.z - 0.08 * q.x))
    return k


def nose_peg(seed=77, crook=1.0):
    """Only for the shelf: a clothes peg, standing up."""
    k = Kit(seed, crook)
    for sx in (-1, 1):
        k.beam(G(sx * 0.2, 0, 0), G(sx * 0.07, 1.1, 0), 0.2, 0.18, "tan", face=G(0, 0, 1), segs=1, bow=0)
    k.tube(ring_line(G(0, 0.62, 0), G(1, 0, 0), UP, 0.2, 12), 0.05, "iron", sides=5, caps=False)
    return k


def swim_goggles(seed=78, crook=1.0):
    k = Kit(seed, crook)
    for sx in (-1, 1):
        k.tube(ring_line(G(sx * 0.42, 0.34, 0), G(1, 0, 0), UP, 0.3, 14), 0.09, "coral", sides=6, caps=False)
        k.poly(ring_line(G(sx * 0.42, 0.34, 0), G(1, 0, 0), UP, 0.27, 14)[:-1], "glass", towards=G(0, 0, 1))
    k.tube([G(-0.14, 0.36, 0.05), G(0, 0.44, 0.08), G(0.14, 0.36, 0.05)], 0.05, "coral", sides=5)
    k.tube([G(-0.7, 0.34, 0), G(-0.62, 0.34, -0.7), G(0.62, 0.34, -0.7), G(0.7, 0.34, 0)], 0.05, "iron", sides=4)
    return k


# --- The two stalls, in metres, the front towards you --------------------------------------------------------------------------------

def stall(seed, skin, stripes, crook=1.0):
    k = Kit(seed, crook, skin)
    for x in (-1.3, 1.3):
        for z in (-0.6, 0.45):
            k.beam(G(x, 0, z), G(x + k.j(0.03), 2.0 if z < 0 else 1.85, z), 0.12, 0.12, "trim", face=G(0, 0, 1), segs=2)
    for i in range(11):                                                        # the back wall
        x = -1.25 + i * 0.25
        k.beam(G(x, 0.05, -0.62), G(x + k.j(0.015), 1.75 + k.j(0.05), -0.62), 0.242, 0.05, "wall", face=G(0, 0, 1), segs=1, bow=0.004)
    for i in range(11):                                                        # the counter's front and top
        x = -1.25 + i * 0.25
        k.beam(G(x, 0.05, 0.45), G(x + k.j(0.012), 0.82, 0.45), 0.242, 0.05, "wall", face=G(0, 0, 1), segs=1, bow=0.004)
    k.beam(G(-1.45, 0.88, 0.45), G(1.45, 0.88 + k.j(0.02), 0.45), 0.5, 0.08, "tan", face=G(0, 1, 0), segs=2, bow=0.004)
    k.beam(G(-1.25, 1.32, -0.5), G(1.25, 1.32 + k.j(0.02), -0.5), 0.3, 0.05, "tan", face=G(0, 1, 0), segs=1, bow=0.004)
    for i in range(10):                                                        # the awning
        x0, x1 = -1.5 + i * 0.3, -1.2 + i * 0.3
        mat = stripes[i % 2]
        k.poly([G(x0, 2.14, -0.75), G(x1, 2.14, -0.75), G(x1, 1.9, 0.75), G(x0, 1.9, 0.75)], mat, thick=0.02, towards=G(0, 1, 0.2), edge=mat)
        k.poly([G(x0, 1.9, 0.75), G(x1, 1.9, 0.75), G(x1 - 0.05, 1.78, 0.76), G((x0 + x1) / 2, 1.74, 0.76), G(x0 + 0.05, 1.78, 0.76)],
               mat, thick=0.012, towards=G(0, 0, 1), edge=mat)
    k.beam(G(-1.1, 2.36, 0.2), G(1.1, 2.36 + k.j(0.03), 0.2), 0.34, 0.07, "cream", face=G(0, 0, 1), segs=2)        # the board for the name
    for x in (-0.9, 0.9):
        k.beam(G(x, 2.0, 0.18), G(x, 2.3, 0.18), 0.07, 0.07, "trim", face=G(0, 0, 1), segs=1)
    return k


def bonk_stall(seed=81, crook=1.0):
    k = stall(seed, {"wall": ["brown", "brown", "tan"], "trim": "grey"}, ("red_dot", "cream"), crook)
    k.tube([G(1.65, 0, 0.15), G(1.65, 0.7, 0.15)], [0.24, 0.28], "brown", sides=10, cap="cork")      # a barrel of things nobody has chosen yet
    for dx, dz, tip in ((-0.1, 0.02, "tin"), (0.06, -0.08, "tan"), (0.1, 0.1, "mustard")):
        k.tube([G(1.65 + dx, 0.6, 0.15 + dz), G(1.65 + dx * 2.6, 1.35, 0.15 + dz * 2.0)], 0.035, "brown", sides=5)
        ball(k, G(1.65 + dx * 2.7, 1.42, 0.15 + dz * 2.1), 0.09, tip, sides=8)
    return k


def outfit_stall(seed=82, crook=1.0):
    k = stall(seed, {"wall": ["teal", "teal", "green"], "trim": "cream"}, ("cream_dot", "teal"), crook)
    k.tube([G(1.7, 0, 0.15), G(1.7, 1.55, 0.15)], 0.045, "brown", sides=6)                            # a coat stand
    for a in (0.4, 2.5, 4.6):
        k.tube([G(1.7, 0.1, 0.15), G(1.7 + math.cos(a) * 0.28, 0, 0.15 + math.sin(a) * 0.28)], 0.035, "brown", sides=5)
        k.tube([G(1.7, 1.4, 0.15), G(1.7 + math.cos(a) * 0.24, 1.55, 0.15 + math.sin(a) * 0.24)], 0.025, "brown", sides=5)
    loft(k, [[G(1.7 + math.cos(math.tau * i / 10) * r, y, 0.15 + math.sin(math.tau * i / 10) * r * 0.6) for i in range(10)] for y, r in ((0.5, 0.3), (1.0, 0.22), (1.3, 0.2), (1.42, 0.08))], "coral")
    return k


# --- Found along the Strand road, not sold (THE-436) ---------------------------------------------------------------------------------------

def toadstool_cap(seed=91, crook=1.0):
    k = Kit(seed, crook)
    loft(k, [round_(4.2, 1.6, 24), round_(4.5, 1.5, 24), round_(4.9, 1.1, 24), round_(5.15, 0.6, 24), round_(5.24, 0.05, 24)], "red")
    loft(k, [round_(4.2, 1.6, 24), round_(4.34, 0.9, 24)], "cream", inside=True)
    for i in range(10):
        a, r = i * 2.4, 0.3 + 1.05 * ((i * 0.37) % 1.0)
        ball(k, G(math.sin(a) * r, 5.22 - 0.42 * (r / 1.3) ** 2, math.cos(a) * r), 0.13, "cream_dot", 0.6, sides=8)
    k.bend(0, lambda q: (q.x, q.y, q.z + 0.09 * q.x))
    return k


def paper_boat(seed=92, crook=1.0):
    """His head is 0.9 round at the brim and 4.8 at the top: the boat goes outside all of it and has a deck above it."""
    k = Kit(seed, crook)
    rim = [G(-1.85, 5.15, 0), G(-0.85, 4.92, 0.95), G(0.85, 4.92, 0.95), G(1.85, 5.15, 0), G(0.85, 4.92, -0.95), G(-0.85, 4.92, -0.95)]
    foot = [G(-1.15, 4.22, 0), G(-0.75, 4.22, 1.05), G(0.75, 4.22, 1.05), G(1.15, 4.22, 0), G(0.75, 4.22, -1.05), G(-0.75, 4.22, -1.05)]
    loft(k, [foot, rim], "cream")
    loft(k, [foot, rim], "cream", inside=True)
    k.poly([G(p.x * 0.96, 4.9, -p.y * 0.96) for p in rim], "cream_dot", towards=G(0, 1, 0))
    for z in (0.02, -0.02):
        k.poly([G(-0.75, 4.9, z), G(0.75, 4.9, z), G(0.0, 6.1, z)], "cream_dot", towards=G(0, 0, 1 if z > 0 else -1))
    return k


def bird_nest(seed=93, crook=1.0):
    """It sits on top of his head, with a floor, so none of him comes up through the middle."""
    k = Kit(seed, crook)
    for i in range(7):
        y, r = 4.44 + i * 0.08, 0.96 + 0.12 * math.sin(i * 1.9) + i * 0.035
        k.tube([p + UP * k.j(0.08) for p in round_(y, r, 14, frill=0.07)] , 0.085, "tan" if i % 3 else "brown", sides=4, caps=False)
    lid(k, 4.86, 1.04, "brown", 14)
    for x, z, mat in ((-0.32, 0.12, "teal"), (0.3, 0.24, "cream"), (0.02, -0.3, "teal")):
        ball(k, G(x, 5.14, z), 0.27, mat, 1.35, sides=9)
    return k


def flower_crown(seed=94, crook=1.0):
    k = Kit(seed, crook)
    k.tube(round_(4.3, 1.08, 20) + round_(4.3, 1.08, 20)[:1], 0.08, "leaf", sides=5, caps=False)
    for i in range(11):
        a = math.tau * i / 11
        c = G(math.sin(a) * 1.12, 4.38 + 0.06 * math.sin(i * 2.0), math.cos(a) * 1.12)
        mat = ("cream_dot", "coral", "glow", "red_dot")[i % 4]
        for j in range(5):
            b = math.tau * j / 5
            k.blossom(c + G(math.cos(a) * math.cos(b) * 0.15, math.sin(b) * 0.15, -math.sin(a) * math.cos(b) * 0.15), 0.13, mat)
        k.blossom(c + G(math.sin(a) * 0.1, 0, math.cos(a) * 0.1), 0.09, "glow")
    return k


def lampshade(seed=95, crook=1.0):
    k = Kit(seed, crook)
    loft(k, [round_(4.16, 1.45, 20), round_(5.35, 0.75, 20)], ["mustard"])
    loft(k, [round_(4.16, 1.45, 20), round_(5.35, 0.75, 20)], "mustard", inside=True)
    for y, r in ((4.18, 1.46), (5.33, 0.76)):
        k.tube(round_(y, r, 20) + round_(y, r, 20)[:1], 0.055, "coral", sides=5, caps=False)
    for i in range(20):                                              # the fringe
        p = round_(4.16, 1.46, 20)[i]
        k.tube([p, p - UP * 0.3], [0.045, 0.02], "coral", sides=4)
    k.bend(0, lambda q: (q.x + 0.12 * max(0, q.z - 4.2), q.y, q.z))
    return k


def tin_crown(seed=96, crook=1.0):
    k = Kit(seed, crook)
    low, high = round_(4.22, 0.98, 16), [p + UP * (0.85 if i % 2 == 0 else 0.35) for i, p in enumerate(round_(4.4, 1.06, 16))]
    loft(k, [low, high], "glow")
    loft(k, [low, high], "mustard", inside=True)
    for i in range(0, 16, 2):
        ball(k, high[i], 0.1, "red_dot" if i % 4 == 0 else "teal", sides=6)
    k.bend(0, lambda q: (q.x, q.y, q.z + 0.12 * q.x))
    return k


def wellington(seed=97, crook=1.0):
    """One boot, worn as a hat, toe forward."""
    k = Kit(seed, crook)
    loft(k, [round_(4.16, 0.98, 16), round_(4.9, 0.76, 16), round_(5.6, 0.66, 16), round_(5.9, 0.62, 16)], "green")
    lid(k, 5.9, 0.62, "green")
    k.tube([G(0, 5.55, 0.1), G(0, 5.6, 0.9), G(0, 5.58, 1.45)], [0.58, 0.46, 0.3], "green", sides=10, cap="green")
    k.tube(round_(4.2, 1.01, 16) + round_(4.2, 1.01, 16)[:1], 0.08, "dark", sides=5, caps=False)
    k.bend(0, lambda q: (q.x + 0.16 * max(0, q.z - 4.3), q.y, q.z))
    return k


def captain_cap(seed=98, crook=1.0):
    k = Kit(seed, crook)
    loft(k, [round_(4.2, 1.02, 20), round_(4.55, 1.05, 20)], "ink")
    loft(k, [round_(4.55, 1.05, 20), round_(4.8, 1.4, 20), round_(4.98, 1.15, 20)], "cream")
    lid(k, 4.98, 1.15, "cream", 20)
    peak = [G(x, 4.24 - 0.12 * (z - 0.9), z) for x, z in ((-0.8, 0.7), (-0.6, 1.45), (0.0, 1.65), (0.6, 1.45), (0.8, 0.7))]
    k.poly(peak, "ink", thick=0.06, towards=G(0, 1, 0), edge="ink")
    ball(k, G(0, 4.62, 1.08), 0.17, "glow", sides=8)
    return k


def daisy_chain(seed=99, crook=1.0):
    k = Kit(seed, crook)
    line = lambda i: G(math.sin(math.tau * i / 18) * 0.74, 2.8 - 0.42 * max(0, math.cos(math.tau * i / 18)), 0.1 + math.cos(math.tau * i / 18) * 0.68)
    k.tube([line(i) for i in range(19)], 0.04, "leaf", sides=4, caps=False)
    for i in range(0, 18, 2):
        c = line(i)
        for j in range(6):
            b = math.tau * j / 6
            k.blossom(c + G(math.cos(b) * 0.13, math.sin(b) * 0.13, 0.07), 0.1, "cream_dot")
        k.blossom(c + G(0, 0, 0.15), 0.09, "glow")
    return k


def sausages(seed=100, crook=1.0):
    k = Kit(seed, crook)
    line = lambda f: G(math.sin(math.tau * f) * 0.76, 2.78 - 0.5 * max(0, math.cos(math.tau * f)), 0.1 + math.cos(math.tau * f) * 0.7)
    for i in range(10):
        a, b, c = line((i + 0.08) / 10), line((i + 0.5) / 10), line((i + 0.92) / 10)
        k.tube([a, a.lerp(b, 0.4), b, c.lerp(b, 0.4), c], [0.04, 0.14, 0.16, 0.14, 0.04], "coral", sides=8, caps=False)
    return k


def life_ring(seed=101, crook=1.0):
    k = Kit(seed, crook)
    n = 24
    at = lambda i: G(math.sin(math.tau * i / n) * 0.92, 2.55 - 0.12 * math.cos(math.tau * i / n), 0.1 + math.cos(math.tau * i / n) * 0.82)
    for q in range(8):
        k.tube([at(i) for i in range(q * 3, q * 3 + 4)], 0.22, "red" if q % 2 else "cream", sides=8, caps=False)
    return k


def ruff(seed=102, crook=1.0):
    k = Kit(seed, crook)
    ring = lambda r, y, frill: round_(y, r, 32, z=0.1, frill=frill, squash=0.92)
    a, b = ring(0.62, 2.92, 0.0), [p + UP * (0.16 if i % 2 else -0.16) for i, p in enumerate(ring(1.18, 2.68, 0.05))]
    loft(k, [a, b], "cream")
    loft(k, [a, b], "cream", inside=True)
    return k



# --- Miss Tuffet's, on the Strand (THE-449): made out of whatever the sea leaves ------------------------------------------------------------

def fish_hat(seed=103, crook=1.0):
    """A straw hat with a fish stood in it, nose to the sky. The fish comes off for weddings."""
    k = Kit(seed, crook)
    loft(k, [round_(4.2, 1.45, 20), round_(4.32, 1.02, 20), round_(4.85, 0.82, 20)], "mustard")
    loft(k, [round_(4.2, 1.45, 20), round_(4.32, 1.02, 20)], "mustard", inside=True)
    lid(k, 4.85, 0.82, "mustard", 20)
    k.tube(round_(4.38, 1.03, 20) + round_(4.38, 1.03, 20)[:1], 0.08, "coral", sides=5, caps=False)
    body = [G(0, 4.8, 0), G(0.04, 5.2, 0), G(0.08, 5.65, 0), G(0.02, 6.05, 0), G(-0.1, 6.35, 0)]
    k.tube(body, [0.14, 0.36, 0.42, 0.28, 0.06], "teal", sides=10)
    for s in (-1, 1):
        k.poly([G(0, 4.98, 0), G(s * 0.62, 4.62 + 0.42, 0), G(s * 0.16, 4.86, 0)], "teal", thick=0.06, towards=G(0, 0, 1), edge="teal")
        ball(k, G(0.02, 5.98, s * 0.25), 0.11, "cream", sides=8)
        ball(k, G(0.02, 5.99, s * 0.33), 0.05, "ink", sides=6)
    return k


def sandcastle_hat(seed=104, crook=1.0):
    """Somebody's sandcastle, still in the shape of the bucket, flag and all."""
    k = Kit(seed, crook)
    loft(k, [round_(4.18, 1.12, 20), round_(4.72, 0.98, 20)], "cork")
    loft(k, [round_(4.18, 1.12, 20), round_(4.72, 0.98, 20)], "cork", inside=True)
    lid(k, 4.72, 0.98, "cork", 20)
    for i in range(6):
        a = math.tau * i / 6
        k.tube([G(math.sin(a) * 0.76, 4.7, math.cos(a) * 0.76), G(math.sin(a) * 0.76, 5.05, math.cos(a) * 0.76)], [0.2, 0.17], "cork", sides=8, cap="cork")
    loft(k, [round_(4.72, 0.45, 12), round_(5.45, 0.38, 12)], "cork")
    lid(k, 5.45, 0.38, "cork", 12)
    k.tube([G(0, 5.4, 0), G(0, 6.35, 0)], 0.035, "brown", sides=5)
    k.poly([G(0.02, 6.35, 0), G(0.68, 6.14, 0), G(0.02, 5.93, 0)], "red", thick=0.03, towards=G(0, 0, 1), edge="red")
    return k


def chair_hat(seed=105, crook=1.0):
    """The chair the sea left on Monday. For somebody with a strong neck. His head is 4.8 at the top, so the seat sits above that
    and its legs come down outside it."""
    k = Kit(seed, crook)
    seat = [G(-0.9, 4.85, 0.75), G(0.9, 4.85, 0.75), G(0.9, 4.85, -0.75), G(-0.9, 4.85, -0.75)]
    k.poly(seat, "brown", thick=0.16, towards=G(0, 1, 0), edge="brown")
    for x in (-0.8, 0.8):
        k.beam(G(x, 4.85, 0.66), G(x * 1.35, 4.05, 0.72), 0.14, 0.14, "brown", face=G(0, 0, 1), segs=1)   # front legs
        k.beam(G(x, 4.85, -0.66), G(x * 1.35, 4.05, -0.72), 0.14, 0.14, "brown", face=G(0, 0, 1), segs=1)
        k.beam(G(x, 4.85, -0.66), G(x, 6.35, -0.82), 0.14, 0.14, "brown", face=G(0, 0, 1), segs=2)        # back posts
    for y in (5.65, 6.2):
        k.beam(G(-0.8, y, -0.76), G(0.8, y + k.j(0.04), -0.78), 0.24, 0.08, "tan", face=G(0, 0, 1), segs=1)
    ball(k, G(0, 5.08, 0.05), 0.4, "coral", 0.45, sides=10)                                               # its cushion
    return k


POSY = {f.__name__: f for f in (toadstool_cap, paper_boat, bird_nest, flower_crown, lampshade, tin_crown, wellington, captain_cap,
                               daisy_chain, sausages, life_ring, ruff, fish_hat, sandcastle_hat, chair_hat, cart, tea_cosy, saucepan, duck_hat, magnificent_hat, bow_tie, ice_lolly, ice_cream, wet_fish, frying_pan,
                                wooden_sword, stop_sign, muffler, colander, coal_scuttle, nose_peg, swim_goggles, bonk_stall, outfit_stall)}
