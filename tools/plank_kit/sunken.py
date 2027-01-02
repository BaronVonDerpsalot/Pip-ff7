"""The Sunken Quarter's own buildings: a white stone city that went under, and what the sea has done with it since. Marble, gold that has not tarnished,
and coral in every window; and, among the ruins, the shells that later people made do with. Made from looks.py for the colours parts.SUNKEN.
Metres, z up, fronts face -y.   python3 tools/plank_kit/build.py sunken [model ...]"""
import math
from kit import Kit
import looks
from looks import *
from cypress import way, round_window

UP = V((0, 0, 1))


def room(*box, fill=None, **how):
    """looks.room, but what hangs on it is put where it is said to be, wherever the room has gone."""
    h = looks.room(*box, **how)
    if fill:
        fill(h)
    return h

CORALS = ("coral", "red", "@roof", "@patch", "mustard")


# --- What the sea put there

def branch(k, p, d, ln, r, mat, deep=3):
    """Coral, by the branch."""
    p, d = V(p), V(d).normalized()
    s = d.cross(UP if abs(d.z) < .9 else V((1, 0, 0))).normalized()
    u = d.cross(s)
    q = p + d * ln * .55 + s * k.r.uniform(-.1, .1) * ln
    e = p + d * ln
    k.tube([p, q, e], [r, r * .8, r * .62 if deep else r * .8], mat, sides=6 if r > .1 else 5)
    if not deep:
        return
    a0 = k.r.uniform(0, TAU)
    for i in range(3 if deep > 1 else 2):
        a = a0 + TAU * i / 3
        branch(k, e - d * r * .3, d * .9 + (s * math.cos(a) + u * math.sin(a)) * .75 + UP * .25, ln * k.r.uniform(.6, .8), r * .6, mat, deep - 1)


def fan(k, p, o, s, mat, up=UP):
    """A sea fan: one flat leaf of lace, standing across the stream."""
    p, o, up = V(p), V(o).normalized(), V(up).normalized()
    x = up.cross(o).normalized()
    at = lambda a, q: p + (up * math.cos(a) + x * math.sin(a)) * q * s
    rim = [at(-1.15 + 2.3 * i / 10, (.9 + .12 * math.sin(i * 2.1)) * (1 - .12 * abs(i - 5) / 5)) for i in range(11)]
    k.poly([p - up * .05 * s] + rim, mat, thick=.05 * s, towards=o, edge=mat)
    for i in range(0, 11, 2):
        k.tube([p, p.lerp(rim[i], .55) + o * .05 * s, rim[i] + o * .03 * s], [.06 * s, .04 * s, .02 * s], "cream", sides=4, caps=False)
        k.tube([p, p.lerp(rim[i], .55) - o * .09 * s, rim[i] - o * .07 * s], [.06 * s, .04 * s, .02 * s], "cream", sides=4, caps=False)


def sponge(k, p, s, mat, n=5):
    """Pipes of it, each with a dark mouth."""
    p = V(p)
    for i in range(n):
        a = TAU * i / n + .4
        q = p + way(a) * (.28 * s if i else 0)
        t = s * k.r.uniform(.7, 1.5)
        e = q + way(a) * .25 * s * t + UP * t
        k.tube([q - UP * .1, q.lerp(e, .6), e, e + UP * .05 * s], [.13 * s, .17 * s, .22 * s, .19 * s], mat, sides=8, cap="ink")


def star(k, p, o, r, mat="coral"):
    """A starfish, holding on."""
    p, o = V(p), V(o).normalized()
    s = (UP.cross(o) if abs(o.z) < .9 else V((1, 0, 0))).normalized()
    u = o.cross(s)
    a0 = k.r.uniform(0, 1)
    k.poly([p + o * .06 + (s * math.sin(a0 + TAU * i / 10) + u * math.cos(a0 + TAU * i / 10)) * r * (1 if i % 2 == 0 else .42) for i in range(10)][::1], mat, thick=.07, towards=o, edge=mat)


def weed(k, p, ln, o=(0, -1, 0), n=4):
    """Hangs where the water left it."""
    p, o = V(p), V(o).normalized()
    s = UP.cross(o).normalized()
    for i in range(n):
        q = p + s * k.r.uniform(-.35, .35)
        L = ln * k.r.uniform(.5, 1)
        k.sheet(q + o * .05, s * .22, V((0, 0, -L)) + o * .06, "green" if i % 2 else "leaf", waves=1, segs=2, depth=.05)


def growth(k, spots, s=1.0):
    """Coral at each place given: {where, which way out}, one sort after another."""
    for i, (p, o) in enumerate(spots):
        m = CORALS[(i + k.r.randrange(5)) % 5]
        j = (i + int(k.r.random() * 2)) % 4
        if j == 0:
            branch(k, p, V(o) + UP * .8, .75 * s, .13 * s, m, 2)
        elif j == 1:
            fan(k, p, V(o).cross(UP) + V(o) * .6, 1.25 * s, m, UP + V(o) * .5)
        elif j == 2:
            sponge(k, p, .75 * s, m)
        else:
            bush(k, V(p) + UP * .15 * s, .55 * s, m, 9, .7)


# --- What they built

def broken(k, a, b, z0, tops, o, mat="@wall0", thick=.42):
    """A wall with the top of it gone: how high it is, from a to b."""
    a, b = V((*a, 0)), V((*b, 0))
    n = len(tops) - 1
    for i in range(n):
        p, q = a.lerp(b, i / n), a.lerp(b, (i + 1) / n)
        k.poly([p + UP * z0, q + UP * z0, q + UP * tops[i + 1], p + UP * tops[i]], mat, thick=thick, towards=o, edge="trim")


def doorway(k, x, y, z, w=1.15, tall=2.1, mat="@door"):
    """A stone frame with a flat hood, and a later door that nearly fits."""
    k.poly([(x - w / 2, y - .05, z), (x + w / 2, y - .05, z), (x + w / 2, y - .05, z + tall), (x - w / 2, y - .05, z + tall)], mat, thick=.08)
    for s in (-1, 1):
        k.beam((x + s * (w / 2 + .14), y - .08, z), (x + s * (w / 2 + .14), y - .08, z + tall), .28, .26, "trim", segs=1, bow=0)
    k.beam((x - w / 2 - .4, y - .14, z + tall + .14), (x + w / 2 + .4, y - .14, z + tall + .14), .28, .42, "trim", segs=1, bow=0)
    k.beam((x - w / 2 - .55, y - .2, z + tall + .34), (x + w / 2 + .55, y - .2, z + tall + .34), .14, .6, "mustard", segs=1, bow=0)
    k.tube([(x + w * .3, y - .1, z + 1.0), (x + w * .3, y - .22, z + 1.0)], .07, "mustard", sides=6)
    k.beam((x - w * .8, y - .45, z - .1), (x + w * .8, y - .45, z - .1), .8, .24, "trim", face=UP, segs=1, bow=0)


def plinth(k, w, d, z, n=3, mat="trim"):
    """Steps all the way round."""
    for i in range(n):
        e = (n - 1 - i) * .34
        q = z * (i + 1) / n
        k.beam((0, -d - e, q - z / n / 2), (0, d + e, q - z / n / 2), 2 * (w + e), z / n + .02, mat, face=UP, segs=1, bow=0, taper=0)


def snapped(k, p, r, tall, mat="trim"):
    """What is left of a column."""
    p = V(p)
    z = lambda q: p + UP * q
    k.beam(z(.09) - V((r * 1.5, 0, 0)), z(.09) + V((r * 1.5, 0, 0)), .18, r * 3, mat, segs=1, bow=0)
    k.tube([z(.18), z(.4), z(tall)], [r * 1.3, r * 1.02, r * .98], mat, sides=10, caps=False)
    k.tube([z(tall - .02), z(tall) + V((r * .2, 0, r * .7))], [r * .98, r * .35], "@wall1", sides=10)


