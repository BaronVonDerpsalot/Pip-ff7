"""The Floating Market's own: every shop is a boat, and every boat was something else first. A teapot, a boot, half a cheese. Ashore they live in what
was left over. The water is at 0 and a boat's shop side is -y.   python3 tools/plank_kit/build.py market [model ...]"""
import math
from kit import Kit
import looks
from looks import *
from cypress import way, round_window
from sunken import whorl
from quay import hull_of

UP = V((0, 0, 1))


def room(*box, fill=None, **how):
    """looks.room, but what hangs on it is put where it is said to be, wherever the room has gone."""
    h = looks.room(*box, **how)
    if fill:
        fill(h)
    return h

CLOTHS = ("coral", "mustard", "teal", "cream", "@cloth_a", "green", "red")


# --- What they are all made with

def turnpot(k, c, prof, mat, sides=20, sx=1.0, sy=1.0):
    """Anything thrown on a wheel. prof: (height, radius); mat: a colour, or one for each band of it."""
    at = lambda a, i: V((c[0] + math.sin(a) * prof[i][1] * sx, c[1] - math.cos(a) * prof[i][1] * sy, c[2] + prof[i][0]))
    for j in range(len(prof) - 1):
        m = mat if isinstance(mat, str) else mat[j % len(mat)]
        slope = prof[j][1] - prof[j + 1][1]
        rise = prof[j + 1][0] - prof[j][0]
        for i in range(sides):
            a, b = TAU * i / sides, TAU * (i + 1) / sides
            quadgrid(k, lambda f, g: at(a + (b - a) * f, j if g < .5 else j + 1), 1, 1, m, way((a + b) / 2) * (rise + .01) + UP * slope, lambda f, g: (.1 + .8 * g, .1 + .8 * abs((i + f) / 4 % 2 - 1)))
    return lambda a, q, e=0.0: V((c[0], c[1], c[2] + q)) + V((math.sin(a) * sx, -math.cos(a) * sy, 0)) * (next((r0 + (r1 - r0) * (q - q0) / max(q1 - q0, .001) for (q0, r0), (q1, r1) in zip(prof, prof[1:]) if q0 <= q <= q1), prof[-1][1]) + e)


def tub(k, L, W, mats=("@wall0", "@wall1", "trim"), high=1.25, deep=.55, nose=.5, deck=.75):
    """A hull the right way up, along x, its stem to +x. Gives how high its deck is."""
    n, m = 14, 5
    half = lambda x: W * max(0.0, 1 - abs(x / L) ** (2.4 if x > 0 else 4.5)) ** .6
    def at(x, t, s):
        q = -deep + (high + deep) * t + nose * max(0, x / L) ** 3 * t * 1.3 + .25 * max(0, -x / L) ** 3 * t
        return V((x * (.86 + .14 * t), s * half(x) * (.62 + .38 * t ** .6), q))
    xs = [-L + 2 * L * i / n for i in range(n + 1)]
    for s in (-1, 1):
        for j in range(m):
            for x0, x1 in zip(xs, xs[1:]):
                quadgrid(k, lambda f, g: at(x0 + (x1 - x0) * f, (j + g * 1.04) / m if j < m - 1 else (j + g) / m, s) + V((0, s * (.05 if j % 2 else 0), 0)), 1, 1, mats[j % len(mats)], V((.2 * (x0 + x1) / L, s, -.15)), lambda f, g: (.05 + .9 * f, .1 + .8 * g))
        k.tube([at(x, 1, s) + UP * .04 for x in xs], .1, "mustard", sides=5)
    rim = [(x, half(x) * .9) for x in xs]
    k.poly([(x, -y, deck) for x, y in rim] + [(x, y, deck) for x, y in rim[::-1]], "@deck0", towards=UP)
    k.tube([at(L, 1, 1), at(L, 1, 1) + V((.25, 0, .5)), at(L, 1, 1) + V((.1, 0, .85))], [.14, .12, .2], "mustard", sides=7)
    for x in (-L * .6, 0, L * .55):                                                        # old tyres, or what this town has for them
        k.tube([(x + math.cos(TAU * i / 10) * .3, -half(x) * .98 - .1, .45 + math.sin(TAU * i / 10) * .3) for i in range(11)], .1, "rope", sides=5, caps=False)
    return half


def stripes(k, a, b, c, d, n=8, mats=("@cloth_a", "cream"), sag=.0):
    """Striped cloth between four corners, a to b along the top, d to c along the bottom, and a scalloped edge."""
    a, b, c, d = V(a), V(b), V(c), V(d)
    o = (b - a).cross(d - a).normalized()
    if o.z < 0:
        o = -o
    for i in range(n):
        f, g = i / n, (i + 1) / n
        p, q, r, s = a.lerp(b, f), a.lerp(b, g), d.lerp(c, g), d.lerp(c, f)
        m = mats[i % len(mats)]
        mid, mid2 = p.lerp(s, .5) - UP * sag, q.lerp(r, .5) - UP * sag
        k.poly([p, q, mid2, mid], m, thick=.04, towards=o, edge=m); k.poly([mid, mid2, r, s], m, thick=.04, towards=o, edge=m)
        k.poly([s, r, r - UP * .22, (r + s) / 2 - UP * .36, s - UP * .22], m, thick=.03, towards=(s - p).normalized(), edge=m)


def counter(k, x0, x1, y, z, goods="fruit", cloth=True, out=1.0, tall=2.3):
    """Where the shop is: a board, what is on it, and an awning on two poles."""
    k.beam((x0, y, z + .8), (x1, y, z + .8), .75, .1, "trim", face=UP, segs=1)
    k.beam((x0 + .05, y - .1, z + .4), (x1 - .05, y - .1, z + .4), .8, .1, "@odd0", segs=1, bow=0)
    n = max(3, int((x1 - x0) / .5))
    for i in range(n):
        p = V((x0 + (i + .5) * (x1 - x0) / n, y - .02, z + .87))
        m = CLOTHS[(i + k.r.randrange(7)) % 7]
        if goods == "fruit":
            k.tube([p, p + UP * .16], [.2, .24], "tan", sides=7, cap=m)
            for j in range(3):
                bush(k, p + way(j * 2.1) * .1 + UP * .24, .1, m, 6)
        elif goods == "pots":
            k.tube([p, p + UP * .14, p + UP * .3, p + UP * .4], [.1, .2, .17, .09], m, sides=7, cap="ink")
        elif goods == "jars":
            k.jar(p + UP * .14, .17)
        else:
            k.beam(p - V((.18, 0, -.07)), p + V((.18, 0, .07)), .34, .15 + .1 * (i % 3), m, face=UP, segs=1, bow=0)
    if cloth:
        for x in (x0, x1):
            k.tube([(x, y - .42, z), (x, y - .42, z + tall - .3)], .055, "mustard", sides=5)
        stripes(k, (x0 - .2, y + out * .8, z + tall + .35), (x1 + .2, y + out * .8, z + tall + .35), (x1 + .2, y - .75, z + tall - .35), (x0 - .2, y - .75, z + tall - .35), max(5, int((x1 - x0) / .45)))


def patchwork(k, a, b, c, d, nx=4, ny=5, belly=.5):
    """A sail made out of every other sail. a, b along the yard, c, d along the foot."""
    a, b, c, d = V(a), V(b), V(c), V(d)
    o = (b - a).cross(d - a).normalized()
    at = lambda f, g: a.lerp(b, f).lerp(d.lerp(c, f), g) + o * belly * math.sin(math.pi * f) * math.sin(math.pi * min(1, g * 1.1)) 
    last = None
    for i in range(nx):
        for j in range(ny):
            m = k.r.choice([q for q in CLOTHS if q != last]); last = m
            p = [at(i / nx, j / ny), at((i + 1) / nx, j / ny), at((i + 1) / nx, (j + 1) / ny), at(i / nx, (j + 1) / ny)]
            n = (p[1] - p[0]).cross(p[3] - p[0])
            for s in (-1, 1):
                k.poly([q + n.normalized() * .02 * s for q in p], m, towards=n * s)
    k.tube([a - (b - a) * .06, b + (b - a) * .06], .09, "brown", sides=6)
    for j in range(1, ny + 1):
        k.tube([at(i / nx, j / ny) for i in range(nx + 1)], .035, "tan", sides=4, caps=False)


def pennant(k, p, ln=1.6, mat="coral", way_=(1, .15, 0)):
    p, d = V(p), V(way_).normalized()
    k.poly([p, p + d * ln * .5 + UP * .05 - UP * .22, p + d * ln - UP * .2, p + d * ln * .5 - UP * .36, p - UP * .5], mat, thick=.03, towards=d.cross(UP), edge=mat)


def door(k, x, y, z, w=.95, tall=1.8, mat="@door", turn=0.0):
    """Round at the top, with a brass knob."""
    o = way(math.radians(turn))
    s = UP.cross(o)
    c = V((x, y, z))
    k.poly([c - s * w / 2 + o * .05, c + s * w / 2 + o * .05, c + s * w / 2 + o * .05 + UP * tall, c - s * w / 2 + o * .05 + UP * tall], mat, thick=.06, towards=o)
    half_round(k, c + UP * tall, w * .5, "glow", o, d=.05)
    arch_rim(k, c + UP * tall, w * .5 + .07, "trim", o, .16, .16, d=.08)
    for q in (-1, 1):
        k.beam(c + s * q * (w / 2 + .07) + o * .08, c + s * q * (w / 2 + .07) + o * .08 + UP * tall, .16, .16, "trim", face=o, segs=1, bow=0)
    k.tube([c + s * w * .3 + o * .1 + UP * .85, c + s * w * .3 + o * .22 + UP * .85], .06, "mustard", sides=6)


def boards(k, r, z, mat="@deck0", n=14, c=(0, 0)):
    k.poly([(c[0] + math.cos(TAU * i / n) * r, c[1] + math.sin(TAU * i / n) * r, z) for i in range(n)], mat, thick=.16, towards=UP)


# --- The shops

