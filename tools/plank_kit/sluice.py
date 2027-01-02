"""The Sluice Works' own buildings: everything here was a machine first, and somebody moved in when it stopped. Brick, copper gone green, rivets, and
pipes from each to the next. Made from looks.py for the colours parts.SLUICE. Metres, z up, fronts face -y.   python3 tools/plank_kit/build.py sluice [model ...]"""
import math
from kit import Kit
from looks import *
from cypress import way, round_window

UP = V((0, 0, 1))


def bricks(k, a, b, z0, z1, out, n=12, mat="@odd1", avoid=()):
    """The few bricks that caught the light: a wall reads as brick from a dozen, and a thousand would be grey."""
    a, b, o = V((*a, 0)), V((*b, 0)), V(out)
    d = (b - a).normalized()
    L = (b - a).length
    for i in range(n):
        x, q = k.r.uniform(.3, L - .5), z0 + .3 * int(k.r.uniform(.5, max(1, (z1 - z0 - .3) / .3)))
        for m in range(k.r.choice((1, 2, 2, 3))):
            p = a + d * (x + .56 * m + .28 * (m % 2)) + UP * (q + .29 * (m % 2)) + o * .015
            if 0 < x + .56 * m < L - .4:
                k.beam(p, p + d * .46, .22, .05, mat if k.r.random() < .6 else "@wall1", face=o, segs=1, bow=0, taper=.03, skip="be")


