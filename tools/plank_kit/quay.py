"""Bell Tower Quay's own buildings (docs/plans/quay-story.md): tall, tarred, crammed together, a bright door each and a little bell on
every roof. Made for the style "quay" (parts.QUAY, atlas.PALETTES). Metres, z up, fronts face -y. `python3 tools/plank_kit/build.py quay`."""
import math
from kit import Kit
from parts import *
from houses import cone, drum, lamp

V, TAU = Vector, math.tau


# --- What they share

def roof_bell(k, p, s=1.0):
    """The little bell every house keeps on its roof, for answering the big one: two posts, a bar and a hat."""
    p = V(p)
    for x in (-.26, .26):
        k.beam(p + V((x * s, 0, -.25)), p + V((x * s, 0, .72 * s)), .08 * s, .08 * s, "trim", segs=1)
    k.beam(p + V((-.36 * s, 0, .7 * s)), p + V((.36 * s, 0, .7 * s)), .1 * s, .1 * s, "trim", segs=1)
    k.tube([p + V((0, 0, q * s)) for q in (.66, .56, .36, .22, .16)], [.05 * s, .13 * s, .15 * s, .21 * s, .25 * s], "mustard", sides=8, cap="ink")
    k.tube([p + V((0, 0, .2 * s)), p + V((0, 0, .08 * s))], .05 * s, "iron", sides=5)
    for o in (-1, 1):
        k.poly([p + V((-.48 * s, o * .34 * s, .76 * s)), p + V((.48 * s, o * .34 * s, .76 * s)), p + V((.44 * s, 0, 1.08 * s)), p + V((-.44 * s, 0, 1.08 * s))], "@roof", thick=.04, towards=(0, o, 1))


def post(k, a, b, w=.16, mat="trim"):
    k.beam(a, b, w, w, mat, segs=1, bow=.004)


def legs(k, x0, x1, y0, y1, z, splay=.5, nx=2, ny=2):
    """Long legs down to the mud, standing wider than what they hold up, with crossed braces. What eats them is on them in the game."""
    top = z - .1
    feet = []
    for i in range(nx):
        for j in range(ny):
            x, y = x0 + (x1 - x0) * i / (nx - 1), y0 + (y1 - y0) * j / (ny - 1)
            sx, sy = (i / (nx - 1) * 2 - 1) * splay, (j / (ny - 1) * 2 - 1) * splay
            a, b = V((x + sx + k.j(.12), y + sy + k.j(.12), 0)), V((x, y, top))
            k.tube([a - V((0, 0, 1.6)), a, a.lerp(b, .5) + V((k.j(.14), k.j(.14), 0)), b], [.2, .18, .15, .16], "tide", sides=7, tide=True, caps=False)
            feet.append((a, b))
    at = lambda i, j, f: feet[i * ny + j][0].lerp(feet[i * ny + j][1], f)
    for j in (0, ny - 1):
        o = (0, -1 if j == 0 else 1, 0)
        for i in range(nx - 1):
            k.beam(at(i, j, .25), at(i + 1, j, .8), .14, .07, "trim", face=o, segs=1)
            k.beam(at(i, j, .82), at(i + 1, j, .3), .14, .07, "deck", face=o, segs=1)
    for i in (0, nx - 1):
        o = (-1 if i == 0 else 1, 0, 0)
        for j in range(ny - 1):
            k.beam(at(i, j, .3), at(i, j + 1, .78), .14, .07, "trim", face=o, segs=1)


def scroll(k, c, r, side=1, towards=(0, -1, 0), mat="mustard"):
    """A carved curl."""
    c = V(c)
    s = V(towards).cross(V((0, 0, 1))).normalized()
    pts = [c + (s * side * math.cos(a) + V((0, 0, math.sin(a)))) * r * (1 - .8 * i / 11) for i, a in ((i, i * .75 - .6) for i in range(12))]
    k.tube(pts, [r * .2 * (1 - .5 * i / 11) for i in range(12)], mat, sides=5)


def big_lantern(k, p, s=1.0):
    p = V(p)
    z = lambda q: p + V((0, 0, q * s))
    k.tube([z(-.5), z(0)], .06 * s, "iron", sides=5)
    k.tube([z(0), z(.1)], [.18 * s, .3 * s], "mustard", sides=8)
    k.tube([z(.1), z(.75)], [.28 * s, .38 * s], "glow", sides=8, caps=False)
    for i in range(4):
        a = TAU * (i + .5) / 4
        o = V((math.cos(a), math.sin(a), 0))
        k.beam(z(.1) + o * .3 * s, z(.75) + o * .4 * s, .05 * s, .05 * s, "mustard", face=o, segs=1)
    k.tube([z(.75), z(.85), z(1.1), z(1.25)], [.46 * s, .44 * s, .12 * s, .03 * s], "mustard", sides=8)


# --- The landmarks