def teapot(k):
    """It poured for three hundred once, at a wedding. It still does tea."""
    turnpot(k, (0, 0, 0), [(-.5, 1.6), (-.1, 2.7), (.45, 3.7), (.6, 3.75), (.62, 3.5)], ("trim", "trim", "mustard", "trim"), 24)
    boards(k, 3.5, .5, "trim", 24)
    at = turnpot(k, (0, .35, .5), [(0, 1.5), (.25, 1.9), (1.0, 2.45), (1.8, 2.5), (2.5, 2.1), (3.0, 1.5), (3.1, 1.35)], ("mustard", "@wall0", "@wall0", "@wall0", "@wall0", "mustard"), 24)
    for i in range(12):                                                                     # a band of blossoms round it
        a = TAU * i / 12
        p = at(a, 1.95, .03)
        k.poly([p + (UP.cross(way(a)) * math.cos(TAU * j / 5) + UP * math.sin(TAU * j / 5)) * .24 for j in range(5)], "@cloth_a" if i % 2 else "@cloth_b", thick=.03, towards=way(a))
        k.blossom(p + way(a) * .06, .09, "red_dot" if i % 2 else "cream_dot")
    turnpot(k, (0, .35, 3.55), [(0, 1.5), (.15, 1.5), (.55, 1.05), (.8, .3), (.85, .2)], ("mustard", "@wall0", "@wall0", "mustard"), 20)
    bush(k, (0, .35, 4.65), .34, "mustard", 10)
    k.tube([(2.1, .35, 1.3), (3.0, .35, 1.7), (3.35, .35, 2.6), (3.9, .35, 3.3), (4.05, .35, 3.4)], [.62, .5, .36, .28, .34], "@wall0", sides=10, cap="ink")
    k.smoke = [(4.1, .35, 3.5)]
    k.tube([(-2.1, .35, 2.9), (-3.0, .35, 3.3), (-3.6, .35, 2.7), (-3.5, .35, 1.8), (-2.9, .35, 1.2), (-2.3, .35, 1.2)], .2, "mustard", sides=8)
    door(k, -.9, -2.0, .55, .9, 1.55, turn=-20)
    for a in (-1.35, 1.25, 2.3, 3.5, 4.3):
        round_window(k, at(a, 1.15), way(a), .4, mat="mustard", hood=False)
    counter(k, .15, 2.1, -2.55, .5, "pots", out=.9)


def teacup(k):
    """The small one that goes with it. Follows it about."""
    turnpot(k, (0, 0, 0), [(-.45, 1.0), (.1, 2.0), (.4, 2.5), (.5, 2.5), (.5, 2.3)], ("@wall0", "@wall0", "mustard", "trim"), 20)
    boards(k, 2.3, .42, "trim", 20)
    at = turnpot(k, (0, .2, .45), [(0, .8), (.2, 1.1), (.9, 1.55), (1.7, 1.75), (1.8, 1.8)], ("mustard", "@wall0", "@wall0", "mustard"), 20)
    boards(k, 1.72, 2.05, "brown", 18, (0, .2))
    k.tube([(1.5, .2, 1.9), (2.2, .2, 1.95), (2.4, .2, 1.4), (2.0, .2, .95), (1.3, .2, 1.0)], .14, "mustard", sides=7)
    door(k, -.3, -1.0, .45, .75, .95, turn=-10)
    for a in (-1.2, .75, 2.4, 3.6):
        round_window(k, at(a, .95), way(a), .28, mat="mustard", hood=False)
    k.tube([(-.3, .2, 2.0), (-.3, .2, 4.1)], .06, "mustard", sides=5)                          # a parasol, for the sugar
    n = 10
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        c = V((-.3, .2, 0))
        k.poly([c + UP * 4.15, c + way(a) * 1.9 + UP * 3.3, c + way((a + b) / 2) * 1.85 + UP * 3.05, c + way(b) * 1.9 + UP * 3.3], "@cloth_a" if i % 2 else "cream", thick=.03, towards=way((a + b) / 2) + UP * 2, edge="cream")
    k.tube([(.7, .5, 1.9), (1.2, .8, 3.6)], .07, "mustard", sides=5); bush(k, (1.25, .83, 3.75), .2, "mustard", 8)
    for i in range(3):
        k.beam((.3 + .4 * i, -.5, 2.1), (.3 + .4 * i, -.5, 2.45), .34, .34, "cream", segs=1, bow=0)


def boot(k):
    """Somebody very large is hopping."""
    tub(k, 3.9, 1.75, ("brown", "@wall1", "brown"), .8, .5, .1, .7)
    k.tube([(3.5, .15, 1.15), (3.1, .15, 1.45), (2.0, .15, 1.65), (.6, .15, 1.9), (-.8, .15, 2.3), (-1.3, .15, 3.1), (-1.45, .15, 4.4), (-1.5, .15, 5.7)], [.5, 1.0, 1.25, 1.3, 1.5, 1.42, 1.4, 1.6], "@wall0", sides=14, cap="ink")
    k.tube([(3.62, .15, 1.1), (3.3, .15, 1.35), (2.5, .15, 1.55)], [.5, 1.02, 1.3], "@wall1", sides=14)                 # the toecap
    k.tube([(-1.5, .15, 5.45), (-1.5, .15, 5.85)], 1.72, "@roof", sides=16, caps=False); k.tube([(-1.5, .15, 5.8), (-1.5, .15, 6.0)], [1.72, 1.5], "@roof", sides=16, cap="ink")
    for i in range(6):                                                                        # laces
        f = i / 5
        c = V((1.25, .15, 3.15)).lerp(V((-.05, .15, 5.1)), f)
        for s in (-1, 1):
            p, q = c + V((.0 - f * .1, s * .62, -.1)), c + V((-.05 - .2 * f, -s * .62, .36))
            k.tube([p, c + V((.22, 0, .2)), q], .07, "cream", sides=5)
            k.tube([p - V((.06, 0, 0)), p + V((.08, 0, .04))], .13, "mustard", sides=7)
    k.tube([(1.5, -.5, 2.95), (1.8, -1.2, 3.1), (2.1, -1.4, 2.5), (1.6, -1.1, 2.7), (1.3, -1.6, 2.2)], .07, "cream", sides=5)
    k.tube([(-2.9, .15, 5.4), (-3.3, .15, 6.3), (-2.7, .15, 6.5)], .1, "@roof", sides=6)
    door(k, -1.2, -1.32, .72, .95, 1.75)
    counter(k, .2, 2.9, -1.75, .72, "stuff", out=.8, tall=2.1)
    for a, q in ((-.1, 4.2), (-1.5, 4.6), (1.6, 4.3), (3.1, 4.4), (-2.9, 2.6)):
        round_window(k, V((-1.43, .15, q)) + way(a) * 1.38, way(a), .4, mat="mustard", hood=False)
    k.tube([(-1.8, .5, 5.6), (-1.8, .5, 7.0)], .2, "iron", sides=8); k.tube([(-1.8, .5, 6.95), (-1.8, .5, 7.25)], [.34, .05], "iron", sides=8)
    k.smoke = [(-1.8, .5, 7.2)]
    for i in range(4):
        k.tuft((-1.5 + .5 * math.cos(i * 1.5), -.4 + .2 * i, 5.95), .8, 6)


def carp(k):
    """It swallowed a shopkeeper. They came to an arrangement."""
    n, m = 22, 14
    R = lambda t: 1.75 * (math.sin(math.pi * min(1, t * 1.02 + .06)) ** .62) * (1 - .45 * t ** 2.5) + .08
    X, Zc = lambda t: 4.0 - 7.2 * t, lambda t: 1.55 + 1.6 * max(0, t - .7) ** 1.3 * 2
    pt = lambda t, a: V((X(t), math.sin(a) * R(t) * .86 * -1, Zc(t) - math.cos(a) * R(t) * 1.12))
    for i in range(n):
        for j in range(m):
            a, b = TAU * j / m, TAU * (j + 1) / m
            mid = pt((i + .5) / n, (a + b) / 2)
            belly = math.cos((a + b) / 2) > .55
            mat = "cream" if belly else ("@wall0" if i < 5 else ("@roof" if (i + (j % 2)) % 3 else "@patch"))
            quadgrid(k, lambda f, g: pt((i + g) / n, a + (b - a) * f) * 1.0, 1, 1, mat, mid - V((X((i + .5) / n), 0, Zc((i + .5) / n))), lambda f, g: (.1 + .8 * g, .1 + .8 * f))
    lip = [V((4.02, math.sin(TAU * i / 12) * .78, 1.55 + math.cos(TAU * i / 12) * .9)) for i in range(13)]
    k.tube(lip, .2, "coral", sides=7, caps=False); k.poly([(3.98, math.sin(TAU * i / 12) * .74, 1.55 + math.cos(TAU * i / 12) * .86) for i in range(12)], "ink", towards=(1, 0, 0))
    for s in (-1, 1):
        e = V((2.95, s * 1.28, 2.25))
        k.tube([e - V((0, s * .15, 0)), e + V((0, s * .18, 0))], .5, "cream_dot", sides=14, cap="cream_dot"); k.tube([e + V((.06, s * .18, .02)), e + V((.06, s * .25, .02))], .26, "ink", sides=10)
        k.tube([e + V((math.cos(TAU * i / 14) * .5, s * .16, math.sin(TAU * i / 14) * .5)) for i in range(15)], .09, "mustard", sides=5, caps=False)
        for i in range(4):                                                                     # side fins, like a hand of cards
            k.poly([(1.6, s * 1.45, 1.2), (.7 - .25 * i, s * (2.5 + .12 * i), .95 + .42 * i), (.35 - .25 * i, s * (2.4 + .1 * i), 1.3 + .42 * i)], "coral" if i % 2 else "mustard", thick=.05, towards=(0, s, .6))
        k.tube([(3.9, s * .7, 1.5), (4.5, s * 1.1, 1.0), (4.7, s * 1.0, .4)], [.09, .06, .03], "coral", sides=5)
    for i in range(7):                                                                          # the one along its back, and its tail
        k.poly([(1.6 - .5 * i, 0, 3.1 - .04 * i), (1.1 - .5 * i, 0, 3.1 - .04 * i), (.75 - .55 * i, 0, 4.6 - .16 * i), (1.15 - .55 * i, 0, 4.75 - .16 * i)], "coral" if i % 2 else "mustard", thick=.07)
    for i in range(8):
        a = -1.05 + 2.1 * i / 8
        p = V((-3.0, 0, 2.2))
        e = lambda q: p + V((-math.cos(q) * 2.0, 0, math.sin(q) * 2.3 + .5))
        k.poly([p, e(a), e(a + .27)], "coral" if i % 2 else "mustard", thick=.08)
    boards(k, 1.3, .55, "@deck0", 12, (.0, -1.5)); k.beam((-2.3, -1.75, .45), (2.3, -1.75, .45), 1.5, .3, "@deck0", face=UP, segs=1)
    for x in (-2.2, 2.2):
        k.tube([(x, -1.9, -.5), (x, -1.9, .9)], .22, "@wall1", sides=8)
    door(k, -1.5, -1.42, .6, .9, 1.55)
    counter(k, -.5, 2.0, -1.95, .6, "jars", out=.9, tall=2.2)
    for x, q in ((-2.5, 2.35), (-.4, 2.55), (1.0, 2.6)):
        for s in (-1, 1):
            round_window(k, (x, s * 1.35 * (1 if x > -1 else .8), q), (0, s, .25), .34, mat="mustard", hood=False)