def hall(k, w, d, z, tall, mat="@wall0", at=(0, 0), fill=None, n=10, plinth=True):
    """A brick box: dark plinth, piers at the corners, bricks."""
    h = room(k, w, d, z, tall, mat, at, 0, fill, damp=plinth)
    c = at
    for a, b, o in (((-w, -d), (w, -d), (0, -1, 0)), ((w, -d), (w, d), (1, 0, 0)), ((w, d), (-w, d), (0, 1, 0)), ((-w, d), (-w, -d), (-1, 0, 0))):
        bricks(k, (a[0] + c[0], a[1] + c[1]), (b[0] + c[0], b[1] + c[1]), z + .4, z + tall, o, n if abs(o[1]) else n // 2)
    for x in (-1, 1):
        for y in (-1, 1):
            k.beam((c[0] + x * w, c[1] + y * d, z - .4), (c[0] + x * w, c[1] + y * d, z + tall), .55, .55, "@wall1", segs=1, bow=0, tide=True)
    if plinth:
        course(k, w, d, z + .15, "@wall1", .5, .16, c)
    return h


def arched(k, c, o, w=1.2, tall=2.2, sill=True):
    """A mill window: an arch of dark brick round many small panes."""
    c, o = V(c), V(o).normalized()
    s = UP.cross(o).normalized()
    pane(k, c, o, w, tall, mat="@shutter")
    t = c + UP * (tall / 2 + .02)
    half_round(k, t, w * .5, "glow", o, d=.05)
    arch_rim(k, t, w * .5 + .12, "@wall1", o, .24, .2, d=.07)
    for x in (-.25, .25):
        k.beam(c + s * w * x - UP * tall / 2 + o * .07, c + s * w * x + UP * (tall / 2 + w * .4) + o * .07, .05, .05, "@shutter", face=o, segs=1, bow=0, skip="bes")
    for x in (-1, 1):
        k.beam(c + s * x * (w * .5 + .12) - UP * tall / 2 + o * .07, c + s * x * (w * .5 + .12) + UP * tall / 2 + o * .07, .24, .2, "@wall1", face=o, segs=1, bow=0, skip="b")
    if sill:
        k.beam(c - s * (w * .5 + .35) - UP * (tall / 2 + .08) + o * .14, c + s * (w * .5 + .35) - UP * (tall / 2 + .08) + o * .14, .2, .32, "trim", face=o, segs=1, bow=0)


def big_door(k, x, y, z, w=1.5, tall=2.5, mat="@door"):
    """A door with an arch over it and iron across it."""
    o = V((0, -1, 0))
    c = V((x, y, z))
    k.poly([c + V((-w / 2, -.06, 0)), c + V((w / 2, -.06, 0)), c + V((w / 2, -.06, tall)), c + V((-w / 2, -.06, tall))], mat, thick=.08)
    half_round(k, c + V((0, 0, tall)), w * .5, "glow", o, d=.05)
    arch_rim(k, c + V((0, 0, tall)), w * .5 + .14, "@wall1", o, .3, .28, d=.1)
    for s in (-1, 1):
        k.beam(c + V((s * (w / 2 + .14), -.1, 0)), c + V((s * (w / 2 + .14), -.1, tall)), .3, .28, "@wall1", segs=1, bow=0)
    k.beam(c + V((0, -.12, 0)), c + V((0, -.12, tall)), .05, .04, "dark", segs=1, bow=0, skip="be")
    for q in (.22, .75):
        k.beam(c + V((-w / 2 + .05, -.13, tall * q)), c + V((w / 2 - .05, -.13, tall * q)), .14, .05, "iron", segs=1, bow=0, skip="b")
    k.tube([c + V((.16, -.12, tall * .48)), c + V((.16, -.26, tall * .48))], .08, "mustard", sides=7)
    k.beam(c + V((-w * .75, -.45, -.12)), c + V((w * .75, -.45, -.12)), .75, .26, "trim", face=UP, segs=1, bow=0)


def rivets(k, at, n, r=.05, mat="mustard"):
    for i in range(n):
        p, o = at(i / n)
        k.tube([p, p + V(o) * .07], [r, r * .6], mat, sides=4)


def band(k, c, z, r, tall=.25, mat="iron", sides=20, n=10):
    k.tube([(c[0], c[1], z - tall / 2), (c[0], c[1], z + tall / 2)], r, mat, sides=sides, caps=False)
    if n:
        rivets(k, lambda f: (V((c[0], c[1], z)) + way(f * TAU) * r * .99, way(f * TAU)), n, .07)


def pipe(k, pts, r=.16, mat="@patch", joints=True, sides=8):
    """Copper, with a brass collar wherever it changes its mind."""
    pts = [V(p) for p in pts]
    k.tube(pts, r, mat, sides=sides)
    if joints:
        for i in range(len(pts)):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            k.tube([pts[i] - d * .1, pts[i] + d * .1], r * 1.4, "mustard", sides=sides)


def tap(k, p, o, r=.3, mat="coral"):
    """A valve wheel."""
    p, o = V(p), V(o).normalized()
    s = (UP.cross(o) if abs(o.z) < .9 else V((1, 0, 0))).normalized()
    u = o.cross(s)
    k.tube([p, p + o * .2], .05, "iron", sides=5)
    q = p + o * .2
    k.tube([q + (s * math.cos(TAU * i / 10) + u * math.sin(TAU * i / 10)) * r for i in range(11)], .05, mat, sides=5, caps=False)
    for i in range(3):
        a = math.pi * i / 3
        v = (s * math.cos(a) + u * math.sin(a)) * r
        k.tube([q - v, q + v], .03, mat, sides=4, caps=False)


def gauge(k, p, o, r=.34):
    """What it is at now. Nobody knows of what."""
    p, o = V(p), V(o).normalized()
    s = UP.cross(o).normalized()
    k.tube([p, p + o * .16], r, "mustard", sides=14)
    k.poly([p + o * .17 + (s * math.cos(TAU * i / 14) + UP * math.sin(TAU * i / 14)) * r * .8 for i in range(14)], "cream_dot", towards=o)
    a = k.r.uniform(.4, 2.6)
    k.beam(p + o * .19, p + o * .19 + (s * math.cos(a) + UP * math.sin(a)) * r * .66, .05, .02, "red_dot", face=o, segs=1, bow=0)


def cog(k, c, r, o=(0, -1, 0), teeth=14, mat="mustard", thick=.22, hole=True):
    """A gear, standing proud of a wall."""
    c, o = V(c), V(o).normalized()
    s = (UP.cross(o) if abs(o.z) < .9 else V((1, 0, 0))).normalized()
    u = o.cross(s)
    at = lambda a, q, d=0.0: c + (s * math.cos(a) + u * math.sin(a)) * q + o * d
    k.tube([at(TAU * i / 20, r * .84, thick * .5) for i in range(21)], r * .11, mat, sides=6, caps=False)
    for i in range(teeth):
        a = TAU * i / teeth
        k.beam(at(a, r * .84, thick * .5), at(a, r * 1.06, thick * .5), r * 3.4 / teeth, thick, mat, face=o, segs=1, bow=0, taper=0, ends=0)
    for i in range(5):
        a = TAU * i / 5
        k.beam(at(a, r * .1, thick * .5), at(a, r * .82, thick * .5), r * .16, thick * .7, mat, face=o, segs=1, bow=0)
    k.tube([c, c + o * (thick + .1)], r * .2, "iron", sides=8)


def stack(k, x, y, z, tall, r=.55, mat="@wall0"):
    """A chimney that means it."""
    k.tube([(x, y, z), (x, y, z + tall * .12)], r * 1.45, "@wall1", sides=10)
    k.tube([(x, y, z + tall * .1), (x, y, z + tall * .5), (x, y, z + tall * .93)], [r * 1.15, r * .95, r * .8], mat, sides=10, caps=False)
    k.tube([(x, y, z + tall * q) for q in (.88, .92, .95, 1.0)], [r * .85, r * 1.15, r * 1.2, r * .95], "@wall1", sides=10, cap="ink")
    for q in (.35, .65):
        k.tube([(x, y, z + tall * q - .1), (x, y, z + tall * q + .1)], r * (1.14 - .3 * q), "iron", sides=10, caps=False)
    k.smoke = getattr(k, "smoke", []) + [(x, y, z + tall)]


def round_brick(k, c, prof, mat="@wall0", sides=22, n=26):
    """Brick, thrown like a pot. prof: (height, radius) up it."""
    at = lambda a, i: V((c[0], c[1], prof[i][0])) + way(a) * prof[i][1]
    m = k.row(mat) + "_up"
    lo, hi = prof[0][0], prof[-1][0]
    for i in range(sides):
        a, b = TAU * i / sides, TAU * (i + 1) / sides
        quadgrid(k, lambda f, g: at(a + (b - a) * f, round(g * (len(prof) - 1))), 1, len(prof) - 1, m, way((a + b) / 2) + V((0, 0, .01)), lambda f, g: (.02 + .9 * (prof[round(g * (len(prof) - 1))][0] - lo) / (hi - lo), .1 + .8 * abs((i + f) / 4 % 2 - 1)))
    def R(q):
        for (q0, r0), (q1, r1) in zip(prof, prof[1:]):
            if q0 <= q <= q1:
                return r0 + (r1 - r0) * (q - q0) / (q1 - q0)
        return prof[-1][1]
    for i in range(n):
        a, q = k.r.uniform(0, TAU), k.r.uniform(lo + .3, lo + (hi - lo) * .75)
        o = way(a)
        s = UP.cross(o)
        p = V((c[0], c[1], q)) + o * (R(q) + .01)
        k.beam(p - s * .25, p + s * .25, .22, .05, "@wall1" if i % 2 else "@odd1", face=o, segs=1, bow=0, skip="be")
    return lambda a, q, out=0.0: V((c[0], c[1], q)) + way(a) * (R(q) + out)


# --- Where they live

def kiln(k, z, r=2.9, tall=10.5, twin=False):
    """A bottle oven. It held forty thousand bricks, and now it holds a family and a draught."""
    spots = [((-1.7, .2), r * .82, tall * .84), ((2.0, -.1), r * .72, tall)] if twin else [((0, 0), r, tall)]
    for j, (c, r, tall) in enumerate(spots):
        prof = [(-.2, r * 1.04), (z + tall * .12, r * 1.05), (z + tall * .3, r), (z + tall * .46, r * .82), (z + tall * .6, r * .55), (z + tall * .74, r * .36), (z + tall * .9, r * .3), (z + tall * .97, r * .36), (z + tall, r * .34)]
        at = round_brick(k, c, prof)
        k.poly([at(TAU * i / 12, z + tall - .02, -.05) for i in range(12)], "ink", towards=UP)
        for q in (.1, .31, .47, .66, .88):
            band(k, c, z + tall * q, (at(0, z + tall * q) - V((c[0], c[1], z + tall * q))).length + .03, .2, n=8 if q < .5 else 0)
        k.smoke = getattr(k, "smoke", []) + [(c[0], c[1], z + tall)]
        if j == 0:
            f = c[1] - r * 1.05
            k.beam((c[0], f + .5, z - .3), (c[0], f + .5, z + 2.7), 2.2, 1.3, "@wall1", segs=1, bow=0)
            big_door(k, c[0], f - .18, z, 1.35, 1.9)
            half_round(k, (c[0], f + .2, z + 2.6), 1.15, "@wall1", (0, -1, 0), thick=.75, edge="@wall1")
        for a, q, s in ((.85, .2, .46), (-.85, .2, .46), (.35, .4, .4), (-.6, .43, .34), (1.6, .36, .4), (3.1, .2, .5), (-1.9, .3, .4)) if j == 0 else ((.1, .18, .5), (.9, .2, .42), (.2, .38, .4), (1.5, .36, .36), (3.1, .2, .5)):
            round_window(k, at(a, z + tall * q + .2, .0), way(a), s, mat="mustard", hood=False, box=q == .2 and j == 0)
    c, r, tall = spots[-1]
    pipe(k, [(c[0] + r * .9, c[1] - .9, z + 3.4), (c[0] + r + .5, c[1] - 1.1, z + 3.4), (c[0] + r + .5, c[1] - 1.1, .2)], .15)
    tap(k, (c[0] + r + .5, c[1] - 1.25, z + 1.2), (0, -1, 0))
    for x in (-r - .1, -r + .5):                                                           # bricks that never got sold
        for i in range(3):
            k.beam((spots[0][0][0] + x - .3, -2.6, .15 + .26 * i), (spots[0][0][0] + x + .3, -2.6 + .1 * (i % 2), .15 + .26 * i), .26, .24, "@odd1" if i % 2 else "@wall0", segs=1, bow=0)


def boiler(k, z, r=1.95, long=6.4):
    """The boiler off something enormous, on its side, with a door where the fire went in."""
    y0, y1, c = -long / 2, long / 2, z + r + .25
    for y in (y0 + 1.1, y1 - 1.1):
        k.beam((-r * .9, y, .5), (r * .9, y, .5), 1.3, 1.0, "@wall1", segs=1, bow=0)
        k.beam((-r * .75, y, 1.15), (r * .75, y, 1.15), .5, .7, "@wall0", segs=1, bow=0)
    n = 24
    at = lambda a, y, e=0.0: V((math.sin(a) * (r + e), y, c - math.cos(a) * (r + e)))
    ys = [y0, y0 + 1.5, 0, y1 - 1.5, y1]
    for j in range(4):
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n
            e = .035 if j % 2 else 0
            quadgrid(k, lambda f, g: at(a + (b - a) * f, ys[j] + (ys[j + 1] - ys[j]) * g, e), 1, 1, "@roof", at((a + b) / 2, 0) - V((0, 0, c)), lambda f, g: (.1 + .7 * abs(i / n * 2 - 1), .1 + .8 * g))
    for y in ys:
        k.tube([at(TAU * i / n, y, .05) for i in range(n + 1)], .11, "mustard", sides=5, caps=False)
    for y in ys[1:4]:
        for i in range(12):
            k.tube([at(TAU * i / 12, y + .22, .0), at(TAU * i / 12, y + .22, .09)], .055, "mustard", sides=4)
    for s, y in ((-1, y0), (1, y1)):                                                       # its ends, which belly out
        pr = [(r, 0), (r * .8, .34), (r * .45, .55), (0, .62)]
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n
            quadgrid(k, lambda f, g: V((math.sin(a + (b - a) * f) * pr[round(g * 3)][0], y + s * pr[round(g * 3)][1], c - math.cos(a + (b - a) * f) * pr[round(g * 3)][0])), 1, 3, "@wall1", (0, s, 0), lambda f, g: (.2 + .5 * g, .1 + .8 * f))
    f = y0 - .66
    k.tube([(0, f + .2, c - .25), (0, f - .1, c - .25)], 1.12, "iron", sides=18)
    k.poly([(math.cos(TAU * i / 16) * .98, f - .12, c - .25 + math.sin(TAU * i / 16) * .98) for i in range(16)], "@door", thick=.06)
    for x in (-.5, 0, .5):
        k.beam((x, f - .16, c - 1.05 + abs(x) * .3), (x, f - .16, c + .55 - abs(x) * .3), .05, .03, "dark", segs=1, bow=0, skip="be")
    k.poly([(math.cos(TAU * i / 10) * .24, f - .17, c + .2 + math.sin(TAU * i / 10) * .24) for i in range(10)], "glow")
    k.beam((-.95, f - .2, c - .5), (.95, f - .2, c - .5), .1, .06, "mustard", segs=1, bow=0)
    m = 5
    for i in range(m):                                                                     # iron steps up to it
        q = (c - 1.3) * (1 - i / m)
        k.beam((-.8, f - .5 - .34 * i, q), (.8, f - .5 - .34 * i, q), .36, .09, "iron", face=UP, segs=1, bow=0)
    for s in (-1, 1):
        k.tube([(s * .82, f - .3, c - 1.3), (s * .82, f - .5 - .34 * m, -.1)], .07, "@wall1", sides=5)
        k.tube([(s * .86, f - .4, c - .35), (s * .86, f - .5 - .34 * m, .95)], .045, "mustard", sides=5)
        k.tube([(s * .86, f - .5 - .34 * m, -.1), (s * .86, f - .5 - .34 * m, .95)], .05, "mustard", sides=5)
        for y in (-1.9, 0, 1.9):
            round_window(k, at(s * 1.72, y, .0), at(s * 1.72, 0) - V((0, 0, c)), .46, mat="mustard", hood=False)
    gauge(k, (1.25, y0 - .28, c + .8), (0, -1, 0), .33); gauge(k, (-1.25, y0 - .28, c + .8), (0, -1, 0), .24)
    k.tube([(0, y0 + 1.1, c + r - .1), (0, y0 + 1.1, c + r + 1.7), (0, y0 + 1.1, c + r + 2.2), (0, y0 + 1.1, c + r + 2.9)], [.42, .36, .42, .78], "@wall1", sides=12, cap="ink")
    k.smoke = [(0, y0 + 1.1, c + r + 2.9)]
    dome(k, (0, .5), c + r - .15, .7, .85, 12, ("mustard", "mustard"), 4, rib=None, top=False)
    k.tube([(0, .5, c + r + .65), (0, .5, c + r + .95)], .1, "mustard", sides=6)
    for i in range(3):                                                                     # and a window box on a boiler, because it is home
        k.tube([(0, 2.1 + .5 * i, c + r - .05), (0, 2.1 + .5 * i, c + r + .35)], [.16, .22], "@odd0", sides=7)
        k.tuft((0, 2.1 + .5 * i, c + r + .33), .55, 6)
    pipe(k, [(r * .7, y1 - 1.0, c + r * .75), (r + .6, y1 - 1.0, c + r * .75), (r + .6, y1 - 1.0, .2)], .14)
    tap(k, (r + .76, y1 - 1.0, 1.5), (1, 0, 0), .32)


def sawtooth(k, z, w=4.3, d=2.9, tall=4.1, teeth=3):
    """A mill, or a third of one. The roof goes up and down so that the looms had the north light; the cat has it now."""
    def fill(h):
        for x in (-2.75, 2.75):
            arched(k, (x, -d - .02, z + 2.0), (0, -1, 0), 1.35, 1.9)
        for s in (-1, 1):
            arched(k, (s * (w + .02), .1, z + 2.0), (s, 0, 0), 1.3, 1.8)
        for x in (-2, 2):
            arched(k, (x, d + .02, z + 2.0), (0, 1, 0), 1.3, 1.8)
    hall(k, w, d, z, tall, fill=fill, n=14)
    big_door(k, 0, -d - .04, z, 1.7, 2.35)
    course(k, w, d, z + tall - .1, "@wall1", .34, .18)
    top, one = z + tall, 2 * w / teeth
    for i in range(teeth):
        x0, x1, hi = -w + one * i, -w + one * (i + 1), top + 1.9
        slates(k, (x1, -d - .3, top + .05), (x1, d + .3, top + .05), (x0 + .25, d + .3, hi), (x0 + .25, -d - .3, hi), 3)
        for y, o in ((-d, (0, -1, 0)), (d, (0, 1, 0))):
            k.poly([(x0, y, top), (x1, y, top), (x0 + .25, y, hi - .1)], "@wall0", thick=.12, towards=o)
        for j in range(3):                                                                 # the glass side
            y = -d + (2 * d) * (j + .5) / 3
            pane(k, (x0 + .1, y, top + .95), (-1, 0, .12), 2 * d / 3 - .12, 1.6, mat="@shutter")
        k.beam((x0 + .2, -d - .35, hi + .05), (x0 + .2, d + .35, hi + .05), .26, .18, "@patch", face=UP, segs=1, bow=0)
    stack(k, w - .6, d + .5, 0, 11.5, .62)
    gauge(k, (0, -d - .1, z + 3.65), (0, -1, 0), .42)
    for s in (-1, 1):
        pipe(k, [(s * 1.35, -d - .28, .1), (s * 1.35, -d - .28, z + 3.65), (s * .4, -d - .28, z + 3.65)], .1)


def gasholder(k, z, r=3.1, tall=8.2):
    """A gasometer with people in, so it goes up when they are all home."""
    n = 10
    k.tube([(0, 0, -.2), (0, 0, z + .35)], r + .45, "@wall1", sides=24)
    for j, (q0, q1, rr) in enumerate(((z + .3, z + 3.2, r), (z + 3.1, z + 5.6, r * .9))):   # its two lifts
        m = 24
        for i in range(m):
            a, b = TAU * i / m, TAU * (i + 1) / m
            quadgrid(k, lambda f, g: V((0, 0, q0 + (q1 - q0) * g)) + way(a + (b - a) * f) * rr, 1, 2, k.row("@roof" if j else "@wall0") + ("_up" if not j else ""), way((a + b) / 2), lambda f, g: (.05 + .9 * g, .1 + .8 * abs((i + f) / 3 % 2 - 1)))
        band(k, (0, 0), q1 - .12, rr + .04, .24, "mustard", 24, 20)
        band(k, (0, 0), (q0 + q1) / 2 + .7, rr + .02, .1, "iron", 24, 0)
    dome(k, (0, 0), z + 5.55, r * .9, 1.0, 20, ("@roof", "@roof"), 4, rib="mustard", top=False)
    k.tube([(0, 0, z + 6.4), (0, 0, z + 7.1), (0, 0, z + 7.3)], [.3, .3, .5], "@wall1", sides=8, cap="ink")
    k.smoke = [(0, 0, z + 7.3)]
    for i in range(n):                                                                     # the frame it rides in
        p = way(TAU * (i + .5) / n) * (r + .3)
        k.beam(p + V((0, 0, z)), p + V((0, 0, tall)), .2, .2, "iron", face=p, segs=1, bow=0)
        k.tube([p + V((0, 0, tall)), p + V((0, 0, tall + .35)), p + V((0, 0, tall + .7))], [.12, .2, .01], "mustard", sides=6)
        p2 = way(TAU * (i + 1.5) / n) * (r + .3)
        for q in (z + 3.3, tall - .1):
            k.beam(p + V((0, 0, q)), p2 + V((0, 0, q)), .18, .12, "iron", face=p + p2, segs=1, bow=0)
        if i % 2:
            k.beam(p + V((0, 0, z + 3.3)), p2 + V((0, 0, tall - .1)), .07, .05, "iron", face=p + p2, segs=1, bow=0)
            k.beam(p2 + V((0, 0, z + 3.3)), p + V((0, 0, tall - .1)), .07, .05, "iron", face=p + p2, segs=1, bow=0)
    k.beam((0, -r + .1, z + 1.3), (0, -r + .1, z + 1.31), 2.1, 1.2, "@wall1", segs=1)
    big_door(k, 0, -r - .1, z + .3, 1.3, 1.9)
    for a, q in ((.8, 1.9), (-.8, 1.9), (1.7, 1.9), (-1.7, 1.9), (3.1, 1.9)):
        round_window(k, way(a) * r + V((0, 0, z + q)), way(a), .46, mat="mustard", hood=False, box=abs(a) < 1)
    for a in (-.9, -.3, .3, .9, 2.0, -2.0, 3.1):
        round_window(k, way(a) * r * .9 + V((0, 0, z + 4.5)), way(a), .38, mat="mustard", hood=False)
    pipe(k, [(1.9, -r - .2, .1), (1.9, -r - .2, z + .9), (1.4, -r + .2, z + .9)], .14)


def stepped(k, z, w=2.5, d=2.4, floors=3, side=1):
    """A works terrace: brick, a gable in steps, and the plumbing on the outside where you can hit it."""
    zz = z
    for n, t in enumerate((2.9, 2.6, 2.4)[:floors]):
        def fill(h, n=n, zz=zz):
            for i, x in enumerate((-1.35, 1.35) if n else (-side * 1.35,)):
                arched(k, (x, -d - .02, zz + 1.25), (0, -1, 0), 1.05 if n < 2 else .85, 1.25)
            for s in (-1, 1):
                arched(k, (s * (w + .02), .3, zz + 1.25), (s, 0, 0), .95, 1.2)
            arched(k, (0, d + .02, zz + 1.3), (0, 1, 0), .95, 1.2)
        hall(k, w, d, zz, t, fill=fill, n=7, plinth=n == 0)
        zz += t
        course(k, w, d, zz - .05, "trim" if n == 0 else "@wall1", .22, .14)
    big_door(k, side * 1.05, -d - .04, z, 1.1, 1.85)
    for y in (-d, d):                                                                      # crow steps
        for i in range(4):
            x = w + .1 - i * .62
            k.beam((-x, y, zz + .28 + i * .6), (x, y, zz + .28 + i * .6), .64, .42, "@wall0", segs=1, bow=0, taper=0)
            k.beam((-x - .08, y, zz + .62 + i * .6), (x + .08, y, zz + .62 + i * .6), .12, .56, "trim", segs=1, bow=0, taper=0)
    for s in (-1, 1):
        slates(k, (s * (w + .25), -d + .15, zz), (s * (w + .25), d - .15, zz), (0, d - .15, zz + 2.5), (0, -d + .15, zz + 2.5), 4)
    k.beam((0, -d, zz + 2.58), (0, d, zz + 2.58), .3, .2, "@patch", face=UP, segs=1, bow=0)
    cog(k, (0, -d - .22, zz + 1.05), .62)
    x = -side * (w + .28)
    pipe(k, [(x, -1.4, .1), (x, -1.4, zz - 1.0), (x, -.3, zz - .4), (x, -.3, zz + 2.2)], .17)
    pipe(k, [(x * .55, -d - .25, .1), (x * .55, -d - .25, z + 2.75), (side * .9, -d - .25, z + 2.75)], .1)
    tap(k, (x * .55, -d - .35, z + 1.0), (0, -1, 0), .24); gauge(k, (-side * .1, -d - .12, z + 2.2), (0, -1, 0), .26)
    k.tube([(x, -.3, zz + 2.1), (x, -.3, zz + 2.6)], [.2, .4], "mustard", sides=8, cap="ink")
    stack(k, side * (w - .55), .9, zz + .6, 3.3, .36)


def tank_tower(k, z, r=2.35, leg=4.3):
    """A water tank on legs, lived in up there because of the view and down here because of the stairs."""
    top = z + leg
    hall(k, 1.75, 1.6, z, leg - .5, fill=lambda h: (arched(k, (.95, -1.62, z + 1.5), (0, -1, 0), .8, 1.2), arched(k, (1.77, 0, z + 1.6), (1, 0, 0), .9, 1.2), arched(k, (-1.77, 0, z + 1.6), (-1, 0, 0), .9, 1.2), arched(k, (0, 1.62, z + 1.6), (0, 1, 0), .9, 1.2)), n=6)
    big_door(k, -.55, -1.66, z, 1.1, 1.8)
    for i in range(6):
        p = way(TAU * (i + .5) / 6)
        k.beam(p * (r + .55) + V((0, 0, -.2)), p * (r - .1) + V((0, 0, top)), .28, .28, "iron", face=p, segs=1, bow=0)
        q = way(TAU * (i + 1.5) / 6)
        k.beam(p * (r + .25) + V((0, 0, z + 1.9)), q * (r + .05) + V((0, 0, top - .5)), .08, .06, "iron", face=p + q, segs=1, bow=0)
        k.beam(q * (r + .25) + V((0, 0, z + 1.9)), p * (r + .05) + V((0, 0, top - .5)), .08, .06, "iron", face=p + q, segs=1, bow=0)
    n = 18
    k.tube([(0, 0, top - .1), (0, 0, top + .1)], r + .75, "@trim", sides=18)
    for i in range(n):                                                                     # staves and hoops
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: V((0, 0, top + 3.4 * g)) + way(a + (b - a) * f) * r * (1 + .05 * math.sin(math.pi * g)), 1, 2, "@roof", way((a + b) / 2), lambda f, g: (.05 + .9 * g, .08 + .84 * f))
    for q, e in ((.35, .05), (1.7, .13), (3.05, .05)):
        band(k, (0, 0), top + q, r + e, .18, "mustard", 18, 12)
    for a in (-.55, .55, 1.75, -1.75, 3.1):
        round_window(k, way(a) * r * 1.05 + V((0, 0, top + 1.75)), way(a), .46, mat="mustard", hood=False, box=abs(a) < 1)
    pts = [way(TAU * i / 18) * (r + .68) + V((0, 0, top + .1)) for i in range(19)]
    for p in pts[:-1]:
        k.tube([p, p + V((0, 0, .85))], .04, "iron", sides=4, caps=False)
    k.tube([p + V((0, 0, .85)) for p in pts], .05, "mustard", sides=5, caps=False)
    for i in range(n):                                                                     # its lid
        a, b = TAU * i / n, TAU * (i + 1) / n
        pr = [(r + .35, 3.3), (r * .55, 4.25), (.25, 4.7)]
        quadgrid(k, lambda f, g: V((0, 0, top + pr[round(g * 2)][1])) + way(a + (b - a) * f) * pr[round(g * 2)][0], 1, 2, "@patch", way((a + b) / 2) + UP, lambda f, g: (.1 + .7 * g, .1 + .8 * f))
    k.poly([V((0, 0, top + 3.3)) + way(TAU * i / n) * (r + .35) for i in range(n)], "dark", towards=(0, 0, -1))
    k.tube([(.0, 0, top + 4.6), (0, 0, top + 5.3), (0, 0, top + 5.5)], [.22, .2, .36], "mustard", sides=8, cap="ink")
    k.smoke = [(0, 0, top + 5.5)]
    pipe(k, [(r * .9, -.9, top), (r + .2, -1.1, z + 2.8), (r + .2, -1.1, .1)], .2)
    tap(k, (r + .2, -1.32, z + 1.1), (0, -1, 0), .34)
    for i in range(9):                                                                     # the ladder it is done by
        k.beam((-r - .35, -.35, z + .1 + .5 * i), (-r - .35, .35, z + .1 + .5 * i), .08, .06, "iron", face=(-1, 0, 0), segs=1, bow=0)
    for y in (-.35, .35):
        k.tube([(-r - .55, y, -.1), (-r - .25, y, top + .8)], .05, "iron", sides=4)