def temple(k, z, fallen=False):
    """Somebody important was worshipped here. Now somebody else dries their socks along the front."""
    w, d, tall = 4.1, 3.2, 5.0
    z = .75
    plinth(k, w + .35, d + .35, z)
    def fill(h):
        for s in (-1, 1):
            sash(k, (s * (w - 1.13), .3, z + 2.3), (s, 0, 0), .95, 1.9, "arch", sill=True)
        sash(k, (0, d - .88, z + 2.3), (0, 1, 0), .95, 1.9, "arch")
    room(k, w - 1.15, d - .9, z, tall, "@wall0", fill=fill)
    f = -d + .9
    doorway(k, 0, f - .02, z, 1.3, 2.6)
    for x in (-1.95, 1.95):
        round_window(k, (x, f, z + 2.5), (0, -1, 0), .5, mat="trim", hood=False)
    cols = [(x, -d) for x in (-w, -w / 3, w / 3, w)] + [(s * w, y) for s in (-1, 1) for y in (0, d)]
    gone = {(w / 3, -d), (w, -d), (w, 0)} if fallen else {(w, d)}
    for i, (x, y) in enumerate(cols):
        if (x, y) in gone:
            snapped(k, (x, y, z), .34, 1.0 + .7 * i % 2.3)
        else:
            column(k, (x, y, z), .34, tall, flare=1.5)
    t = z + tall
    lim = -w / 3 + .4 if fallen else w + .45
    k.beam((-w - .45, -d, t + .25), (lim, -d, t + .25), .55, .95, "trim", segs=1, bow=0)
    k.beam((-w, -d, t + .25), (-w, d, t + .25), .55, .95, "trim", face=(-1, 0, 0), segs=1, bow=0)
    k.beam((-w - .4, d, t + .25), (w + .4, d, t + .25), .55, .95, "trim", segs=1, bow=0)
    if not fallen:
        k.beam((w, -d, t + .25), (w, d * .3, t + .25), .55, .95, "trim", face=(1, 0, 0), segs=1, bow=0)
        pediment(k, w, -d - .3, t + .5, 1.9, .9, "@wall0", badge=lambda p: half_round(k, p, .62, "mustard", (0, -1, 0), d=.06))
        for s in (-1, 1):
            e = d * (1 if s < 0 else .1)
            slates(k, (s * (w + .5), -d, t + .55) if s > 0 else (-w - .5, e, t + .55), (s * (w + .5), e, t + .55) if s > 0 else (-w - .5, -d, t + .55), (0, e if s > 0 else -d, t + 2.5), (0, -d if s > 0 else e, t + 2.5), 5)
    else:
        broken(k, (-w, -d - .1), (0, -d - .1), t + .5, [t + .55, t + 1.3, t + 1.7, t + .8], (0, -1, 0), thick=.7)
        k.beam((w * .2, -d - 1.5, .2), (w + .7, -d - .8, .9), .6, .8, "trim", segs=1, bow=0)        # the rest of it, where it came down
        k.tube([(w + .9, -d + .2, .3), (w + 1.1, d - .6, .36)], .34, "trim", sides=10)
    growth(k, [((w - .2, d - .2, t + .5), (1, 1, 0)), ((-w, -d + .3, t + .55), (-1, -.4, 0)), ((w + .5, -d - .2, .2), (1, -1, 0)), ((-1.9, d, .5), (0, 1, 0))], 1.5)
    weed(k, (-w + 1.6, -d - .5, t + .1), 1.7); weed(k, (-w - .5, .9, t + .1), 1.5, (-1, 0, 0))
    star(k, (-w, -d - .36, z + 2.1), (0, -1, 0), .3); star(k, (1.2, f - .05, z + 4), (0, -1, 0), .34, "red")


def rotunda(k, z, r=3.0, tall=4.2):
    """A round one. The dome came in on one side, and the light does too."""
    z = .6
    for i in range(3):
        k.tube([(0, 0, z * i / 3 - .1), (0, 0, z * (i + 1) / 3)], r + 1.25 - i * .3, "trim", sides=24)
    n = 20
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: V((0, 0, z + tall * g)) + way(a + (b - a) * f) * (r - .5), 1, 2, k.row("@wall0") + "_up", way((a + b) / 2), lambda f, g: (.05 + .9 * g, .1 + .8 * abs((i + f) / 4 % 2 - 1)))
    for i in range(10):
        p = way(TAU * (i + .5) / 10) * (r + .25) + UP * z
        if i in (2, 3):
            snapped(k, p, .24, 1.2 + i * .5)
        else:
            column(k, p, .24, tall, flare=1.4)
    t = z + tall
    for q0, q1, e, m in ((0, .5, .45, "trim"), (.5, .66, .7, "mustard")):
        k.tube([(0, 0, t + q0), (0, 0, t + q1)], r + e, m, sides=24)
    R, H = r + .1, 3.1
    at = lambda a, t_: way(a) * R * math.cos(t_ * math.pi / 2) ** .85 + UP * (t + .6 + H * math.sin(t_ * math.pi / 2))
    G = 16
    for i in range(G):                                                        # the dome, with a bite out of it
        m = 6
        if i in (2, 3, 4):
            m = (3, 1, 2)[i - 2]
        a, b = TAU * (i - .5) / G, TAU * (i + .5) / G
        for o, e, c in ((1, 0, "@roof" if i % 2 else "@patch"), (-1, .18, "grey2")):
            quadgrid(k, lambda f, g: at(a, g * m / 6).lerp(at(b, g * m / 6), f) * (1 - e * .05), 1, m, c, (way((a + b) / 2) + UP * .5) * o, lambda f, g: (.9 - .8 * g * m / 6, .15 + .7 * f))
        if i % 2 == 0 and m == 6:
            k.tube([at(a, j / 6) for j in range(7)], .07, "mustard", sides=4, caps=False)
    k.tube([(0, 0, t + .6 + H + q) for q in (-.1, .2, .4, .8)], [.5, .4, .55, .05], "mustard", sides=8)
    branch(k, way(1.2) * 1.2 + UP * (t + .5), way(1.2) + UP * 2.2, 1.6, .28, "coral", 3)
    doorway(k, 0, -r + .46, z, 1.2, 2.3)
    for a in (.95, -.95, 1.9, -1.9, 3.1):
        round_window(k, way(a) * (r - .5) + UP * (z + 2.1), way(a), .5, mat="trim", hood=False)
    growth(k, [(way(-.9) * (r + 1) + UP * .3, way(-.9)), (way(2.4) * (r + .9) + UP * .3, way(2.4)), (way(-2.2) * (r + .6) + UP * (t + .6), way(-2.2))], 1.3)
    weed(k, way(-.5) * (r + .7) + UP * (t + .5), 1.6, way(-.5))


def whorl(k, skin, core, n, m, mat):
    """The tube of a shell, from rings: skin(along, round), 0 to 1 and 0 to TAU. Tubes of the kit's own come apart on a bend this tight."""
    for i in range(n):
        for j in range(m):
            a, b = TAU * j / m, TAU * (j + 1) / m
            mid = skin((i + .5) / n, (a + b) / 2)
            quadgrid(k, lambda f, g: skin((i + g) / n, a + (b - a) * f), 1, 1, mat(i), mid - core((i + .5) / n), lambda f, g: (.1 + .8 * g, .1 + .8 * abs((j + f) / 3 % 2 - 1)))


def nautilus(k, z, s=1.0, turns=2.35):
    """A shell the size of a house. What lived in it moved somewhere bigger."""
    c = V((-.35 * s, 0, 3.75 * s))
    N = int(turns * 16)
    at = lambda a: (c + V((math.cos(a), 0, math.sin(a))) * (.42 * s * math.exp(.145 * a)), .36 * s * math.exp(.142 * a))
    a1 = TAU * turns
    ring = lambda a, b: at(a)[0] + (V((math.cos(a), 0, math.sin(a))) * math.cos(b) + V((0, 1, 0)) * math.sin(b)) * at(a)[1]
    whorl(k, lambda f, b: ring(a1 * f, b), lambda f: at(a1 * f)[0], N, 14, lambda i: ("@roof", "cream", "cream", "@roof", "@patch", "cream")[i % 6] if i < N - 3 else "cream")
    p, r = at(a1)
    d = V((-math.sin(a1), 0, math.cos(a1)))
    u = V((math.cos(a1), 0, math.sin(a1)))
    lip = [p + d * .15 + (u * math.cos(TAU * i / 18) + V((0, 1, 0)) * math.sin(TAU * i / 18)) * r * 1.03 for i in range(19)]
    k.tube(lip, .2 * s, "mustard", sides=7, caps=False)
    k.poly([p + d * .02 + (u * math.cos(TAU * i / 16) + V((0, 1, 0)) * math.sin(TAU * i / 16)) * r * .96 for i in range(16)], "@patch", towards=d)
    for i in range(6):                                                         # and what is left of its ceiling
        k.tube([p + d * .1 + u * (r * .8 - i * r * .3) + V((0, -r * .6, 0)), p + d * .1 + u * (r * .8 - i * r * .3) + V((0, r * .6, 0))], .07 * s, "cream", sides=5)
    k.beam((0, 0, -.3), (0, 0, .75), 3.6 * s, 3.0 * s, "@wall1", segs=1, bow=0)                 # a stone to keep it from rolling
    k.beam((0, 0, .7), (0, 0, .95), 4.0 * s, 3.3 * s, "trim", segs=1, bow=0)
    q, rr = at(a1 - math.pi * .5 - .35 + 0)
    f = -2.1 * s
    k.beam((.1, f + .8, 0), (.1, f + .8, 2.75), 1.9, 1.7, "@wall0", segs=1, bow=0)
    half_round(k, (.1, f - .05, 2.75), .95, "@wall0", (0, -1, 0), thick=1.6, edge="trim")
    doorway(k, .1, f - .08, .1, 1.05, 2.0)
    for a, e in ((a1 - 4.3, .9), (a1 - 3.4, .9), (a1 - 2.5, .9), (a1 - .75, .9), (a1 - 5.1, .9)):
        q, rr = at(a)
        for y in (-1, 1):
            o = V((0, y, 0)) + (q - c).normalized() * .35
            round_window(k, q + o.normalized() * rr * .96, o, min(.5, rr * .36) * 1.0, mat="mustard", hood=False)
    growth(k, [((-2.3 * s, -1.2, .4), (-1, -1, 0)), ((2.1 * s, .8, .5), (1, .6, 0)), ((-1.4 * s, 1.6, .3), (-.4, 1, 0))], 1.3)