def galleon(k, sails=True):
    """Flagship of a navy of one. Sells buttons."""
    half = tub(k, 4.9, 1.95, ("@wall0", "trim", "@wall0", "@wall1", "@roof"), 1.5, .6, .9, .95)
    z = .95
    def fill(h):
        for x in (-.85, .85):
            sash(k, (-3.3 + x, -1.56, z + 1.15), (0, -1, 0), .72, 1.1, "arch", sill=False)
            sash(k, (-3.3 + x, 1.56, z + 1.15), (0, 1, 0), .72, 1.1, "arch", sill=False)
        for y in (-.75, .75):
            sash(k, (-4.72, y, z + 1.15), (-1, 0, 0), .8, 1.2, "arch")
    room(k, 1.4, 1.54, z, 2.1, "@wall1", at=(-3.3, 0), fill=fill, damp=False)
    cornice(k, 1.4, 1.54, z + 2.1, out=.22, teeth=False, c=(-3.3, 0))
    balustrade(k, (-4.6, -1.45), (-2.0, -1.45), z + 2.2, .7); balustrade(k, (-4.6, 1.45), (-2.0, 1.45), z + 2.2, .7); balustrade(k, (-4.6, -1.45), (-4.6, 1.45), z + 2.2, .7)
    for y in (-1.3, 0, 1.3):
        k.tube([(-4.85, y, z + 2.3), (-5.05, y, z + 2.9)], .05, "mustard", sides=5); k.jar((-5.05, y, z + 3.0), .24)
    door(k, -1.86, 0, z, .85, 1.5, turn=90)
    counter(k, -.9, 2.1, -1.5, z - .05, "stuff", out=.8, tall=2.1)
    for x, t in ((.35, 8.2), (3.0, 6.4)):
        k.tube([(x, 0, .3), (x + .1, 0, t)], [.19, .1], "brown", sides=8)
        k.tube([(x + .1, 0, t), (x + .1, 0, t + .25)], .16, "mustard", sides=7)
        pennant(k, (x + .1, 0, t + .1), 1.8, "coral" if x < 1 else "mustard")
        if sails:
            w = 2.1 if x < 1 else 1.5
            patchwork(k, (x - .25, -w, t - .6), (x - .25, w, t - .6), (x - .35, w * 1.15, t - 3.6), (x - .35, -w * 1.15, t - 3.6), 4, 4, .7)
    k.tube([(4.7, 0, 2.0), (7.0, 0, 3.0)], [.14, .06], "brown", sides=6)
    k.drape((6.9, 0, 2.95), (3.1, 0, 6.3), .3, .025); k.drape((3.1, 0, 6.3), (.45, 0, 8.1), .3, .025); k.drape((.45, 0, 8.1), (-4.6, 0, z + 2.9), .5, .025)


def junk(k):
    """Two bare masts, until somebody interesting goes by (fan_sails.gd)."""
    tub(k, 4.5, 1.9, ("@roof", "@wall0", "mustard", "@wall0"), 1.35, .6, .8, .85)
    z = .85
    def fill(h):
        for x in (-.95, .95):
            for s in (-1, 1):
                round_window(k, (-.9 + x, s * 1.42, z + 1.1), (0, s, 0), .42, mat="mustard", hood=False)
        round_window(k, (-2.92, 0, z + 1.1), (-1, 0, 0), .42, mat="mustard", hood=False)
    room(k, 2.0, 1.4, z, 1.9, "@wall1", at=(-.9, 0), fill=fill, damp=False)
    for s in (-1, 1):                                                                         # a roof that turns up at the corners
        for i in range(5):
            x0, x1 = -3.5 + 5.2 * i / 5, -3.5 + 5.2 * (i + 1) / 5
            lift = lambda x: .35 * abs((x + .9) / 2.6) ** 3
            quadgrid(k, lambda f, g: V((x0 + (x1 - x0) * f, s * 2.0 * g, z + 2.95 - 1.1 * g ** .7 + lift(x0 + (x1 - x0) * f) * g)), 1, 3, "@roof", (0, s * .5, 1), lambda f, g: (.1 + .8 * f, .1 + .8 * g))
            quadgrid(k, lambda f, g: V((x0 + (x1 - x0) * f, s * 2.0 * g, z + 2.87 - 1.1 * g ** .7 + lift(x0 + (x1 - x0) * f) * g)), 1, 3, "brown", (0, -s * .5, -1), lambda f, g: (.1 + .8 * f, .1 + .8 * g))
    k.tube([(-3.6, 0, z + 3.05), (1.8, 0, z + 3.05)], .13, "mustard", sides=6)
    for x in (-3.5, 1.7):
        for s in (-1, 1):
            k.tube([(x, s * 1.9, z + 2.1), (x, s * 1.9, z + 1.75)], .02, "rope", sides=3); k.jar((x, s * 1.9, z + 1.6), .2)
    door(k, 1.1, .1, z, .8, 1.4, turn=90)
    counter(k, 1.3, 3.3, -1.25, z - .05, "fruit", out=.7, tall=2.0)
    k.tube([(2.2, .3, .3), (2.2, .3, 7.4)], [.17, .1], "brown", sides=8); k.tube([(-3.2, 0, .3), (-3.2, 0, 6.2)], [.15, .09], "brown", sides=8)
    pennant(k, (2.2, .3, 7.5), 1.5, "@cloth_a"); pennant(k, (-3.2, 0, 6.3), 1.3, "mustard")


def snail(k):
    """Slow deliveries."""
    c, turns = V((-.55, .1, 2.75)), 2.3
    at = lambda a: (c + V((math.cos(a), 0, math.sin(a))) * (.3 * math.exp(.145 * a)), .26 * math.exp(.142 * a))
    a1, N = TAU * turns, 34
    ring = lambda a, b: at(a)[0] + (V((math.cos(a), 0, math.sin(a))) * math.cos(b) + V((0, 1, 0)) * math.sin(b)) * at(a)[1]
    whorl(k, lambda f, b: ring(a1 * f - 1.0, b), lambda f: at(a1 * f - 1.0)[0], N, 12, lambda i: ("@roof", "@roof", "@patch", "cream")[i % 4])
    k.tube([(-4.4, 0, .05), (-3.2, 0, .25), (-1.0, 0, .45), (1.6, 0, .5), (2.9, 0, .8), (3.4, 0, 1.8), (3.5, 0, 2.5), (3.75, 0, 2.95)], [.08, .7, 1.35, 1.35, .95, .68, .66, .45], "@wall0", sides=12)
    for s in (-1, 1):
        k.tube([(3.6, s * .25, 2.9), (3.8, s * .5, 3.9), (3.85, s * .55, 4.3)], [.12, .08, .07], "@wall0", sides=6)
        k.jar((3.86, s * .56, 4.5), .3)
        k.tube([(4.05, s * .18, 2.6), (4.35, s * .28, 2.3)], [.09, .07], "@wall0", sides=5)
    k.tube([(4.12, -.3, 2.55), (4.2, 0, 2.45), (4.12, .3, 2.55)], .04, "ink", sides=4)
    k.tube([V((3.42, 0, 1.75)) + way(TAU * i / 10) * .72 for i in range(11)], .1, "mustard", sides=5, caps=False); bush(k, (3.5, -.8, 1.6), .16, "mustard", 7)
    k.beam((-1.9, -1.55, .4), (2.3, -1.55, .4), 1.2, .18, "@deck0", face=UP, segs=1)
    door(k, -1.5, -1.3, .5, .9, 1.5)
    counter(k, -.4, 2.1, -1.7, .5, "jars", out=.7, tall=2.0)
    for x, q in ((-2.2, 3.4), (.6, 3.9), (-.8, 4.6)):
        for s in (-1, 1):
            round_window(k, (x, .1 + s * 1.05, q), (x * .1, s, .25), .36, mat="mustard", hood=False)