def stern(k, z):
    """The inn: the back end of a galleon that somebody ran ashore and put a door in. Three floors of windows, each wider than the one below."""
    deck(k, -5.2, 5.2, -4.6, 3.4, z); stilts(k, -5.2, 5.2, -4.6, 3.4, z); ladder(k, 0, -4.65, z)
    start = k.mark()
    floors = [(3.9, 2.6, 2.75), (4.5, 3.05, 2.5), (5.0, 3.5, 2.3)]                      # half width, how far forward, how tall
    zz = z
    for n, (w, fore, tall) in enumerate(floors):
        mid = (3.0 - fore) / 2
        d = (fore + 3.0) / 2

        def fill(h, n=n, w=w, zz=zz):
            f = h["front"]
            if n == 0:
                door(k, h, 0, w=1.25, tall=1.95); xs = (-3.1, -1.95, 1.95, 3.1)
                for s in (-1, 1):
                    k.jar((s * 1.05, f - .3, zz + 2.1), .2)
            else:
                xs = [(-3, -2, -1, 0, 1, 2, 3)[i] * (w * .285) for i in range(7)]
            for x in xs:
                window(k, (x, f - .03, zz + 1.3), (0, -1, 0), w=.78, tall=1.2, shutters=0)
            for i in range(len(xs) + 1 if n else 0):                                    # gilt between the lights
                x = -w + .12 + (2 * w - .24) * i / len(xs)
                k.beam((x, f - .1, zz + .35), (x, f - .1, zz + 2.2), .16, .14, "mustard", segs=1)
            for s in (-1, 1):
                for y in (-1.3, .9):
                    porthole(k, (s * (w + .03), y, zz + 1.35), (s, 0, 0), .34)
            window(k, (0, h["back"] + .03, zz + 1.2), (0, 1, 0))
            for q, g in ((.1, "mustard"), (.24, "sign")):                               # a carved band along every floor
                k.beam((-w - .1, f - .12, zz + q), (w + .1, f - .12, zz + q), .13, .2, g, segs=3, bow=0)
        wing(k, w, d, zz, flat(w, tall), at=(0, mid), fill=fill, top=False, sag=0)
        zz += tall
    w, f = 5.0, -3.5
    k.solid_floor(-w, w, f, 3, zz)
    deck(k, -w, w, f - .1, 3.0, zz)                                                     # the poop, and the crest that hides it
    n, crest = 10, lambda x: 1.0 + 1.55 * math.cos(x / w * 1.45) ** 2
    for i in range(n):
        x0, x1 = -w - .1 + (2 * w + .2) * i / n, -w - .1 + (2 * w + .2) * (i + 1) / n
        k.poly([(x0, f - .12, zz - .1), (x1, f - .12, zz - .1), (x1, f - .12, zz + crest(x1)), (x0, f - .12, zz + crest(x0))], "@wall0" if i % 2 else "@sign", thick=.16, edge="brown")
        k.beam((x0, f - .18, zz + crest(x0)), (x1, f - .18, zz + crest(x1)), .2, .34, "mustard", segs=1)
    fish_sign(k, (0, f - .3, zz + 1.25), 1.15, "mustard")
    for s in (-1, 1):
        scroll(k, (s * 2.55, f - .32, zz + .95), .62, s); scroll(k, (s * 4.3, f - .32, zz + .5), .45, s)
    for x in (-3.9, 0, 3.9):
        big_lantern(k, (x, f - .1, zz + crest(x) + .45), 1.15 if x == 0 else .9)
    for s in (-1, 1):                                                                   # the galleries hung on its corners
        q = (s * 4.75, -2.3)
        at = drum(k, q, z + 2.9, 4.0, .95, ("@wall0", "@sign"), 8)
        k.tube([(q[0], q[1], z + 1.5), (q[0], q[1], z + 2.2), (q[0], q[1], z + 2.95)], [.08, .55, 1.05], "mustard", sides=8)
        for up in (4.1, 6.1):
            for a in (s * TAU / 8, 0, s * TAU / 4):
                window(k, at(a, .95, z + up), at(a, 1, 0) - V((*q, 0)), w=.5, tall=.95, shutters=0)
        cone(k, q, z + 6.85, 1.3, .12, 1.7, 8, mats=("@roof", "@roof"), hem=False)
    k.tube([(0, .6, zz - .5), (.1, .6, zz + 3.0), (-.1, .7, zz + 6.2)], [.2, .17, .11], "tan", sides=7)        # a stump of mast, and the nest on it
    k.tube([(0, .62, zz + 3.6), (0, .62, zz + 4.5)], [.6, .85], "deck", sides=10, cap="ink")
    k.beam((-2.6, .6, zz + 2.9), (2.6, .6, zz + 3.05), .16, .16, "tan")
    washing(k, (-2.4, .6, zz + 2.9), (0, .6, zz + 2.95)); washing(k, (.2, .6, zz + 2.95), (2.4, .6, zz + 3.0))
    for s in (-1, 1):
        k.tube([(s * 4.6, 1.4, zz), (0, .62, zz + 3.6)], .03, "rope", sides=4, caps=False)
    roof_bell(k, (3.2, 1.6, zz + .3), 1.3)
    def hull(p):                                                                        # bellied out like a hull, and not quite upright
        f = max(0.0, (p.z - z) / 9.0)
        return (p.x + .35 * f * k.crook, p.y - .45 * max(0.0, 1 - (p.x / 5.4) ** 2) * (1 if p.y < -1.8 else 0) * min(1, f * 3 + .3), p.z + .055 * k.crook * p.x * min(f * 2, 1))
    k.bend(start, hull)
    k.beam((-3.7, -4.4, z), (-3.6, -4.35, z + 3.1), 1.15, .22, "trim", face=(0, -1, 0))   # its rudder, leaning by the door, for a menu
    for i in range(4):
        k.beam((-4.05, -4.54, z + .9 + i * .42), (-3.2, -4.54, z + .9 + i * .42), .08, .03, "ink", segs=1)


def stack(k, z):
    """Three little houses, one on another, none of them pointing the same way. Each has its own front door, and its own ladder."""
    deck(k, -2.9, 2.9, -3.0, 2.4, z); stilts(k, -2.9, 2.9, -3.0, 2.4, z); ladder(k, -.9, -3.05, z)
    start = k.mark()
    zz = z
    for n, (w, d, tall, turn, x, y, mat) in enumerate(((2.35, 1.95, 2.5, 0, 0, 0, "door"), (1.95, 1.7, 2.35, 16, .45, -.1, "shutter"), (1.5, 1.45, 2.2, -19, -.2, .1, "sign"))):
        last = n == 2

        def fill(h, zz=zz, w=w, n=n, mat=mat):
            door(k, h, -.9 + n * .5, mat=mat, tall=1.55)
            window(k, (.95 - n * .1, h["front"] - .03, zz + 1.25), (0, -1, 0), w=.72, tall=.85, shutters=1, box=True)
            for s in (-1, 1):
                window(k, (s * (w + .03), 0, zz + 1.25), (s, 0, 0), w=.7, shutters=2 - n)
        h = wing(k, w, d, zz, gable(w, tall - .5, tall - .5, tall + .9 + n * .15), at=(x, y), turn=turn, fill=fill, over=.35, eave=.4)
        if not last:                                                                    # it sits in the ridge of the one below, on props
            zz += tall + .35
            mark = k.mark()
            deck(k, -w * .88, w * .88, -d - .85, d * .8, zz)
            railing(k, -.1, w * .88, -d - .78, zz)
            for s in (-1, 1):
                post(k, (s * w * .8, -d - .6, zz - .1), (s * w * .8, -d - .1, zz - 1.55), .13)
            a = math.radians((16, -19)[n])
            k.bend(mark, lambda p, a=a, x=x, y=y: (p.x * math.cos(a) - p.y * math.sin(a) + x + .15, p.x * math.sin(a) + p.y * math.cos(a) + y, p.z))
            for s in (-.24, .24):
                k.beam((-w - .45 + s, -d - .2, zz - tall - .35), (-w - .05 + s, -d - .25, zz + .2), .08, .07, "deck", segs=1)
            for i in range(8):
                f = (i + .5) / 8
                k.beam((-w - .45 + .4 * f - .28, -d - .24, zz - tall - .35 + (tall + .5) * f), (-w - .45 + .4 * f + .28, -d - .24, zz - tall - .35 + (tall + .5) * f), .08, .05, "trim", segs=1)
        else:
            roof_bell(k, (x + .1, y - .5, zz + tall + 1.2))
            stovepipe(k, {"prof": [(-9, zz + tall + .5), (9, zz + tall + .5)]}, x + .75, y + .5)
    lean(k, start, z, 8.2, side=1, by=.55)