def conch(k, z, tall=11.5, r=2.5):
    """A tower nobody had to build: it only wanted stairs."""
    turns, N = 6, 96
    R = lambda t: r * (1 - t) ** 1.05 + .06
    Z = lambda t: .9 + (tall - 1.2) * (1 - (1 - t) ** 1.5) 
    hub = lambda t: way(-TAU * turns * t) * R(t) * .62 + UP * Z(t)
    whorl(k, lambda t, b: hub(t) + (way(-TAU * turns * t) * math.cos(b) + UP * math.sin(b) * 1.15) * (R(t) * .66 + .05), hub, N, 9, lambda i: "cream" if i % 4 else "@roof")
    for i in range(N):
        t0 = i / N
        f = lambda t: way(-TAU * turns * t) * R(min(t, 1)) * .62 + UP * Z(min(t, 1))
        if i % 4 == 0 and i < 74:                                                # knobs up the edge of it
            o = way(-TAU * turns * t0)
            p = f(t0) + o * R(t0) * .6 + UP * R(t0) * .2
            k.tube([p, p + (o + UP * .5) * (.42 * R(t0) / r + .1)], [.2 * R(t0) / r + .05, .02], "@patch", sides=6)
    k.tube([(0, 0, -.3), (0, 0, 1.0)], [r * 1.15, r * 1.02], "@wall1", sides=16)
    k.tube([(0, 0, .9), (0, 0, 1.15)], r * 1.1, "trim", sides=16)
    k.beam((0, -r * .55, 0), (0, -r * .55, 2.5), 1.8, 2.4, "@wall0", segs=1, bow=0)
    f = -r * .55 - 1.24
    half_round(k, (0, f, 2.5), .9, "@wall0", (0, -1, 0), thick=1.4, edge="trim")
    doorway(k, 0, f - .06, .1, 1.05, 2.0)
    for i, (a, q) in enumerate(((1.0, .1), (-.9, .2), (.25, .3), (2.6, .26), (-2.2, .36), (-.4, .46), (1.3, .5))):
        o = way(a)
        round_window(k, o * (R(q) * 1.22) + UP * (Z(q) + .15), o, .46 - .25 * q, mat="mustard", hood=False)
    k.tube([(0, 0, tall - .3), (0, 0, tall + .7)], .05, "mustard", sides=5)
    k.jar((0, 0, tall + .62), .34)
    growth(k, [((-r, -.9, .5), (-1, -.5, 0)), ((r, 1, .5), (1, .6, 0))], 1.4)


def insula(k, z, floors=3, w=2.7, d=2.5, tilt=.05):
    """A street of these once, six to a side and a baker at the bottom. It leans, but it has leaned for a thousand years."""
    z = .4
    plinth(k, w + .3, d + .3, z, 1)
    start = k.mark()
    zz = z
    for n in range(floors):
        t = (3.1, 2.8, 2.6)[n]
        last = n == floors - 1
        def fill(h, n=n, zz=zz):
            for x in ((-1.35, 1.35) if n else (1.35,)):
                sash(k, (x, -d - .02, zz + 1.5), (0, -1, 0), .95, 1.5, ("flat", "arch", "arch")[n], balcony=n == 1 and x > 0)
            for s in (-1, 1):
                sash(k, (s * (w + .02), 0, zz + 1.5), (s, 0, 0), .9, 1.4, "arch")
            sash(k, (0, d + .02, zz + 1.5), (0, 1, 0), .9, 1.4, "arch")
        room(k, w, d, zz, t, "@wall0", fill=fill, damp=n == 0)
        quoins(k, w, d, zz, t)
        zz += t
        cornice(k, w, d, zz - .1, out=.3, teeth=n == 0)
    doorway(k, -1.2, -d - .03, z, 1.05, 2.0)
    T = [zz + q for q in (2.3, 2.0, 1.1, .5, .15)]                                                 # the floor that isn't there
    broken(k, (-w, -d + .2), (w * .7, -d + .2), zz, T, (0, -1, 0)); broken(k, (-w + .2, -d), (-w + .2, d), zz, [zz + 2.3, zz + 2.5, zz + 1.6, zz + 1.9], (-1, 0, 0))
    broken(k, (-w, d - .2), (w * .1, d - .2), zz, [zz + 1.9, zz + .9, zz + .2], (0, 1, 0))
    k.poly([(-w, -d, zz + .04), (w, -d, zz + .04), (w, d, zz + .04), (-w, d, zz + .04)], "@wall1", towards=UP)
    branch(k, (w * .35, .2, zz - .1), (.25, -.1, 1), 1.45, .24, CORALS[floors], 3)
    growth(k, [((-w + .5, d - .6, zz), (-.3, .6, 0)), ((w + .1, -d + .6, z + 3.2), (1, -.3, 0)), ((w + .4, d * .5, .2), (1, .3, 0)), ((w * .5, -d - .5, .2), (.2, -1, 0))], 1.15)
    weed(k, (-.1, -d - .4, z + 5.9 if floors > 2 else zz - .1), 1.5); weed(k, (-w - .35, .8, zz - .1), 2.0, (-1, 0, 0))
    star(k, (.1, -d, z + 2.3), (0, -1, 0), .3, "coral")
    k.bend(start, lambda p: (p.x + (p.z - z) * tilt, p.y, p.z - p.x * tilt))


def stairhead(k, z, r=1.9, tall=7.2):
    """A tower with its stairs on the outside. They go up past the top of it, and then they stop."""
    n = 18
    tops = [tall + 1.4 * math.sin(i * .9) * (1 if i < 9 else .4) - (2.2 if i in (4, 5) else 0) for i in range(n + 1)]
    tops[n] = tops[0]
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: way(a + (b - a) * f) * r * (1.06 - .1 * g) + UP * (tops[i] + (tops[i + 1] - tops[i]) * f) * g, 1, 3, k.row("@wall0") + "_up", way((a + b) / 2), lambda f, g: (.05 + .9 * g, .1 + .8 * abs((i + f) / 4 % 2 - 1)))
        quadgrid(k, lambda f, g: way(a + (b - a) * f) * r * .8 + UP * (tall - 2.4 + (tops[i] + (tops[i + 1] - tops[i]) * f - tall + 2.4) * g), 1, 1, "@wall1", -way((a + b) / 2), lambda f, g: (.1 + .8 * g, .1 + .8 * f))
        quadgrid(k, lambda f, g: way(a + (b - a) * f) * r * (.8 + .16 * g) + UP * (tops[i] + (tops[i + 1] - tops[i]) * f), 1, 1, "trim", UP, lambda f, g: (.1 + .8 * f, .1 + .8 * g))
    k.poly([way(TAU * i / 12) * r * .85 + UP * (tall - 2.3) for i in range(12)], "@wall1", towards=UP)
    k.tube([(0, 0, -.2), (0, 0, .5)], r + .4, "trim", sides=18)
    m = 30
    for i in range(m):
        a = .55 + TAU * 1.28 * i / m
        q = .55 + (tall + 1.2) * i / m
        o = way(a)
        k.beam(o * r * .9 + UP * q, o * (r + 1.05) + UP * q, .5, .22, "trim", face=UP, segs=1, bow=0)
        if i % 3 == 0:
            k.tube([o * (r + .95) + UP * (q + .08), o * (r + .95) + UP * (q + .95)], .05, "mustard", sides=5)
    rail = [way(.55 + TAU * 1.28 * i / m) * (r + .95) + UP * (.55 + (tall + 1.2) * i / m + .95) for i in range(m)]
    k.tube(rail, .06, "mustard", sides=5, caps=False)
    e = .55 + TAU * 1.28 * (m - 1) / m
    k.jar(way(e) * (r + .6) + UP * (tall + 2.0), .3)
    doorway(k, 0, -r - .05, .5, 1.05, 2.0)
    for a, q in ((.0, 4.0), (-1.0, 2.2), (2.2, 1.9), (-2.1, 3.6), (1.3, 5.6)):
        round_window(k, way(a) * r * 1.0 + UP * q, way(a), .42, mat="trim", hood=False)
    branch(k, (.2, .1, tall - 2.4), (.1, .2, 1), 1.9, .3, "@roof", 3)
    growth(k, [((-r - .5, -.8, .3), (-1, -.4, 0)), ((.6, r + .5, .3), (.2, 1, 0))], 1.3)