def tophat(k):
    """A gentleman's, twelve foot across. Nobody has asked after it."""
    turnpot(k, (0, 0, 0), [(-.5, 1.9), (-.1, 2.9), (.5, 3.5), (.75, 3.55), (.78, 3.3), (.6, 2.3)], ("@wall0", "@wall0", "trim", "@wall0", "@wall0"), 24, 1.12, .92)
    boards(k, 2.5, .62, "@wall0", 20)
    at = turnpot(k, (0, .2, .6), [(0, 2.0), (.85, 1.95), (.9, 1.95), (2.2, 2.0), (3.6, 2.25), (4.1, 2.35), (4.25, 2.2)], ("@cloth_a", "@cloth_a", "@wall0", "@wall0", "@wall0", "@wall0"), 22)
    boards(k, 2.2, 4.85, "@wall1", 22, (0, .2))
    for q in (.02, .9):
        k.tube([at(TAU * i / 22, q, .04) for i in range(23)], .07, "mustard", sides=5, caps=False)
    for i, m in enumerate(("coral", "mustard", "teal")):                                        # feathers in the band
        k.tube([at(1.2 + i * .12, .6, .1), at(1.25 + i * .15, 3.0, .35 + .1 * i), at(1.45 + i * .25, 5.6 - .5 * i, .2 + .5 * i)], [.1, .34, .03], m, sides=5)
    door(k, -.7, -1.72, .62, .95, 1.7, turn=-18)
    counter(k, .3, 2.3, -2.35, .62, "stuff", out=.8, tall=2.05)
    for a, q in ((-1.35, 2.6), (.45, 3.0), (2.2, 2.6), (3.4, 2.6), (-.3, 3.3), (1.6, 1.9)):
        round_window(k, at(a, q), way(a), .42, mat="mustard", hood=False)
    k.tube([(-.9, .6, 4.8), (-.9, .6, 5.9)], .18, "iron", sides=8); k.tube([(-.9, .6, 5.85), (-.9, .6, 6.15)], [.32, .05], "iron", sides=8)
    k.smoke = [(-.9, .6, 6.1)]
    balustrade(k, (-1.3, -1.35), (1.3, -1.35), 4.9, .6)


def pumpkin(k):
    """Won a prize. Too proud to be soup."""
    turnpot(k, (0, 0, 0), [(-.5, 1.7), (.0, 2.9), (.45, 3.2), (.55, 3.1)], ("@wall1", "@wall1", "mustard"), 20)
    boards(k, 3.1, .5, "@deck0", 20)
    n = 11
    prof = [(0, .9), (.25, 1.9), (1.0, 2.5), (1.9, 2.5), (2.7, 1.9), (3.05, 1.1), (2.95, .4)]
    for i in range(n):                                                                            # a slice at a time
        for j in range(len(prof) - 1):
            for h in range(3):
                a, b = TAU * (i + h / 3) / n, TAU * (i + (h + 1) / 3) / n
                r = lambda f: 1 - .13 * abs((h + f) / 3 * 2 - 1) ** 2.5
                quadgrid(k, lambda f, g: V((0, .3, .5 + prof[j + (g > .5)][0])) + way(a + (b - a) * f) * prof[j + (g > .5)][1] * r(f), 1, 1, "@roof" if i % 2 else "@patch", way((a + b) / 2) * (1 if j < 4 else .3) + UP * (-.3 if j < 1 else .5 * j / 3), lambda f, g: (.1 + .8 * (j + g) / 6, .1 + .8 * (h + f) / 3))
    k.tube([(0, .3, 3.3), (.05, .3, 3.9), (.35, .3, 4.5), (.8, .3, 4.7)], [.5, .3, .26, .36], "green", sides=8, cap="ink")
    k.smoke = [(.85, .3, 4.8)]
    for a, r in ((.6, 1.5), (-1.0, 1.3), (2.4, 1.4)):
        k.leaf(way(a) * .3 + V((0, .3, 3.5)), way(a) + UP * .15, r * 1.5, .8)
    k.vine([(.2, 0, 3.5), (1.5, -1.0, 3.0), (2.5, -1.4, 1.8), (2.9, -1.2, .7)], .35, .3)
    door(k, -.8, -2.1, .52, .9, 1.55, turn=-18)
    counter(k, .2, 2.2, -2.45, .5, "fruit", out=.8, tall=2.05)
    for a, q in ((-1.35, 1.9), (1.5, 2.1), (2.6, 1.9), (3.7, 1.9)):
        round_window(k, V((0, .3, .5 + q)) + way(a) * 2.35, way(a), .42, mat="mustard", hood=False)


def cheese(k):
    """Somebody ate the rest. There are theories."""
    tub(k, 4.1, 2.1, ("@wall1", "@deck0", "@wall1"), .85, .5, .3, .7)
    a, b, c = V((-2.9, -1.5, 0)), V((-2.9, 1.7, 0)), V((3.0, .2, 0))
    z0, z1 = .7, 3.7
    for p, q in ((a, c), (c, b), (b, a)):
        o = V(((q - p).y, -(q - p).x, 0)).normalized()
        k.poly([p + UP * z0, q + UP * z0, q + UP * (z1 if q is not c else 3.1), p + UP * (z1 if p is not c else 3.1)], "mustard" if p is not b else "@roof", thick=.1, towards=o, edge="mustard")
        d = (q - p).normalized()
        L = (q - p).length
        for i in range(6 if p is not b else 0):
            r = k.r.uniform(.14, .34)
            m = p + d * L * (.12 + .15 * i) + UP * (z0 + (.55 if i % 2 else 2.35) + k.r.uniform(-.2, .2)) + o * .02
            pts = [m + (d * math.cos(TAU * j / 9) + UP * math.sin(TAU * j / 9)) * r for j in range(9)]
            k.poly(pts, "tan", towards=o); k.tube(pts + pts[:1], .04, "tan", sides=4, caps=False)
    k.poly([a + UP * z1, c + UP * 3.1, b + UP * z1], "mustard", thick=.14, towards=UP)
    k.tube([a + UP * (z1 + .05) + V((-.08, 0, 0)), b + UP * (z1 + .05) + V((-.08, 0, 0))], .16, "@roof", sides=6)
    for x, y, r in ((-1.9, .4, .45), (-.4, -.1, .34), (.9, .2, .28)):
        k.tube([(x, y, z1 - .22 * (x + 2.9) / 2), (x, y, z1 - .1 * (x + 2.9) + .12)], r, "tan", sides=10)
    o = V((1.7, -5.9, 0)).normalized()
    f = lambda t: a.lerp(c, t)
    p = f(.2)
    door(k, p.x, p.y, .72, .9, 1.55, turn=math.degrees(math.atan2(o.x, -o.y)))
    for t, q in ((.42, 2.0), (.62, 2.1)):
        round_window(k, f(t) + UP * (.6 + q), o, .4, mat="@roof", hood=False)
    p = f(.0)
    for y in (-.5, .8):
        round_window(k, (-2.97, y, 2.3), (-1, 0, 0), .42, mat="mustard", hood=False)
    round_window(k, b.lerp(c, .35) + UP * 2.3, (.25, 1, 0), .42, mat="@roof", hood=False)
    counter(k, -.6, 1.9, -1.72, .68, "stuff", out=.6, tall=1.95)
    k.tube([(-2.2, .8, z1), (-2.2, .8, z1 + 2.2)], .06, "brown", sides=5); pennant(k, (-2.2, .8, z1 + 2.2), 1.5, "coral")


def paddler(k):
    """Goes nowhere, with tremendous effort."""
    tub(k, 4.4, 1.7, ("@wall0", "cream", "@wall0"), 1.1, .6, .4, .8)
    z = .8
    def fill(h):
        for x in (-1.3, 0, 1.3):
            for s in (-1, 1):
                sash(k, (-.6 + x, s * 1.27, z + 1.1), (0, s, 0), .62, 1.0, "arch", sill=False)
    room(k, 2.3, 1.25, z, 1.9, "@wall0", at=(-.6, 0), fill=fill, damp=False)
    k.beam((-3.4, 0, z + 2.0), (2.2, 0, z + 2.0), 3.3, .16, "trim", face=UP, segs=1, bow=0)
    room(k, .95, .8, z + 2.1, 1.5, "@wall1", at=(.6, 0), fill=lambda h: [round_window(k, (.6, s * .82, z + 2.9), (0, s, 0), .34, mat="mustard", hood=False) for s in (-1, 1)], damp=False)
    dome(k, (.6, 0), z + 3.6, 1.3, .7, 10, ("@roof", "@patch"), 3, rib=None, top=True)
    for x in (-2.3, -1.3):
        k.tube([(x, 0, z + 2.0), (x, 0, z + 4.9), (x, 0, z + 5.0), (x, 0, z + 5.3)], [.26, .24, .4, .44], "@roof", sides=10, cap="ink"); k.tube([(x, 0, z + 3.6), (x, 0, z + 4.1)], .28, "cream", sides=10, caps=False)
    k.smoke = [(-2.3, 0, z + 5.3), (-1.3, 0, z + 5.3)]
    for s in (-1, 1):                                                                             # the wheels, half in a box
        c = V((-.4, s * 2.0, .8))
        for e in (-.3, .3):
            k.tube([c + V((math.cos(TAU * i / 16) * 1.35, e, math.sin(TAU * i / 16) * 1.35)) for i in range(17)], .07, "mustard", sides=5, caps=False)
        for i in range(8):
            a = TAU * i / 8
            d = V((math.cos(a), 0, math.sin(a)))
            k.beam(c + d * .2, c + d * 1.3, .09, .6, "@cloth_a", face=(0, s, 0), segs=1, bow=0); k.beam(c + d * 1.0, c + d * 1.45, .66, .06, "coral", face=d.cross(V((0, 1, 0))), segs=1, bow=0)
    door(k, 2.05, -.3, z, .8, 1.45, turn=90)
    counter(k, 1.9, 3.6, -.95, z - .05, "pots", out=.6, tall=2.0)
    k.drape((2.2, -1.5, z + 2.0), (4.3, 0, 2.3), .2, .025)