# --- What the place is for

def winch_hall(k, z):
    """Twelve metres of brick round one winch. The chains go out of the front and over the locks."""
    w, d, tall = 11.4, 5.6, 8.0
    def fill(h):
        for x in (-9.3, -6.6, 6.6, 9.3):
            arched(k, (x, -d - .02, z + 3.0), (0, -1, 0), 1.7, 3.4)
            arched(k, (x, d + .02, z + 3.0), (0, 1, 0), 1.7, 3.4)
        for s in (-1, 1):
            for y in (-2.6, 2.6):
                arched(k, (s * (w + .02), y, z + 3.0), (s, 0, 0), 1.7, 3.4)
    hall(k, w, d, z, tall, fill=fill, n=30)
    for x in (-7.95, 7.95, -4.9, 4.9):
        k.beam((x, -d - .15, z - .3), (x, -d - .15, z + tall), .6, .4, "@wall1", segs=1, bow=0)
    course(k, w, d, z + tall - .15, "@wall1", .5, .3)
    course(k, w, d, z + tall + .15, "trim", .2, .5)
    k.beam((0, -d - .3, z - .3), (0, -d - .3, z + 9.4), 8.6, .9, "@wall0", segs=1, bow=0)   # the front block
    bricks(k, (-4.2, -d - .76), (4.2, -d - .76), z + .5, z + 9, (0, -1, 0), 22)
    k.poly([(-4.9, -d - .5, z + 9.4), (4.9, -d - .5, z + 9.4), (0, -d - .5, z + 12.0)], "@wall0", thick=.7)
    for s in (-1, 1):
        k.beam((s * 5.1, -d - .6, z + 9.35), (0, -d - .6, z + 12.15), .4, 1.2, "trim", segs=1, bow=0)
    k.beam((-5.0, -d - .7, z + 9.35), (5.0, -d - .7, z + 9.35), .35, 1.0, "trim", segs=1, bow=0)
    c = V((0, -d - .8, z + 5.9))                                                            # the big round window, with a cog for its frame
    k.poly([c + V((math.cos(TAU * i / 10) * 2.15, 0, math.sin(TAU * i / 10) * 2.15)) for i in range(10)], "glass")
    pts = [c + V((math.cos(TAU * i / 20) * 2.2, -.05, math.sin(TAU * i / 20) * 2.2)) for i in range(21)]
    k.tube(pts, .22, "trim", sides=6, caps=False)                                         # the cogs before it turn: sluice.gd hangs them
    for i, x in enumerate((-2.6, 0, 2.6)):
        big_door(k, x, -d - .8, z, 1.7, 2.3)
    for s in (-1, 1):                                                                      # its two roofs, and the light along the top
        slates(k, (s * -w * 1.0 - s * .5, s * (d + .5), z + tall + .3), (s * w + s * .5, s * (d + .5), z + tall + .3), (s * w + s * .5, s * 1.3, z + tall + 2.9), (s * -w - s * .5, s * 1.3, z + tall + 2.9), 5)
        k.poly([(s * w, -d, z + tall), (s * w, d, z + tall), (s * w, 1.3, z + tall + 2.8), (s * w, -1.3, z + tall + 2.8)], "@wall0", thick=.2, towards=(s, 0, 0))
        for i in range(8):
            pane(k, (-w + 1.4 + i * 2.83, s * -1.32, z + tall + 3.35), (0, -s, 0), 2.5, .9, mat="@shutter")
        slates(k, (-w - .6, -s * 1.7, z + tall + 3.85) if s > 0 else (w + .6, 1.7, z + tall + 3.85), (w + .6, -s * 1.7, z + tall + 3.85) if s > 0 else (-w - .6, 1.7, z + tall + 3.85),
               (w + .6, 0, z + tall + 4.8) if s > 0 else (-w - .6, 0, z + tall + 4.8), (-w - .6, 0, z + tall + 4.8) if s > 0 else (w + .6, 0, z + tall + 4.8), 2)
        k.poly([(s * (w + .02), -1.35, z + tall + 2.8), (s * (w + .02), 1.35, z + tall + 2.8), (s * (w + .02), 1.35, z + tall + 3.85), (s * (w + .02), 0, z + tall + 4.7), (s * (w + .02), -1.35, z + tall + 3.85)], "@wall1", thick=.2, towards=(s, 0, 0))
    stack(k, -8.5, 3.6, z + tall, 9.5, .85); stack(k, -6.2, 3.6, z + tall, 8.0, .7)
    for s in (-1, 1):
        pipe(k, [(s * 4.7, -d - 1.0, .1), (s * 4.7, -d - 1.0, z + 7.2), (s * 3.6, -d - 1.0, z + 8.4), (s * 1.0, -d - 1.0, z + 8.4)], .24)
        tap(k, (s * 4.7, -d - 1.25, z + 1.4), (0, -1, 0), .5); gauge(k, (s * 4.7, -d - 1.2, z + 3.4), (0, -1, 0), .5)