def clam(k, z, r=3.3, pearl=1.25):
    """It opened one morning and hasn't shut since. The light is not a lamp."""
    n, rings = 28, 7
    def half(tip, up, h, m, inside):
        """One valve: a bowl of ribs, hinged at the back."""
        def at(a, g, e=0.0):
            rib = 1 + .07 * math.cos(a * 9) * g
            q = V((math.sin(a) * r * 1.12 * g * rib, -math.cos(a) * r * g * rib, h * (g ** 2.6) + e + .3 * math.cos(a * 9) * g ** 4))
            p = V((q.x, q.y - r * .92, q.z))
            c, s = math.cos(tip), math.sin(tip)
            return V((p.x, p.y * c - p.z * s * up + r * .92, (p.y * s * up + p.z * c) )) 
        return at
    low = half(0, 1, 2.0, "@roof", "cream")
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        for o, e, m in ((-1, 0, "@roof"), (1, .16, "@patch" if i % 2 else "cream")):
            quadgrid(k, lambda f, g: low(a + (b - a) * f, .05 + .95 * g, e) + UP * .35, 1, rings, m, UP * o, lambda f, g: (.1 + .8 * g, .1 + .8 * abs((i + f) / 3 % 2 - 1)))
    top = half(math.radians(-58), 1, 1.7, "", "")
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        for o, e, m in ((1, .16, "@roof"), (-1, 0, "@patch" if i % 2 else "cream")):
            quadgrid(k, lambda f, g: V((1, 1, 1)) * 0 + (lambda q: V((q.x, q.y, q.z)))(top(a + (b - a) * f, .05 + .95 * g, e)) + UP * .55, 1, rings, m, V((0, .8, .6)) * o, lambda f, g: (.1 + .8 * g, .1 + .8 * abs((i + f) / 3 % 2 - 1)))
    k.tube([(-1.3, r * .92, .5), (1.3, r * .92, .5)], .45, "@wall1", sides=8)
    k.tube([(0, 0, -.3), (0, 0, .6)], [r * .75, r * .6], "@wall1", sides=14)
    c = V((0, -.1, .95 + pearl))
    k.tube([c + UP * pearl * math.sin(q) for q in (-1.5, -1.1, -.6, 0, .6, 1.1, 1.5)], [pearl * math.cos(q) for q in (-1.5, -1.1, -.6, 0, .6, 1.1, 1.5)], "glow", sides=16)
    for i in range(7):                                                             # a frill of soft stuff round it
        a = TAU * i / 7
        k.tube([way(a) * 1.3 + UP * .6, way(a) * 1.9 + UP * 1.1, way(a + .3) * 2.1 + UP * 1.5], [.2, .16, .08], "red" if i % 2 else "coral", sides=6)
    growth(k, [((-r * .9, .9, .2), (-1, .3, 0)), ((r * .95, .6, .2), (1, .2, 0))], 1.3)


def aqueduct(k, z, tall=8.6):
    """Brought water to a city that turned out to have plenty."""
    w, d = 4.9, 1.5
    for i, x in enumerate((-w, 0, w)):
        k.beam((x, 0, -.3), (x, 0, tall - 2.6), 1.5, 2 * d, "@wall0", segs=1, bow=0, tide=True)
        k.beam((x, 0, .25), (x, 0, .7), 1.9, 2 * d + .4, "trim", segs=1, bow=0)
        k.beam((x, 0, tall - 2.75), (x, 0, tall - 2.45), 1.9, 2 * d + .4, "trim", segs=1, bow=0)
    def span(x0, x1, top, lim=1.0):
        m, r = 10, (x1 - x0) / 2
        c = (x0 + x1) / 2
        for i in range(m):
            if i / m >= lim:
                break
            a, b = math.pi * (1 - i / m), math.pi * (1 - (i + 1) / m)
            p = lambda q: (c + math.cos(q) * r, tall - 2.6 + math.sin(q) * r * .8)
            (ax, az), (bx, bz) = p(a), p(b)
            for o in (-1, 1):
                k.poly([(ax, o * d, az), (bx, o * d, bz), (bx, o * d, top), (ax, o * d, top)], "@wall0", thick=.1, towards=(0, o, 0))
            k.poly([(ax, -d, az), (bx, -d, bz), (bx, d, bz), (ax, d, az)], "@wall1", towards=(0, 0, -1))
            k.beam((ax, -d - .05, az), (bx, -d - .05, bz), .3, .2, "trim", segs=1, bow=0)
    span(-w + .75, -.75, tall); span(.75, w - .75, tall, .5)
    for x in (-w, 0):
        k.beam((x, 0, tall - 2.5), (x, 0, tall), 1.5, 2 * d, "@wall0", segs=1, bow=0)
    k.beam((-w - 1, -d, tall + .15), (2.1, -d, tall + .15), .35, .5, "trim", segs=1, bow=0); k.beam((-w - 1, d, tall + .15), (2.1, d, tall + .15), .35, .5, "trim", segs=1, bow=0)
    k.beam((-w - .8, 0, tall + .05), (2.0, 0, tall + .05), 2 * d, .2, "teal", face=UP, segs=1, bow=0)
    f = -d + .4                                                                   # the house under the first arch
    room(k, 1.72, d - .25, 0, tall - 2.6, "@odd0", at=(-w / 2, .1), fill=lambda h: [sash(k, (-w / 2 + x, -d + .33, 4.4), (0, -1, 0), .8, 1.3, "arch", box=True) for x in (-.8, .8)])
    half_round(k, (-w / 2, -d + .36, tall - 2.6), 1.7, "@odd0", (0, -1, 0), thick=.1)
    round_window(k, (-w / 2, -d + .3, tall - 2.1), (0, -1, 0), .5, mat="trim", hood=False)
    doorway(k, -w / 2, -d + .32, 0, 1.1, 2.1)
    k.tube([(w * .62, -1.0, .1), (w * .9, -2.4, .4)], .5, "trim", sides=8)
    k.beam((1.2, -2.0, .2), (2.9, -2.3, .5), .9, .8, "@wall0", segs=1, bow=0)
    growth(k, [((w, 0, tall - 2.4), (.5, -.3, 0)), ((2.0, -.6, tall + .2), (1, -.3, 0)), ((w + .8, -.7, .3), (1, -.6, 0)), ((-w, .9, tall + .2), (-1, .4, 0))], 1.35)
    weed(k, (-.5, -d - .3, tall - .1), 2.0); weed(k, (-w - .2, -d - .3, tall - .1), 1.5); weed(k, (1.4, -d - .2, tall - .1), 1.1)