def gramophone(k):
    """Plays all day. Takes requests, and ignores them."""
    tub(k, 3.4, 2.0, ("@wall1", "mustard", "@wall1"), .8, .5, .2, .65)
    z = .65
    def fill(h):
        for s in (-1, 1):
            sash(k, (s * 2.02, 0, z + 1.1), (s, 0, 0), .8, 1.1, "arch")
        sash(k, (0, 1.52, z + 1.1), (0, 1, 0), .9, 1.1, "arch")
    room(k, 2.0, 1.5, z, 2.0, "@wall0", fill=fill, damp=False)
    course(k, 2.0, 1.5, z + .1, "@wall1", .3, .14); cornice(k, 2.0, 1.5, z + 2.0, out=.28, teeth=False)
    k.tube([(-.4, .1, z + 2.15), (-.4, .1, z + 2.3)], 1.25, "ink", sides=20); k.tube([(-.4, .1, z + 2.3), (-.4, .1, z + 2.34)], .42, "coral", sides=14)
    for r in (.6, .8, 1.0):
        k.tube([(-.4 + math.cos(TAU * i / 18) * r, .1 + math.sin(TAU * i / 18) * r, z + 2.31) for i in range(19)], .015, "grey2", sides=3, caps=False)
    k.tube([(1.3, 1.0, z + 2.1), (1.5, 1.1, z + 3.0), (1.0, .9, z + 3.7), (.2, .4, z + 3.9), (-.2, -.1, z + 3.85)], [.1, .13, .17, .24, .32], "mustard", sides=8)
    o = V((-.45, -.85, .28)).normalized()                                                         # the horn, like a morning glory
    s, c = UP.cross(o).normalized(), V((-.2, -.1, z + 3.85))
    u = o.cross(s)
    n, pr = 16, [(.3, 0), (.5, .6), (.95, 1.2), (1.75, 1.65), (2.25, 1.7)]
    for i in range(n):
        for j in range(4):
            a, b = TAU * i / n, TAU * (i + 1) / n
            f = lambda q, g: c + o * (pr[j][1] + (pr[j + 1][1] - pr[j][1]) * g) + (s * math.cos(q) + u * math.sin(q)) * (pr[j][0] + (pr[j + 1][0] - pr[j][0]) * g) * (1 + (.07 if j == 3 else 0) * math.cos(q * 8) * g)
            d = (s * math.cos((a + b) / 2) + u * math.sin((a + b) / 2))
            for e, m in ((1, "@roof" if i % 2 else "@patch"), (-1, "mustard" if i % 2 else "cream")):
                quadgrid(k, lambda v, g: f(a + (b - a) * v, g) + d * .02 * e, 1, 1, m, (d * .8 - o * (.2 + .25 * j)) * e, lambda v, g: (.1 + .8 * g, .1 + .8 * v))
    k.tube([(2.05, .4, z + 1.5), (2.6, .4, z + 1.5), (2.6, .4, z + 1.1), (2.9, .4, z + 1.1)], .07, "mustard", sides=5)
    door(k, -1.1, -1.5, z, .85, 1.45)
    counter(k, -.2, 2.0, -1.85, z, "stuff", out=.6, tall=1.9)


def pie(k):
    """Savoury. Pip has been told it's a boat."""
    turnpot(k, (0, 0, 0), [(-.5, 2.0), (.3, 2.7), (1.2, 3.2), (1.35, 3.4), (1.45, 3.3), (1.4, 2.9)], ("@wall0", "@wall0", "mustard", "trim", "trim"), 24)
    for i in range(24):                                                                          # thumbed all the way round
        a = TAU * i / 24
        bush(k, way(a) * 3.05 + UP * 1.5, .36, "tan", 6, .75)
    pr = [(1.45, 2.95), (2.1, 2.6), (2.75, 1.8), (3.1, .8), (3.15, .35)]
    for j in range(4):
        for i in range(20):
            a, b = TAU * i / 20, TAU * (i + 1) / 20
            quadgrid(k, lambda f, g: way(a + (b - a) * f) * (pr[j][1] + (pr[j + 1][1] - pr[j][1]) * g) + UP * (pr[j][0] + (pr[j + 1][0] - pr[j][0]) * g), 1, 1, "tan", way((a + b) / 2) + UP, lambda f, g: (.1 + .8 * g, .1 + .8 * f))
    for i in range(5):                                                                           # pastry leaves
        a = TAU * i / 5 + .3
        p = way(a) * 1.3 + UP * 3.0
        s = UP.cross(way(a))
        k.poly([p - way(a) * .7 + UP * .2, p + s * .35 + UP * .02, p + way(a) * .8 - UP * .32, p - s * .35 + UP * .02], "mustard", thick=.12, towards=way(a) * .4 + UP)
    k.tube([(0, 0, 2.9), (0, 0, 3.7), (0, 0, 3.85), (0, 0, 4.0)], [.4, .3, .45, .42], "cream", sides=10, cap="ink")
    k.smoke = [(0, 0, 4.0)]
    k.beam((-1.2, -3.1, .25), (2.4, -3.1, .25), 1.5, .2, "@deck0", face=UP, segs=1)
    for x in (-1.0, 2.2):
        k.tube([(x, -3.5, -.5), (x, -3.5, .8)], .16, "@wall1", sides=7)
    door(k, -.6, -2.72, .35, .9, 1.55)
    counter(k, .3, 2.3, -3.2, .32, "pots", out=.7, tall=2.1)
    for a in (-1.2, 1.3, 2.3, 3.14, -2.3):
        round_window(k, way(a) * 2.2 + UP * 2.45, way(a) + UP * .7, .4, mat="mustard", hood=False)


# --- Ashore

def stern(k, z, floors=3):
    """The back end of something that had guns. They kept the good half."""
    w, zz = 2.9, .35
    k.beam((0, .4, -.2), (0, .4, .4), 2 * w + .8, 5.4, "@wall1", segs=1, bow=0)
    start = k.mark()
    for n in range(floors):
        t, ww = 2.55, w + .22 * n
        def fill(h, n=n, zz=zz, ww=ww):
            m = 4
            for i in range(m):
                x = -ww + .2 + (2 * ww - .4) * (i + .5) / m
                if n == 0 and i == 1:
                    continue
                sash(k, (x, -2.02 - .2 * n, zz + 1.35), (0, -1, 0), .86, 1.45, "arch" if n else "flat", sill=False)
            for s in (-1, 1):
                for y in (-.9, 1.1):
                    round_window(k, (s * (ww + .02), y, zz + 1.35), (s, 0, 0), .4, mat="mustard", hood=False)
            sash(k, (0, 2.22, zz + 1.35), (0, 1, 0), .9, 1.3, "flat")
        room(k, ww, 2.1 + .1 * n, zz, t, "@wall0" if n % 2 == 0 else "@wall1", at=(0, .1 - .1 * n), fill=fill, damp=n == 0)
        zz += t
        for q, m in ((-.1, "mustard"), (.1, "trim")):
            k.beam((-ww - .3, -2.15 - .2 * n, zz + q), (ww + .3, -2.15 - .2 * n, zz + q), .2, .45, m, segs=1, bow=0)
        if n < floors - 1:
            balustrade(k, (-ww - .2, -2.4 - .2 * n), (ww + .2, -2.4 - .2 * n), zz + .15, .5, .36, "mustard", ends=True)
    x = lambda i: -w - .8 + (2 * w + 1.6) * i / 10
    top = [(x(i), zz + .3 + 1.5 * math.sin(math.pi * i / 10) ** 1.6 + .35 * math.cos(i * math.pi) * 0) for i in range(11)]
    k.poly([(x(0), -2.5, zz)] + [(a, -2.5, b) for a, b in top] + [(x(10), -2.5, zz)], "@roof", thick=.35)
    k.tube([(a, -2.5, b + .1) for a, b in top], .2, "mustard", sides=7)
    for s in (-1, 1):
        k.tube([(s * (w + .9), -2.5, zz + .3), (s * (w + 1.2), -2.5, zz + .9), (s * (w + .75), -2.5, zz + 1.2), (s * (w + .7), -2.5, zz + .75)], [.2, .2, .15, .08], "mustard", sides=7)
        k.beam((s * (w + .5), 0, zz + .1), (s * (w + .5), 0, zz + .75), .2, 4.4, "@wall1", segs=1, bow=0)
    c = V((0, -2.72, zz + .95))                                                                     # a gilt sun, pleased with itself
    k.tube([c, c - V((0, .12, 0))], .42, "mustard", sides=14)
    for i in range(12):
        a = TAU * i / 12
        d = V((math.cos(a), 0, math.sin(a)))
        k.beam(c + d * .48, c + d * .8, .14, .08, "mustard", segs=1, bow=0, taper=.5)
    for x_ in (-1.9, 0, 1.9):
        k.tube([(x_, -2.5, zz + 1.3 + .5 * (x_ == 0)), (x_, -2.6, zz + 2.2 + .5 * (x_ == 0))], .06, "mustard", sides=5); k.jar((x_, -2.6, zz + 2.4 + .5 * (x_ == 0)), .36)
    k.tube([(.9, 1.2, zz), (.9, 1.2, zz + 2.2)], .2, "iron", sides=8); k.smoke = [(.9, 1.2, zz + 2.3)]
    k.beam((0, .2, zz + .06), (0, .2, zz + .1), 2 * w + .8, 4.6, "@deck0", segs=1)
    door(k, -.8, -2.02, .4, 1.0, 1.75)
    k.bend(start, lambda p: (p.x, p.y - .035 * (p.z ** 1.3) * (1 if p.y < 0 else .6), p.z))