def lodge(k, z):
    """The Keeper's: a beaver lodge, built properly, by someone who had seen a town house once."""
    w, d, tall = 5.4, 4.3, 5.2
    H = lambda a, g: V((math.sin(a) * w * math.sin(g * math.pi / 2) ** .75, -math.cos(a) * d * math.sin(g * math.pi / 2) ** .75, tall * math.cos(g * math.pi / 2) ** .8 if g < 1 else -.1))
    n = 20
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: H(a + (b - a) * f, g), 1, 5, "brown", way((a + b) / 2) + UP * .7, lambda f, g: (.1 + .7 * g, .1 + .8 * f))
    for i in range(150):                                                                    # every stick of it gnawed to a point
        a, g = k.r.uniform(0, TAU), k.r.uniform(.08, .97) ** .7
        if abs((a + math.pi) % TAU - math.pi) < .55 and g > .45:
            continue
        p = H(a, g)
        o = (p - V((0, 0, tall * .2))).normalized()
        s = o.cross(UP).normalized()
        q = k.r.uniform(-.7, .7)
        v = (s * math.cos(q) + o.cross(s) * math.sin(q))
        ln = k.r.uniform(.9, 1.9)
        m = k.r.choice(("tan", "@wall1", "brown", "cream"))
        r = k.r.uniform(.09, .17)
        k.tube([p - v * ln + o * .05, p - v * ln * .8 + o * .12, p + v * ln * .8 + o * .15, p + v * ln + o * .1], [.02, r, r, .02], m, sides=5, caps=False)
    f = -d - .2
    k.beam((0, f + .9, z - .5), (0, f + .9, z + 3.1), 3.7, 2.2, "@wall0", segs=1, bow=0)      # the front, in brick, with everything a front should have
    bricks(k, (-1.8, f - .22), (1.8, f - .22), z + .2, z + 3, (0, -1, 0), 8)
    k.poly([(-2.2, f - .25, z + 3.1), (2.2, f - .25, z + 3.1), (0, f - .25, z + 4.6)], "trim", thick=.3)
    for s in (-1, 1):
        k.beam((s * 2.4, f - .2, z + 3.05), (0, f - .2, z + 4.75), .28, 1.0, "tan", segs=1)
        k.tube([(s * 1.6, f - .75, z), (s * 1.58, f - .75, z + 1.5), (s * 1.6, f - .75, z + 3.05)], [.2, .14, .19], "cream", sides=7)   # columns, gnawed
        arched(k, (s * 2.9, f + .75, z + 1.5), (s * .35, -1, 0), .9, 1.1)
    k.beam((-2.2, f - .7, z + 3.1), (2.2, f - .7, z + 3.1), .24, .7, "trim", segs=1, bow=0)
    big_door(k, 0, f - .24, z, 1.2, 1.9)
    gauge(k, (0, f - .42, z + 3.65), (0, -1, 0), .42)
    for x, y, t in ((1.9, 1.4, 2.4), (-2.2, .9, 3.0), (-1.5, 1.8, 1.9)):
        pipe(k, [(x, y, tall * .7), (x, y, tall * .7 + t), (x + .5, y, tall * .7 + t + .3)], .26, "@roof")
        k.smoke = getattr(k, "smoke", []) + [(x + .5, y, tall * .7 + t + .4)]
    for i in range(10):
        k.tuft(H(k.r.uniform(.8, 5.4), k.r.uniform(.2, .8)), .6, 5)