def hull_of(k, L, wide, high, z, mats, flip=True, planks=9, n=12, bow=1.0):
    """A boat's hull along x, upside down: lapped planks from gunwale to keel. Gives the half-width at (x, height)."""
    plan = lambda x: wide * max(0.0, 1 - abs(x / L) ** 2.6 * (1.0 if x > 0 else .72)) ** .62
    at = lambda x, t: V((x * (1 - .1 * t * (1 if x > 0 else .3)), plan(x) * math.cos(t * math.pi / 2) ** .62, z + high * math.sin(t * math.pi / 2) ** .85 + .5 * abs(x / L) ** 3 * (1 - t) * 0))
    xs = [-L + 2 * L * i / n for i in range(n + 1)]
    for s in (-1, 1):
        for p in range(planks):
            t0, t1 = p / planks, (p + 1.06) / planks
            mat = mats[p % len(mats)]
            for x0, x1 in zip(xs, xs[1:]):
                q = [at(x0, t0), at(x1, t0), at(x1, min(t1, 1)), at(x0, min(t1, 1))]
                q = [V((v.x, v.y * s, v.z)) for v in q]
                out = V((0, s * (1 - t0) + .01, t0 + .05)) * 1
                if (q[1] - q[0]).cross(q[2] - q[0]).length < .002 and (q[2] - q[0]).cross(q[3] - q[0]).length < .002:
                    continue
                lift = out.normalized() * (.05 if p % 2 else 0)
                k.poly([v + lift for v in q], mat, thick=.07, towards=out)
    k.tube([at(x, 1) + V((0, 0, .1)) for x in xs], .16, "trim", sides=6)                # the keel, now the ridge
    return at


def keel(k, z):
    """Mrs Keel's: a houseboat that turned over in a storm, and nobody turned it back. Its cabin is its cellar, its keel is its roof, and its door is upside down."""
    deck(k, -5.0, 5.0, -3.9, 2.9, z); stilts(k, -5.0, 5.0, -3.9, 2.9, z); ladder(k, -.6, -3.95, z)
    start = k.mark()
    wing(k, 3.9, 1.9, z, flat(3.9, 2.0), top=False, sag=0, fill=lambda h: [
        door(k, h, -.6, w=1.0, tall=1.65), *[window(k, (x, h["front"] - .03, z + 1.1), (0, -1, 0), w=.8, tall=.8, shutters=1, box=True) for x in (-2.6, 1.3, 2.9)],
        *[window(k, (x, h["back"] + .03, z + 1.1), (0, 1, 0), w=.8, tall=.8) for x in (-2, 2)], *[porthole(k, (s * 3.93, 0, z + 1.1), (s, 0, 0), .36) for s in (-1, 1)]])
    mark = k.mark()
    at = hull_of(k, 5.4, 2.55, 2.75, z + 1.95, ["@wall0", "@wall0", "@wall1", "@door", "@door", "@door", "@door", "cream", "@door"])
    for x in (-3.0, -1.5, 0, 1.5, 3.0):
        p = at(x, .32)
        for s in (-1, 1):
            porthole(k, (p.x, s * (p.y + .03), p.z), (0, s, .25), .27)
    k.poly([(-5.15, -.07, z + 2.6), (-5.95, -.07, z + 3.0), (-5.85, -.07, z + 5.3), (-4.6, -.07, z + 5.1)], "@wall1", thick=.14)   # the rudder, in the air
    k.tube([(-5.0, .0, z + 4.3), (-5.55, 0, z + 4.3)], .08, "mustard", sides=6)
    for i in range(3):                                                                  # a propeller that turns in the wind, if it cared to
        a = TAU * i / 3 + .4
        k.leaf((-5.6, 0, z + 4.3), (0, math.cos(a), math.sin(a)), .75, .5, "mustard")
    k.bend(mark, lambda p: (p.x, p.y, p.z + .05 * p.x * k.crook))
    stovepipe(k, {"prof": [(-99, z + 4.2), (99, z + 4.2)]}, 1.9, .5)
    roof_bell(k, (-.6, 0, z + 4.9), 1.15)
    washing(k, (4.9, -1.2, z + 3.1), (4.95, 2.2, z + 3.0))
    for y in (-1.3, 2.3):
        k.tube([(4.9, y, z), (4.92, y, z + 3.2)], .06, "trim", sides=5)
    k.poly([(.55, -3.75, z + .85), (2.55, -3.75, z + .85), (2.55, -3.75, z + 1.5), (.55, -3.75, z + 1.5)], "cream", thick=.06)                 # her name board, which went over too
    for s in (.8, 2.3):
        post(k, (s, -3.7, z), (s, -3.7, z + 1.5), .1)
    for i, x in enumerate((.85, 1.15, 1.45, 1.75, 2.05)):
        k.beam((x, -3.83, z + 1.0), (x + (.14 if i % 2 else -.06), -3.83, z + 1.34), .07, .02, "ink", segs=1)
    lean(k, start, z, 6.0, side=-1, by=.3)


SPAN, UNDER = 5.9, 4.3        # the bridge house: half the way through it, and how high that is over the bridge's boards


def bridge_house(k, z):
    """A house with a road through it: two legs down past the bridge's sides, rooms across the top, and a clock that has given up. z is the bridge's own deck."""
    k.climb = True
    w, d = SPAN + 1.5, 2.3
    for s in (-1, 1):
        def fill(h, s=s):
            window(k, (0, h["front"] - .03, 1.9), (0, -1, 0), w=.7, tall=1.0, shutters=1); window(k, (0, h["back"] + .03, 1.9), (0, 1, 0), w=.7, tall=1.0, shutters=1)
            window(k, (s * (h["w"] + .03), 0, 1.9), (s, 0, 0))
        wing(k, .85, d - .1, -6.5, flat(.85, 6.5 + UNDER), at=(s * (SPAN + .85), 0), fill=fill, top=False, sag=0)
    for y in (-d + .1, d - .1):                                                         # the arch they make
        pts = [(SPAN * math.cos(a), y, UNDER - 1.5 + 1.55 * math.sin(a)) for a in (i * math.pi / 8 for i in range(9))]
        o = -1 if y < 0 else 1
        for a, b in zip(pts, pts[1:]):
            k.beam(a, b, .34, .2, "trim", face=(0, o, 0), segs=1)
            k.poly([a, b, (b[0], y, UNDER + .1), (a[0], y, UNDER + .1)], "@wall1", towards=(0, o, 0)); k.poly([a, b, (b[0], y, UNDER + .1), (a[0], y, UNDER + .1)], "@wall1", towards=(0, -o, 0))
    start = k.mark()
    k.beam((-w, 0, UNDER + .05), (w, 0, UNDER + .05), d * 2, .2, "dark", face=(0, 0, 1), bow=0, ends=0)
    for i in range(7):
        x = -w + .3 + (2 * w - .6) * i / 6
        k.beam((x, -d - .35, UNDER), (x, d + .35, UNDER), .22, .24, "trim", segs=1, bow=0)

    def rooms(h):
        for y, o in ((h["front"] - .03, -1), (h["back"] + .03, 1)):
            for x in (-5.9, -4.3, -2.7, 2.7, 4.3, 5.9):
                window(k, (x, y, UNDER + 1.5), (0, o, 0), w=.85, tall=1.15, shutters=0, box=abs(x) < 3 or abs(x) > 5)
            k.beam((-w, y + o * .05, UNDER + .32), (w, y + o * .05, UNDER + .32), .2, .12, "sign", face=(0, o, 0), segs=3, bow=0)
        for s in (-1, 1):
            window(k, (s * (h["w"] + .03), 0, UNDER + 1.5), (s, 0, 0))
    wing(k, w, d, UNDER + .1, [(-w, 2.5), (-w * .55, 4.3), (-1.9, 2.9), (1.9, 2.9), (w * .6, 4.9), (w, 2.5)], fill=rooms, over=.45)
    def clock(h):
        for o, y in ((-1, h["front"]), (1, h["back"])):
            c = V((0, y + o * .06, UNDER + 4.7))
            k.tube([c, c + V((0, o * .1, 0))], 1.05, "mustard", sides=16); k.tube([c + V((0, o * .1, 0)), c + V((0, o * .14, 0))], .9, "cream_dot", sides=16)
            for a, l in ((.5, .72), (2.4, .5)):
                k.beam(c + V((0, o * .18, 0)), c + V((math.sin(a) * l, o * .18, math.cos(a) * l)), .1, .03, "ink", face=(0, o, 0), segs=1)
            for i in range(12):
                a = TAU * i / 12
                k.tube([c + V((math.sin(a) * .76, o * .14, math.cos(a) * .76)), c + V((math.sin(a) * .76, o * .17, math.cos(a) * .76))], .05, "ink", sides=5)
    wing(k, 1.5, d + .25, UNDER + 2.7, gable(1.5, 3.2, 3.2, 5.4), fill=clock, over=.4)
    roof_bell(k, (0, 0, UNDER + 8.0), 1.5)
    stovepipe(k, {"prof": [(-99, UNDER + 4.0), (99, UNDER + 4.0)]}, -5.1, .6); stovepipe(k, {"prof": [(-99, UNDER + 4.5), (99, UNDER + 4.5)]}, 5.3, -.6)
    k.bend(start, lambda p: (p.x + .1 * (p.z - UNDER) * k.crook, p.y, p.z + .3 * k.crook * math.sin(p.x * .35)))
    for s in (-1, 1):
        k.jar((s * 3.3, -d - .1, UNDER - .05), .32); k.jar((s * 3.3, d + .1, UNDER - .05), .32)