def amphora(k, z, s=1.0, tip=.2):
    """Came off a ship as big as the town. It smells of olives on warm days."""
    start = k.mark()
    prof = [(.0, .7), (.7, 1.5), (2.0, 2.35), (3.3, 2.5), (4.4, 2.1), (5.3, 1.25), (5.9, .85), (6.9, .8), (7.3, 1.1), (7.5, 1.05)]
    n = 22
    mats = ["@wall0", "@wall0", "@roof", "@wall0", "@patch", "@wall0", "@wall0", "trim", "trim"]
    for j in range(len(prof) - 1):
        (q0, r0), (q1, r1) = prof[j], prof[j + 1]
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n
            quadgrid(k, lambda f, g: way(a + (b - a) * f) * (r0 + (r1 - r0) * g) + UP * (q0 + (q1 - q0) * g), 1, 1, mats[j], way((a + b) / 2) + UP * (r0 - r1) * .3, lambda f, g: (.1 + .8 * g, .1 + .8 * abs((i + f) / 4 % 2 - 1)))
    for q, r in ((2.0, 2.38), (3.3, 2.53), (4.4, 2.13), (5.3, 1.28)):
        k.tube([way(TAU * i / n) * r + UP * q for i in range(n + 1)], .1, "mustard", sides=5, caps=False)
    for i in range(11):                                                             # a wave all the way round it, in gold
        a = TAU * i / 11
        pts = [way(a + .1 * math.cos(t) * (1 - t / 7)) * 2.5 + UP * (2.65 + .3 * math.sin(t) * (1 - t / 7)) for t in (0, 1, 2, 3, 4, 5)]
        k.tube(pts, .055, "mustard", sides=4, caps=False)
    k.tube([(0, 0, 7.3), (0, 0, 7.48)], .82, "ink", sides=12)
    for x in (-1, 1):
        k.tube([(x * .8, 0, 6.8), (x * 1.9, 0, 6.9), (x * 2.35, 0, 6.0), (x * 2.15, 0, 4.9), (x * 2.0, 0, 4.4)], [.24, .22, .2, .22, .3], "trim", sides=8)
    for a in (.75, -.75, 2.2, -2.2, 3.1):
        round_window(k, way(a) * 2.3 + UP * 3.85, way(a) + UP * .25, .42, mat="mustard", hood=False)
    for a in (1.6, -1.6):
        round_window(k, way(a) * 2.1 + UP * 1.7, way(a), .4, mat="mustard", hood=False)
    sponge(k, (0, 0, 7.3), 1.1, "coral", 6)
    k.bend(start, lambda p: (p.x * s + p.z * tip * s, p.y * s, p.z * s - p.x * tip * s + .1))
    f = -2.25 * s
    k.beam((.25, f + .5, 0), (.25, f + .5, 2.55), 1.7, 1.7, "@wall1", segs=1, bow=0)
    half_round(k, (.25, f - .36, 2.55), .85, "@wall1", (0, -1, 0), thick=1.4, edge="trim")
    doorway(k, .25, f - .38, .1, 1.0, 1.95)
    for i in range(7):                                                               # dug in
        a = TAU * i / 7 + .5
        k.tube([way(a) * 1.9 - UP * .2, way(a) * 1.7 + UP * .45], [.75, .35], "@wall1", sides=6)
    growth(k, [((-2.4, .7, .2), (-1, .2, 0)), ((2.2, -1.4, .2), (1, -.7, 0))], 1.25)


def colossus(k, z, r=2.35, tall=7.0):
    """The bottom of a column. Nobody has worked out what it held up."""
    n = 16
    k.beam((0, 0, -.2), (0, 0, .55), 2 * r + 2.0, 2 * r + 2.0, "trim", segs=1, bow=0)
    k.tube([(0, 0, .55), (0, 0, .9), (0, 0, 1.15), (0, 0, 1.3)], [r + .75, r + .85, r + .6, r + .2], "trim", sides=20)
    T = [tall + 1.5 * math.sin(i * TAU / n + 1.0) + .35 * math.sin(i * 2.7) for i in range(n)] + [0]
    T[n] = T[0]
    for i in range(n):
        for j in range(3):                                                         # a flute is a scoop
            a, b = TAU * (i + j / 3) / n, TAU * (i + (j + 1) / 3) / n
            q = lambda f: r * (1 - .1 * math.sin(math.pi * ((j + f) / 3)))
            t = lambda f: T[i] + (T[i + 1] - T[i]) * (j + f) / 3
            quadgrid(k, lambda f, g: way(a + (b - a) * f) * q(f) + UP * (1.2 + (t(f) - 1.2) * g), 1, 3, k.row("@wall0") + "_up", way((a + b) / 2), lambda f, g: (.05 + .9 * g, .15 + .7 * ((j + f) / 3)))
        p = way(TAU * i / n) * r
        k.beam(p + UP * 1.2, p + UP * T[i], .2, .14, "trim", face=p, segs=1, bow=0)
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: way(a + (b - a) * f) * r * (1 - g) + UP * ((T[i] + (T[i + 1] - T[i]) * f) * (1 - g) + tall * .96 * g), 1, 1, "@wall1", UP, lambda f, g: (.1 + .8 * f, .1 + .8 * g))
    steps(k, -.7, .7, -r - .7, 1.25, 4, .36, "trim")
    k.beam((0, -r + .3, 1.2), (0, -r + .3, 3.9), 1.8, .8, "@wall1", segs=1, bow=0)
    doorway(k, 0, -r - .12, 1.25, 1.1, 2.1)
    for a, q in ((.8, 2.9), (-.8, 2.9), (.4, 5.2), (-.5, 5.0), (1.8, 4.4), (-1.9, 4.2), (3.0, 3.4)):
        sash(k, way(a) * (r - .05) + UP * q, way(a), .8, 1.3, "arch")
    branch(k, (.3, -.2, tall * .95), (.2, -.2, 1), 1.7, .3, "red", 3)
    growth(k, [((-r - .5, -r, .55), (-1, -1, 0)), ((r + .6, r * .5, .55), (1, .4, 0)), ((-.9, .6, tall), (-.5, .5, 0))], 1.3)
    weed(k, way(.5) * (r + .1) + UP * (T[1] - .1), 2.0, way(.5)); weed(k, way(-1.3) * (r + .1) + UP * (T[12] - .2), 1.8, way(-1.3))


# --- What the place is for

def library(k, z):
    """The Drowned Library. Its front held. Nothing behind it needed to."""
    w, d, tall = 8.6, 5.4, 9.0
    z = 1.6
    plinth(k, w + .3, d + 1.1, z, 5)
    def fill(h):
        for s in (-1, 1):
            for y in (-2.0, 1.2, 4.0):
                sash(k, (s * (w - .78), y, z + 4.4), (s, 0, 0), 1.4, 4.6, "arch", sill=False)
        for x in (-5.4, -1.8, 1.8, 5.4):
            sash(k, (x, d + .02, z + 4.4), (0, 1, 0), 1.4, 4.6, "arch", sill=False)
        for x in (-6.0, -3.2, 3.2, 6.0):
            sash(k, (x, -d + 1.38, z + 4.0), (0, -1, 0), 1.3, 4.2, "arch", sill=False)
    room(k, w - .8, d - .7, z, tall, "@wall0", at=(0, .7), fill=fill)
    f = -d + 1.38
    doorway(k, 0, f, z, 2.3, 4.4)
    for i, x in enumerate((-8, -4.9, -1.75, 1.75, 4.9, 8)):
        if i == 4:
            snapped(k, (x, -d - .5, z), .62, 3.6)
        else:
            column(k, (x, -d - .5, z), .62, tall, sides=14, flare=1.4)
    t = z + tall
    k.beam((-w - .5, -d - .5, t + .4), (3.6, -d - .5, t + .4), .9, 1.7, "trim", segs=1, bow=0); k.beam((7.2, -d - .5, t + .4), (w + .5, -d - .5, t + .4), .9, 1.7, "trim", segs=1, bow=0)
    k.beam((3.4, -d - 1.2, .8), (6.9, -d - 2.4, 1.3), .9, 1.5, "trim", segs=1, bow=0)
    for a, b in (((-w, -d), (-w, d)), ((w, -d), (w, d)), ((-w, d), (w, d))):
        o = V((a[0] + b[0], a[1] + b[1], 0))
        k.beam((a[0] * .96, a[1], t + .3), (b[0] * .96, b[1], t + .3), .7, 1.0, "trim", face=o, segs=1, bow=0)
    k.poly([(-w - .2, -d - .9, t + .85), (2.7, -d - .9, t + .85), (2.0, -d - .9, t + 2.1), (.4, -d - .9, t + 2.6), (0, -d - .9, t + 3.1)], "@wall0", thick=.8)
    k.beam((-w - .6, -d - .95, t + .9), (0, -d - .95, t + 3.4), .42, 1.4, "trim", segs=1, bow=0)
    k.beam((.2, -d - .95, t + 3.3), (1.2, -d - .95, t + 2.9), .42, 1.4, "trim", segs=1, bow=0)
    for i in range(5):                                                                # an open book, in gold, on the gable
        a = math.pi * (i + .5) / 5
        k.beam(V((-2.0, -d - 1.35, t + 1.35)), V((-2.0 + math.cos(a) * .95, -d - 1.35, t + 1.35 + math.sin(a) * .8)), .16, .1, "mustard", segs=1, bow=0)
    c, R = V((0, 1.0, 0)), 4.1                                                         # the drum, and half of the dome on it
    n = 24
    k.tube([c + UP * (t + .2), c + UP * (t + .7)], R + .5, "trim", sides=24)
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: c + way(a + (b - a) * f) * R + UP * (t + .6 + 2.3 * g), 1, 1, k.row("@wall0"), way((a + b) / 2), lambda f, g: (.1 + .8 * g, .1 + .8 * abs((i + f) / 4 % 2 - 1)))
        if i % 3 == 0:
            round_window(k, c + way(a) * R + UP * (t + 1.8), way(a), .55, mat="mustard", hood=False)
        elif i % 3 == 1:
            p = c + way(a + .13) * (R + .2) + UP * (t + .7)
            k.beam(p, p + UP * 2.1, .4, .4, "trim", face=p - c, segs=1, bow=0)
    k.tube([c + UP * (t + 2.8), c + UP * (t + 3.15)], R + .55, "trim", sides=24, caps=False)
    H = 4.0
    at = lambda a, q, e=0.0: c + way(a) * (R + .25 - e) * math.cos(q * math.pi / 2) ** .8 + UP * (t + 3.1 + (H - e) * math.sin(q * math.pi / 2))
    for i in range(n):
        m = (2, 1, 1, 2, 3, 5)[i - 2] if 2 <= i < 8 else 7
        a, b = TAU * i / n, TAU * (i + 1) / n
        for o, e, mm in ((1, 0, "@roof" if i % 4 < 2 else "@patch"), (-1, .25, "teal")):
            quadgrid(k, lambda f, g: at(a, g * m / 7, e).lerp(at(b, g * m / 7, e), f), 1, m, mm, (way((a + b) / 2) + UP * .5) * o, lambda f, g: (.9 - .8 * g * m / 7, .15 + .7 * f))
        if i % 2 == 0 and (m == 7 or i < 8):
            k.tube([at(a, j / 7) for j in range(8)], .09, "mustard", sides=4, caps=False)   # the ribs stayed up where the tiles didn't
    k.tube([c + UP * (t + 3.1 + H + q) for q in (-.1, .25, .5, .8, 1.0, 2.2)], [.7, .6, .3, .7, .4, .04], "mustard", sides=10)
    branch(k, c + way(1.3) * 1.6 + UP * (t + 2.6), way(1.3) + UP * 1.6, 2.6, .42, "coral", 4)
    growth(k, [((-w, -d - .4, t + .9), (-1, -.4, 0)), ((w, -d - .4, t + .9), (1, -.5, 0)), ((w * .8, d, t + .6), (.6, 1, 0)), ((-w * .8, d, t + .6), (-.6, 1, 0)), ((6.9, -d - 2, 1.0), (.4, -1, 0)), ((-w - .9, -d - 1.3, .4), (-1, -1, 0)), ((w + 1, .5, .4), (1, 0, 0))], 2.0)
    for x in (-7, -3.3, .6, 2.8):
        weed(k, (x, -d - 1.4, t), 2.8, n=5)
    for s in (-1, 1):
        frog(k, (s * 3.3, -d - 1.9, .9), 1.5, "trim", crown=s < 0)