def clog(k, z):
    """The Main Sluice: four iron doors, fifteen metres of brick, and behind them everything anyone ever put down a drain."""
    w, d, tall = 12.8, 2.6, 13.0
    k.beam((-w, .9, z + tall / 2), (w, .9, z + tall / 2), tall + 1, 3.0, "dark", segs=1, bow=0, taper=0)
    for i in range(5):                                                                     # piers like the prows of ships
        x = -w + 2 * w * i / 4
        hall(k, 1.25, d, z, tall, at=(x, 0), n=8)
        for q in range(7):
            k.beam((x - 1.0, -d - .35, z + q * 1.9 + .2), (x + 1.0, -d - .35, z + q * 1.9 + .2), .5, .8, "@wall1", segs=1, bow=0)
        k.tube([(x, -d - .5, z + tall * .78), (x, -d - 1.0, z + tall * .78)], .3, "mustard", sides=8)
        cog(k, (x, -d - .2, z + tall - 1.1), .95, teeth=12)
        course(k, 1.25, d, z + tall, "trim", .4, .3, (x, 0))
        dome(k, (x, 0), z + tall + .2, 1.4, 1.7, 10, rings=4)
    for i in range(4):
        x = -w + 2 * w * (i + .5) / 4
        up = (1.6, .5, 2.3, 1.0)[i]
        for j in range(6):                                                                 # the door, in plates
            q = z + up + .9 + j * 1.7
            if q < z + tall - 1:
                k.beam((x - 1.85, -.95, q), (x + 1.85, -.95, q), 1.64, .3, "@roof" if j % 2 else "tealtin", segs=1, bow=0, taper=0)
                for m in range(6):
                    k.tube([(x - 1.6 + m * .64, -1.08, q - .62), (x - 1.6 + m * .64, -1.2, q - .62)], .07, "mustard", sides=4)
        for s in (-1, 1):
            k.beam((x + s * 1.1, -1.2, z + up), (x + s * 1.1, -1.2, z + tall - .4), .3, .25, "iron", segs=1, bow=0)
        for m in range(9):                                                                  # and what is coming out under it
            p = V((x + k.r.uniform(-1.6, 1.6), -1.1 - k.r.uniform(0, .9), z + k.r.uniform(-.2, up)))
            r = k.r.uniform(.5, 1.05)
            k.tube([p + V((0, 0, r * h)) for h in (-.9, -.5, .1, .6, .9)], [r * .5, r * .95, r, r * .7, r * .15], "red", sides=8)
        for m in range(3):
            p = V((x - 1.2 + 1.2 * m, -1.15, z + up + k.r.uniform(1, 7)))
            k.tube([p, p - V((0, .12, .8)), p - V((.05, .05, k.r.uniform(1.4, 2.6)))], [.16, .2, .05], "red", sides=6)
        k.tube([(x, -1.3, z + tall - .9), (x, -1.9, z + tall - .9)], .12, "iron", sides=6)
        tap(k, (x, -1.75, z + tall - .9), (0, -1, 0), 1.0)
    k.beam((-w - 1, -1.0, z + tall - .1), (w + 1, -1.0, z + tall - .1), .4, 2.2, "@wall1", segs=2, bow=0)   # the walk over the top
    for y in (-2.0,):
        for i in range(27):
            x = -w - .6 + i * (2 * w + 1.2) / 26
            k.tube([(x, y, z + tall), (x, y, z + tall + 1)], .05, "iron", sides=4, caps=False)
        k.tube([(-w - .6, y, z + tall + 1), (w + .6, y, z + tall + 1)], .06, "mustard", sides=5)