def rope_works(k, z):
    """Where the rope was made before nobody rang anything: one long low room open all down the front, with a rope half done along the whole of it."""
    w, d = 7.0, 2.2
    deck(k, -w - .4, w + .4, -4.0, 2.6, z); stilts(k, -w - .4, w + .4, -4.0, 2.6, z); ladder(k, -2.3, -4.05, z)
    start = k.mark()
    bays = [-5.75, -3.45, -1.15, 1.15, 3.45, 5.75]
    gaps = [(x - .9, x + .9, 0, 2.15) for x in bays]

    def fill(h):
        f = h["front"]
        for x in bays:                                                                  # arches
            for s in (-1, 1):
                k.beam((x + s * .98, f - .06, z), (x + s * .98, f - .06, z + 2.1), .18, .16, "trim", segs=1)
                k.beam((x + s * .95, f - .06, z + 1.65), (x + s * .3, f - .06, z + 2.2), .14, .12, "trim", segs=1)
        k.beam((-w, f - .08, z + 2.28), (w, f - .08, z + 2.28), .24, .16, "sign", segs=4, bow=0)
        for s in (-1, 1):
            window(k, (s * (w + .03), 0, z + 1.3), (s, 0, 0), w=1.1, tall=1.1)
        for x in (-4.5, -1.5, 1.5, 4.5):
            window(k, (x, h["back"] + .03, z + 1.4), (0, 1, 0))
    teeth = [(-w, 2.5)]                                                                 # a roof like a saw, so the light gets in
    for i in range(5):
        x = -w + 2 * w * i / 5
        teeth += [(x + .35, 3.9), (x + 2 * w / 5 - (.02 if i < 4 else 0), 2.5)]
    wing(k, w, d, z, teeth, gaps=gaps, fill=fill, over=.5, eave=.15, sag=0)
    for i, x in enumerate((-5.75, -1.15, 3.45)):                                        # reels as big as he is, in the openings
        c = V((x, -2.75 - .1 * i, z + .78))
        for s in (-1, 1):
            k.tube([c + V((s * .48, 0, 0)), c + V((s * .58, 0, 0))], .76, "deck", sides=12)
        k.tube([c - V((.48, 0, 0)), c + V((.48, 0, 0))], .5, ("rope", "rope", "red")[i], sides=10)
        k.tube([c - V((.8, 0, 0)), c + V((.8, 0, 0))], .07, "iron", sides=6)
    k.drape((-5.3, -2.6, z + 1.25), (3.2, -2.6, z + 1.25), .22, .1, segs=10)
    wheel(k, (6.3, -2.5, z + 1.45), 1.2, (0, -1, 0), 8)
    for x in (-3.9, .9, 5.0):
        k.coil((x, -3.3, z + .05), .45, 4, .075)
    for x in (-4.6, 0, 4.6):
        hanging_sign(k, (x, -2.25, z + 2.45), size=.4)
    roof_bell(k, (-2.6, 0, z + 4.0), 1.2); stovepipe(k, {"prof": [(-99, z + 3.0), (99, z + 3.0)]}, 4.9, 1.2)
    lean(k, start, z, 4.5, by=.25)


def lamp_house(k, z):
    """Round and tall, with the light still lit for ships that stopped coming: a striped tower with a gallery, and a whole room of lamp on top."""
    deck(k, -3.1, 3.1, -3.9, 3.0, z); stilts(k, -3.1, 3.1, -3.9, 3.0, z); ladder(k, 0, -3.95, z)
    start = k.mark()
    zz = z
    for n, (r, tall, mats) in enumerate(((2.45, 2.7, ("@wall0", "@wall0")), (2.15, 2.5, ("cream", "cream")), (1.9, 2.4, ("@wall0", "@wall0")), (1.7, 1.5, ("cream", "cream")))):
        at = drum(k, (0, 0), zz, tall, r, mats, 12)
        f = r * math.cos(math.pi / 12)
        k.tube([(0, 0, zz + tall - .12), (0, 0, zz + tall + .06)], r + .1, "trim" if n % 2 == 0 else "sign", sides=12)
        if n == 0:
            h = {"w": r, "front": -f - .02, "back": f, "deck": z, "prof": flat(r, z + tall)}
            door(k, h, 0, w=1.0, tall=1.7)
            k.sheet((-.9, -f, z + 2.3), (0, -.95, -.3), (1.8, 0, 0), "roof")
        for i in (range(1, 6) if n < 2 else ()) if n != 1 else range(0, 6, 2):
            window(k, at(TAU * i / 6, f + .03, zz + 1.35), at(TAU * i / 6, 1, 0), w=.66, tall=.95, shutters=0, box=n == 1)
        if n == 2:
            for i in (1, 3, 5, 7):
                porthole(k, at(TAU * i / 8, r - .02, zz + 1.2), at(TAU * i / 8, 1, 0), .36)
        zz += tall
    g = 2.75                                                                            # the gallery
    k.tube([(0, 0, zz - .6), (0, 0, zz)], [1.7, g - .1], "trim", sides=12, caps=False)
    k.tube([(0, 0, zz), (0, 0, zz + .1)], g, "deck", sides=12, cap="tan")
    ring = lambda i, r, up: V((math.sin(TAU * (i + .5) / 12) * r, -math.cos(TAU * (i + .5) / 12) * r, zz + up))
    for i in range(12):
        post(k, ring(i, g - .1, 0), ring(i, g - .1, .95), .09)
        for up in (.5, .95):
            k.beam(ring(i, g - .1, up), ring(i + 1, g - .1, up), .09, .07, "trim", segs=1)
    k.tube([(0, 0, zz + .1), (0, 0, zz + .6)], 1.55, "@wall0", sides=12)
    k.tube([(0, 0, zz + .6), (0, 0, zz + 2.3)], 1.32, "glow", sides=12, caps=False)
    for i in range(12):
        post(k, ring(i, 1.45, .55), ring(i, 1.45, 2.35), .11, "sign" if i % 2 else "trim")
    k.tube([(0, 0, zz + 1.42), (0, 0, zz + 1.5)], 1.47, "trim", sides=12, caps=False)
    cone(k, (0, 0), zz + 2.25, 2.1, .2, 1.7, 12, mats=("@roof", "@roof"), hem=False)
    roof_bell(k, (0, 0, zz + 4.3), 1.2)
    net(k, (-1.9, -2.0, zz + .9), (.4, -2.72, zz + .9), 1.9)
    lean(k, start, z, 11.5, side=-1, by=.5)