def heap(k, z, n=3):
    """Boats, one on another, every one somebody's floor."""
    zz, mats = .0, [("@wall0", "cream", "@wall0"), ("coral", "@wall1", "coral"), ("teal", "cream", "teal"), ("mustard", "@wall1", "mustard")]
    for i in range(-1, 2):
        k.beam((i * 1.9, -1.4, .3), (i * 1.9, 1.4, .3), .7, .7, "@wall1", segs=1)
    for i in range(n):
        start = k.mark()
        L, W = 4.1 - .45 * i, 1.95 - .1 * i
        tub(k, L, W, mats[(i + k.r.randrange(2)) % 4], 1.15, .55, .5, .7)
        def fill(h, L=L, W=W, i=i):
            for x in (-1.1, 1.1) if i else (1.1,):
                round_window(k, (x, -W * .7 - .02, 1.75), (0, -1, 0), .42, mat="mustard", hood=False, box=True)
            for s in (-1, 1):
                round_window(k, (s * (L * .58 + .02), 0, 1.75), (s, 0, 0), .4, mat="mustard", hood=False)
            round_window(k, (0, W * .7 + .02, 1.75), (0, 1, 0), .42, mat="mustard", hood=False)
        room(k, L * .58, W * .7, .7, 2.0, "@wall1", fill=fill, damp=False)
        if i:
            door(k, 0, -W * .7, .7, .75, 1.35)
        turned(k, start, (.25 * (i % 2) - .1, 0), (0, 9, -8, 6)[i] + (180 if i % 2 else 0) * 0, zz + .6)
        zz += 2.35
    door(k, -1.0, -1.35, 1.3, .85, 1.35)
    steps(k, -1.5, -.5, -2.0, 1.35, 4, .32, "trim")
    for s in (-1, 1):
        stripes(k, (-2.0, 0, zz + 1.9), (2.0, 0, zz + 1.9), (2.1, s * 1.7, zz + .75), (-2.1, s * 1.7, zz + .75), 9)
    k.tube([(-2.1, 0, zz + 1.95), (2.1, 0, zz + 1.95)], .09, "mustard", sides=6)
    k.tube([(1.0, .5, zz + .6), (1.0, .5, zz + 2.7)], .15, "iron", sides=7); k.smoke = [(1.0, .5, zz + 2.8)]
    for i in range(1, n):                                                                          # the way up
        x = (-1) ** i * 1.6
        for s in (-.28, .28):
            k.tube([(x + s, -2.3, 2.35 * i - 1.1), (x + s, -1.75, 2.35 * i + 1.4)], .05, "brown", sides=5)
        for j in range(6):
            p = V((x, -2.3, 2.35 * i - 1.0)).lerp(V((x, -1.75, 2.35 * i + 1.3)), j / 5)
            k.beam(p - V((.28, 0, 0)), p + V((.28, 0, 0)), .07, .06, "tan", segs=1)


def pavilion(k, z, peaks=2, w=3.9, d=3.0):
    """The sort of tent that has a chandelier."""
    k.beam((0, 0, -.1), (0, 0, .28), 2 * w + .3, 2 * d + .3, "@deck0", segs=1, bow=0)
    xs = [(-w / 2, w / 2), (0,)][peaks == 1]
    hw = w / len(xs)
    for c in xs:
        n = 20
        sq = lambda a: 1 / max(abs(math.sin(a)), abs(math.cos(a))) ** .8
        rim = lambda a, q: V((c + math.sin(a) * hw * sq(a), -math.cos(a) * d * sq(a), q))
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n
            m = "@cloth_a" if i % 2 else "cream"
            mid = way((a + b) / 2)
            quadgrid(k, lambda f, g: rim(a + (b - a) * f, .28 + 2.5 * g) * 1.0, 1, 1, m, mid, lambda f, g: (.1 + .8 * g, .1 + .8 * f))
            H = lambda g: 2.75 + 3.6 * g ** 1.7
            quadgrid(k, lambda f, g: V((c, 0, H(g))).lerp(rim(a + (b - a) * f, H(g)) + (rim(a + (b - a) * f, 0) - V((c, 0, 0))) * .08, 1 - g * .97), 1, 5, m, mid + UP * .8, lambda f, g: (.1 + .8 * g, .1 + .8 * f))
            p, q = rim(a, 2.8) * 1.0, rim(b, 2.8)
            e = mid * .28
            k.poly([p + e, q + e, q + e - UP * .25, (p + q) / 2 + e - UP * .5, p + e - UP * .25], "mustard" if i % 2 else "@roof", thick=.04, towards=mid, edge="mustard")
        k.tube([(c, 0, 6.2), (c, 0, 7.5)], .07, "mustard", sides=6); bush(k, (c, 0, 6.5), .2, "mustard", 8); pennant(k, (c, 0, 7.5), 1.5, "coral" if c > 0 else "teal")
    x = -w / 2 if peaks == 2 else 0
    k.poly([(x - .8, -d - .06, .3), (x + .8, -d - .06, .3), (x + .55, -d - .06, 1.6), (x, -d - .06, 2.45), (x - .55, -d - .06, 1.6)], "ink")
    for s in (-1, 1):                                                                               # its flaps, tied back
        k.poly([(x + s * .05, -d - .1, 2.5), (x + s * .75, -d - .15, 1.5), (x + s * 1.1, -d - .45, .3), (x + s * 1.25, -d - .08, .3), (x + s * .9, -d - .08, 2.3)], "@cloth_a", thick=.05)
        k.tube([(x + s * .8, -d - .2, 1.45), (x + s * 1.2, -d - .15, 1.55)], .07, "mustard", sides=5)
    if peaks == 2:
        counter(k, .5, 3.3, -d - .55, .25, "fruit", out=.4, tall=2.2)
    for s in (-1, 1):
        for y in (-d * .6, d * .6):
            k.tube([(s * (w + .15), y, 2.7), (s * (w + 1.5), y * 1.15, .1)], .03, "rope", sides=3, caps=False); k.tube([(s * (w + 1.5), y * 1.15, -.1), (s * (w + 1.45), y * 1.15, .4)], .07, "brown", sides=5)
    for a, px in ((1, w), (-1, -w)):
        round_window(k, (px * 1.0, 0, 1.7), (a, 0, 0), .42, mat="mustard", hood=False)
    k.jar((x + .0, -d - .6, 2.75), .3); k.tube([(x, -d - .2, 3.2), (x, -d - .6, 3.15), (x, -d - .6, 2.95)], .03, "mustard", sides=4)


def luggage(k, z, n=4):
    """Somebody came for the weekend, in 1840."""
    zz = .1
    cases = [(2.9, 2.2, 2.5, "@wall0"), (2.5, 1.95, 1.75, "@roof"), (2.05, 1.8, 2.1, "@wall1"), (1.5, 1.45, 1.3, "@patch")]
    for i, (w, d, t, m) in enumerate(cases[:n]):
        start = k.mark()
        def fill(h, w=w, d=d, t=t, i=i):
            for x in ((1.2,) if i == 0 else (-w * .5, w * .5)):
                round_window(k, (x, -d - .02, t * .5), (0, -1, 0), .4, mat="mustard", hood=False, box=i == 1)
            for s in (-1, 1):
                round_window(k, (s * (w + .02), 0, t * .5), (s, 0, 0), .36, mat="mustard", hood=False)
            round_window(k, (0, d + .02, t * .5), (0, 1, 0), .4, mat="mustard", hood=False)
        room(k, w, d, 0, t, m, fill=fill, damp=i == 0, lid=m)
        for x in (-w * .82, w * .82) if i != 1 else (-w * .2, w * .2):                                  # straps
            k.beam((x, -d - .06, 0), (x, -d - .06, t), .28, .08, "brown", segs=1, bow=0); k.beam((x, -d, t + .05), (x, d, t + .05), .28, .08, "brown", face=UP, segs=1, bow=0); k.beam((x, d + .06, 0), (x, d + .06, t), .28, .08, "brown", face=(0, 1, 0), segs=1, bow=0)
            k.beam((x - .2, -d - .13, t * .78), (x + .2, -d - .13, t * .78), .34, .07, "mustard", segs=1, bow=0)
        for sx in (-1, 1):
            for sy in (-1, 1):                                                                        # brass corners
                for q in (.12, t - .12):
                    k.beam((sx * (w - .1), sy * (d - .1), q - .2), (sx * (w - .1), sy * (d - .1), q + .2), .5, .5, "mustard", segs=1, bow=0)
        k.beam((0, -d - .08, t * .9), (0, -d - .08, t * .9 + .01), 1.0, .1, "trim", segs=1)
        if i == 2:
            k.tube([(-.6, -d - .1, t * .62), (-.55, -d - .4, t * .6), (.55, -d - .4, t * .6), (.6, -d - .1, t * .62)], .09, "brown", sides=6)
        for j in range(3):                                                                           # where it has been
            x, q = k.r.uniform(-w * .7, w * .7), k.r.uniform(t * .2, t * .8)
            if abs(x - 1.2) > .6 and i != 1:
                a = k.r.uniform(-.4, .4)
                c = V((x, -d - .03, q))
                k.poly([c + V((math.cos(a + e) * .36, -.01, math.sin(a + e) * .28)) for e in (.6, 2.54, 3.74, 5.68)], CLOTHS[(j + i) % 7], thick=.02)
        turned(k, start, ((0, .2, -.25, .15)[i], (0, .05, .1, 0)[i]), (0, 7, -10, 14)[i], zz)
        zz += t + .06
    door(k, -.9, -2.2, .1, .95, 1.65)
    k.tube([(-.6, .5, zz), (-.6, .5, zz + 1.3)], .15, "iron", sides=7); k.smoke = [(-.6, .5, zz + 1.4)]
    k.tube([(.6, -.2, zz), (.6, -.2, zz + 1.9)], .05, "brown", sides=5)                                  # an umbrella, up, for a roof garden
    for i in range(8):
        a, b = TAU * i / 8, TAU * (i + 1) / 8
        c = V((.6, -.2, zz))
        k.poly([c + UP * 2.0, c + way(a) * 1.35 + UP * 1.45, c + way((a + b) / 2) * 1.3 + UP * 1.3, c + way(b) * 1.35 + UP * 1.45], "@cloth_a" if i % 2 else "cream", thick=.03, towards=way((a + b) / 2) + UP * 2, edge="cream")