# --- Things

def gas_lamp(seed=2):
    """A pipe that comes up out of the ground and ends in a light, at (0, 0, 3.35)."""
    k = Kit(seed, .2, SKINS["open"])
    k.tube([(0, 0, -.2), (0, 0, .25)], .3, "@wall1", sides=8)
    pipe(k, [(0, 0, .2), (0, 0, 1.1), (0, 0, 2.8)], .09, "@roof")
    tap(k, (0, -.1, 1.1), (0, -1, 0), .2)
    for i in range(4):
        a = TAU * (i + .5) / 4
        o, o2 = way(a), way(a + TAU / 4)
        k.tube([V((0, 0, 2.8)) + o * .14, V((0, 0, 3.7)) + o * .3], .03, "iron", sides=4, caps=False)
        k.poly([V((0, 0, 2.85)) + o * .13, V((0, 0, 2.85)) + o2 * .13, V((0, 0, 3.65)) + o2 * .28, V((0, 0, 3.65)) + o * .28], "glow", towards=o + o2)
    k.tube([(0, 0, 3.65), (0, 0, 3.75), (0, 0, 4.05), (0, 0, 4.2)], [.42, .4, .1, .03], "@roof", sides=8)
    return k


def water_wheel(seed=3, r=3.6):
    """Turns about its own middle, across x: its axle is at the origin."""
    k = Kit(seed, .3, SKINS["open"])
    for x in (-.75, .75):
        pts = [V((x, math.cos(TAU * i / 24) * r, math.sin(TAU * i / 24) * r)) for i in range(25)]
        k.tube(pts, .16, "@wall1", sides=5, caps=False)
        k.tube([p * 1 if False else V((p.x, p.y * .72, p.z * .72)) for p in pts], .1, "iron", sides=5, caps=False)
        for i in range(8):
            a = TAU * i / 8
            k.beam((x, 0, 0), (x, math.cos(a) * r, math.sin(a) * r), .2, .14, "tan", face=(1, 0, 0), segs=1, bow=0)
    for i in range(16):
        a, b = TAU * i / 16, TAU * (i + .45) / 16
        P = lambda x, q, e: V((x, math.cos(q) * e, math.sin(q) * e))
        k.poly([P(-.85, a, r * .78), P(.85, a, r * .78), P(.85, b, r * 1.1), P(-.85, b, r * 1.1)], "@roof" if i % 4 else "mustard", thick=.08, towards=P(0, b + 1.57, 1))
    k.tube([(-1.5, 0, 0), (1.5, 0, 0)], .28, "iron", sides=10)
    for s in (-1, 1):
        k.tube([(s * .9, 0, 0), (s * 1.0, 0, 0)], .6, "mustard", sides=12)
    return k