def plumbs(k, z, high=5.0):
    """The worst house in town: two rooms on the longest legs, tipped so far that the door is a matter of opinion. The game stands it up straight."""
    legs(k, -2.3, 2.3, -2.2, 1.9, high, .75, 3, 2)
    z = high
    deck(k, -3.0, 3.0, -3.3, 2.3, z); railing(k, -3.0, -.3, -3.2, z); railing(k, .9, 3.0, -3.2, z)
    for s in (-1, 1):
        rail_end(k, s * 2.95, -3.2, -2.0, z)
    def fill(h):
        door(k, h, .3); awning(k, h, .3, w=1.4)
        for x in (-1.5, 1.65):
            window(k, (x, h["front"] - .03, z + 1.25), (0, -1, 0), w=.75, tall=.85, shutters=2 if x < 0 else 1, box=True)
        for s in (-1, 1):
            window(k, (s * (h["w"] + .03), 0, z + 1.25), (s, 0, 0))
        window(k, (0, h["back"] + .03, z + 1.25), (0, 1, 0))
    wing(k, 2.5, 1.9, z, [(-2.5, 1.9), (-.8, 3.5), (2.5, 2.5)], fill=fill)
    def up(h):
        window(k, (0, h["front"] - .03, z + 3.55), (0, -1, 0), w=.8, tall=.9, shutters=2)
        window(k, (h["w"] + .03, 0, z + 3.5), (1, 0, 0), w=.6)
    wing(k, 1.15, 1.35, z + 2.3, gable(1.15, 2.0, 2.0, 3.0), at=(1.15, .1), turn=7, fill=up, over=.35)
    stovepipe(k, {"prof": [(-99, z + 2.9), (99, z + 2.9)]}, -1.5, .7)
    roof_bell(k, (1.15, -.3, z + 5.3)); washing(k, (-2.9, -3.25, z + .95), (-.5, -3.25, z + .95))
    k.coil((2.3, -2.6, z + .04), .32)
    for s in (-.3, .3):                                                                 # a ladder that no longer gets there
        k.beam((-.2 + s, -3.9, high * .42), (-.1 + s, -3.35, z + .2), .09, .07, "trim", segs=1)
    for i in range(6):
        f = (i + .3) / 6
        k.beam((-.55, -3.93 + .55 * f, high * .42 + (z - high * .42) * f), (.25, -3.93 + .55 * f, high * .42 + (z - high * .42) * f), .1, .05, "deck", segs=1)


# --- What the rest of the street is made of

def net_hut(k, z, floors=3, high=0.0, twin=False):
    """Tall, black and hardly wider than its door, as net huts are, with a hoist at the top. `high`: on legs over the mud."""
    w, d, tall = 1.45 + (.2 if twin else 0), 1.55, 2.35
    if high:
        legs(k, -w, w, -d, d, high, .55); z = high
        deck(k, -w - .55, w + .55, -d - 1.35, d + .3, z); railing(k, -w - .5, w + .5, -d - 1.3, z)
    else:
        deck(k, -w - .4, w + .4, -d - 1.25, d + .3, z); stilts(k, -w - .4, w + .4, -d - 1.25, d + .3, z); ladder(k, -.5, -d - 1.3, z)
    start = k.mark()
    for n in range(floors):
        zz, last = z + tall * n, n == floors - 1

        def fill(h, zz=zz, n=n):
            f = h["front"]
            if n == 0:
                door(k, h, -.5, w=.9, tall=1.7); window(k, (.75, f - .03, zz + 1.3), (0, -1, 0), w=.5, tall=.75, shutters=0, box=True)
            elif n % 2:
                window(k, (0, f - .03, zz + 1.2), (0, -1, 0), w=1.0, tall=1.1, shutters=2, box=True)
            else:
                door(k, h, 0, w=.95, tall=1.5, mat="shutter")
            for s in (-1, 1):
                if (n + (s > 0)) % 2:
                    window(k, (s * (h["w"] + .03), 0, zz + 1.25), (s, 0, 0), w=.62, tall=.8, shutters=1)
            if n == 1:
                window(k, (0, h["back"] + .03, zz + 1.25), (0, 1, 0))
            k.beam((-h["w"] - .05, f - .07, zz + .04), (h["w"] + .05, f - .07, zz + .04), .17, .13, "trim", segs=2, bow=0)
        g = w - .06 * n
        prof = flat(g, tall) if not last else gable(g, tall - .3, tall - .3, tall + 1.35, .25 if twin else 0)
        wing(k, g, d - .04 * n, zz, prof, at=((0, .1, -.06, .12)[n] * k.crook, 0), fill=fill, top=last, over=.5, eave=.35)
    t = z + tall * floors
    k.beam((0, -d + .2, t + .55), (0, -d - 1.25, t + .62), .17, .16, "trim", face=(1, 0, 0), segs=1)
    k.tube([(0, -d - 1.1, t + .55), (0, -d - 1.1, z + 2.9)], .03, "rope", sides=4)
    if twin:
        k.tube([(0, -d - 1.1, z + 3.1), (0, -d - 1.1, z + 2.3)], [.1, .42], "rope", sides=7)
    else:
        k.beam((-.35, -d - 1.1, z + 2.6), (.35, -d - 1.1, z + 2.6), .55, .5, "tan", segs=1)
    roof_bell(k, (0, .5, t + .95))
    lean(k, start, z, tall * floors + 1, side=-1 if twin else 1, by=.95)