def glass_garden(k, z):
    """Forty metres of white iron and sea glass, and a garden inside it that liked the change."""
    w, d = 20.0, 12.6
    k.beam((-w, 0, .1), (w, 0, .1), 2 * d, .5, "@wall1", face=UP, segs=1, bow=0, taper=0)
    for a, b in (((-w, -d), (w, -d)), ((w, -d), (w, d)), ((w, d), (-w, d)), ((-w, d), (-w, -d))):
        k.beam((*a, .7), (*b, .7), 1.3, .6, "@wall0", face=V((a[0] + b[0], a[1] + b[1], 0)), segs=1, bow=0)
        k.beam((*a, 1.42), (*b, 1.42), .2, .9, "trim", face=V((a[0] + b[0], a[1] + b[1], 0)), segs=1, bow=0)
    glass = ("teal", "@roof", "teal", "@patch", "cream", "teal")
    def panel(ps, o, i):
        h = (i * 7919 + 13) % 100
        if h < 24:
            return
        k.poly([V(p).lerp(sum((V(q) for q in ps), V((0, 0, 0))) / len(ps), .07) for p in ps], glass[h % 6], towards=o)
        k.poly([V(p).lerp(sum((V(q) for q in ps), V((0, 0, 0))) / len(ps), .07) - V(o) * .05 for p in ps], glass[h % 6], towards=-V(o))
    # a long vault, its ends, and a dome over the middle
    N, M = 14, 9
    eave, high = 4.4, 9.2
    arc = lambda j: (-d + .1 + (2 * d - .2) * j / M, eave + (high - eave) * math.sin(math.pi * j / M) ** .8)
    i = 0
    for a in range(N):
        x0, x1 = -w + 2 * w * a / N, -w + 2 * w * (a + 1) / N
        mid = 4 < a < N - 5
        for y, s in ((-d, -1), (d, 1)):
            i += 1
            k.beam((x0, y, 1.4), (x0, y, eave), .22, .22, "trim", segs=1, bow=0)
            if not (s < 0 and a in (6, 7)):
                k.poly([(x0 + .15, y, 1.55), (x1 - .15, y, 1.55), (x1 - .15, y, eave - .15), (x0 + .15, y, eave - .15)], "glass" if i % 3 else glass[i % 6], towards=(0, s, 0))
                k.beam(((x0 + x1) / 2, y + s * .05, 1.5), ((x0 + x1) / 2, y + s * .05, eave), .09, .1, "trim", segs=1, bow=0, skip="be")
                k.beam((x0, y + s * .05, 3.0), (x1, y + s * .05, 3.0), .09, .1, "trim", segs=1, bow=0, skip="be")
        if mid:
            continue
        for j in range(M):
            i += 1
            (y0, q0), (y1, q1) = arc(j), arc(j + 1)
            n = V((0, -(q1 - q0), y1 - y0)).normalized()
            panel([(x0 + .1, y0, q0), (x1 - .1, y0, q0), (x1 - .1, y1, q1), (x0 + .1, y1, q1)], n, i)
    for a in range(N + 1):
        if 5 < a < N - 5:
            continue
        x = -w + 2 * w * a / N
        k.tube([(x, *arc(j)) for j in range(M + 1)], .15 if a in (0, 5, N - 5, N) else .1, "trim", sides=5, caps=False)
    for j in range(M + 1):
        y, q = arc(j)
        for s in (-1, 1):
            k.tube([(s * w, y, q), (s * (w - 2 * w * 5 / N), y, q)], .09, "trim", sides=4, caps=False)
    for s in (-1, 1):                                                                # the ends, like fans
        for j in range(M):
            i += 1
            (y0, q0), (y1, q1) = arc(j), arc(j + 1)
            panel([(s * w, y0, q0), (s * w, y1, q1), (s * w, y1 * .45, eave + (q1 - eave) * .42), (s * w, y0 * .45, eave + (q0 - eave) * .42)], (s, 0, 0), i)
            k.tube([(s * w, 0, eave), (s * w, y0, q0)], .07, "trim", sides=4, caps=False)
            y = -d + 2 * d * (j + .5) / M
            k.poly([(s * w, y - 1.25, 1.55), (s * w, y + 1.25, 1.55), (s * w, y + 1.25, eave - .15), (s * w, y - 1.25, eave - .15)], "glass" if j % 2 else glass[j % 6], towards=(s, 0, 0))
        k.beam((s * w, -d, eave), (s * w, d, eave), .25, .25, "trim", face=(s, 0, 0), segs=1, bow=0)
    for y in (-d, d):
        k.beam((-w, y, eave), (w, y, eave), .28, .28, "trim", segs=1, bow=0)
    R, H = 7.4, 7.0                                                                  # the dome
    G, J = 16, 6
    at = lambda a, q: way(a) * V((1, 1, 0)).length * .7072 * R * math.cos(q * math.pi / 2) ** .75 + UP * (6.6 + H * math.sin(q * math.pi / 2))
    for g in range(G):
        a, b = TAU * g / G, TAU * (g + 1) / G
        k.beam(way(a) * R + UP * .2, way(a) * R + UP * 6.6, .26, .26, "trim", face=way(a), segs=1, bow=0)
        k.beam(way(a) * R + UP * 6.6, way(b) * R + UP * 6.6, .5, .4, "trim", face=way((a + b) / 2), segs=1, bow=0)
        k.tube([at(a, q / J) for q in range(J + 1)], .12, "mustard", sides=5, caps=False)
        i += 1
        panel([way(a) * R + UP * 4.6, way(b) * R + UP * 4.6, way(b) * R + UP * 6.3, way(a) * R + UP * 6.3], way((a + b) / 2), i)
        for q in range(J - 1):
            i += 1
            panel([at(a, q / J), at(b, q / J), at(b, (q + 1) / J), at(a, (q + 1) / J)], (way((a + b) / 2) + UP * (.2 + q * .3)).normalized(), i)
    k.tube([UP * (6.6 + H + q) for q in (-.3, .1, .4, .8, 1.1, 2.6)], [1.2, 1.0, .4, .8, .5, .05], "mustard", sides=12)
    start = k.mark()                                                                  # the porch you come to, at the end of the path
    for s in (-1, 1):
        column(k, (s * 2.1, -w - .9, 0), .32, 4.3)
        k.poly([(s * .02, -w - .12, .3), (s * 1.5, -w - .12, .3), (s * 1.5, -w - .12, 3.9), (s * .02, -w - .12, 3.9)], "@shutter", thick=.1)
        k.tube([(s * .2, -w - .2, 1.8), (s * .2, -w - .2, 2.4)], .06, "mustard", sides=5)
    pediment(k, 2.6, -w - 1.1, 4.5, 1.5, 1.6, "@wall0", badge=lambda p: star(k, p, (0, -1, 0), .55, "mustard"))
    turned(k, start, (0, 0), 90)
    for s in (-1, 1):                                                                 # and the one on the sea's side
        column(k, (s * 2.1, -d - .9, 0), .32, 4.3)
    pediment(k, 2.6, -d - 1.1, 4.5, 1.5, 1.6, "@wall0", badge=lambda p: star(k, p, (0, -1, 0), .55, "mustard"))
    big = V((0, 0, .3))
    for x in (-1, 1):
        k.poly([(x * .02, -d - .05, .3), (x * 1.5, -d - .05, .3), (x * 1.5, -d - .05, 3.9), (x * .02, -d - .05, 3.9)], "@shutter", thick=.1)
        k.tube([(x * .2, -d - .15, 1.8), (x * .2, -d - .15, 2.4)], .06, "mustard", sides=5)
    branch(k, big, (.05, 0, 1), 3.4, .7, "coral", 4)                                     # and what grew
    for j, (x, y) in enumerate(((-15, -5), (-12, 5), (-16.5, 6), (13, -6), (16, 3), (11.5, 6.5), (-8.8, -8), (8.8, -9))):
        if j % 3 == 2:
            fan(k, (x, y, .3), (.3, -1, 0), 4.2, CORALS[j % 5])
        elif j % 3 == 1:
            sponge(k, (x, y, .3), 2.4, CORALS[(j + 1) % 5], 7)
        else:
            branch(k, (x, y, .3), (.1, 0, 1), 2.3, .4, CORALS[(j + 2) % 5], 3)
    growth(k, [((-w - .4, -d - .3, .2), (-1, -1, 0)), ((w + .3, -d, .2), (1, -1, 0)), ((w, d, .3), (1, 1, 0)), ((-7, -d - .5, .2), (0, -1, 0)), ((9, -d - .5, .2), (0, -1, 0)), ((-w + 1, 0, high), (-.3, .2, 0))], 2.2)


