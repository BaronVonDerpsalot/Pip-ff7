"""Croaksworth's Reach's own buildings: a place that is all front. Plaster the colours of sugared almonds, slate hats, gilt iron, columns on
anything that will hold still; and down in the flooded lanes, where nobody is meant to look, grand faces nailed to sheds.
Made from looks.py for the colours parts.REACH. Metres, z up, fronts face -y.   python3 tools/plank_kit/build.py reach [model ...]"""
import math
from kit import Kit
from looks import *


# --- The terraces

def rail_front(k, w, y, z, door_at, gap=.95):
    """Area railings: gilt spears on a stone kerb, with a way through to the door."""
    for a, b in ((-w, door_at - gap), (door_at + gap, w)):
        if b - a < .5:
            continue
        k.beam((a, y, z + .1), (b, y, z + .1), .2, .26, "trim", segs=1, bow=0)
        k.beam((a, y, z + .85), (b, y, z + .85), .06, .07, "@shutter", segs=1, bow=0)
        n = max(2, round((b - a) / .34))
        for i in range(n + 1):
            x = a + (b - a) * i / n
            k.tube([(x, y, z + .15), (x, y, z + .95), (x, y, z + 1.14)], [.028, .028, .002], "@shutter", sides=3, caps=False)


def townhouse(k, z, floors=3, hat="mansard", bays=3, bow=False, door_at=1, turret=False):
    """Three windows wide and as tall as the neighbours' plus one. hat: mansard, bell (a curly gable), temple or dome."""
    w, d = .2 + bays * .92, 2.5
    steps(k, door_at * .92 - .7, door_at * .92 + .7, -d - .1, z, 4, z0=0)
    plaster_foot(k, w, d, z)
    rail_front(k, w, -d - 1.35, .05, door_at * .92)
    start = k.mark()
    talls = [3.0, 3.1, 2.6, 2.3][:floors]
    zz = z
    xs = [(i - (bays - 1) / 2) * 1.84 for i in range(bays)]
    dx = xs[min(len(xs) - 1, max(0, door_at + bays // 2))]
    for n, t in enumerate(talls):
        def fill(h, n=n, zz=zz, t=t):
            f = h["front"]
            for i, x in enumerate(xs):
                if n == 0 and x == dx:
                    front_door(k, h, x, 1.05, 2.0)
                    for s in (-1, 1):
                        column(k, (x + s * .86, f - .34, zz - .03), .13, 2.72, sides=7, flare=1.3)
                    pediment(k, 1.1, f - .5, zz + 2.78, .55, .5, badge=lambda p: k.tube([p, p + V((0, -.1, 0))], .15, "mustard", sides=8))
                    k.beam((x - 1.1, f - .24, zz + 2.74), (x + 1.1, f - .24, zz + 2.74), .2, .52, "trim", segs=1, bow=0)
                elif bow and i == (0 if door_at >= 0 else bays - 1) and n < 2:
                    continue
                else:
                    sash(k, (x, f - .03, zz + (1.5 if n else 1.45)), w=.92, tall=(1.55, 1.75, 1.35, 1.0)[n], top=("arch", "peak", "flat", "flat")[n], balcony=n == 1, box=n == 2 and i % 2 == 0)
            for s in (-1, 1):
                sash(k, (s * (h["w"] + .03), .2, zz + 1.5), (s, 0, 0), w=.85, tall=1.35)
            for x in xs[::2]:
                sash(k, (x, h["back"] + .03, zz + 1.5), (0, 1, 0), w=.85, tall=1.3)
        room(k, w, d, zz, t, fill=fill, damp=n == 0)
        zz += t
        if n < floors - 1:
            course(k, w, d, zz, "trim", .22, .14)
    quoins(k, w, d, z, zz - z)
    if bow:                                                                             # a belly of windows, two floors of it
        bx = xs[0] if door_at >= 0 else xs[-1]
        at = lambda a, r, q: V((bx + math.sin(a) * r, -d + .25 - math.cos(a) * r, q))
        for n, (q, t) in enumerate(((z - .1, 3.05), (z + 2.95, 3.1))):
            for i in range(5):
                a = (i - 2) * .58
                p, p2 = at(a - .29, 1.12, 0), at(a + .29, 1.12, 0)
                plaster(k, p[:2], p2[:2], q, q + t, out=(math.sin(a), -math.cos(a), 0))
                sash(k, at(a, 1.1, q + 1.6), (math.sin(a), -math.cos(a), 0), w=.42, tall=1.55, top="none")
            for i in range(5):
                a = (i - 2) * .58
                k.beam(at(a - .3, 1.18, q + t), at(a + .3, 1.18, q + t), .24, .2, "trim", face=(math.sin(a), -math.cos(a), 0), segs=1, bow=0)
        dome(k, (bx, -d + .25), z + 6.1, 1.25, .95, 10, rib=None, rings=3)
    cornice(k, w, d, zz)
    top = zz + .4
    if hat == "mansard":
        mansard(k, w, d, top, 2.2)
        for x in (xs if bays < 3 else (xs[0] + .25, xs[1], xs[2] - .25)):                # dormers, each with its own small hat
            dormer(k, x, -d + .32, top + .2)
        for s in (-1, 1):
            chimney(k, s * (w - .75), .7, top + 1.4, 2.4)
    elif hat == "bell":
        curly(k, w, d, top)
        chimney(k, -w + .8, 1.1, top + .3, 2.6, 3)
    elif hat == "temple":
        hipped(k, w, d, top, 1.5, w - 1.6, .1, 3, over=.1)
        room(k, w * .78, .5, top, .9, at=(0, -d + .5), damp=False)
        pediment(k, w * .9, -d - .1, top + .9, 1.25, .5, badge=lambda p: swan(k, p + V((0, -.12, -.32)), .5))
        for s in (-1, 1):
            urn(k, (s * (w - .2), -d + .1, top), .9, plant="ball")
        chimney(k, w - .9, 1.2, top + .4, 2.3)
    else:
        balustrade(k, (-w, -d - .1), (w, -d - .1), top)
        for s in (-1, 1):
            balustrade(k, (s * w, -d - .1), (s * w, d), top, every=.6)
        quadtop(k, w, d, top)
        at = lambda a, r, q: V((math.sin(a) * r, -math.cos(a) * r, top + q))
        k.tube([(0, 0, top), (0, 0, top + 1.7)], 1.3, "ink", sides=12, caps=False)
        for i in range(12):
            a, b = TAU * (i - .5) / 12, TAU * (i + .5) / 12
            p, q = at(a, 1.5, 0), at(b, 1.5, 0)
            plaster(k, p[:2], q[:2], top, top + 1.7, out=at(TAU * i / 12, 1, -top))
            if i % 2 == 0:
                sash(k, at(TAU * i / 12, 1.47, .85), at(TAU * i / 12, 1, -top), w=.45, tall=.95, top="none")
        k.tube([(0, 0, top + 1.62), (0, 0, top + 1.85)], 1.72, "trim", sides=12)
        dome(k, (0, 0), top + 1.85, 1.6, 1.9, 12, bulge=.18)
    if turret:                                                                          # a pepper pot on the corner, hung in the air
        c, r = (w, -d), .92
        at = lambda a, q, up: V((c[0] + math.sin(a) * q, c[1] - math.cos(a) * q, up))
        lo = z + 2.9
        k.tube([(*c, lo - 1.3), (*c, lo - .9), (*c, lo - .3), (*c, lo)], [.08, .35, .62, r + .08], "trim", sides=10, caps=False)
        for i in range(10):
            a, b = TAU * (i - .5) / 10, TAU * (i + .5) / 10
            plaster(k, at(a, r, 0)[:2], at(b, r, 0)[:2], lo, zz + .9, out=at(TAU * i / 10, 1, 0) - V((*c, 0)))
        for q in (lo + 1.5, lo + 4.2):
            if q < zz:
                for i in (0, 1, 2, 9):
                    sash(k, at(TAU * i / 10, r, q), at(TAU * i / 10, 1, 0) - V((*c, 0)), w=.36, tall=1.25, top="none")
        k.tube([(*c, zz + .85), (*c, zz + 1.05)], r + .2, "trim", sides=10)
        dome(k, c, zz + 1.05, r + .12, 2.7, 10, bulge=.16, rings=6)
    lean(k, start, z, zz - z + 4, side=-1 if door_at < 0 else 1, by=.3)


def quadtop(k, w, d, z, mat="grey2"):
    quadgrid(k, lambda f, g: (-w + 2 * w * f, -d + 2 * d * g, z), 2, 1, mat, (0, 0, 1), lambda f, g: (.1 + .8 * f, .2 + .6 * g))


def plaster_foot(k, w, d, z, mat="trim", out=.1, low=-3.0):
    """Stone from the floor down into the ground, deep, for a slope."""
    for a, b, o in (((-w, -d), (w, -d), (0, -1, 0)), ((w, -d), (w, d), (1, 0, 0)), ((w, d), (-w, d), (0, 1, 0)), ((-w, d), (-w, -d), (-1, 0, 0))):
        sx = V((1 if a[0] > 0 else -1, 1 if a[1] > 0 else -1, 0)) * out
        sy = V((1 if b[0] > 0 else -1, 1 if b[1] > 0 else -1, 0)) * out
        plaster(k, (a[0] + sx.x, a[1] + sx.y), (b[0] + sy.x, b[1] + sy.y), low, z, "grey2", o, damp=False)
    course(k, w, d, z, mat, .16, .18)


def dormer(k, x, y, z, w=.52, tall=1.35, oval=False):
    f = y - .1
    for s in (-1, 1):
        k.poly([(x + s * (w + .1), f, z), (x + s * (w + .1), y + 1.0, z + .1), (x + s * (w + .1), y + 1.0, z + tall), (x + s * (w + .1), f, z + tall)], "trim", thick=.1, towards=(s, 0, 0), edge="trim")
    k.beam((x, f, z), (x, f, z + tall), (w + .1) * 2, .1, "trim", segs=1, bow=0)
    sash(k, (x, f - .06, z + tall * .48), w=w * 1.5, tall=tall * .78, top="none")
    arch_rim(k, (x, f, z + tall), w + .16, "trim", (0, -1, 0), .2, .3, 6, .0)
    half_round(k, (x, f, z + tall), w + .12, "@shutter", (0, -1, 0), 6)
    quadgrid(k, lambda a, g: (x - math.cos(math.pi * a) * (w + .26), f - .12 + 1.3 * g, z + tall + math.sin(math.pi * a) * (w + .26)), 6, 1, "@roof", lambda a, g: (-math.cos(math.pi * a), 0, math.sin(math.pi * a) + .2), lambda a, g: (.2 + .3 * a, .1 + .8 * g))


def curly(k, w, d, z, high=3.4):
    """A gable in the shape of a bell, all curls, and the roof hiding behind it."""
    def edge(t):                                                                        # half width at a height, 0 to 1
        return w * (1.02 - .1 * t / .25 if t < .25 else (.72 - .22 * math.sin((t - .25) / .4 * math.pi / 2) if t < .65 else .44 * math.sqrt(max(0, 1 - ((t - .65) / .36) ** 2)) + .02))
    ts = [0, .12, .249, .251, .35, .45, .55, .65, .75, .85, .93, 1.0]
    quadgrid(k, lambda f, g: (edge(ts[round(g * 11)]) * (2 * f - 1), -d - .02, z + high * ts[round(g * 11)]), 2, 11, k.row("@wall0"), (0, -1, 0), lambda f, g: (.25 + .5 * g, .2 + .6 * abs(2 * f - 1)))
    quadgrid(k, lambda f, g: (edge(ts[round(g * 11)]) * (2 * f - 1), -d + .3, z + high * ts[round(g * 11)]), 2, 11, k.row("@wall1"), (0, 1, 0), lambda f, g: (.25 + .5 * g, .2 + .6 * abs(2 * f - 1)))
    for s in (-1, 1):
        p = [V((s * edge(t), -d + .13, z + high * t)) for t in ts]
        for a, b in zip(p, p[1:]):
            if (b - a).length > .02:
                k.beam(a, b, .24, .5, "trim", segs=1, bow=0)
        scrolls(k, (s * w * .84, -d - .12, z + high * .36), .42, s)
    scrolls_top = V((0, -d + .1, z + high + .1))
    k.tube([scrolls_top + V((0, 0, q)) for q in (0, .15, .3, .55, .8, .95)], [.3, .32, .12, .3, .26, .05], "mustard", sides=9)
    sash(k, (0, -d - .06, z + high * .42), w=.75, tall=1.15, top="arch")
    for s in (-1, 1):
        slates(k, (s * (w + .2), -d + .3, z), (s * (w + .2), d + .25, z), (0, d + .25, z + 2.5), (0, -d + .3, z + 2.5), 4)
    k.poly([(-w, d, z), (w, d, z), (0, d, z + 2.4)], "@wall1", towards=(0, 1, 0))
    k.beam((0, -d + .2, z + 2.6), (0, d + .3, z + 2.6), .3, .16, "@patch", face=(0, 0, 1), segs=2, bow=0)


def scrolls(k, c, r, side=1, mat="mustard"):
    c = V(c)
    pts = [c + V((side * math.cos(a), 0, math.sin(a))) * r * (1 - .8 * i / 8) for i, a in ((i, i * .95 - .6) for i in range(9))]
    k.tube(pts, [r * .2 * (1 - .5 * i / 8) for i in range(9)], mat, sides=4, caps=False)


def crescent(k, z):
    """Five houses pretending to be one palace: a temple front across the middle of them, and a balcony nobody may use."""
    w, d = 7.4, 2.6
    plaster_foot(k, w, d, z)
    steps(k, -1.6, 1.6, -d - 1.35, z, 4)
    k.beam((-4.1, -d - .68, z - .1), (4.1, -d - .68, z - .1), 1.4, .24, "trim", face=(0, 0, 1), segs=2, bow=0)
    start = k.mark()
    xs = [-6.3, -4.5, -2.7, -.9, .9, 2.7, 4.5, 6.3]
    zz = z
    for n, t in enumerate((3.1, 2.9, 2.4)):
        def fill(h, n=n, zz=zz):
            f = h["front"]
            for i, x in enumerate(xs):
                if n == 0 and i in (1, 6):
                    front_door(k, h, x, 1.0, 2.0, mat="door" if i == 1 else "shutter")
                elif n == 0 and i in (3, 4):
                    if i == 3:
                        front_door(k, h, 0, 1.5, 2.15)
                else:
                    sash(k, (x, f - .03, zz + 1.5), w=.88, tall=(1.5, 1.65, 1.15)[n], top=("arch", "flat", "flat")[n], box=n == 1 and i in (0, 7))
            for x in (-5.2, -1.8, 1.8, 5.2):
                sash(k, (x, h["back"] + .03, zz + 1.4), (0, 1, 0), w=.85, tall=1.3)
            for s in (-1, 1):
                sash(k, (s * (h["w"] + .03), 0, zz + 1.4), (s, 0, 0), w=.85, tall=1.35)
        room(k, w, d, zz, t, fill=fill, damp=n == 0)
        zz += t
        if n < 2:
            course(k, w, d, zz, "trim", .22, .13)
    quoins(k, w, d, z, zz - z)
    for i in range(6):
        column(k, (-3.75 + 1.5 * i, -d - .95, z), .24, zz - z - .1, sides=9)
    k.beam((-4.25, -d - .7, zz + .1), (4.25, -d - .7, zz + .1), .45, 1.5, "trim", segs=1, bow=0)
    k.beam((-4.0, -d - .62, z + 3.1), (4.0, -d - .62, z + 3.1), .9, .14, "trim", face=(0, 0, 1), segs=1, bow=0)
    for i in range(17):
        x = -3.9 + 7.8 * i / 16
        k.tube([(x, -d - 1.02, z + 3.15), (x, -d - 1.1, z + 3.5), (x, -d - 1.02, z + 3.95)], .03, "mustard", sides=3, caps=False)
    k.beam((-4.0, -d - 1.02, z + 3.97), (4.0, -d - 1.02, z + 3.97), .07, .08, "@shutter", segs=1, bow=0)
    cornice(k, w, d, zz)
    pediment(k, 4.3, -d - 1.2, zz + .38, 1.75, .9, badge=lambda p: [swan(k, p + V((s * .85, -.1, -.5)), .62, turn=s * 1.5) for s in (-1, 1)] + [k.tube([p + V((0, .02, .1)), p + V((0, -.14, .1))], .4, "@shutter", sides=12)])
    for s in (-1, 1):
        slates(k, (s * 4.4, -d - 1.3, zz + .5), (s * 4.4, 0, zz + .5), (0, 0, zz + 2.35), (0, -d - 1.3, zz + 2.35), 4)
    mansard(k, w, d, zz + .4, 2.0)
    for x in (-5.6, 5.6):
        dormer(k, x, -d + .32, zz + .6)
    for x in (-6.2, -2.1, 2.1, 6.2):
        chimney(k, x, .9, zz + 1.6, 2.2)
    for s in (-1, 1):
        urn(k, (s * 4.35, -d - 1.2, zz + .45), .9, plant="none")
    frog(k, (0, -d - 1.1, zz + 2.3), .95)
    for s in (-1, 1):
        urn(k, (s * 2.3, -d - 1.9, z - .45), 1.15, plant="balls")
    lean(k, start, z, 14, by=.2)


def orangery(k, z):
    """A house made of window, for three oranges: white ribs, green glass, and a dome that steams on cold mornings."""
    w, d = 5.2, 2.3
    plaster_foot(k, w, d, z)
    steps(k, -1.3, 1.3, -d - .7, z, 4)
    start = k.mark()
    k.solid_wall((-w, -d), (w, -d), z, z + 3); k.solid_wall((w, -d), (w, d), z, z + 3); k.solid_wall((w, d), (-w, d), z, z + 3); k.solid_wall((-w, d), (-w, -d), z, z + 3)
    course(k, w, d, z + .4, "@wall0", .8, .12)
    quadgrid(k, lambda f, g: (-w + 2 * w * f, -d + 2 * d * g, z + .1), 2, 1, "dark", (0, 0, 1), lambda f, g: (.1 + .8 * f, .2 + .6 * g))

    def glasswall(a, b, o, n, tall=2.5, z0=z + .8):
        a, b, o = V((*a, 0)), V((*b, 0)), V(o)
        for i in range(n):
            p, q = a.lerp(b, i / n), a.lerp(b, (i + 1) / n)
            c = p.lerp(q, .5)
            wide = (q - p).length
            k.poly([p + V((0, 0, z0)), q + V((0, 0, z0)), q + V((0, 0, z0 + tall)), p + V((0, 0, z0 + tall))], "glass", towards=o)
            k.poly([p + V((0, 0, z0)) + o * .01, p.lerp(q, .5) + V((0, 0, z0)) + o * .01, p + V((0, 0, z0 + tall * .6)) + o * .01], "glow", towards=o)
            arch_rim(k, c + V((0, 0, z0 + tall - wide * .42)), wide * .46, "trim", o, .12, .12, 6)
            k.beam(c + o * .05 + V((0, 0, z0)), c + o * .05 + V((0, 0, z0 + tall - .1)), .07, .07, "trim", face=o, segs=1, bow=0)
            k.beam(p + o * .05 + V((0, 0, z0 + tall * .45)), q + o * .05 + V((0, 0, z0 + tall * .45)), .07, .07, "trim", face=o, segs=1, bow=0)
        for i in range(n + 1):
            p = a.lerp(b, i / n)
            k.beam(p + o * .06 + V((0, 0, z0 - .4)), p + o * .06 + V((0, 0, z0 + tall + .1)), .2, .16, "trim", face=o, segs=1, bow=0)
    glasswall((-w, -d), (-1.1, -d), (0, -1, 0), 4); glasswall((1.1, -d), (w, -d), (0, -1, 0), 4)
    for s in (-1, 1):
        glasswall((s * w, -d), (s * w, d), (s, 0, 0), 4)
    glasswall((-w, d), (w, d), (0, 1, 0), 8)
    zz = z + 3.35
    course(k, w, d, zz, "trim", .26, .2)
    for s in (-1, 1):                                                                   # a glass roof with a curve in it
        quadgrid(k, lambda f, g: (-w + 2 * w * f, s * d * math.cos(g * math.pi / 2), zz + .1 + 1.5 * math.sin(g * math.pi / 2)), 10, 4, "glass", (0, s, .8), lambda f, g: (.3, .5))
        for i in range(13):
            x = -w + 2 * w * i / 12
            k.tube([(x, s * (d * math.cos(g) + .04), zz + .12 + 1.5 * math.sin(g)) for g in (0, .4, .8, 1.2, 1.57)], .06, "trim", sides=4, caps=False)
    for s in (-1, 1):
        k.poly([(s * w, d * math.cos(g), zz + .1 + 1.5 * math.sin(g)) for g in [math.pi * i / 8 for i in range(9)]], "glass", towards=(s, 0, 0))
    k.beam((-w, 0, zz + 1.65), (w, 0, zz + 1.65), .3, .12, "@shutter", face=(0, 0, 1), segs=1, bow=0)
    h = {"w": 1.3, "front": -d - .5, "back": d, "deck": z}
    room(k, 1.35, .8, z, 3.9, at=(0, -d + .2))
    front_door(k, {**h, "front": -d - .62}, 0, 1.3, 2.2)
    for s in (-1, 1):
        column(k, (s * 1.15, -d - 1.0, z), .16, 3.8, sides=8)
    k.beam((0, -d - .7, z - .1), (0, -d - .7, z), 2.9, .9, "trim", segs=1)
    pediment(k, 1.55, -d - 1.1, z + 3.95, .8, .7, badge=lambda p: k.tube([p, p + V((0, -.14, 0))], .2, "mustard", sides=9))
    dome_drum(k, (0, 0), zz + 1.0, 1.75, 1.2)
    dome(k, (0, 0), zz + 2.35, 1.85, 2.3, 12, mats=("glass",), bulge=.14, rings=6)
    for x in (-3.9, -2.4, 2.4, 3.9):                                                    # what it is all for
        urn(k, (x, -d - .75, 0), 1.0, plant="ball")
        for i in range(5):
            a = TAU * i / 5 + x
            k.blossom((x + math.sin(a) * .46, -d - .75 + math.cos(a) * .46, 1.1 + .22 * math.cos(a * 2)), .09, "red_dot")
    lean(k, start, z, 8, by=.12)


def dome_drum(k, c, z, r, tall, sides=12, windows=True):
    at = lambda a, q, up: V((c[0] + math.sin(a) * q, c[1] - math.cos(a) * q, up))
    for i in range(sides):
        a, b, m = TAU * (i - .5) / sides, TAU * (i + .5) / sides, TAU * i / sides
        plaster(k, at(a, r, 0)[:2], at(b, r, 0)[:2], z, z + tall, out=(math.sin(m), -math.cos(m), 0), cols=1)
        if windows and i % 2 == 0:
            sash(k, at(m, r * math.cos(math.pi / sides) + .02, z + tall * .55), (math.sin(m), -math.cos(m), 0), w=min(.8, TAU * r / sides * .5), tall=tall * .6, top="none")
        elif windows:
            k.tube([at(m, r + .03, z), at(m, r + .03, z + tall)], .09, "trim", sides=5, caps=False)
    k.tube([(c[0], c[1], z + tall - .05), (c[0], c[1], z + tall + .16)], r + .22, "trim", sides=sides)
    return at


def title_office(k, z):
    """One small room. Six enormous columns. It is where titles are sold, so it has to look like somewhere titles come from."""
    w, d = 1.9, 1.5
    steps(k, -3.4, 3.4, -2.9, z + .55, 6, flare=.22)
    plaster_foot(k, 3.9, 2.8, z + .55)
    quadgrid(k, lambda f, g: (-3.9 + 7.8 * f, -2.8 + 5.6 * g, z + .56), 3, 2, "trim", (0, 0, 1), lambda f, g: (.1 + .8 * f, .2 + .6 * g))
    start = k.mark()
    zz = z + .55

    def fill(h):
        front_door(k, h, 0, .95, 1.75)
        for s in (-1, 1):
            sash(k, (s * 1.3, h["front"] - .03, zz + 1.25), w=.55, tall=.9, box=True)
            sash(k, (s * (h["w"] + .03), 0, zz + 1.3), (s, 0, 0), w=.8, tall=1.0)
        hanging_sign(k, (0, h["front"] - .1, zz + 2.75), size=.5)
    room(k, w, d, zz, 2.6, at=(0, .8), fill=fill)
    hipped(k, w, d, zz + 2.6, .6, .8, .1, 2, c=(0, .8), over=.2)
    tall = 6.2
    for x in (-3.3, -1.98, -.66, .66, 1.98, 3.3):
        column(k, (x, -2.2, zz), .36, tall, sides=11)
    for x in (-3.3, 3.3):
        column(k, (x, 2.3, zz), .36, tall, sides=9)
        column(k, (x, 0, zz), .36, tall, sides=9)
    for y in (-2.2, 2.3):
        k.beam((-3.85, y, zz + tall + .2), (3.85, y, zz + tall + .2), .55, .9, "trim", segs=2, bow=0)
        k.beam((-3.85, y - .48, zz + tall + .22), (3.85, y - .48, zz + tall + .22), .2, .05, "@shutter", segs=1, bow=0)
    for s in (-1, 1):
        k.beam((s * 3.4, -2.2, zz + tall + .2), (s * 3.4, 2.3, zz + tall + .2), .55, .9, "trim", face=(s, 0, 0), segs=2, bow=0)
    pediment(k, 4.0, -2.65, zz + tall + .5, 1.7, .6, badge=lambda p: [frog(k, p + V((0, -.2, -.62)), .9)] + [swan(k, p + V((s * 1.5, -.1, -.55)), .5, turn=-s * 1.5) for s in (-1, 1)])
    for s in (-1, 1):
        slates(k, (s * 4.2, -2.9, zz + tall + .55), (s * 4.2, 2.8, zz + tall + .55), (0, 2.8, zz + tall + 2.4), (0, -2.9, zz + tall + 2.4), 4)
    k.poly([(-4, 2.7, zz + tall + .5), (4, 2.7, zz + tall + .5), (0, 2.7, zz + tall + 2.3)], "@wall0", thick=.1, towards=(0, 1, 0))
    for x in (-4.1, 0, 4.1):
        k.tube([(x, -2.75, zz + tall + (2.3 if x == 0 else .6) + q) for q in (0, .2, .5, .62, 1.0)], [.12, .24, .24, .1, .01], "mustard", sides=7)
    lean(k, start, z, 9, by=.35)


# --- The Gilt Gate

SPAN = 6.4


def gate(k, z):
    """The way in: two towers with cushions for hats, a bridge of gold curls between them, and a frog who has never paid a toll. The road goes under it; z is the road."""
    k.climb = True
    for s in (-1, 1):
        c = (s * (SPAN + 2.0), 0)
        start = k.mark()
        plaster_foot(k, 2.05, 2.05, .9, low=-4.0)

        def low(h):
            for o, out in ((-1, (0, -1, 0)), (1, (0, 1, 0))):
                half = V((0, o * 2.02, 1.3))
                k.poly([half + V((x, 0, q)) for x, q in ((-.75, 0), (.75, 0), (.75, 2.2), (-.75, 2.2))], "ink", towards=out)
                half_round(k, half + V((0, 0, 2.2)), .75, "@shutter", out, d=.02); arch_rim(k, half + V((0, 0, 2.2)), .84, "trim", out, .26, .2)
                for x in (-.84, .84):
                    k.beam(half + V((x, 0, -.1)), half + V((x, 0, 2.2)), .22, .2, "trim", face=out, segs=1, bow=0)
                frog(k, half + V((0, o * .28, .1)), 1.25, turn=0 if o < 0 else math.pi)
                k.beam(half + V((-.9, o * .2, 0)), half + V((.9, o * .2, 0)), .25, .9, "trim", face=out, segs=1, bow=0)
        room(k, 2.0, 2.0, .9, 4.6, fill=low)
        for x in (-1.75, 1.75):
            for y in (-2.1, 2.1):
                column(k, (x, y, .95), .2, 4.5, sides=8)
        cornice(k, 2.15, 2.15, 5.5, out=.5)

        def mid(h):
            for o in ((0, -1, 0), (0, 1, 0), (-1, 0, 0), (1, 0, 0)):
                sash(k, V(o) * 1.66 + V((0, 0, 7.35)), o, w=1.0, tall=1.6, top="arch", balcony=o[0] == 0)
        room(k, 1.65, 1.65, 5.9, 3.0, fill=mid, damp=False)
        quoins(k, 1.65, 1.65, 5.9, 3.0)
        cornice(k, 1.65, 1.65, 8.9, out=.45)
        dome(k, (0, 0), 9.3, 1.95, 2.9, 12, mats=("@shutter", "@roof"), bulge=.34, rings=7)
        for x in (-1.9, 1.9):
            for y in (-1.9, 1.9):
                k.tube([(x, y, 9.3 + q) for q in (0, .15, .45, .75, 1.1)], [.1, .22, .28, .1, .01], "mustard", sides=7)
        turned(k, start, c)
    start = k.mark()
    n = 14
    rim = lambda i, r, y: V((-math.cos(math.pi * i / n) * r, y, 5.0 + math.sin(math.pi * i / n) * r * .62))
    for y in (-.45, .45):                                                               # the bridge of curls
        o = (0, -1 if y < 0 else 1, 0)
        for i in range(n):
            k.beam(rim(i, SPAN + .1, y), rim(i + 1, SPAN + .1, y), .24, .22, "mustard", face=o, segs=1, bow=0, ends=0)
            k.beam(rim(i, SPAN + 1.5, y) + V((0, 0, .35)), rim(i + 1, SPAN + 1.5, y) + V((0, 0, .35)), .24, .22, "mustard", face=o, segs=1, bow=0, ends=0)
        for i in range(1, n):
            p = rim(i, SPAN + .8, y) + V((0, 0, .18))
            scrolls(k, p, .48, 1 if i < n / 2 else -1, mat="mustard" if i % 2 else "@shutter")
    for i in range(0, n + 1, 2):
        k.beam(rim(i, SPAN + .1, -.5), rim(i, SPAN + .1, .5), .14, .14, "mustard", face=(0, 0, 1), segs=1, bow=0)
    top = 5.0 + (SPAN + 1.5) * .62 + .4
    for y, t in ((-.62, (0, -1, 0)), (.62, (0, 1, 0))):                                 # the name board, left blank, because he charges by the letter
        k.poly([(-2.6, y, top - .1), (2.6, y, top - .1), (2.9, y, top + .45), (2.6, y, top + 1.0), (-2.6, y, top + 1.0), (-2.9, y, top + .45)], "@shutter", thick=.1, towards=t, edge="mustard")
        for i in range(6):
            a = -2.6 + 5.2 * i / 5
            k.tube([(a, y * 1.05, top + .45), (a, y * 1.2, top + .45)], .12, "mustard", sides=6)
    k.beam((-2.4, 0, top + 1.05), (2.4, 0, top + 1.05), .2, 1.4, "trim", segs=1, bow=0)
    frog(k, (0, -.1, top + 1.15), 1.9)
    for s in (-1, 1):
        swan(k, (s * 1.75, 0, top + 1.1), 1.0, turn=s * math.pi / 2, mat="cream")
    for i in (3, 5, 7, 9, 11):                                                          # lanterns under the arch
        p = rim(i, SPAN + .1, 0)
        k.jar(p - V((0, 0, .1)), .34 if i == 7 else .26)
    for s in (-1, 1):                                                                   # the gates themselves, stood open
        for i in range(9):
            y = -2.3 - i * .42
            tall = 3.0 + 1.3 * (i / 8) ** 1.5
            k.tube([(s * (SPAN - .1), y, .25), (s * (SPAN - .1), y, tall), (s * (SPAN - .1), y, tall + .35)], [.045, .045, .004], "mustard", sides=4, caps=False)
        for q in (.35, 1.5, 2.7):
            k.beam((s * (SPAN - .1), -2.2, q), (s * (SPAN - .1), -5.75, q), .12, .09, "@shutter", face=(s, 0, 0), segs=1, bow=0)
        for q, y in ((2.1, -3.0), (2.1, -4.7), (.95, -3.9)):
            scrolls_side(k, (s * (SPAN - .1), y, q), .5)
    k.solid_wall((-SPAN + .1, -5.8), (-SPAN + .1, -2), 0, 3, True); k.solid_wall((SPAN - .1, -5.8), (SPAN - .1, -2), 0, 3, True)


def scrolls_side(k, c, r, mat="mustard"):
    c = V(c)
    for side in (-1, 1):
        pts = [c + V((0, side * (.1 + math.cos(a)), math.sin(a))) * r * (1 - .8 * i / 9) for i, a in ((i, i * .8 - .6) for i in range(10))]
        k.tube(pts, [r * .16 * (1 - .5 * i / 9) for i in range(10)], mat, sides=4)


# --- The manor

def manor(k, z):
    """Sixty metres of Sir Ribbert Croaksworth: seventeen windows to a floor, a dome, four hats, and a flag for when he is in."""
    plaster_foot(k, 30.2, 6.4, z, low=-4)
    start = k.mark()
    d = 6.0
    parts_ = [(-26.5, 3.9, 6.6, 3), (-15.5, 7.2, 5.3, 2), (0, 8.4, 6.4, 3), (15.5, 7.2, 5.3, 2), (26.5, 3.9, 6.6, 3)]  # middle, half width, half depth, floors
    for x, w, dd, floors in parts_:
        big = x == 0
        zz = z
        n = {3.9: 3, 7.2: 7, 8.4: 7}[w]
        xs = [x + (i - (n - 1) / 2) * (2 * w - 1.0) / n for i in range(n)]
        for f_, t in enumerate((4.0, 3.9, 3.1)[:floors]):
            def fill(h, f_=f_, zz=zz, xs=xs, big=big, x=x):
                y = h["front"] - .03
                for i, u in enumerate(xs):
                    if f_ == 0 and big and 2 <= i <= 4:
                        if i == 3:
                            front_door(k, h, 0, 2.2, 2.9)
                        continue
                    sash(k, (u - x, y, zz + 1.9), w=1.15, tall=(2.1, 2.2, 1.5)[f_], top=("arch", "peak" if i % 2 else "arch", "flat")[f_], balcony=f_ == 1 and i % 2 == 0, box=f_ == 0 and w == 7.2)
                for u in xs[1::3]:
                    sash(k, (u - x, h["back"] + .03, zz + 1.9), (0, 1, 0), w=1.0, tall=1.8)
            room(k, w, dd, zz, t, at=(x, 0), fill=fill, damp=f_ == 0)
            zz += t
            if f_ < floors - 1:
                course(k, w, dd, zz, "trim", .3, .2, (x, 0))
        quoins(k, w, dd, z, zz - z, c=(x, 0), step=.8)
        cornice(k, w, dd, zz, out=.6, c=(x, 0))
        top = zz + .42
        if w == 7.2:
            balustrade(k, (x - w, -dd - .1), (x + w, -dd - .1), top, every=.6)
            hipped(k, w, dd, top, 2.2, w - 2.6, .3, 4, c=(x, 0), over=-.3)
            for i in range(4):
                u = x - w + .4 + (2 * w - .8) * i / 3
                (frog if i % 3 else lambda k_, p, s: urn(k_, p, s * 1.1, plant="ball"))(k, (u, -dd - .1, top + .95), .95)
        elif not big:
            mansard(k, w, dd, top, 3.2, .9, 1.4, c=(x, 0))
            for u in (-1.9, 1.9):
                dormer(k, x + u, -dd + .35, top + .25, .7, 1.8)
            dome_drum(k, (x, 0), top + 4.3, 1.1, 1.3, 8)
            dome(k, (x, 0), top + 5.75, 1.25, 2.2, 8, bulge=.24)
            for u in (-2.9, 2.9):
                chimney(k, x + u, 2.6, top + 2.2, 3.6, 2)
        else:
            pf = -dd - 1.9
            for i in range(6):
                column(k, (-5.75 + 2.3 * i, pf, z), .42, zz - z - .05, sides=12)
            k.beam((-6.9, pf + .75, zz + .25), (6.9, pf + .75, zz + .25), .75, 2.5, "trim", segs=2, bow=0)
            k.beam((-6.9, pf - .52, zz + .25), (6.9, pf - .52, zz + .25), .3, .06, "@shutter", segs=1, bow=0)
            pediment(k, 6.9, pf - .5, zz + .65, 2.9, 1.1, badge=lambda p: [frog(k, p + V((0, -.3, -.95)), 1.5)] + [swan(k, p + V((s * 2.3, -.15, -.95)), .95, turn=s * 1.45) for s in (-1, 1)])
            for s in (-1, 1):
                slates(k, (s * 7.1, pf - .7, zz + .75), (s * 7.1, 0, zz + .75), (0, 0, zz + 3.75), (0, pf - .7, zz + 3.75), 5)
            mansard(k, w, dd, top, 2.4, .9, .9)
            at = dome_drum(k, (0, .6), top + 2.6, 3.7, 3.0, 16)
            for i in range(16):
                a = TAU * (i + .5) / 16
                column(k, at(a, 3.95, top + 2.6), .15, 2.95, sides=6)
            dome(k, (0, .6), top + 5.75, 3.95, 4.3, 16, bulge=.12, rings=7)
            dome_drum(k, (0, .6), top + 9.9, .8, 1.2, 8)
            dome(k, (0, .6), top + 11.2, .95, 1.1, 8, bulge=.2)
            k.tube([(0, .6, top + 12.2), (0, .6, top + 16.0)], [.07, .05], "mustard", sides=5)
            for i in range(6):                                                          # his flag, his colours
                quadgrid(k, lambda f, g, i=i: (.05 + (i + f) * .6, .6 + .22 * math.sin((i + f) * 1.2), top + 14.3 + g * 1.5 - .05 * (i + f)), 1, 1, "@shutter" if i % 2 else "mustard", (0, -1, 0), lambda f, g: (.2 + .1 * f, .2 + .6 * g))
                quadgrid(k, lambda f, g, i=i: (.05 + (i + f) * .6, .62 + .22 * math.sin((i + f) * 1.2), top + 14.3 + g * 1.5 - .05 * (i + f)), 1, 1, "@shutter" if i % 2 else "mustard", (0, 1, 0), lambda f, g: (.2 + .1 * f, .2 + .6 * g))
            steps(k, -6.3, 6.3, pf - .6, z, 5, .42, flare=.35)                            # to be looked down from
            k.beam((-6.9, pf + .95, z - .15), (6.9, pf + .95, z - .15), 3.2, .4, "trim", face=(0, 0, 1), segs=2, bow=0)
            for s in (-1, 1):
                k.beam((s * 7.6, pf - 1.0, -.5), (s * 7.6, pf - 1.0, z + .55), 1.3, 1.3, "trim", segs=1, bow=0)
                swan(k, (s * 7.6, pf - 1.0, z + .6), 1.7, turn=-s * .35)
    lean(k, start, z, 22, by=.08)


# --- Down in the flooded lanes

def sunk(k, z, floors=3, hat="mansard", side=1):
    """A townhouse that has gone down to its first floor. They have put a door in the window, and say it was always like that."""
    w, d = 2.75, 2.2
    low = z - 2.9
    start = k.mark()
    zz = low
    for n, t in enumerate((3.0, 3.0, 2.6, 2.3)[:floors + 0]):
        def fill(h, n=n, zz=zz):
            f = h["front"]
            for x in (-1.75, 0, 1.75):
                if n == 1 and x == 0:
                    front_door(k, {**h, "deck": z}, x, 1.0, 1.9)
                elif n > 0:
                    sash(k, (x, f - .03, zz + 1.6), w=.88, tall=1.5 if n == 1 else 1.25, top="peak" if n == 1 else "flat", box=n == 2)
            for s in (-1, 1):
                if n:
                    sash(k, (s * (h["w"] + .03), 0, zz + 1.5), (s, 0, 0), w=.85, tall=1.3)
        room(k, w, d, zz, t, fill=fill, damp=n == 0)
        zz += t
        course(k, w, d, zz, "trim", .22, .14)
    quoins(k, w, d, z, zz - z)
    cornice(k, w, d, zz)
    if hat == "mansard":
        mansard(k, w, d, zz + .4, 2.0)
        for x in (-1.3, 1.3):
            dormer(k, x, -d + .32, zz + .6)
        chimney(k, side * (w - .9), .8, zz + 1.5, 2.4)
    else:
        curly(k, w, d, zz + .4, 3.0)
        chimney(k, side * (w - .8), 1.1, zz + .6, 2.6, 3)
    a = side * .085
    k.bend(start, lambda p: (p.x * math.cos(a) - (p.z - z) * math.sin(a), p.y - .03 * (p.z - z), (p.z - z) * math.cos(a) + p.x * math.sin(a) + z))
    deck(k, -2.2, 2.2, -d - 1.7, -d + .1, z - .02)                                      # a landing stage, off a different house
    stilts(k, -2.2, 2.2, -d - 1.7, -d - .3, z); ladder(k, side * 1.2, -d - 1.75, z)
    for s in (-1, 1):                                                                   # mooring poles in his colours
        twist_pole(k, (s * 2.9, -d - 1.9, 0), 4.2 + .4 * s)
    for i in range(3):                                                                  # and what is keeping it from going any further
        y = -1.4 + i * 1.5
        k.beam((-side * (w + 2.1), y, -1.5), (-side * (w + .1), y, z + 2.3 + .3 * i), .26, .22, "tan", face=(0, -1, 0), segs=1)


def twist_pole(k, p, tall, r=.13):
    """A barber's pole for a boat."""
    p = V(p)
    n = 7
    k.tube([p - V((0, 0, 2.2)), p], r, "tide", sides=6, tide=True, caps=False)
    for i in range(n):
        k.tube([p + V((0, 0, tall * i / n)), p + V((0, 0, tall * (i + 1) / n))], r, "cream" if i % 2 else "@shutter", sides=7, caps=False)
    k.tube([p + V((0, 0, tall + q)) for q in (-.02, .1, .3, .42)], [r * 1.3, r * 1.9, r * 1.7, .02], "mustard", sides=7)


def false_front(k, z, wide=3.6, hat="temple"):
    """Three floors of palace, one plank thick. Behind it, held up by what it is meant to be hiding, is where somebody lives."""
    d, tall = 1.5, 8.2
    deck(k, -wide - .3, wide + .3, -d - 1.6, 2.7, z); stilts(k, -wide - .3, wide + .3, -d - 1.6, 2.7, z); ladder(k, -1.2, -d - 1.65, z)
    shed = k.mark()

    def fill(h):
        for s in (-1, 1):
            window(k, (s * (h["w"] + .03), .1, z + 1.3), (s, 0, 0), shutters=1)
        window(k, (.3, h["back"] + .03, z + 1.3), (0, 1, 0), shutters=2, box=True)
    wing(k, 2.0, 1.6, z, gable(2.0, 2.1, 2.1, 3.3), at=(.2, .95), fill=fill)
    stovepipe(k, {"prof": [(-99, z + 2.9), (99, z + 2.9)]}, -.7, 1.4)
    lean(k, shed, z, 4, by=.9)
    washing(k, (2.3, 1.6, z + 2.4), (wide, -.9, z + 3.4))
    start = k.mark()
    y = -d
    for a, b in ((-wide, wide),):
        plaster(k, (a, y), (b, y), z, z + tall, out=(0, -1, 0), cols=3)
        for i in range(8):                                                              # its back is boards and regret
            x = a + (b - a) * (i + .5) / 8
            k.beam((x, y + .07, z), (x, y + .07, z + tall), (b - a) / 8 * .97, .05, "brown", face=(0, 1, 0), segs=2, skip="b")
        for q in (.9, 3.6, 6.4):
            k.beam((a, y + .14, z + q), (b, y + .14, z + q + .2), .2, .12, "tan", face=(0, 1, 0), segs=2)
        k.solid_wall((a, y), (b, y), z, z + tall)
    h = {"w": wide, "front": y, "deck": z}
    front_door(k, h, 0, 1.1, 2.0)
    for s in (-1, 1):
        column(k, (s * .95, y - .38, z), .16, 2.75, sides=7)
    pediment(k, 1.25, y - .55, z + 2.8, .6, .5, badge=None)
    for n, q in enumerate((1.5, 4.5, 7.0)):
        for i, x in enumerate((-2.6, 0, 2.6)):
            if n == 0 and x == 0:
                continue
            if (n + i) % 3 == 1:                                                        # some of them are only painted on
                c = V((x, y - .05, z + q))
                k.poly([c + V((a, 0, b)) for a, b in ((-.5, -.75), (.5, -.75), (.5, .75), (-.5, .75))], "@shutter", thick=.03)
                for a in (-.17, .17):
                    k.beam(c + V((a, -.02, -.72)), c + V((a + .04, -.02, .72)), .05, .03, "cream", segs=1)
                k.beam(c + V((-.5, -.02, .05)), c + V((.5, -.02, -.04)), .05, .03, "cream", segs=1)
            else:
                sash(k, (x, y - .03, z + q), w=.95, tall=1.5 if n < 2 else 1.1, top=("arch", "peak", "flat")[n], balcony=n == 1)
    for q in (3.1, 5.9):
        k.beam((-wide - .1, y - .1, z + q), (wide + .1, y - .1, z + q), .22, .16, "trim", segs=2, bow=0)
    k.beam((-wide - .3, y - .15, z + tall + .1), (wide + .3, y - .15, z + tall + .1), .3, .5, "trim", segs=2, bow=0)
    if hat == "temple":
        pediment(k, wide, y - .1, z + tall + .25, 1.7, .5, badge=lambda p: frog(k, p + V((0, -.15, -.6)), .95))
        k.poly([(-wide, y + .1, z + tall + .25), (wide, y + .1, z + tall + .25), (0, y + .1, z + tall + 1.9)], "brown", towards=(0, 1, 0))
    else:
        for i in range(5):
            x = -wide + .3 + (2 * wide - .6) * i / 4
            half_round(k, (x, y - .05, z + tall + .25), .78, "@shutter" if i % 2 else "@wall0", (0, -1, 0), 6, thick=.1)
            k.tube([(x, y - .1, z + tall + .9 + q) for q in (0, .15, .35, .5)], [.06, .2, .18, .02], "mustard", sides=6)
    back = .05
    k.bend(start, lambda p: (p.x + .03 * (p.z - z), p.y + back * (p.z - z) + .0, p.z))
    for s in (-1, 1):                                                                   # the props
        k.beam((s * (wide - .5), 2.4, z), (s * (wide - .6), y + .5, z + 5.6), .2, .18, "tan", face=(s, 0, 0), segs=2)
        k.beam((s * (wide - .4), 1.2, z + .1), (s * (wide - .5), y + .25, z + 2.6), .16, .14, "tan", face=(s, 0, 0), segs=1)
        twist_pole(k, (s * (wide + .9), y - 1.4, 0), 4.6)


# --- Things

def swan_lamp(seed=3):
    """A street lamp with a neck like a swan, and a light in its beak. Made to stand on a parapet."""
    k = Kit(seed, .4, SKINS["open"])
    k.beam((0, 0, 0), (0, 0, .5), .5, .5, "trim", segs=1, bow=0)
    k.tube([(0, 0, .5), (0, 0, .62), (0, 0, .8), (0, 0, 1.0)], [.24, .26, .13, .1], "@shutter", sides=8)
    k.tube([(0, 0, .95), (0, 0, 2.5)], [.085, .065], "@shutter", sides=6)
    for q in (1.3, 2.3):
        k.tube([(0, 0, q - .06), (0, 0, q), (0, 0, q + .06)], [.09, .14, .09], "mustard", sides=7)
    neck = [(0, 0, 2.5), (.1, 0, 2.95), (-.05, 0, 3.4), (-.25, 0, 3.75), (-.1, 0, 4.1), (.3, 0, 4.15), (.52, 0, 3.98)]
    k.tube([V(p) for p in neck], [.15, .2, .13, .1, .12, .11, .03], "mustard", sides=7)
    for s in (-1, 1):
        for i in range(3):
            k.poly([(.0, s * .1, 2.7), (-.35 - .12 * i, s * (.3 + .1 * i), 2.9 + .28 * i), (-.1, s * .2, 3.05)], "mustard", thick=.03, towards=(0, s, .3), edge="mustard")
    k.tube([(.5, 0, 3.98), (.5, 0, 3.72)], .015, "iron", sides=3)
    k.tube([(.5, 0, 3.72), (.5, 0, 3.6), (.5, 0, 3.15), (.5, 0, 3.05)], [.1, .27, .2, .08], "glow", sides=8)
    k.tube([(.5, 0, 3.6), (.5, 0, 3.76)], [.3, .07], "@shutter", sides=8)
    return k


def spitter(seed=4):
    """A golden frog on a plinth, for the sides of the Causeway. What comes out of him is the town's business (reach.gd)."""
    k = Kit(seed, .3, SKINS["open"])
    k.beam((0, 0, 0), (0, 0, .75), .9, .9, "trim", segs=1, bow=0)
    k.beam((0, 0, .75), (0, 0, .87), 1.1, 1.1, "trim", segs=1, bow=0)
    frog(k, (0, .05, .86), .95, mouth=True)
    return k


def topiary(seed=5, kind="swan"):
    """Hedge, and somebody with shears and too much time."""
    k = Kit(seed, .5, SKINS["open"])
    k.beam((0, 0, 0), (0, 0, .62), 1.15, 1.15, "trim", segs=1, bow=0)
    k.beam((0, 0, .55), (0, 0, .68), 1.3, 1.3, "@shutter", segs=1, bow=0)
    if kind == "swan":
        swan(k, (0, .1, .6), 1.35, "leaf")
    elif kind == "frog":
        frog(k, (0, 0, .66), 1.6, "leaf")
    else:
        for i in range(9):                                                              # a corkscrew
            a = i * .9
            bush(k, (math.cos(a) * .2, math.sin(a) * .2, .95 + i * .3), .52 - .04 * i, sides=7)
    return k


def chandelier(seed=6):
    """For a dance floor with no ceiling: it hangs from four gilt poles that lean in to hold it. The floor is 24 m across and the poles stand in its corners."""
    k = Kit(seed, .3, SKINS["open"])
    R, top = 11.2, 9.2
    for i in range(4):
        a = TAU * (i + .5) / 4
        o = V((math.cos(a), math.sin(a), 0))
        k.beam(o * R * 1.25, o * R * 1.25 + V((0, 0, .8)), .9, .9, "trim", segs=1, bow=0)
        pts = [o * R * 1.25 + V((0, 0, .8)), o * R * 1.28 + V((0, 0, 4)), o * R * 1.1 + V((0, 0, 7.4)), o * R * .7 + V((0, 0, 9.6)), o * R * .25 + V((0, 0, 10.4)), V((0, 0, 10.5))]
        k.tube(pts, [.24, .2, .17, .14, .12, .12], "mustard", sides=7)
        for p, r in ((pts[1], .34), (pts[2], .3)):
            k.tube([p - V((0, 0, .2)), p, p + V((0, 0, .2))], [.2, r, .2], "@shutter", sides=8)
        for j in range(4):
            p = pts[2].lerp(pts[4], j / 3) if j else pts[2]
            k.jar(p - V((0, 0, .15 + .3 * (j % 2))), .3)
        b = TAU * (i + 1.5) / 4
        o2 = V((math.cos(b), math.sin(b), 0))
        line = k.drape(pts[2] - V((0, 0, .6)), o2 * R * 1.1 + V((0, 0, 6.8)), 1.3, .035, segs=9)
        for j, p in enumerate(line[1:-1]):
            k.jar(p, .2) if j % 2 else k.poly([p + V((-.2, 0, 0)), p + V((.2, 0, 0)), p - V((0, 0, .55))], "@shutter" if j % 4 else "coral", thick=.02)
    k.tube([(0, 0, 10.4), (0, 0, top)], .06, "mustard", sides=5)
    for r, z_, n in ((2.7, 6.6, 16), (1.9, 7.5, 12), (1.05, 8.3, 8)):
        pts = [(math.cos(TAU * i / 16) * r, math.sin(TAU * i / 16) * r, z_) for i in range(17)]
        k.tube(pts, .09, "mustard", sides=5, caps=False)
        for i in range(4):
            a = TAU * i / 4
            k.tube([(math.cos(a) * r, math.sin(a) * r, z_), (0, 0, z_ + 1.0)], .035, "mustard", sides=4, caps=False)
        for i in range(n):
            a = TAU * i / n
            p = V((math.cos(a) * r, math.sin(a) * r, z_))
            k.tube([p, p + V((0, 0, .3))], .07, "cream_dot", sides=5)
            k.tube([p + V((0, 0, .3)), p + V((0, 0, .42)), p + V((0, 0, .62))], [.05, .1, .005], "glow", sides=5)
            k.tube([p - V((0, 0, .08)), p - V((0, 0, .35)), p - V((0, 0, .6))], [.02, .09, .003], "cloth", sides=5)
    k.tube([(0, 0, q) for q in (9.3, 8.9, 7.0, 6.2, 5.7, 5.4)], [.1, .35, .12, .4, .2, .02], "mustard", sides=9)
    return k


def swan_boat(seed=7):
    """Two seats, a tiller, and an expression."""
    k = Kit(seed, .4, SKINS["open"])
    swan(k, (0, 0, -.35), 2.4, "cream", wings=.5)
    k.beam((-.75, .5, .72), (.75, .5, .72), .5, .1, "@shutter", face=(0, 0, 1), segs=1)
    k.beam((-.7, .85, 1.0), (.7, .85, 1.1), .6, .1, "@shutter", face=(0, -1, 0), segs=1)
    k.jar((0, -2.35, 3.5), .24)
    return k


def statue(seed=8):
    """Sir Ribbert, by himself, of himself."""
    k = Kit(seed, .3, SKINS["open"])
    for i, (r, q) in enumerate(((2.0, .35), (1.6, .7), (1.2, 2.4))):
        k.tube([(0, 0, q - (.35 if i < 2 else 1.7)), (0, 0, q)], r, "trim", sides=8 if i == 2 else 12)
    k.tube([(0, 0, 2.35), (0, 0, 2.6)], 1.45, "trim", sides=8)
    frog(k, (0, 0, 2.6), 2.7)
    for i in range(8):
        a = TAU * i / 8
        k.poly([(math.sin(a) * 1.13 + math.cos(a) * s, -math.cos(a) * 1.13 + math.sin(a) * s, q) for s, q in ((-.3, .95), (.3, .95), (.3, 2.1), (-.3, 2.1))], "@shutter" if i % 2 else "mustard", thick=.04, towards=(math.sin(a), -math.cos(a), 0))
    return k


PROPS = {"swan_lamp": swan_lamp, "spitter": spitter, "topiary_swan": topiary, "topiary_frog": lambda: topiary(9, "frog"), "topiary_twist": lambda: topiary(10, "twist"),
         "chandelier": chandelier, "swan_boat": swan_boat, "statue": statue}
# name -> model, settings, and whether it stands in the water (its floor is over the tide, like the kit's)
HOUSES = {"townhouse": ("townhouse", {}, False), "townhouse_2": ("townhouse", dict(floors=4, hat="bell", bays=3, door_at=-1), False),
          "townhouse_3": ("townhouse", dict(floors=3, hat="dome", bow=True), False), "townhouse_4": ("townhouse", dict(floors=3, hat="temple", bays=3, door_at=0), False),
          "townhouse_5": ("townhouse", dict(floors=3, hat="mansard", bays=2, door_at=0, turret=True), False),
          "crescent": ("crescent", {}, False), "orangery": ("orangery", {}, False), "title_office": ("title_office", {}, False), "gate": ("gate", {}, False), "manor": ("manor", {}, False),
          "sunk": ("sunk", {}, True), "sunk_2": ("sunk", dict(hat="bell", side=-1, floors=3), True), "false_front": ("false_front", {}, True), "false_front_2": ("false_front", dict(hat="shells", wide=3.2), True)}
FNS = {"townhouse": townhouse, "crescent": crescent, "orangery": orangery, "title_office": title_office, "gate": gate, "manor": manor, "sunk": sunk, "false_front": false_front}
ASKED = {"orangery", "title_office", "gate", "manor"}


def make(name, seed, crook=.5, wet=False, **how):
    k = Kit(seed, crook, SKINS["open"])
    k.style = "reach"
    FNS[name](k, WATER if wet else LAND, **how)
    return k