def twins(k, z):
    """Two houses that would each have fallen down years ago if they hadn't done it towards one another."""
    deck(k, -4.1, 4.1, -2.8, 2.0, z); stilts(k, -4.1, 4.1, -2.8, 2.0, z); ladder(k, -2.5, -2.85, z)
    for s in (-1, 1):
        start = k.mark()
        w, tall = 1.5, 2.4
        for n in range(3 if s < 0 else 2):
            zz, last = z + tall * n, n == (2 if s < 0 else 1)

            def fill(h, zz=zz, n=n, s=s):
                if n == 0:
                    door(k, h, -s * .5, mat="door" if s < 0 else "shutter")
                    window(k, (s * .75, h["front"] - .03, zz + 1.3), (0, -1, 0), w=.5, tall=.75, shutters=0)
                else:
                    window(k, (0, h["front"] - .03, zz + 1.25), (0, -1, 0), w=.95, tall=.95, shutters=2, box=True)
                window(k, (s * (h["w"] + .03), 0, zz + 1.25), (s, 0, 0))
                window(k, (0, h["back"] + .03, zz + 1.25), (0, 1, 0))
            wing(k, w, 1.5, zz, flat(w, tall) if not last else gable(w, 2.0, 2.0, 3.5), fill=fill, top=last, over=.4)
        roof_bell(k, (0, .2, z + tall * (2 if s < 0 else 1) + 3.55))
        lean(k, start, z, 6.5, side=-s, by=1.5)
        k.bend(start, lambda p, s=s: (p.x + s * 2.3, p.y, p.z))
    z1 = z + 3.5
    k.beam((-1.6, -1.1, z1), (1.6, -1.1, z1 - .1), .5, .1, "deck", face=(0, 0, 1))
    for i in range(3):
        k.beam((-.9 + i * .9, -1.4, z1 - .1), (-.9 + i * .9, -1.4, z1 + .75), .08, .08, "trim", segs=1)
    k.beam((-1.5, -1.4, z1 + .75), (1.5, -1.4, z1 + .65), .1, .07, "trim", segs=1)
    washing(k, (-1.1, -1.5, z + 2.9), (1.2, -1.5, z + 2.8))


def wheelhouse(k, z, high=0.0):
    """A ship's bridge with no ship: a shed for the legs of it, and up top a room that is all window, with a wing each side and a mast."""
    w, d = 2.6, 1.9
    if high:
        legs(k, -2.3, 2.3, -1.8, 1.8, high, .6); z = high
    deck(k, -3.1, 3.1, -3.1, 2.3, z)
    if high:
        railing(k, -3.0, 3.0, -3.0, z)
    else:
        stilts(k, -3.1, 3.1, -3.1, 2.3, z); ladder(k, .9, -3.15, z)
    start = k.mark()

    def low(h):
        door(k, h, .9, tall=1.65); window(k, (-1.0, h["front"] - .03, z + 1.3), (0, -1, 0), w=1.1, tall=.8, shutters=2, box=True)
        for s in (-1, 1):
            for y in (-.8, .8):
                porthole(k, (s * (w + .03), y, z + 1.35), (s, 0, 0), .32)
        window(k, (0, h["back"] + .03, z + 1.25), (0, 1, 0))
    wing(k, w, d, z, flat(w, 2.5), fill=low, top=False)
    t = z + 2.55
    deck(k, -3.3, 3.3, -2.5, 2.1, t)
    for a, b in ((-3.2, -1.9), (1.9, 3.2)):
        railing(k, a, b, -2.45, t)
    for s in (-1, 1):
        rail_end(k, s * 3.25, -2.45, 2.0, t)
        post(k, (s * 3.0, -2.0, t - .1), (s * 2.6, -1.85, t - 1.3), .13)

    def top(h):
        for x in (-1.25, -.42, .42, 1.25):
            window(k, (x, h["front"] - .03, t + 1.3), (0, -1, 0), w=.72, tall=1.05, shutters=0)
        for s in (-1, 1):
            for y in (-.55, .4):
                window(k, (s * (h["w"] + .03), y, t + 1.3), (s, 0, 0), w=.7, tall=1.05, shutters=0)
    wing(k, 1.75, 1.35, t, arch(1.75, 2.15, 2.75, 5), fill=top, over=.55)
    wheel(k, (0, -2.5, t + .55), .55, (0, -1, 0), 8)
    k.tube([(.9, .5, t + 2.5), (1.0, .5, t + 5.6)], [.1, .06], "trim", sides=6); k.beam((.3, .5, t + 4.5), (1.7, .5, t + 4.55), .08, .08, "trim", segs=1)
    for i, c in enumerate(("coral", "mustard", "teal", "cream", "red")):                # signal flags, which say something rude
        p = V((1.0, .5, t + 5.4)).lerp(V((-2.9, -2.3, t + .9)), (i + .7) / 5.6)
        k.poly([p, p + V((-.34, -.2, -.28)), p + V((-.28, -.2, -.72)), p + V((.05, 0, -.45))], c, thick=.02, towards=(.4, -1, 0))
    k.tube([(1.0, .5, t + 5.4), (-2.9, -2.3, t + .9)], .02, "rope", sides=3, caps=False)
    roof_bell(k, (-.7, 0, t + 2.9))
    lean(k, start, z, 6.5, side=-1, by=.8)


# --- The tower

# Its storeys, each set back from the one below on two sides, so that its top winds up like a shell: [x0, x1, y0, y1], 5 m each.
# quay_climb.gd has the same numbers: change both.
STOREYS = [(-4.5, 4.5, -4.5, 4.5), (-4.5, 2.9, -2.9, 4.5), (-4.5, 1.3, -2.9, 2.9), (-2.9, 1.3, -2.9, 1.3)]
STOREY, BELFRY = 5.0, 20.0