def barrels(k, z, up=True):
    """Two below and one on top. It is very snug and everything rolls into the middle."""
    def one(c, r=1.55, L=2.5, seed=0):
        pr = [(-L, r * .84), (-L * .6, r * .96), (0, r * 1.03), (L * .6, r * .96), (L, r * .84)]
        n = 16
        for j in range(4):
            for i in range(n):
                a, b = TAU * i / n, TAU * (i + 1) / n
                f = lambda q, g: V((c[0] + math.sin(q) * (pr[j][1] + (pr[j + 1][1] - pr[j][1]) * g), c[1] + pr[j][0] + (pr[j + 1][0] - pr[j][0]) * g, c[2] - math.cos(q) * (pr[j][1] + (pr[j + 1][1] - pr[j][1]) * g)))
                quadgrid(k, lambda v, g: f(a + (b - a) * v, g), 1, 1, "@wall0" if (i + seed) % 2 else "@wall1", V((math.sin((a + b) / 2), 0, -math.cos((a + b) / 2))), lambda v, g: (.05 + .9 * (j + g) / 4, .1 + .8 * v))
        for y, rr in ((-L * .97, r * .87), (-L * .55, r * .99), (L * .55, r * .99), (L * .97, r * .87)):
            k.tube([(c[0] + math.sin(TAU * i / 16) * rr, c[1] + y, c[2] - math.cos(TAU * i / 16) * rr) for i in range(17)], .09, "mustard", sides=5, caps=False)
        for s in (-1, 1):
            k.poly([(c[0] + math.sin(TAU * i / 16) * r * .84, c[1] + s * L * .96, c[2] - math.cos(TAU * i / 16) * r * .84) for i in range(16)], "@roof", towards=(0, s, 0))
    for x in (-1.75, 1.75):
        one((x, 0, 1.75), seed=x > 0)
        for y in (-1.5, 1.5):
            k.beam((x - 1.2, y, .2), (x + 1.2, y, .2), .5, .6, "brown", segs=1)
    door(k, -1.75, -2.42, .62, .95, 1.4)
    round_window(k, (1.75, -2.42, 1.8), (0, -1, 0), .62, mat="mustard", hood=False, box=True)
    for s in (-1, 1):
        round_window(k, (s * 3.3, .0, 2.0), (s, 0, .1), .42, mat="mustard", hood=False); round_window(k, (s * 1.75, 2.42, 1.8), (0, 1, 0), .5, mat="mustard", hood=False)
    top = 3.3
    if up:
        one((0, .1, 4.45), 1.5, 2.3, 1); round_window(k, (0, -2.14, 4.5), (0, -1, 0), .6, mat="mustard", hood=False, box=True); round_window(k, (0, 2.34, 4.5), (0, 1, 0), .5, mat="mustard", hood=False)
        for s in (-1, 1):
            round_window(k, (s * 1.5, .1, 4.8), (s, 0, .2), .38, mat="mustard", hood=False)
        top = 6.0
    k.tube([(.5, .9, top - .2), (.5, .9, top + 1.3)], .16, "iron", sides=7); k.smoke = [(.5, .9, top + 1.4)]
    k.tube([(-2.9, -2.7, 0), (-2.9, -2.7, 1.3)], [.42, .46], "@roof", sides=10, cap="leaf"); k.tuft((-2.9, -2.7, 1.3), .9, 8)
    stripes(k, (-3.0, -2.35, 3.0), (-.5, -2.35, 3.0), (-.5, -3.5, 2.55), (-3.0, -3.5, 2.55), 7)
    if not up:                                                                                       # a deck on top, for the evenings
        k.beam((-2.9, 0, 3.35), (2.9, 0, 3.35), 3.6, .14, "@deck0", face=UP, segs=1); balustrade(k, (-2.9, -1.8), (2.9, -1.8), 3.42, .7)
        for i in range(5):
            k.jar((-2.4 + 1.2 * i, -1.8, 4.35), .18)


# --- The three at the far ends

def paper_lantern(k, p, r=.34, mat="glow", ln=.4):
    p = V(p)
    k.tube([p + UP * ln, p + UP * r], .015, "rope", sides=3, caps=False)
    k.lights = getattr(k, "lights", []) + [(*p, r)]
    k.tube([p + UP * r * q for q in (-1.05, -.8, 0, .8, 1.05)], [r * .35, r * .85, r, r * .85, r * .35], mat, sides=9)
    for q in (-1.05, 1.05):
        k.tube([p + UP * r * (q - .08), p + UP * r * (q + .08)], r * .42, "mustard", sides=7)
    k.tube([p - UP * r * 1.1, p - UP * r * 1.9], [.05, .09], "coral", sides=4)


def lantern_boat(k):
    """It sells light by the jar. You can see where it is from anywhere, which is the idea."""
    tub(k, 7.6, 2.6, ("@wall0", "mustard", "@wall0", "cream", "@wall1"), 1.7, .7, 1.2, 1.05)
    z = 1.05
    def fill(h):
        for x in (-1.9, 0, 1.9):
            for s in (-1, 1):
                round_window(k, (-3.2 + x, s * 1.72, z + 1.35), (0, s, 0), .5, mat="mustard", hood=False)
    room(k, 2.9, 1.7, z, 2.4, "@wall1", at=(-3.2, 0), fill=fill, damp=False)
    hipped(k, 2.9, 1.7, z + 2.4, 1.1, 1.8, .6, 3, "@roof", c=(-3.2, 0), over=.5)
    door(k, -.26, 0, z, .95, 1.75, turn=90)
    counter(k, .2, 3.8, -1.95, z - .05, "jars", out=.9, tall=2.3)
    k.tube([(1.6, .3, .3), (1.6, .3, 11.0)], [.28, .12], "brown", sides=9)
    mats = ("glow", "coral", "glow", "mustard", "glow", "teal", "glow", "red")
    i = 0
    for q, r in ((4.6, 3.6), (6.3, 3.0), (8.0, 2.3), (9.6, 1.5)):                                       # a tree of them
        n = max(4, int(r * 2.8))
        for j in range(n):
            a = TAU * (j + q) / n
            e = V((1.6, .3, q)) + way(a) * r
            k.tube([(1.6, .3, q - .5), V((1.6, .3, q)) + way(a) * r * .6 + UP * .1, e + UP * .35], [.08, .06, .04], "brown", sides=5, caps=False)
            paper_lantern(k, e - UP * .25, k.r.uniform(.3, .46), mats[i % 8]); i += 1
    paper_lantern(k, (1.6, .3, 11.5), .7, "glow")
    for s in (-1, 1):
        pts = k.drape((1.6, .3, 10.6), (s * 7.0 if s > 0 else -6.2, 0, 3.0 if s > 0 else z + 3.5), 1.3, .03, segs=9)
        for j in range(1, 9):
            paper_lantern(k, pts[j] - UP * .55, .27, mats[(i + j) % 8], .3)


def barge(k):
    """Carries vegetables. Ask anybody. Ask them quite quietly."""
    tub(k, 8.6, 3.0, ("ink", "@wall1", "brown", "@wall1"), 1.3, .7, .5, .9)
    z = .9
    for i in range(9):                                                                                # a tarpaulin, with shapes under it
        x0, x1 = -6.4 + 1.1 * i, -6.4 + 1.1 * (i + 1)
        hh = lambda x: 1.5 + .45 * math.sin(x * 1.7) + .35 * math.sin(x * .8 + 1)
        for s in (-1, 1):
            quadgrid(k, lambda f, g: V((x0 + (x1 - x0) * f, s * 2.1 * math.sin(g * math.pi / 2), z + hh(x0 + (x1 - x0) * f) * math.cos(g * math.pi / 2) ** .6)), 1, 4, ("green", "@patch", "green", "brown")[i % 4], (0, s, .8), lambda f, g: (.1 + .8 * g, .1 + .8 * f))
        k.drape((x0, -2.15, z + .2), (x1, -2.15, z + .2), .12, .035)
    for s, x in ((-1, -6.4), (1, 3.5)):
        k.poly([(x, 2.1 * math.sin(a), z + 1.55 * math.cos(a) ** .6 if abs(a) < 1.56 else z) for a in [(-1.57 + 3.14 * i / 8) for i in range(9)]], "brown", towards=(s, 0, 0))
    for e in (-.22, .22):                                                                              # the vegetables are looking at you
        k.tube([(3.53, -.9 + e, z + .55), (3.58, -.9 + e, z + .55)], .11, "glow", sides=7); k.tube([(3.58, -.9 + e, z + .55), (3.6, -.9 + e, z + .55)], .05, "ink", sides=5)
    def fill(h):
        for s in (-1, 1):
            round_window(k, (5.4, s * 1.42, z + 1.2), (0, s, 0), .38, mat="mustard", hood=False)
        round_window(k, (6.72, 0, z + 1.2), (1, 0, 0), .38, mat="mustard", hood=False)
    room(k, 1.3, 1.4, z, 1.9, "@wall1", at=(5.4, 0), fill=fill, damp=False)
    k.beam((5.4, 0, z + 1.98), (5.4, 0, z + 2.1), 3.1, 3.3, "@roof", segs=1, bow=0)
    k.tube([(5.9, .6, z + 2), (5.9, .6, z + 3.3)], .15, "iron", sides=7); k.smoke = [(5.9, .6, z + 3.4)]
    door(k, 4.06, -.2, z, .8, 1.45, turn=-90)
    for x, y, q in ((-7.3, -.8, 0), (-7.2, .5, 0), (-7.25, -.15, 1.05), (3.7, 1.9, 0)):
        k.tube([(x, y, z + q), (x, y, z + q + .5), (x, y, z + q + 1.0)], [.4, .5, .4], "@wall0", sides=10, cap="@wall1")
        for e in (.2, .8):
            k.tube([(x, y, z + q + e - .05), (x, y, z + q + e + .05)], .5, "iron", sides=10, caps=False)
    k.tube([(7.6, 0, 1.2), (7.9, 0, 3.2)], .06, "brown", sides=5); k.jar((7.9, -.15, 3.1), .26)