def wheel_house(seed=4):
    """What holds one up: two brick piers, and a chute over the top. The axle goes at (0, 0, 4.1)."""
    k = Kit(seed, .3, SKINS["open"])
    for s in (-1, 1):
        hall(k, .45, 1.1, .1, 4.2, at=(s * 1.55, 0), n=5)
        k.beam((s * 1.55, -1.3, 4.45), (s * 1.55, 1.3, 4.45), .3, 1.1, "trim", face=(1, 0, 0), segs=1, bow=0)
        k.tube([(s * 2.0, 0, 4.1), (s * 2.25, 0, 4.1)], .42, "mustard", sides=10)
        for y in (2.2, 5.0):
            k.beam((s * 1.0, y, -.2), (s * .8, y, 8.0), .24, .24, "@wall1", segs=1)
    for i in range(3):
        k.beam((-.8 + .8 * i, .2, 8.1), (-.8 + .8 * i, 6.2, 8.4), .78, .1, "tan", face=UP, segs=1)
    for s in (-1, 1):
        k.beam((s * 1.2, .2, 8.35), (s * 1.2, 6.2, 8.65), .1, .6, "@roof", face=UP, segs=1)
    return k


def big_cog(seed=5, r=2.6):
    """One off something. It still goes round, about z, its teeth out flat; stand it up to taste."""
    k = Kit(seed, .2, SKINS["open"])
    cog(k, (0, .15, 0), r, teeth=18, thick=.3)
    return k