def tower(k, z):
    """The bell tower. He goes up it on the outside: each storey's top is the next one's ledge, and what he climbs turns a corner every time:
    a net on the south, shutters on the east, knotted ropes on the north, a pipe and ivy on the west. Walls and ledges are dead true; only trimmings are crooked."""
    k.climb = True
    face = {"s": (0, -1), "e": (1, 0), "n": (0, 1), "w": (-1, 0)}
    way_up = "senw"
    for n, (x0, x1, y0, y1) in enumerate(STOREYS):
        zz = STOREY * n
        cx, cy, w, d = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
        k.skin = dict(k.skin, wall=["@wall0"] * 4 + ["@wall1"]) if n % 2 == 0 else dict(k.skin, wall=["@wall1"] * 4 + ["@wall0"])

        def fill(h, n=n, zz=zz, w=w, d=d):
            for s, (ox, oy) in face.items():
                half, deep = (w, d) if oy else (d, w)
                c = V((ox * deep, oy * deep, zz))
                side = V((-oy, ox, 0))
                k.beam(c - side * (half + .1) + V((ox * .08, oy * .08, .14)), c + side * (half + .1) + V((ox * .08, oy * .08, .14)), .26, .16, "trim", face=(ox, oy, 0), segs=2, bow=0)
                if s == way_up[n]:
                    continue
                for q in ((-half * .5, half * .5) if half > 3 else (0,)):
                    if n == 0 and s == "w" and q < 0:
                        continue
                    window(k, c + side * q + V((ox * .03, oy * .03, 2.7)), (ox, oy, 0), w=1.0, tall=1.5, shutters=2 if (n + len(s + str(q))) % 2 else 0, box=n in (1, 2))
        wing(k, w, d, zz, flat(w, STOREY), at=(cx, cy), fill=fill, top=False, sag=0)
        ox, oy = face[way_up[n]]
        side, deep, half = V((-oy, ox, 0)), (w if ox else d), (d if ox else w)
        at = lambda a, up, out=.12: V((cx + ox * (deep + out), cy + oy * (deep + out), zz + up)) + side * a
        if n == 0:                                                                      # a cargo net from ledge to ground
            m = 9
            for i in range(m + 1):
                a = -half * .8 + half * 1.6 * i / m
                k.tube([at(a, 4.95), at(a + k.j(.1), 2.5, .2), at(a, .15, .15)], .035, "rope", sides=4, caps=False)
            for j in range(9):
                k.tube([at(-half * .82 + half * 1.64 * i / 6, .35 + j * .54 + k.j(.05), .17) for i in range(7)], .035, "rope", sides=4, caps=False)
            for i in range(7):
                p = at(-half * .8 + half * 1.6 * i / 6, 4.9, .2)
                k.tube([p - side * .16, p + side * .16], .13, ("red_dot", "cork")[i % 2], sides=7)
        elif n == 1:                                                                    # every shutter ever lost in a storm, nailed up
            for i in range(4):
                for j in range(5):
                    if (i * 5 + j * 3) % 7 == 5:
                        continue
                    p = at(-half * .68 + half * 1.36 * i / 3 + k.j(.1), .6 + j * .95, .1)
                    c = ("@shutter", "@door", "@sign", "@shutter", "cream", "@cloth_a")[(i * 2 + j) % 6]
                    t = V((0, 0, 1)) + side * k.j(.16)
                    for q in (-.2, .2):
                        k.beam(p + side * q - t * .36, p + side * q + t * .36, .37, .09, c, face=(ox, oy, 0), segs=1)
                    for q in (-.2, .2):
                        k.beam(p - side * .42 + t * q + V((ox, oy, 0)) * .08, p + side * .42 + t * q + V((ox, oy, 0)) * .08, .1, .06, c, face=(ox, oy, 0), segs=1)
        elif n == 2:                                                                    # bell ropes, knotted
            for i in range(6):
                a = -half * .78 + half * 1.56 * i / 5
                k.tube([at(a, 4.95, .1), at(a + k.j(.12), 2.6, .2), at(a + k.j(.1), .3, .2)], .06, "rope", sides=5, caps=False)
                for j in range(7):
                    p = at(a, .55 + j * .66 + (.33 if i % 2 else 0), .2)
                    k.tube([p - V((0, 0, .1)), p, p + V((0, 0, .1))], [.07, .15, .07], "rope" if (i + j) % 4 else "red_dot", sides=6)
        else:                                                                           # a drainpipe, and what grew on it
            for a in (-half * .45, half * .5):
                k.tube([at(a, 4.9, .14), at(a, 0, .14)], .1, "tealtin", sides=7)
                for j in range(5):
                    k.tube([at(a, .5 + j, .14), at(a, .68 + j, .14)], .15, "iron", sides=7)
            for i in range(4):
                a = -half * .8 + half * 1.6 * i / 3
                k.vine([at(a, .1), at(a + .3, 1.6), at(a - .25, 3.2), at(a + .15, 4.7)], .2, .36, (ox, oy, 0))
            for j in range(9):
                k.beam(at(-half * .45, .5 + j * .52), at(half * .5, .5 + j * .52 + k.j(.06)), .09, .08, "trim", face=(ox, oy, 0), segs=1)
    # the ledges: [storey whose top it is, its edges with a rail (x0, y0, x1, y1)], open where he comes up
    for n, runs in ((0, [((4.4, -4.4), (4.4, 4.4)), ((2.9, 4.4), (4.4, 4.4)), ((-4.4, -4.4), (-4.4, -2.9))]), (1, [((1.3, 4.4), (2.8, 4.4)), ((-4.4, 4.4), (1.3, 4.4)), ((-4.4, 2.9), (-4.4, 4.4)), ((2.8, -2.8), (1.3, -2.8))]),
                     (2, [((-4.4, 2.8), (-4.4, -2.8)), ((-4.4, -2.8), (-2.9, -2.8)), ((1.2, 1.3), (1.2, 2.8))])):
        x0, x1, y0, y1 = STOREYS[n]
        zz = STOREY * (n + 1)
        for a, b in runs:
            rail_to(k, a, b, zz)
        nx0, nx1, ny0, ny1 = STOREYS[n + 1]
        for a, b in (((x0, ny1), (x1, y1)), ((x0, y0), (x1, ny0)), ((nx1, ny0), (x1, ny1)), ((x0, ny0), (nx0, ny1))):   # boards, on what the next storey leaves bare
            if b[0] - a[0] > .2 and b[1] - a[1] > .2:
                long = b[0] - a[0] >= b[1] - a[1]
                u = a[0] if long else a[1]
                end = b[0] if long else b[1]
                while u < end - .05:
                    q = min(.4, end - u)
                    if long:
                        k.beam((u + q / 2, a[1], zz), (u + q / 2, b[1], zz), q - .02, .08, "deck", face=(0, 0, 1), segs=1, bow=0, skip="b", ends=.02)
                    else:
                        k.beam((a[0], u + q / 2, zz), (b[0], u + q / 2, zz), q - .02, .08, "deck", face=(0, 0, 1), segs=1, bow=0, skip="b", ends=.02)
                    u += q
    net(k, (4.45, -1.5, 5.78), (4.45, 2.5, 5.78), 1.5)
    k.coil((4.0, 4.0, 5.05), .35); k.coil((-4.0, 4.0, 10.05), .35)
    for p in ((4.4, -4.4, 5), (4.4, 4.4, 5), (-4.4, 4.4, 10), (2.8, 4.4, 10), (-4.4, -2.8, 15), (-4.4, 2.8, 15)):
        q = V(p)
        post(k, q, q + V((0, 0, 2.1)), .12); k.beam(q + V((0, 0, 2.0)), q * .9 + V((0, 0, q.z * .1 + 2.05)), .09, .09, "trim", segs=1); k.jar(q * .93 + V((0, 0, q.z * .07 + 2.02)), .3)
    for s in (1, -1):                                                                   # the front door, for people who've got a key
        pass
    door(k, {"w": 4.5, "front": -4.5, "back": 4.5, "deck": 0.0, "prof": flat(4.5, 5)}, 0, w=.05, tall=.05) if False else None
    west = k.mark()
    door(k, {"front": -4.5, "deck": .1}, 2.0, w=1.3, tall=2.3)
    k.bend(west, lambda p: (p.y, -p.x, p.z))
    # the belfry: a floor that hangs out on three sides, the bell's frame, a tin hat askew
    f = (-2.9, 2.4, -3.9, 2.4)
    b = BELFRY
    k.solid_floor(*f, b + .035)
    u = f[0]
    while u < f[1] - .05:
        q = min(.42, f[1] - u)
        k.beam((u + q / 2, f[2] + k.j(.08), b), (u + q / 2, f[3] + k.j(.08), b), q - .02, .1, "deck", face=(0, 0, 1), segs=1, bow=0)
        u += q
    for x in (-2.7, 0, 2.2):
        for y, o in ((-2.9, -1), (1.3, 1)):
            k.beam((x if x < 1.3 else 1.25, y, b - 1.3), (x, y + o * .95, b - .1), .16, .14, "trim", face=(1, 0, 0), segs=1)
    rail_to(k, (f[0] + .08, f[2] + .08), (f[1] - .08, f[2] + .08), b); rail_to(k, (f[1] - .08, f[3] - .08), (f[0] + .08, f[3] - .08), b)
    rail_to(k, (f[1] - .08, f[2] + .08), (f[1] - .08, -1.75), b); rail_to(k, (f[1] - .08, .25), (f[1] - .08, f[3] - .08), b)
    rail_to(k, (f[0] + .05, 1.35), (f[0] + .05, f[3] - .08), b); rail_to(k, (f[0] + .05, f[2] + .08), (f[0] + .05, -2.95), b)
    k.solid_floor(2.3, 4.1, -1.7, .2, b + .035)                                         # the ledge to sit on, out over nothing
    for i in range(5):
        k.beam((2.2, -1.5 + i * .38, b - .01), (4.1 + k.j(.2), -1.5 + i * .38, b - .01), .35, .1, "deck", face=(0, 0, 1), segs=1, bow=0)
    for y in (-1.4, -.1):
        k.beam((1.3, y, b - 1.7), (3.7, y, b - .12), .18, .16, "trim", face=(0, 1, 0), segs=1)
    c, up = V((-.25, -.75, 0)), b + 4.3
    for x in (-2.7, 2.2):
        for y in (-3.7, 2.2):
            k.tube([(x, y, b), (x * .97, y * .97, b + 2.2), (x * .93, y * .95, up + .15)], [.2, .17, .16], "trim", sides=7)
            q = V((x, y, 0))
            k.solid_wall((x - .15, y), (x + .15, y), b, b + 2.5, True)
            for o in ((-1 if x > 0 else 1, 0, 0), (0, -1 if y > 0 else 1, 0)):
                k.beam(q + V((0, 0, up - 1.3)), q * .97 + V(o) * 1.25 + V((0, 0, up - .05)), .16, .13, "trim", segs=1)
    for y in (-3.6, 2.1):
        k.beam((-3.0, y, up), (2.5, y, up), .28, .24, "trim", segs=1)
    for x in (-2.6, 2.1):
        k.beam((x, -3.9, up), (x, 2.4, up), .28, .24, "trim", face=(1, 0, 0), segs=1)
    k.beam((-2.7, c.y, up - .05), (2.2, c.y, up - .05), .36, .36, "tan", segs=1)        # what the bell hangs from; the bell itself is a model of its own
    peak, r = c + V((.45, .2, up + 4.3)), 3.85
    for ox, oy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        o, s = V((ox, oy, 0)), V((-oy, ox, 0))
        rows = [(r, up + .02, 0.0), (r * .52, up + 1.75, .35), (0, peak.z, 1.0)]
        for (r0, z0, m0), (r1, z1, m1) in zip(rows, rows[1:]):
            n = 5 if r1 else 3
            for i in range(n):
                t0, t1 = i / n * 2 - 1, (i + 1) / n * 2 - 1
                a0, a1 = c + V((.45, .2, 0)) * m0, c + V((.45, .2, 0)) * m1
                q = [a0 + o * r0 + s * r0 * t0 + V((0, 0, z0 - (.12 if i % 2 else 0) * (m0 == 0))), a0 + o * r0 + s * r0 * t1 + V((0, 0, z0 - (.12 if i % 2 else 0) * (m0 == 0))), a1 + o * r1 + s * r1 * t1 + V((0, 0, z1)), a1 + o * r1 + s * r1 * t0 + V((0, 0, z1))]
                k.poly(q if r1 else q[:3], "@patch" if (i * 3 + n + ox) % 7 == 2 else "@roof", thick=.07, towards=o + V((0, 0, 1)))
        k.poly([c + o * r - s * r + V((0, 0, up - .06)), c + o * r + s * r + V((0, 0, up - .06)), c + V((0, 0, up + .9))], "dark", towards=(0, 0, -1))
        k.jar(c + o * (r - .25) - s * (r - .25) + V((0, 0, up)), .4)
    k.tube([peak - V((0, 0, .3)), peak + V((.05, 0, 1.5))], .07, "iron", sides=5)
    for o in (-1, 1):
        fish_sign(k, peak + V((0, o * .05, 1.35)), .95, "@sign", towards=(0, o, 0))