def kitchen(k, z):
    """The side of it fell out a long while ago. The table is laid."""
    w, d, tall = 5.0, 3.9, 3.6
    z = .35
    plinth(k, w + .3, d + .3, z, 1)
    k.beam((-w, 0, z + .02), (w, 0, z + .02), 2 * d, .1, "@deck0", face=UP, segs=1, bow=0)
    t = z + tall
    wall = lambda a, b, tops, o: broken(k, a, b, z, [z + q for q in tops], o, "@wall0", .4)
    wall((-w, d), (w, d), [tall, tall, tall], (0, 1, 0)); wall((-w, -d), (-w, d), [tall, tall], (-1, 0, 0)); wall((w, -d), (w, d), [1.1, 2.2, tall, tall], (1, 0, 0))
    wall((-w, -d), (-w + 3.9, -d), [tall, tall, tall - .3, 2.4], (0, -1, 0)); wall((w - 1.6, -d), (w, -d), [.35, .7, 1.1], (0, -1, 0))
    doorway(k, -w + 1.3, -d - .22, z, 1.0, 2.0)
    sash(k, (-w - .22, .2, z + 1.9), (-1, 0, 0), .95, 1.3, "flat", box=True); sash(k, (1.9, d + .22, z + 2.0), (0, 1, 0), .95, 1.3, "flat"); sash(k, (-2.4, d + .22, z + 2.0), (0, 1, 0), .95, 1.3, "flat")
    slates(k, (w + .4, d + .5, t), (-w - .4, d + .5, t), (-w - .4, 0, t + 2.5), (w + .4, 0, t + 2.5), 5)
    slates(k, (-w - .4, -d - .5, t), (-.3, -d - .5, t), (1.6, 0, t + 2.5), (-w - .4, 0, t + 2.5), 5)
    for s in (-1, 1):
        k.poly([(s * w, -d if s < 0 else 0, t), (s * w, d, t), (s * w, 0, t + 2.4)], "@wall0", thick=.3, towards=(s, 0, 0))
    k.beam((-w - .5, 0, t + 2.55), (w + .5, 0, t + 2.55), .26, .3, "@patch", face=UP, segs=1, bow=0)
    for x in (1.2, 3.4):
        k.beam((x, -d * .9 + x * .2, t - .1), (x, 0, t + 2.35), .2, .24, "brown", segs=1)
    chimney(k, w - 1.0, d - .5, t + .6, 2.8, 2, "@wall1")
    c = V((w - 1.1, d - .7, z))                                                         # the stove
    k.beam(c, c + UP * 1.1, 1.5, .9, "green", segs=1, bow=0); k.beam(c - V((.9, .05, -1.15)), c + V((.9, -.05, 1.15)), .12, 1.1, "iron", segs=1, bow=0)
    k.tube([c + UP * 1.2, c + UP * 1.5, c + UP * 1.55], [.26, .28, .1], "mustard", sides=9)
    for x in (-.35, .35):
        k.poly([c + V((x - .25, -.5, .25)), c + V((x + .25, -.5, .25)), c + V((x + .25, -.5, .8)), c + V((x - .25, -.5, .8))], "mustard", thick=.05)
    q = V((1.5, -1.0, z))                                                                # the table, for two
    k.beam(q + V((-1.1, 0, .85)), q + V((1.1, 0, .85)), 1.2, .1, "tan", face=UP, segs=1)
    k.beam(q + V((-.55, 0, .91)), q + V((.55, 0, .91)), 1.3, .04, "@cloth_a", face=UP, segs=1)
    for x in (-.95, .95):
        for y in (-.45, .45):
            k.beam(q + V((x, y, 0)), q + V((x, y, .85)), .11, .11, "tan", segs=1)
    for s in (-1, 1):
        p = q + V((s * .55, 0, .95))
        k.tube([p, p + UP * .05], [.2, .25], "cream", sides=10)
        k.tube([p + V((0, .42, 0)), p + V((0, .42, .2))], [.07, .1], "teal", sides=7, cap="ink")
        e = q + V((s * 1.65, 0, 0))
        k.beam(e + V((0, 0, .5)) - V((.25, 0, 0)), e + V((.25, 0, .5)), .5, .08, "@shutter", face=UP, segs=1)
        k.beam(e + V((s * .22, 0, 0)), e + V((s * .25, 0, 1.2)), .46, .07, "@shutter", face=(s, 0, 0), segs=1)
        for y in (-.2, .2):
            k.beam(e + V((-s * .2, y, 0)), e + V((-s * .2, y, .5)), .07, .07, "@shutter", segs=1)
    k.jar(q + V((0, 0, 1.1)), .22)
    h = V((-.6, d - .5, z))                                                               # the dresser, and the clock she comes down to wind
    k.beam(h, h + UP * 2.4, 1.9, .5, "@shutter", segs=1, bow=0)
    for r_ in range(3):
        k.beam(h + V((-.9, -.32, .9 + .5 * r_)), h + V((.9, -.32, .9 + .5 * r_)), .06, .2, "cream", segs=1, bow=0)
        for i in range(5):
            p = h + V((-.7 + .35 * i, -.34, 1.06 + .5 * r_))
            k.tube([p, p - V((0, .04, 0))], .14, ("cream", "teal", "coral")[(i + r_) % 3], sides=9)
    p = V((-w + 1.3, -d - .42, z + 3.05))
    k.tube([p, p - V((0, .14, 0))], .42, "mustard", sides=14)
    k.poly([p + V((math.cos(TAU * i / 14) * .33, -.16, math.sin(TAU * i / 14) * .33)) for i in range(14)], "cream_dot")
    for a, l in ((.9, .26), (2.3, .18)):
        k.beam(p + V((0, -.18, 0)), p + V((math.cos(a) * l, -.18, math.sin(a) * l)), .05, .02, "ink", segs=1, bow=0)
    growth(k, [((w + .3, -d + .8, .2), (1, -.5, 0)), ((w - .7, -d - .3, .6), (.2, -1, 0)), ((-w - .4, d - .5, .2), (-1, .6, 0))], 1.0)