def pipe_arch(seed=6, w=7.4):
    """The main, going over the road: two fat pipes, all their valves, and a gauge for carters to worry about. It lets off steam at its collars."""
    k = Kit(seed, .2, SKINS["open"])
    for j, (y, h, r, m) in enumerate(((0, 6.2, .55, "@roof"), (1.1, 5.3, .36, "@patch"))):
        e = w - .6 * j
        pipe(k, [(-e, y, -.3), (-e, y, h - 1.2), (-e + 1.2, y, h), (-e * .35, y, h), (e * .35, y, h), (e - 1.2, y, h), (e, y, h - 1.2), (e, y, -.3)], r, m, sides=12)
    for s in (-1, 1):
        k.beam((s * w, .4, 0), (s * w, .4, .9), 2.0, 2.4, "@wall1", segs=1, bow=0)
        tap(k, (s * w, -.55, 2.2), (0, -1, 0), .55)
        gauge(k, (s * (w - 2.4), -.6, 6.2), (0, -1, 0), .5)
        k.tube([(s * 2.6, 0, 6.6), (s * 2.6, 0, 7.3), (s * 2.6, 0, 7.5)], [.16, .16, .3], "mustard", sides=8, cap="ink")
        for q in (-.9, .9):
            k.tube([(s * 2.6 + q, .2, 5.7), (s * 2.6 + q, .2, 4.9)], .025, "rope", sides=3)
            k.jar((s * 2.6 + q, .2, 4.7), .2)
    k.tube([(0, 0, 6.6), (0, 0, 7.5), (0, 0, 7.7)], [.2, .2, .4], "mustard", sides=8, cap="ink")
    return k


def organ(seed=9, n=3, tall=2.6):
    """Three brass pipes off the main that sing when it lets go. The steam comes out at the top of the middle one."""
    k = Kit(seed, .2, SKINS["open"])
    k.beam((-.75, 0, .2), (.75, 0, .2), .7, .7, "@wall1", segs=1, bow=0)
    for i in range(n):
        x, h = (i - 1) * .48, tall * (1, .78, .6)[(i + 2) % 3]
        k.tube([(x, 0, .5), (x, 0, .75), (x, 0, h * .9), (x, 0, h)], [.1, .19, .19, .25], "mustard" if i == 1 else "@roof", sides=9, cap="ink")
        k.poly([(x - .11, -.2, 1.0), (x + .11, -.2, 1.0), (x + .11, -.2, 1.22), (x, -.2, 1.34), (x - .11, -.2, 1.22)], "ink", thick=.02)
        k.tube([(x, 0, h * .62 - .05), (x, 0, h * .62 + .05)], .23, "coral" if i == 1 else "mustard", sides=9)
    return k


def pylon(seed=7, tall=13.0):
    """What the buckets ride on. The rope goes over it at the top, either side of x."""
    k = Kit(seed, .2, SKINS["open"])
    for x in (-1, 1):
        for y in (-1, 1):
            k.beam((x * 1.3, y * 1.3, -.3), (x * .35, y * .35, tall - .6), .2, .2, "iron", face=(x, y, 0), segs=1, bow=0)
            k.beam((x * 1.3, y * 1.3, -.3), (x * 1.3, y * 1.3, .5), .7, .7, "@wall1", segs=1, bow=0)
    n = 6
    for i in range(n):
        f0, f1 = i / n, (i + 1) / n
        e0, e1 = 1.3 - .95 * f0, 1.3 - .95 * f1
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            k.beam((a[0] * e0, a[1] * e0, tall * f0), (b[0] * e1, b[1] * e1, tall * f1 - .3), .09, .07, "iron", face=(a[0] + b[0], a[1] + b[1], 0), segs=1, bow=0)
    k.beam((-1.9, 0, tall - .5), (1.9, 0, tall - .5), .3, .4, "@wall1", segs=1, bow=0)
    for s in (-1, 1):
        for i in range(8):
            pass
        k.tube([(s * 1.6, -.1, tall - .15), (s * 1.6, .1, tall - .15)], .42, "mustard", sides=12)
    k.jar((0, -.6, tall - 1.2), .3)
    return k


def bucket(seed=8):
    """An iron tub that hangs from (0, 0, 0). One in three has somebody's geraniums in."""
    k = Kit(seed, .2, SKINS["open"])
    k.tube([(0, 0, .1), (0, 0, -.1)], .22, "mustard", sides=8)
    k.tube([(0, 0, 0), (0, .35, -.5), (0, 0, -1.0)], .06, "iron", sides=5)
    k.tube([(0, 0, -2.25), (0, 0, -2.1), (0, 0, -1.3), (0, 0, -1.2)], [.45, .62, .85, .9], "@roof", sides=12, cap="@patch")
    for q, r in ((-1.25, .9), (-1.9, .72)):
        band(k, (0, 0), q, r, .12, "mustard", 12, 0)
    for s in (-1, 1):
        k.tube([(s * .86, 0, -1.3), (0, 0, -1.0)], .05, "iron", sides=4)
    k.tube([(0, -.7, -2.0), (0, -.95, -2.1)], .03, "iron", sides=4)
    k.jar((0, -.95, -2.4), .2)
    for i in range(4):
        k.tuft((math.cos(i * 1.6) * .4, math.sin(i * 1.6) * .4, -1.22), .6, 5)
        k.blossom((math.cos(i * 1.6) * .35, math.sin(i * 1.6) * .35, -.75), .12, "red_dot" if i % 2 else "cream_dot")
    return k


PROPS = {"gas_lamp": gas_lamp, "water_wheel": water_wheel, "wheel_house": wheel_house, "big_cog": big_cog, "pipe_arch": pipe_arch, "pylon": pylon, "bucket": bucket, "organ": organ, "organ_2": lambda: organ(10, 3, 3.3), "organ_3": lambda: organ(11, 3, 4.0)}
HOUSES = {"kiln": ("kiln", {}, False), "kiln_2": ("kiln", dict(twin=True, r=2.8, tall=11.5), False), "boiler": ("boiler", {}, False), "boiler_2": ("boiler", dict(r=1.7, long=5.2), False),
          "sawtooth": ("sawtooth", {}, False), "sawtooth_2": ("sawtooth", dict(w=2.95, teeth=2, tall=5.0), False), "gasholder": ("gasholder", {}, False),
          "stepped": ("stepped", {}, False), "stepped_2": ("stepped", dict(floors=2, side=-1), False), "stepped_3": ("stepped", dict(w=2.3, side=-1), False),
          "tank_tower": ("tank_tower", {}, False), "winch_hall": ("winch_hall", {}, False), "lodge": ("lodge", {}, False), "clog": ("clog", {}, False)}
FNS = {"kiln": kiln, "boiler": boiler, "sawtooth": sawtooth, "gasholder": gasholder, "stepped": stepped, "tank_tower": tank_tower, "winch_hall": winch_hall, "lodge": lodge, "clog": clog}
ASKED = {"winch_hall", "lodge", "clog"}


def make(name, seed, crook=.35, wet=False, **how):
    k = Kit(seed, crook, SKINS["open"])
    k.style = "sluice"
    FNS[name](k, WATER if wet else LAND, **how)
    return k