def great_bell(seed=5, crook=1.0):
    """The bell, hung from the origin so that it swings about it: 1.9 m across its lip, and a dent where he rings it from."""
    k = Kit(seed, crook, {})
    k.tube([(0, 0, .1), (0, 0, -.5)], .14, "iron", sides=7)
    for s in (-1, 1):
        k.tube([(s * .05, 0, -.3), (s * .34, 0, -.45), (s * .2, 0, -.75)], .08, "iron", sides=5)
    k.tube([(0, 0, q) for q in (-.6, -.72, -1.05, -1.9, -2.5, -2.85, -3.0)], [.3, .56, .68, .76, .88, 1.04, 1.0], "mustard", sides=16, cap="ink")
    for z0, r in ((-.95, .7), (-2.25, .86), (-2.75, 1.04)):
        k.tube([(0, 0, z0), (0, 0, z0 - .09)], r + .02, "tan", sides=16, caps=False)
    for i in range(8):
        a = TAU * i / 8
        k.leaf((math.cos(a) * .8, math.sin(a) * .8, -1.95), (math.cos(a) * .1, math.sin(a) * .1, 1), .5, .5, "tan")
    k.tube([(0, 0, -2.4), (0, 0, -3.1)], [.07, .1], "iron", sides=6); k.tube([(0, 0, -3.02), (0, 0, -3.15), (0, 0, -3.3)], [.1, .2, .1], "iron", sides=8)
    return k


FNS = {"stern": stern, "stack": stack, "keel": keel, "bridge_house": bridge_house, "rope_works": rope_works, "lamp_house": lamp_house, "plumbs": plumbs,
       "net_hut": net_hut, "twins": twins, "wheelhouse": wheelhouse, "tower": tower}
ASKED = {"stern", "keel", "bridge_house", "rope_works", "lamp_house", "plumbs", "tower"}      # only where the map or the town names one


def make(name, seed, crook=.8, **how):
    k = Kit(seed, crook, SKINS["open"])
    k.style = "quay"
    FNS[name](k, LAND, **how)
    return k