# --- Things that stand about

def coral_tree(seed=1, mat="coral", s=1.0):
    k = Kit(seed, .2, SKINS["open"])
    branch(k, (0, 0, -.2), (.06, .03, 1), 1.7 * s, .32 * s, mat, 4)
    for i in range(4):
        a = TAU * i / 4 + .5
        bush(k, way(a) * .55 * s + UP * .12, .36 * s, CORALS[i % 5], 8, .7)
    return k


def coral_fan(seed=2):
    k = Kit(seed, .2, SKINS["open"])
    fan(k, (0, 0, 0), (0, -1, 0), 2.6, "@roof"); fan(k, (.7, .5, 0), (.5, -1, 0), 1.7, "@patch"); fan(k, (-.8, -.35, 0), (-.4, -1, 0), 1.3, "coral")
    bush(k, (.2, -.2, .05), .5, "mustard", 9, .6)
    return k


def sponges(seed=3):
    k = Kit(seed, .2, SKINS["open"])
    sponge(k, (0, 0, 0), 1.5, "@patch", 7); sponge(k, (.9, -.5, 0), .9, "mustard", 5); bush(k, (-.8, -.4, .1), .55, "red", 10, .65)
    return k


def column_up(seed=4, tall=6.2, whole=True):
    k = Kit(seed, .3, SKINS["open"])
    column(k, (0, 0, 0), .42, tall, sides=12) if whole else snapped(k, (0, 0, 0), .42, tall)
    growth(k, [((0, 0, tall - .1), (.3, -.3, 0)), ((.5, -.4, .1), (1, -1, 0))], 1.1)
    return k


def column_down(seed=5):
    """In three drums, where it rolled."""
    k = Kit(seed, .3, SKINS["open"])
    for i, (x, a, ln) in enumerate(((-2.4, .1, 1.9), (0, -.12, 2.0), (2.5, .35, 1.7))):
        u = V((math.cos(a), math.sin(a), 0)) * ln / 2
        c = V((x, .25 * (i % 2), .42))
        k.tube([c - u, c + u], .46, "trim", sides=12, cap="@wall1")
    k.beam((3.9, .5, .1), (4.2, .6, 1.1), 1.2, .9, "mustard", segs=1, bow=0)
    growth(k, [((-1.2, -.3, .5), (0, -1, 0)), ((1.3, .4, .6), (0, 1, 0))], .9)
    return k


def ribs(seed=6, half=6.2, tall=7.6, n=1):
    """One pair of a whale's ribs, over the street."""
    k = Kit(seed, .2, SKINS["open"])
    for s in (-1, 1):
        pts = [(s * (half + .1), 0, -.4), (s * (half + .7), 0, tall * .3), (s * (half - .2), .1, tall * .64), (s * half * .55, .1, tall * .92), (s * .5, 0, tall)]
        k.tube(pts, [.42, .5, .44, .34, .16], "cream", sides=9)
        bush(k, (s * (half + .3), -.3, .1), .8, "red" if s > 0 else "@patch", 9, .6)
        weed(k, (s * half * .75, -.35, tall * .8), 2.0, n=5)
        star(k, (s * (half + .2), -.48, 2.2), (0, -1, 0), .36)
    return k


def spine(seed=7):
    """A bone of the back, to sit between the ribs along the top."""
    k = Kit(seed, .2, SKINS["open"])
    k.tube([(0, -.9, 0), (0, .9, 0)], [.5, .5], "cream", sides=9, cap="cream_dot")
    k.beam((0, 0, .3), (0, .25, 1.5), .5, .3, "cream", segs=1)
    return k


def idol(seed=8):
    """The great frog. He was facing the sea when it came, and he still looks as if he had meant it to."""
    k = Kit(seed, .2, SKINS["open"])
    k.beam((0, 0, -1), (0, 0, .7), 5.4, 5.0, "@wall1", segs=1, bow=0)
    start = k.mark()
    frog(k, (0, 0, .5), 4.6, "trim", crown=True)
    growth(k, [((-1.9, -.3, 3.1), (-1, -.2, 0)), ((1.2, .2, 6.4), (.3, .2, 0)), ((2.6, -.6, .9), (1, -.4, 0)), ((-2.4, -1.8, .7), (-.6, -1, 0))], 1.8)
    weed(k, (-.9, -2.4, 5.0), 1.6); weed(k, (1.3, -2.0, 4.6), 2.2)
    k.bend(start, lambda p: (p.x + p.z * .07, p.y + p.z * .05, p.z - p.x * .07))
    return k


def shell_lamp(seed=9):
    """A scallop on a crook of driftwood, with something in it that gives light. Light at (0, 2.75, -0.35)."""
    k = Kit(seed, .3, SKINS["open"])
    k.tube([(0, .3, -.3), (.05, .32, 1.5), (0, .2, 2.9), (0, -.1, 3.4), (0, -.35, 3.3)], [.14, .11, .1, .08, .05], "brown", sides=7)
    k.tube([(0, -.35, 3.3), (0, -.35, 3.05)], .025, "rope", sides=4)
    n = 9
    for i in range(n):
        a, b = -1.2 + 2.4 * i / n, -1.2 + 2.4 * (i + 1) / n
        for o in (-1, 1):
            f = lambda q, r: V((math.sin(q) * r, -.35 - o * (.12 + .18 * math.sin(r / .62 * math.pi)), 3.08 - math.cos(q) * r))
            quadgrid(k, lambda u, g: f(a + (b - a) * u, .62 * g), 1, 3, "@roof" if i % 2 else "cream", (0, -o, 0), lambda u, g: (.1 + .8 * g, .1 + .8 * u))
    k.tube([(0, -.35, q) for q in (2.42, 2.5, 2.7, 2.9, 2.98)], [.06, .2, .27, .2, .06], "glow", sides=9)
    for i in range(3):
        k.tube([(.16 * i - .16, .3 - .2 * i, -.1), (.16 * i - .16, .3 - .2 * i, .3)], [.3, .16], "@wall1", sides=6)
    return k


PROPS = {"coral_tree": coral_tree, "coral_tree_2": lambda: coral_tree(11, "red", .8), "coral_tree_3": lambda: coral_tree(12, "@patch", 1.25), "coral_fan": coral_fan, "sponges": sponges,
         "column_up": column_up, "column_stub": lambda: column_up(14, 2.6, False), "column_down": column_down, "ribs": ribs, "ribs_2": lambda: ribs(16, 6.2, 6.4), "spine": spine, "idol": idol, "shell_lamp": shell_lamp}
HOUSES = {"temple": ("temple", {}, False), "temple_2": ("temple", dict(fallen=True), False), "rotunda": ("rotunda", {}, False), "nautilus": ("nautilus", {}, False), "nautilus_2": ("nautilus", dict(s=.8), False),
          "conch": ("conch", {}, False), "conch_2": ("conch", dict(tall=8.5, r=2.9), False), "insula": ("insula", {}, False), "insula_2": ("insula", dict(floors=2, tilt=-.07), False),
          "stairhead": ("stairhead", {}, False), "clam": ("clam", {}, False), "aqueduct": ("aqueduct", {}, False), "amphora": ("amphora", {}, False), "amphora_2": ("amphora", dict(s=.82, tip=-.28), False),
          "colossus": ("colossus", {}, False), "library": ("library", {}, False), "glass_garden": ("glass_garden", {}, False), "kitchen": ("kitchen", {}, False)}
FNS = {f.__name__: f for f in (temple, rotunda, nautilus, conch, insula, stairhead, clam, aqueduct, amphora, colossus, library, glass_garden, kitchen)}
BOX = {"nautilus": [-3.9, 4.1, -3.1, 2.6], "nautilus_2": [-3.2, 3.3, -2.6, 2.1]}     # they stand on one stone, and spread above it
ASKED = {"library", "glass_garden", "kitchen"}


def make(name, seed, crook=.35, wet=False, **how):
    k = Kit(seed, crook, SKINS["open"])
    k.style = "sunken"
    FNS[name](k, WATER if wet else LAND, **how)
    return k