def perch(k):
    """Nobody has ever beaten him. He has had the steps taken out, to be looked up at from."""
    for x, y in ((-2.6, -2.2), (2.6, -2.2), (-2.6, 2.2), (2.6, 2.2)):
        k.tube([(x * 1.25, y * 1.2, -1.2), (x * .8, y * 1.05, 2.0), (x, y, 4.3)], [.22, .17, .2], "brown", sides=7)          # legs with knees
    k.beam((0, 0, 4.25), (0, 0, 4.5), 7.2, 6.2, "@deck0", segs=1, bow=0)
    z = 4.5
    def fill(h):
        for s in (-1, 1):
            sash(k, (s * 2.32, .3, z + 1.6), (s, 0, 0), .8, 2.0, "arch")
        sash(k, (1.25, -1.42, z + 1.6), (0, -1, 0), .8, 2.0, "arch"); sash(k, (0, 2.02, z + 1.6), (0, 1, 0), .8, 2.0, "arch")
    room(k, 2.3, 1.7, z, 3.1, "@wall0", at=(0, .3), fill=fill, damp=False)
    door(k, -.9, -1.42, z, .9, 2.2)
    for i in range(9):                                                                                   # reeds for a roof, combed
        for s in (-1, 1):
            x0, x1 = -2.9 + 5.8 * i / 9, -2.9 + 5.8 * (i + 1) / 9
            quadgrid(k, lambda f, g: V((x0 + (x1 - x0) * f, .3 + s * 2.5 * g, z + 5.3 - 2.5 * g ** .8 - .15 * (i % 2) * g)), 1, 3, "@roof" if i % 2 else "@patch", (0, s, 1), lambda f, g: (.1 + .8 * g, .1 + .8 * f))
    for s in (-1, 1):
        k.poly([(s * 2.3, -1.4, z + 3.0), (s * 2.3, 2.0, z + 3.0), (s * 2.3, .3, z + 5.0)], "@wall0", thick=.15, towards=(s, 0, 0))
    k.beam((-3.0, .3, z + 5.35), (3.0, .3, z + 5.35), .3, .25, "brown", face=UP, segs=1)
    b = V((0, .3, z + 5.4))                                                                              # himself, in iron, on the ridge
    k.tube([b, b + V((.1, 0, .9)), b + V((0, 0, 1.6))], [.05, .05, .06], "iron", sides=5); k.tube([b + V((.35, 0, 0)), b + V((.3, 0, .7)), b + V((.0, 0, .9))], .05, "iron", sides=5)
    k.tube([b + V((-1.1, 0, 1.5)), b + V((-.4, 0, 1.75)), b + V((.35, 0, 1.95)), b + V((.55, 0, 2.1))], [.03, .36, .32, .14], "iron", sides=8)
    k.tube([b + V((.5, 0, 2.05)), b + V((.9, 0, 2.5)), b + V((.55, 0, 2.95)), b + V((.8, 0, 3.4)), b + V((1.0, 0, 3.42))], [.14, .1, .09, .13, .12], "iron", sides=7)
    k.tube([b + V((1.05, 0, 3.42)), b + V((1.95, 0, 3.25))], [.09, .01], "mustard", sides=6)
    balustrade(k, (-3.5, -2.95), (3.5, -2.95), z, .8, .5, "trim")
    for s in (-1, 1):
        k.tube([(s * 3.3, -2.9, z + .8), (s * 3.3, -2.9, z + 2.4)], .06, "mustard", sides=5); k.jar((s * 3.3, -2.9, z + 2.55), .3)
    for i in range(7):                                                                                    # everything he has won
        k.tube([(-3 + i, -3.1, 4.3), (-3 + i, -3.1, 3.4 - .3 * (i % 3))], .02, "rope", sides=3, caps=False)
        bush(k, (-3 + i, -3.1, 3.2 - .3 * (i % 3)), .22, CLOTHS[i % 7], 7)


# --- Things that stand about

def lantern_pole(seed=1):
    """A crooked pole and a paper lantern. Light at (0, 2.85, 0.55)."""
    k = Kit(seed, .5, SKINS["open"])
    k.tube([(0, .1, -.5), (.05, .08, 1.8), (-.02, 0, 3.3), (0, -.55, 3.6)], [.1, .08, .07, .04], "brown", sides=6)
    paper_lantern(k, (0, -.55, 2.85), .4, "glow", .72)
    pennant(k, (0, .05, 3.5), .8, "@cloth_a", (1, .4, 0))
    return k


def flag_mast(seed=2, tall=9.0):
    """What the bunting is tied to."""
    k = Kit(seed, .4, SKINS["open"])
    k.tube([(0, 0, -1.5), (.05, 0, tall)], [.2, .1], "brown", sides=8)
    for i in range(6):
        k.tube([(0, 0, .6 + i * 1.3), (0, 0, 1.15 + i * 1.3)], .19 - .012 * i, CLOTHS[i % 7], sides=8, caps=False)
    bush(k, (.05, 0, tall + .15), .25, "mustard", 8); pennant(k, (.05, 0, tall - .2), 2.4, "coral", (1, .2, 0))
    return k


def gate(seed=3):
    """Mind your manners. No, really: mind them, they cost extra."""
    k = Kit(seed, .3, SKINS["open"])
    for s in (-1, 1):
        k.tube([(s * 7.0, 0, -2), (s * 6.9, 0, 6.6)], [.34, .24], "brown", sides=9); paper_lantern(k, (s * 6.0, -.1, 4.5), .55, "glow", .9); k.beam((s * 6.9, 0, 5.3), (s * 5.8, 0, 5.4), .14, .14, "brown", segs=1)
        bush(k, (s * 6.9, 0, 6.8), .36, "mustard", 9)
    n = 14
    for i in range(n):
        f, g = i / n, (i + 1) / n
        y = lambda t: 6.2 - 1.0 * math.sin(math.pi * t)
        x = lambda t: -6.8 + 13.6 * t
        for s in (-1, 1):
            k.poly([(x(f), .02 * s, y(f)), (x(g), .02 * s, y(g)), (x(g), .02 * s, y(g) - 1.25 - .3 * (i % 2 == 0)), ((x(f) + x(g)) / 2, .02 * s, y(f) - 1.75), (x(f), .02 * s, y(f) - 1.25 - .3 * (i % 2 == 0))], CLOTHS[(i * 3) % 7], towards=(0, s, 0))
    k.tube([(-6.8 + 13.6 * i / 12, 0, 6.2 - 1.0 * math.sin(math.pi * i / 12)) for i in range(13)], .06, "rope", sides=5, caps=False)
    for i in range(5):                                                                                       # a teapot's worth of gold stars
        k.poly([(-4 + 2 * i + math.cos(TAU * j / 10 + .31) * (.42 if j % 2 else .19), -.08, 4.7 + .28 * abs(i - 2) + math.sin(TAU * j / 10 + .31) * (.42 if j % 2 else .19)) for j in range(10)], "mustard", thick=.06, towards=(0, -1, 0))
    return k


def crates(seed=4):
    k = Kit(seed, .6, SKINS["open"])
    for x, y, q, s, t in ((-.6, 0, 0, 1.0, .1), (.55, .2, 0, .9, -.2), (-.1, .1, 1.0, .8, .4)):
        m = k.mark()
        k.beam((0, 0, 0), (0, 0, s), s, s, "@wall0", segs=1, bow=0, taper=0)
        for e in (-1, 1):
            k.beam((e * s * .42, -s / 2 - .03, 0), (e * s * .42, -s / 2 - .03, s), .12, .06, "@wall1", segs=1); k.beam((-s / 2, -s / 2 - .04, s * (.5 + e * .42)), (s / 2, -s / 2 - .04, s * (.5 + e * .42)), .12, .06, "@wall1", segs=1)
        turned(k, m, (x, y), math.degrees(t), q)
    k.tube([(1.3, -.5, 0), (1.3, -.5, .45), (1.3, -.5, .9)], [.32, .4, .32], "@roof", sides=9, cap="leaf"); k.tuft((1.3, -.5, .9), .7, 7)
    for i in range(5):
        bush(k, (-.1 + .28 * math.cos(i * 1.3), .1 + .28 * math.sin(i * 1.3), 1.9), .17, CLOTHS[i % 7], 7)
    return k


def buoy(seed=5):
    k = Kit(seed, .4, SKINS["open"])
    turnpot(k, (0, 0, 0), [(-.5, .4), (0, .85), (.35, .85), (.9, .4), (1.7, .22), (1.75, .1)], ("coral", "cream", "coral", "cream", "coral"), 12)
    k.jar((0, 0, 1.95), .24)
    return k


SHOPS = {"teapot": teapot, "teacup": teacup, "boot": boot, "carp": carp, "galleon": galleon, "junk": junk, "snail": snail, "tophat": tophat, "pumpkin": pumpkin, "cheese": cheese, "paddler": paddler, "gramophone": gramophone, "pie": pie}
PROPS = {"lantern_pole": lantern_pole, "flag_mast": flag_mast, "gate": gate, "crates": crates, "buoy": buoy}
HOUSES = {**{n: (n, {}, True) for n in SHOPS}, "stern": ("stern", {}, False), "stern_2": ("stern", dict(floors=2), False), "heap": ("heap", {}, False), "heap_2": ("heap", dict(n=2), False), "pavilion": ("pavilion", {}, False), "pavilion_2": ("pavilion", dict(peaks=1, w=2.7, d=2.7), False),
          "luggage": ("luggage", {}, False), "luggage_2": ("luggage", dict(n=3), False), "barrels": ("barrels", {}, False), "barrels_2": ("barrels", dict(up=False), False), "lantern_boat": ("lantern_boat", {}, True), "barge": ("barge", {}, True), "perch": ("perch", {}, False)}
FNS = {**SHOPS, "stern": stern, "heap": heap, "pavilion": pavilion, "luggage": luggage, "barrels": barrels, "lantern_boat": lantern_boat, "barge": barge, "perch": perch}
AFLOAT = {*SHOPS, "lantern_boat", "barge", "perch"}
ASKED = set(AFLOAT)
BOX = {"perch": [-3.8, 3.8, -3.4, 3.2]}


def make(name, seed, crook=.5, wet=False, **how):
    k = Kit(seed, crook, SKINS["open"])
    k.style = "market"
    FNS[name](k, **how) if name in AFLOAT else FNS[name](k, LAND, **how)
    return k
