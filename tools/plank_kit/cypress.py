"""Cypress Banks' own buildings: nobody here ever cut a tree down to live in it. Homes inside boles, hung from boughs, stood on roots and under toadstools.
Made from looks.py for the colours parts.CYPRESS. Metres, z up, fronts face -y.   python3 tools/plank_kit/build.py cypress [model ...]"""
import math
from kit import Kit
from looks import *
import reach


def way(a):
    """Out from a trunk: 0 is the front, a quarter turn is to the right."""
    return V((math.sin(a), -math.cos(a), 0))


def bole(k, r, tall, c=(0, 0), top=.62, flare=1.0, roots=7, mat="@wall1", bend=0.0, z0=-.3, cut=True, sides=28, gap=.55):
    """A trunk: folded like cloth, spreading into roots at the foot, but not in front of the door. Gives back where its bark is: at(angle, height, out)."""
    ph = k.r.uniform(0, 6)
    def R(a, q):
        t = max(0.0, q) / tall
        f = math.exp(-max(0, q) / (r * .62))
        front = min(1.0, abs((a + math.pi) % TAU - math.pi) / gap) ** 2 if gap else 1.0
        fold = .5 + .5 * math.cos(roots * a + ph * .1)
        return r * ((1 - (1 - top) * t ** .8) * (1 + .09 * math.cos(roots * a + .6 * t + ph * .1) * (.35 + .65 * front)) + flare * f * fold ** 1.6 * front)
    def at(a, q, out=0.0):
        s = bend * (max(0, q) / tall) ** 2
        return V((c[0] + s, c[1], q)) + way(a) * (R(a, q) + out)
    n = max(5, round(tall / 1.5))
    zs = [z0] + [tall * (i / n) ** 1.35 for i in range(n + 1)]
    u = k.r.uniform(0, .25)
    for i in range(sides):
        a, b = TAU * i / sides, TAU * (i + 1) / sides
        quadgrid(k, lambda f, g: at(a + (b - a) * f, zs[round(g * (n + 1))]), 1, n + 1, k.row(mat), way((a + b) / 2), lambda f, g: (u + .7 * g, .1 + .8 * abs((i + f) / 4 % 2 - 1)))
    if cut:                                                                                # the sawn or broken end, with its rings
        k.poly([at(TAU * i / 14, tall) for i in range(14)], "end", towards=(0, 0, 1))
    return at


def knob_root(k, p, d, ln, r=.35, mat="@wall1"):
    """A root that humps up once and goes under."""
    p, d = V(p), V(d).normalized()
    s = V((-d.y, d.x, 0)) * k.r.uniform(-.5, .5)
    k.tube([p, p + d * ln * .35 + V((0, 0, ln * .16)) + s * .4, p + d * ln * .7 + V((0, 0, ln * .05)) + s, p + d * ln + V((0, 0, -.4)) + s], [r * 1.3, r, r * .75, r * .35], mat, sides=7)


def round_window(k, p, o, r=.42, mat="@patch", hood=True, box=False):
    """A knot hole with glass in it. Ten corners, which panes.py knows for a window."""
    p, o = V(p), V(o).normalized()
    s, up = V((0, 0, 1)).cross(o).normalized(), V((0, 0, 1))
    ring = lambda q, d, n=10: [p + o * d + s * math.cos(TAU * i / n) * q + up * math.sin(TAU * i / n) * q for i in range(n)]
    k.poly(ring(r, .12), "glass", towards=o)
    pts = ring(r + .03, .1, 9)
    k.tube(pts + pts[:1], .1, mat, sides=5, caps=False)
    k.beam(p + o * .15 - s * r, p + o * .15 + s * r, .05, .05, mat, face=o, segs=1, bow=0, skip="be")
    k.beam(p + o * .15 - up * r, p + o * .15 + up * r, .05, .05, mat, face=o, segs=1, bow=0, skip="be")
    if hood:
        shelf(k, p + up * (r + .12) + o * .02, o, r * 1.5, "@roof", thick=.16)
    if box:
        b = p - up * (r + .2) + o * .22
        k.beam(b - s * r * 1.1, b + s * r * 1.1, .2, .26, mat, face=o, segs=1, bow=0)
        for i in range(7):
            q = b + s * r * (i / 3 - 1) + up * .1
            k.leaf(q, o * .8 + s * k.r.uniform(-.6, .6) + up * k.r.uniform(-.2, 1), .3, .5)
            if i % 2:
                k.blossom(q + up * .17 + o * .1, .08, "red_dot" if i == 3 else "cream_dot")


def shelf(k, p, o, r, mat="@roof", thick=.22, under="cream", n=8):
    """A bracket fungus: half a plate, growing out of whatever it likes."""
    p, o = V(p), V(o).normalized()
    s = V((0, 0, 1)).cross(o).normalized()
    at = lambda i, q, h: p + (s * math.cos(math.pi * i / n) * 1.12 + o * math.sin(math.pi * i / n)) * q + V((0, 0, h))
    quadgrid(k, lambda f, g: at(f * n, r * (.12 + .88 * g), thick * (1 - g * g)), n, 3, mat, V((0, 0, 1)) + o * .3, lambda f, g: (.1 + .7 * g, .1 + .8 * abs(f * 4 % 2 - 1)))
    quadgrid(k, lambda f, g: at(f * n, r * (.12 + .88 * (1 - g)), -thick * 1.1 * g ** 1.5 if g else 0), n, 2, under, V((0, 0, -1)) + o * .1, lambda f, g: (.2 + .5 * g, .2 + .6 * f))


def round_door(k, p, o, r=.95, mat="door", rim="@patch", floor=0.0):
    """A round door, as a proper door is, and its two steps."""
    p, o = V(p), V(o).normalized()
    s, up = V((0, 0, 1)).cross(o).normalized(), V((0, 0, 1))
    n = 14
    k.poly([p + o * .1 + s * math.cos(TAU * i / n) * r + up * math.sin(TAU * i / n) * r for i in range(n)], "@" + mat if mat == "door" else mat, thick=.08, towards=o)
    for i in (-2, -1, 0, 1, 2):
        x = i * r * .36
        y = math.sqrt(max(0, r * r - x * x))
        k.beam(p + o * .125 + s * x - up * y, p + o * .125 + s * x + up * y, .035, .03, "dark", face=o, segs=1, bow=0, skip="bes")
    pts = [p + o * .1 + s * math.cos(TAU * i / n) * (r + .05) + up * math.sin(TAU * i / n) * (r + .05) for i in range(n + 1)]
    k.tube(pts, .15, rim, sides=6, caps=False)
    k.tube([p + o * .14 + s * r * .55, p + o * .3 + s * r * .55], [.05, .09], "mustard", sides=6)
    k.poly([p + o * .16 + up * r * .45 + s * math.cos(TAU * i / 8) * .17 + up * math.sin(TAU * i / 8) * .17 for i in range(8)], "glow", towards=o)
    for i in range(2):
        k.beam(p - up * (r + .1 + .2 * i) + o * (.5 + .45 * i) - s * (r * .9 + .2 * i), p - up * (r + .1 + .2 * i) + o * (.5 + .45 * i) + s * (r * .9 + .2 * i), .6, .24, "end" if i % 2 else "@wall1", face=up, segs=1, bow=0)


def cone(k, c, z, r, high, mat="@roof", rows=6, sides=14, tip=0.0, curl=.35, over=0.0):
    """Shingles round and round to a point that has been slept on. tip: how far it has gone over."""
    prof = []
    for i in range(rows):
        t, t2 = i / rows, (i + 1) / rows
        f = lambda q: r * ((1 - q) ** (1 + curl) + .02)
        prof += [(f(t) + .1, z + high * t - .07), (f(t2) + .02, z + high * t2 + .03)]
    ax = lambda q: V((c[0] + tip * ((q - z) / high) ** 2, c[1], q))
    for i in range(sides):
        a, b = TAU * i / sides, TAU * (i + 1) / sides
        q = k.r.uniform(.05, .5)
        quadgrid(k, lambda f, g: ax(prof[round(g * (len(prof) - 1))][1]) + way(a + (b - a) * f) * prof[round(g * (len(prof) - 1))][0], 1, len(prof) - 1, mat, way((a + b) / 2) + V((0, 0, .5)), lambda f, g: (q + .4 * g, .1 + .8 * f))
    k.poly([ax(z - .07) + way(TAU * i / sides) * (r + .1) for i in range(sides)], "dark", towards=(0, 0, -1))
    return ax(z + high)


def toadstool(k, c, z, r, high, mat="@roof", spots=9, sides=16, gills="cream", droop=.25, tip=0.0):
    """A cap: domed on top, spotted, with gills that somebody has hung a light under."""
    prof = [(1.0, -droop), (1.04, -.04), (.97, .22), (.8, .52), (.5, .82), (.22, .97), (.0, 1.0)]
    at = lambda a, i: V((c[0] + tip * prof[i][1], c[1], z + high * prof[i][1])) + way(a) * r * prof[i][0] * (1 + .035 * math.sin(3 * a + c[0]))
    for i in range(sides):
        a, b = TAU * i / sides, TAU * (i + 1) / sides
        q = .2 + .25 * (i % 3) / 3
        quadgrid(k, lambda f, g: at(a + (b - a) * f, round(g * 6)), 1, 6, mat, way((a + b) / 2) + V((0, 0, .8)), lambda f, g: (q + .3 * g, .1 + .8 * abs((i + f) / 2 % 2 - 1)))
        quadgrid(k, lambda f, g: V((c[0], c[1], z + high * .12)) .lerp(at(a + (b - a) * f, 0), .12 + .88 * g), 1, 2, gills, way((a + b) / 2) * .2 - V((0, 0, 1)), lambda f, g: (.1 + .6 * g, .15 + .7 * f))
    for i in range(spots):
        a, j = TAU * (i * .382), 1 + i % 4
        p, n = at(a, j).lerp(at(a, j + 1), .5), way(a) * (1.0, 1.0, .8, .5, .3)[j] + V((0, 0, (.1, .25, .6, 1, 1)[j]))
        n.normalize()
        s = n.orthogonal().normalized(); u = n.cross(s)
        w = r * k.r.uniform(.07, .15)
        k.poly([p + n * .06 + (s * math.cos(TAU * m / 8) + u * math.sin(TAU * m / 8)) * w for m in range(8)], "cream_dot", thick=.06, towards=n, edge="cream_dot")


def crown(k, p, r, n=5, moss=10, mat=("leaf", "moss"), flat=.36):
    """The head of a cypress: flat clouds of green on top of each other, and grey moss let down from them like washing."""
    p = V(p)
    for i in range(n):
        a = TAU * i * .382 + 1
        q = p + V((math.cos(a), math.sin(a), 0)) * r * (.62 if i else 0) + V((0, 0, (.28 - .16 * (i % 3)) * r if i else .34 * r))
        s = r * (.66 if i == 0 else k.r.uniform(.44, .6))
        m = mat[i % 2]
        k.tube([q + V((0, 0, s * flat * h)) for h in (-.5, -.52, -.3, .15, .65, .95)], [s * .02, s * .62, s * .97, s, s * .7, s * .02], m, sides=11, caps=False)
    for i in range(moss):
        a = TAU * (i + k.r.uniform(-.3, .3)) / moss
        q = p + V((math.cos(a), math.sin(a), 0)) * r * k.r.uniform(.5, 1.0)
        ln = k.r.uniform(.8, 2.2) * r / 4
        k.leaf(q, (k.r.uniform(-.06, .06), k.r.uniform(-.06, .06), -1), ln, .22, "moss")


def boughs(k, at, top, spread, n=4, r=.5, rise=2.5):
    """Arms from a trunk, and where each of them ends."""
    out = []
    for i in range(n):
        a = TAU * (i + .3) / n + k.r.uniform(-.25, .25)
        p = at(a, top * k.r.uniform(.82, .97), -r * .5)
        e = V((p.x, p.y, 0)) + way(a) * spread * k.r.uniform(.75, 1.1) + V((0, 0, top + rise * k.r.uniform(.6, 1.2)))
        k.tube([p, p.lerp(e, .5) - V((0, 0, rise * .22)), e], [r, r * .7, r * .35], "@wall1", sides=7)
        out.append(e)
    return out


def rail(k, pts, tall=.75, mat="@trim"):
    """Sticks, and one bent over the top of them."""
    pts = [V(p) for p in pts]
    for p in pts:
        k.tube([p, p + V((0, 0, tall))], .045, mat, sides=4, caps=False)
    k.tube([p + V((0, 0, tall)) for p in pts], .05, mat, sides=5)


def balcony(k, at, a, z, r=1.35, mat="@roof"):
    """A bracket fungus that took a railing."""
    o = way(a)
    p = at(a, z, -.15)
    s = V((0, 0, 1)).cross(o)
    shelf(k, p, o, r, mat, .2)
    rail(k, [p + (s * math.cos(math.pi * i / 8) * 1.1 + o * math.sin(math.pi * i / 8)) * r * .9 + V((0, 0, .03)) for i in range(9)])


def jar_on(k, p, o, out=.5):
    p, o = V(p), V(o)
    k.tube([p, p + o * out * .6 + V((0, 0, .18)), p + o * out + V((0, 0, .02))], .035, "@trim", sides=4)
    k.jar(p + o * out - V((0, 0, .24)), .17)


def pegs(k, at, a0, z0, z1, turn=3.0, step=.32):
    """Planks let into the bark, round and up."""
    n = int((z1 - z0) / step)
    for i in range(n):
        a, q = a0 + turn * i / n, z0 + step * i
        p = at(a, q, -.1)
        k.beam(p, p + way(a) * .75, .34, .1, "@trim", face=(0, 0, 1), segs=1, bow=0)
        if i % 3 == 0:
            k.tube([p + way(a) * .7, p + way(a) * .7 + V((0, 0, .8))], .03, "@trim", sides=4, caps=False)
    k.tube([at(a0 + turn * i / n, z0 + step * i + .8, .6) for i in range(0, n, 2)], .035, "rope", sides=4, caps=False)


# --- The houses

def trunk_house(k, z, r=2.35, tall=9.5, hat="cone", bend=.5):
    """All stairs."""
    at = bole(k, r, tall, top=.68, bend=bend, cut=hat != "crown")
    round_door(k, at(0, z + 1.0, .02), (0, -1, .03), .92)
    shelf(k, at(0, z + 2.25, -.1), (0, -1, 0), 1.35, "@roof", .25)
    for a, q, s, box in ((.95, 2.3, .42, 0), (-.85, 3.2, .5, 1), (.5, 4.9, .5, 1), (-.45, 6.5, .42, 0), (1.5, 6.2, .4, 0), (-1.75, 5.4, .42, 0), (2.7, 4.2, .42, 0), (.15, 8.0, .36, 0)):
        if q < tall - 1:
            round_window(k, at(a, q + z, .0), way(a), s, box=bool(box))
    balcony(k, at, -.5, z + 5.5, 1.3)
    balcony(k, at, .55, z + 3.9, 1.1)
    for a in (.62, -.62):
        jar_on(k, at(a, z + 2.0), way(a))
    top = V((bend, 0, tall))
    if hat == "cone":
        cone(k, (bend, 0), tall - .25, r * 1.12, 4.3, rows=8, tip=1.1)
        chimney_pot(k, at(2.3, tall - .8, .2), 3.2)
    elif hat == "crown":
        for e in boughs(k, at, tall, 2.6, 4, .42, 1.9):
            crown(k, e, 2.2, 3, 5)
        crown(k, top + V((0, 0, 2.5)), 3.0, 5, 8)
    elif hat == "cottage":                                                                 # the tree stopped; the house didn't
        pts = [top + way(TAU * i / 12) * r * 1.15 for i in range(13)]
        k.tube([top - V((0, 0, .15)), top + V((0, 0, .08))], r * 1.22, "@trim", sides=14)
        rail(k, [p + V((0, 0, .05)) for p in pts])
        mud_round(k, top, r * .78, 2.1)
        cone(k, (bend, 0), tall + 2.0, r * 1.1, 2.6, rows=5, tip=-.6)
        pegs(k, at, 1.2, z + .3, tall, 3.6)
    for i in range(7):
        a = .7 + i * (TAU - 1.4) / 6
        k.tuft(at(a, .25, .1), .5, 5)
    k.vine([at(1.25 + .1 * math.sin(i), .6 + i * .7, .03) for i in range(8)], .28, .3, way(1.2))


def chimney_pot(k, p, tall=2.0):
    p = V(p)
    k.tube([p, p + V((.1, .05, tall * .5)), p + V((-.05, 0, tall))], [.24, .2, .19], "@wall0", sides=7)
    k.tube([p + V((-.05, 0, tall)), p + V((-.05, 0, tall + .2))], .28, "@patch", sides=7, cap="ink")


def mud_round(k, p, r, tall, windows=(.0, 1.3, -1.3, 3.1), mat="@wall0"):
    """A round room of limewashed mud, with sticks in it."""
    p = V(p)
    n = 14
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: p + way(a + (b - a) * f) * r * (1 + .07 * math.sin(math.pi * g)) + V((0, 0, tall * g)), 1, 3, k.row(mat) + "_up", way((a + b) / 2), lambda f, g: (.02 + .96 * g, .2 + .5 * abs((i + f) / 3 % 2 - 1)))
        if i % 2 == 0:
            k.tube([p + way(a) * (r + .0), p + way(a) * (r * 1.07 + .02) + V((0, 0, tall * .5)), p + way(a) * (r + .02) + V((0, 0, tall))], .06, "@trim", sides=4, caps=False)
    for a in windows:
        round_window(k, p + way(a) * (r * 1.06) + V((0, 0, tall * .55)), way(a), .36, hood=False)


def pod(k, p, r, tall, door=0.0, mat="tan", light=True):
    """A willow basket with somebody in it. p is where it hangs from."""
    p = V(p)
    prof = [(.06, 0), (.16, -.06), (.5, -.2), (.86, -.42), (1.0, -.66), (.86, -.88), (.5, -1.0), (.0, -1.02)]
    at = lambda a, i: p + way(a) * prof[i][0] * r + V((0, 0, prof[i][1] * tall))
    n = 14
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: at(a + (b - a) * f, round(g * 7)), 1, 7, mat if i % 2 else "@wall0", way((a + b) / 2), lambda f, g: (.1 + .5 * g, .1 + .8 * f))
    for i in (2, 3, 4, 5):                                                                # the weaving, where it goes twice round
        k.tube([at(TAU * m / 14, i) + way(TAU * m / 14) * .03 for m in range(15)], .075, "rope" if i % 2 else "@patch", sides=5, caps=False)
    o = way(door)
    c = at(door, 4) + V((0, 0, tall * .03))
    s = V((0, 0, 1)).cross(o)
    k.poly([c + o * .05 + (s * math.cos(TAU * i / 10) + V((0, 0, math.sin(TAU * i / 10)))) * r * .44 for i in range(10)], "glass", towards=o)
    pts = [c + o * .04 + (s * math.cos(TAU * i / 10) + V((0, 0, math.sin(TAU * i / 10)))) * r * .48 for i in range(11)]
    k.tube(pts, .1, "@door", sides=5, caps=False)
    shelf(k, c - V((0, 0, r * .55)), o, r * .5, "@trim", .08)
    if light:
        jar_on(k, c + s * r * .66 + V((0, 0, r * .3)), o, .35)
    k.leaf(p, (.6, -.3, .5), r * .7, .5); k.leaf(p, (-.7, .2, .4), r * .8, .5); k.leaf(p, (.1, -.8, .3), r * .6, .5)
    return c


def pods(k, z, n=3, flip=1):
    """A bough that bent over, and three families hanging off it. The bottom one has a mat out."""
    x = lambda q: q * flip
    path = [(x(2.5), 1.0, -.4), (x(2.9), .8, 2.5), (x(2.5), .5, 5.6), (x(1.0), .2, 8.3), (x(-1.2), -.1, 9.3), (x(-3.0), -.2, 8.5), (x(-3.7), -.2, 7.4)]
    k.tube(path, [1.05, .8, .68, .55, .4, .26, .1], "@wall1", sides=10)
    for a in range(5):
        knob_root(k, (x(2.5), 1.0, .25), (math.cos(a * 1.26 + .5), math.sin(a * 1.26 + .5), 0), 1.7, .36)
    lines = [((x(-.6), -.15, 9.1), 3.7, 1.55, 3.4, 0.0), ((x(1.35), .1, 7.9), 1.1, 1.0, 2.5, -.4 * flip), ((x(-2.9), -.2, 8.5), 1.4, 1.05, 2.7, .5 * flip)][:n]
    for p, drop, r, tall, face in lines:
        q = V(p) - V((0, 0, drop))
        k.tube([p, q], .07, "rope", sides=5)
        k.coil(V(p) - V((0, 0, .3)), .5, 2, .05)
        c = pod(k, q, r, tall, face)
        if r > 1.2:
            b = V((c.x, c.y - .45, 0))
            for s in (-1, 1):
                k.tube([b + V((s * .32, -.5, 0)), b + V((s * .32, 0, c.z - .6))], .05, "@trim", sides=4, caps=False)
            for i in range(5):
                f = (i + .5) / 5
                k.beam(b + V((-.36, -.5 * (1 - f), (c.z - .6) * f)), b + V((.36, -.5 * (1 - f), (c.z - .6) * f)), .1, .06, "@trim", segs=1, bow=0)
    crown(k, (x(.6), .2, 9.6), 2.7, 5, 9)
    crown(k, (x(2.9), .8, 6.3), 1.5, 3, 4)
    k.beam((-.7, -2.5, .1), (.7, -2.5, .1), .6, .06, "@cloth_a", face=(0, 0, 1), segs=1)
    for i in range(6):
        k.tuft((k.r.uniform(-3, 3), k.r.uniform(-1.4, 1.6), .05), .6, 6)
    k.solid_wall((x(2.5) - 1, 0), (x(2.5) + 1, 0), 0, 5)


def knees(k, z, w=2.5, d=2.1, up=1.9, hat="leaf"):
    """A cottage that a tree has picked up, to look at."""
    z += up
    for i in range(8):                                                                     # the roots, over and down, like a hand on a table
        a = TAU * (i + .5) / 8
        o = way(a)
        e = V((o.x * (w + .9), o.y * (d + .8), 0))
        k.tube([V((o.x * .7, o.y * .6, z - .1)), V((o.x * w * .8, o.y * d * .8, z + .02)), e * .96 + V((0, 0, up * .75)), e * 1.05 - V((0, 0, .5))], [.45, .4, .3, .24], "@wall1", sides=7)
    k.tube([(0, 0, -.4), (.1, 0, up * .6), (0, 0, z - .1)], [.9, .5, 1.1], "@wall1", sides=9)
    start = k.mark()
    n = 20
    tall = 2.5
    sq = lambda a: 1 / (abs(math.cos(a)) ** 5 + abs(math.sin(a)) ** 5) ** .2
    P = lambda a, q, e=0.0: V((math.sin(a) * sq(a) * (w * (1 + .08 * math.sin(math.pi * q / tall)) + e), -math.cos(a) * sq(a) * (d * (1 + .08 * math.sin(math.pi * q / tall)) + e), z + q))
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: P(a + (b - a) * f, tall * g), 1, 3, k.row("@wall0") + "_up", way((a + b) / 2), lambda f, g: (.02 + .96 * g, .2 + .5 * abs((i + f) / 3 % 2 - 1)))
        if i % 5 == 2:
            k.tube([P(a, q, .03) for q in (0, tall * .5, tall)], .1, "@trim", sides=5, caps=False)
    k.tube([P(TAU * i / n, .02, .06) for i in range(n + 1)], .14, "@wall1", sides=6, caps=False)
    k.poly([P(TAU * i / n, 0) for i in range(n)], "dark", towards=(0, 0, -1))
    round_door(k, P(0, 1.02, .02), (0, -1, 0), .88)
    for x in (-.78, .78):
        round_window(k, V((x * w * .84, -d * 1.05, z + 1.4)), (0, -1, 0), .4, box=True, hood=False)
    for s in (-1, 1):
        round_window(k, P(s * math.pi / 2, 1.4, .02), (s, 0, 0), .46, hood=False)
    round_window(k, P(math.pi, 1.4, .02), (0, 1, 0), .46, hood=False)
    if hat == "leaf":                                                                      # thatch in four goes, and an onion on it
        prof = [(1.28, -.3), (1.3, .05), (1.02, .55), (1.06, .7), (.74, 1.3), (.78, 1.45), (.42, 2.2), (.45, 2.35), (.1, 3.5), (0, 3.9)]
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n
            at = lambda q, m: V((math.sin(q) * sq(q) * w * prof[m][0], -math.cos(q) * sq(q) * d * prof[m][0], z + tall - .1 + prof[m][1]))
            q = k.r.uniform(.05, .4)
            quadgrid(k, lambda f, g: at(a + (b - a) * f, round(g * 9)), 1, 9, "@roof", way((a + b) / 2) + V((0, 0, .6)), lambda f, g: (q + .5 * g, .1 + .8 * f))
        k.poly([V((math.sin(TAU * i / n) * sq(TAU * i / n) * w * 1.28, -math.cos(TAU * i / n) * sq(TAU * i / n) * d * 1.28, z + tall - .4)) for i in range(n)], "dark", towards=(0, 0, -1))
        k.tube([(0, 0, z + tall + 3.6), (0, 0, z + tall + 4.0), (.3, 0, z + tall + 4.6)], [.1, .06, .01], "@trim", sides=5)
    else:
        toadstool(k, (0, 0), z + tall + .1, w * 1.42, 2.3)
    chimney_pot(k, (w * .6, d * .5, z + tall + .4), 2.2)
    # its stair, round the front
    m = max(4, int(z / .3))
    for i in range(m):
        q = z - .1 - (i + .5) * (z - .1) / m
        y = -d - .55 - i * .3
        k.beam((-.75, y, q), (.75, y, q), .36, .12, "@trim", face=(0, 0, 1), segs=1, bow=0)
    for s in (-1, 1):
        k.tube([(s * .72, -d - .4, z - .3), (s * .72, -d - .55 - m * .3, -.05)], .09, "@wall1", sides=5)
        k.tube([(s * .78, -d - .4, z + .75), (s * .78, -d - .55 - m * .3, .8)], .05, "@trim", sides=5)
        k.tube([(s * .78, -d - .55 - m * .3, -.1), (s * .78, -d - .55 - m * .3, .9)], .06, "@trim", sides=5)
        jar_on(k, (s * 1.05, -d - .05, z + 2.1), (0, -1, 0), .4)
    k.solid_wall((-w, -d), (w, -d), 0, z)


def burrow(k, z, w=3.4, d=2.7, tall=3.1):
    """A hill, with a letterbox."""
    n, m = 22, 6
    H = lambda f: math.cos(f * math.pi / 2) ** .75 if f < 1 else 0
    def at(a, g):                                                                          # g: 0 at the top, 1 at the ground
        p = V((math.sin(a) * w * math.sin(g * math.pi / 2) ** .8, -math.cos(a) * d * math.sin(g * math.pi / 2) ** .8, tall * H(g) * (1 + .05 * math.sin(3 * a))))
        if p.y < -d * .72:
            p.y = -d * .72 - (p.y + d * .72) * -.12
        return p
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        quadgrid(k, lambda f, g: at(a + (b - a) * f, g) - V((0, 0, .15 * (g > .99))), 1, m, "moss" if i % 3 else "leaf", way((a + b) / 2) + V((0, 0, .7)), lambda f, g: (.1 + .7 * g, .1 + .8 * abs((i + f) / 3 % 2 - 1)))
    f = -d * .76
    face = [(math.cos(math.pi * i / 12) * w * .74, f - .1, math.sin(math.pi * i / 12) * tall * .86 - .05) for i in range(13)]
    k.poly(face, "@wall0", thick=.16)                                                      # its front, limewashed
    for a, b in zip(face, face[1:]):
        k.beam(V(a) + V((0, -.14, 0)), V(b) + V((0, -.14, 0)), .3, .3, "@trim", segs=1, bow=0, ends=.01)
    round_door(k, (0, f - .18, 1.12), (0, -1, 0), .98)
    for s in (-1, 1):
        round_window(k, (s * w * .47, f - .18, 1.15), (0, -1, 0), .42, box=True)
        jar_on(k, (s * 1.18, f - .2, 2.0), (0, -1, 0), .4)
    round_window(k, (0, f + .25, tall * .98), (0, -1, 0), .36)
    chimney_pot(k, (w * .42, .2, tall * .75), 1.7); chimney_pot(k, (-w * .5, .5, tall * .6), 2.3)
    for i in range(16):                                                                    # what grows on it
        a, g = k.r.uniform(.9, TAU - .9), k.r.uniform(.2, .8)
        p = at(a, g)
        k.tuft(p, .45, 4) if i % 3 else k.blossom(p + V((0, 0, .15)), .13, "red_dot" if i % 2 else "cream_dot")
    for a, s in ((2.6, 1.0), (3.7, .7), (1.9, .55)):
        p = at(a, .45)
        k.tube([p - V((0, 0, .1)), p + V((.05, 0, s))], [.13 * s, .1 * s], "cream", sides=6)
        toadstool(k, (p.x + .05, p.y), p.z + s, .55 * s, .45 * s, spots=4, sides=9)
    for s in (-1, 1):
        for i in range(4):
            k.beam((s * (1.5 + i * .55), f - 1.5, 0), (s * (1.5 + i * .55), f - 1.5, .7), .16, .05, "cream", segs=1)
        k.beam((s * 1.4, f - 1.5, .5), (s * 3.3, f - 1.5, .5), .08, .05, "cream", segs=1)


def longleaf(k, z, w=2.7, d=2.9):
    """Four great leaves leant together, and a front to keep the draught out."""
    top = 6.6
    for s in (-1, 1):
        for j, (y0, y1, hi) in enumerate(((-d - .5, .15, top), (-.35, d + .3, top - .9))):
            mid = (y0 + y1) / 2
            def at(f, g, j=j):                                                             # g: from the ground to the tip, f: across it
                wide = math.sin(math.pi * min(1, .28 + .72 * g) ** 1.0) ** .55 * (1 if g < .999 else 0)
                x = s * (w * 1.28 * (1 - g) ** .62 - .15 * math.sin(g * math.pi) + (g ** 4) * -.5)
                return V((x + s * .28 * abs(2 * f - 1) ** 1.5 * (1 - g * .7), mid + (f - .5) * (y1 - y0) * 1.2 * wide, hi * g - .1))
            quadgrid(k, at, 6, 8, "@roof" if (j + (s > 0)) % 2 else "leaf", (s, 0, .6), lambda f, g: (.1 + .8 * g, .1 + .8 * f))
            quadgrid(k, lambda f, g: at(f, g) - V((s * .09, 0, .05)), 6, 8, "dark", (-s, 0, -.6), lambda f, g: (.1 + .8 * g, .1 + .8 * f))
            k.tube([at(.5, g / 8) + V((s * .05, 0, .02)) for g in range(9)], [.14, .13, .12, .11, .1, .08, .07, .05, .02], "@trim", sides=5)
            for g in range(1, 7):
                for f in (.08, .92):
                    k.tube([at(.5, g / 8) + V((s * .05, 0, 0)), at(f, min(1, g / 8 + .1)) + V((s * .06, 0, .02))], [.045, .015], "@trim", sides=3, caps=False)
    f = -d + .55
    pts = [(-w * 1.02, f, 0), (w * 1.02, f, 0), (w * .84, f, 1.7), (w * .5, f, 3.6), (0, f, 5.3), (-w * .5, f, 3.6), (-w * .84, f, 1.7)]
    k.poly(pts, "@wall0", thick=.14)
    k.poly([(x, d - .6, q) for x, _, q in pts], "@wall0", thick=.14, towards=(0, 1, 0))
    for a, b in ((0, 4.9), (-1.1, 2.9), (1.1, 2.9)):
        k.beam((a, f - .1, 2.35 if a == 0 else 0), (a, f - .1, b), .16, .14, "@trim", segs=1)
    k.beam((-w * .8, f - .12, 2.35), (w * .8, f - .12, 2.35), .2, .18, "@trim", segs=1)
    round_door(k, (0, f - .1, z + .8), (0, -1, 0), .92)
    for s in (-1, 1):
        round_window(k, (s * 1.72, f - .1, 1.3), (0, -1, 0), .36, hood=False, box=True)
        jar_on(k, (s * 1.1, f - .15, 2.6), (0, -1, 0), .4)
    round_window(k, (0, f - .1, 3.45), (0, -1, 0), .5, hood=False, box=True)
    round_window(k, (0, d - .5, 2.4), (0, 1, 0), .5, hood=False)
    for i in range(8):
        k.tuft((k.r.choice((-1, 1)) * w * 1.25, k.r.uniform(-d, d), 0), .6, 6)


def parasol(k, z, tall=7.2, r=3.4):
    """One toadstool, four floors."""
    at = bole(k, 1.55, tall, top=.78, flare=.55, roots=5, mat="@wall0", cut=False, sides=20, bend=-.35)
    for i, (q, s) in enumerate(((tall - 1.3, 1.35), (tall * .48, 1.15))):                 # its frill
        p = [at(TAU * m / 18, q, .02) for m in range(19)]
        e = [at(TAU * m / 18, q - .5 - .12 * (m % 2), .55 * s) for m in range(19)]
        for m in range(18):
            quadgrid(k, lambda f, g: p[m].lerp(p[m + 1], f).lerp(e[m].lerp(e[m + 1], f), g), 1, 1, "@patch" if i else "cream", way(TAU * m / 18) + V((0, 0, .4)), lambda f, g: (.2 + .3 * g, .1 + .8 * f))
    round_door(k, at(0, z + .98, .02), (0, -1, 0), .88)
    for a, q, s in ((.9, 2.0, .36), (-.9, 2.4, .36), (.35, 4.3, .46), (-.8, 5.0, .4), (1.5, 4.9, .4), (3.1, 3.0, .4), (-2.0, 4.4, .36)):
        round_window(k, at(a, q + z), way(a), s, hood=q < 3, box=q == 4.3)
    toadstool(k, (-.35, 0), tall, r, 2.5, spots=13, sides=18, tip=-.2)
    for a in (-.9, 0, .9):                                                                 # windows in its hat
        p = V((-.35, 0, tall + .95)) + way(a) * r * .88
        k.tube([p - way(a) * .5, p + way(a) * .25], .52, "@trim", sides=10)
        round_window(k, p + way(a) * .17, way(a), .38, hood=False)
    chimney_pot(k, (.9, .9, tall + 1.5), 1.9)
    for i in range(9):
        a = TAU * i / 9 + .2
        p = V((-.35, 0, tall - .5)) + way(a) * r * .96
        k.tube([p, p - V((0, 0, .55 + .4 * (i % 3)))], .02, "rope", sides=3, caps=False)
        k.jar(p - V((0, 0, .75 + .4 * (i % 3))), .15)
    for x, y, s in ((2.2, -.7, 1.3), (-2.2, -.3, .9), (2.5, .7, .8)):                       # the children
        k.tube([(x, y, -.1), (x + .1, y, s)], [.22 * s, .15 * s], "@wall0", sides=8)
        toadstool(k, (x + .1, y), s, .85 * s, .7 * s, spots=6, sides=11)
    k.solid_wall((-1.5, -1.5), (1.5, -1.5), 0, 3)


def frog_porch(k, z):
    """Old Frog's: a stump as wide as a dance floor, most of it porch, with the sit worn into it."""
    at = bole(k, 3.6, 4.2, c=(0, 1.0), top=.86, flare=.55, roots=9, sides=34, gap=.75)
    round_door(k, at(0, z + 1.05, .02), (0, -1, 0), 1.0)
    for a in (.62, -.62, 1.5, -1.5, 3.1):
        round_window(k, at(a, z + 1.5, .0), way(a), .55, box=abs(a) < 1)
    k.tube([(0, 1.0, 4.15), (0, 1.0, 4.35)], 3.35, "@trim", sides=18)
    rail(k, [V((0, 1.0, 4.35)) + way(TAU * i / 20) * 3.15 for i in range(21)], .8)
    mud_round(k, (0.4, 1.5, 4.3), 1.75, 2.1, (0, 1.2, -1.2, 3.1))
    toadstool(k, (.4, 1.5), 6.35, 2.9, 1.9, spots=12, sides=18)
    chimney_pot(k, (1.9, 2.2, 6.6), 2.3)
    k.tube([(-3.0, 2.2, 3.9), (-3.5, 2.5, 6.8), (-3.0, 2.3, 9.6)], [.5, .35, .2], "@wall1", sides=7)
    crown(k, (-2.9, 2.2, 9.9), 2.4, 5, 9)
    y0, y1 = -4.3, -2.2                                                                    # the porch
    for i in range(7):
        k.beam((-3.9, y0 + (i + .5) * .3, z), (3.9, y0 + (i + .5) * .3, z), .29, .12, "@trim", face=(0, 0, 1), segs=2)
    for x in (-3.7, -1.35, 1.35, 3.7):
        k.tube([(x, y0 + .15, -.1), (x + .08, y0 + .15, 1.6), (x, y0 + .15, 3.05)], .12, "@wall1", sides=6)
    quadgrid(k, lambda f, g: (-4.3 + 8.6 * f, y0 - .4 + 2.9 * g, 2.95 + .75 * g + .1 * math.sin(f * 9.4)), 10, 2, "moss", (0, -.3, 1), lambda f, g: (.1 + .8 * f, .1 + .8 * g))
    quadgrid(k, lambda f, g: (-4.3 + 8.6 * f, y0 - .4 + 2.9 * g, 2.85 + .75 * g + .1 * math.sin(f * 9.4)), 10, 2, "dark", (0, .3, -1), lambda f, g: (.1 + .8 * f, .1 + .8 * g))
    for i in range(14):
        k.leaf((-4.1 + i * .63, y0 - .38, 2.95), (0, -.15, -1), k.r.uniform(.3, .7), .4, "leaf" if i % 2 else "moss")
    for i in range(8):
        k.tuft((k.r.uniform(-4, 4), y0 + k.r.uniform(0, 2), 3.2), .4, 5)
    steps(k, -1.0, 1.0, y0, z, 2, mat="end", z0=0)
    for s, back in ((-2.5, 1), (2.5, 1)):                                                  # two rocking chairs: one is for whoever comes
        c = V((s, -3.1, z))
        for x in (-.35, .35):
            k.tube([c + V((x, -.6, .14)), c + V((x, -.2, .05)), c + V((x, .25, .05)), c + V((x, .65, .16))], .04, "@door", sides=4)
            k.tube([c + V((x, .3, .1)), c + V((x, .42, 1.25))], .045, "@door", sides=4)
            k.tube([c + V((x, -.35, .1)), c + V((x, -.33, .8)), c + V((x, .35, .85))], .04, "@door", sides=4)
        k.beam(c + V((-.38, -.02, .5)), c + V((.38, -.02, .5)), .7, .07, "@cloth_a", face=(0, 0, 1), segs=1)
        for i in range(4):
            k.beam(c + V((-.22 + i * .15, .36, .55)), c + V((-.22 + i * .15, .43, 1.2)), .07, .04, "@door", segs=1)
    for x in (-3.0, 0, 3.0):
        k.tube([(x, y0 + .3, 3.0), (x, y0 + .3, 2.75)], .02, "rope", sides=3)
        k.jar((x, y0 + .3, 2.5), .2)


def pie_window(k, z):
    """A tree with an oven in it. The hatch is where the smell comes out."""
    at = bole(k, 2.5, 5.4, c=(0, .4), top=.9, flare=.7, roots=8, sides=30, gap=.9, mat="@wall1")
    y = -2.2
    for x in (-1, 1):
        k.beam((x * 1.45, y - .05, z + .9), (x * 1.45, y - .05, z + 2.9), .22, .25, "@door", segs=1)
    k.poly([(-1.4, y, z + .95), (1.4, y, z + .95), (1.4, y, z + 2.7), (-1.4, y, z + 2.7)], "glow", thick=.1)     # the light from the ovens
    k.beam((-1.6, y - .1, z + 2.85), (1.6, y - .1, z + 2.85), .28, .3, "@door", segs=1)
    k.beam((-1.9, y - .4, z + .85), (1.9, y - .4, z + .85), .9, .14, "end", face=(0, 0, 1), segs=1)
    for i, x in enumerate((-1.25, -.42, .42, 1.25)):                                        # the pies
        k.tube([(x, y - .42, z + .92), (x, y - .42, z + 1.06), (x, y - .42, z + 1.09), (x, y - .42, z + 1.24)], [.27, .34, .37, .1], ("tan", "rust", "tan", "mustard")[i], sides=10)
        k.leaf((x, y - .42, z + 1.2), (.4, -.6, .5), .18, .6); k.leaf((x, y - .42, z + 1.2), (-.5, -.3, .5), .18, .6)
    for i in range(8):                                                                      # a striped blind over them
        a, b = -1.9 + i * .475, -1.9 + (i + 1) * .475
        quadgrid(k, lambda f, g: (a + (b - a) * f, y - .1 - 1.4 * g, z + 3.5 - .75 * g - .12 * math.sin(g * 3.1)), 1, 3, "@cloth_a" if i % 2 else "cream", (0, -.5, 1), lambda f, g: (.1 + .3 * g, .1 + .8 * f))
        half_round(k, ((a + b) / 2, y - 1.5, z + 2.76), .24, "@cloth_a" if i % 2 else "cream", (0, -1, 0), 5)
    round_door(k, at(1.35, z + 1.0, .02), way(1.35), .85)
    for a, q in ((-1.25, 1.7), (-.55, 4.3), (.5, 4.5), (2.6, 2.4)):
        round_window(k, at(a, q), way(a), .42)
    c = V((0, .4, 5.3))                                                                    # and its roof is a pie
    k.tube([c + V((0, 0, q)) for q in (-.15, .55, .6)], [2.6, 3.15, 3.2], "tan", sides=22)
    pts = [c + way(TAU * i / 22) * 3.2 + V((0, 0, .72 + .12 * (i % 2))) for i in range(23)]
    k.tube(pts, .3, "mustard", sides=7, caps=False)
    dome(k, (0, .4), 5.95, 2.95, 1.25, 18, ("tan", "tan"), 4, rib=None, top=False)
    for a in range(5):
        o = way(TAU * a / 5 + .3)
        k.beam(c + o * 1.0 + V((0, 0, 1.75)), c + o * 1.9 + V((0, 0, 1.4)), .22, .06, "dark", face=(0, 0, 1), segs=1)
        k.leaf(c + V((0, 0, 1.85)) + o * .1, o + V((0, 0, .25)), 1.0, .5, "leaf")
    k.tube([c + V((0, 0, 1.8)), c + V((0, 0, 2.1)), c + V((0, 0, 2.3))], [.32, .36, .1], "red", sides=8)
    chimney_pot(k, (1.6, 1.7, 6.3), 2.5); chimney_pot(k, (-1.5, 1.9, 6.3), 1.9)
    for s in (-1, 1):
        jar_on(k, (s * 2.05, y + .1, z + 2.3), (0, -1, 0), .5)


# --- Trees and things

def giant(seed=1, tall=17, r=2.1, house=True, arms=5):
    """A cypress that was old when the town was mud. Somebody has a hut up it; somebody always does."""
    k = Kit(seed, .5, SKINS["open"])
    at = bole(k, r, tall, top=.5, flare=1.35, roots=8, cut=False, bend=k.r.uniform(-1.2, 1.2), sides=26, gap=0)
    for i in range(6):
        a = k.r.uniform(0, TAU)
        knob_root(k, V((0, 0, .2)) + way(a) * r * 1.9, way(a), k.r.uniform(1.6, 3.0), .36)
    ends = boughs(k, at, tall, 6.0, arms, r * .36, 3.0)
    for e in ends:
        crown(k, e, k.r.uniform(3.4, 4.4), 4, 9)
    t = at(0, tall); t = V((t.x, 0, tall + 2.6))
    k.tube([(t.x, 0, tall - .6), t], [r * .45, r * .2], "@wall1", sides=8)
    crown(k, t, 5.0, 6, 9)
    for i in range(7):                                                                      # bracket fungus, going up in a hurry
        a = .5 + i * .8
        shelf(k, at(a, 1.8 + i * 1.15, -.1), way(a), k.r.uniform(.6, 1.1), ("coral", "mustard")[i % 2], .16)
    if house:
        z = tall * .52
        c = at(0, z, 0); c = V((c.x, 0, z))
        k.tube([c - V((0, 0, .2)), c], r * 1.9, "@trim", sides=16)
        for i in range(8):
            a = TAU * i / 8
            k.tube([at(a, z - 2.2, -.1), c + way(a) * r * 1.7 - V((0, 0, .15))], .14, "@wall1", sides=5)
        rail(k, [c + way(TAU * i / 18) * r * 1.8 for i in range(19)], .85)
        p = c + V((0, -r * 1.0, .0))
        mud_round(k, p, 1.5, 2.1, (0, 1.2, -1.2))
        cone(k, (p.x, p.y), z + 2.0, 2.1, 2.4, rows=5, tip=.5)
        for i in range(6):
            q = c + way(TAU * (i + .5) / 6) * r * 1.85
            k.tube([q, q - V((0, 0, .6 + .5 * (i % 3)))], .02, "rope", sides=3, caps=False)
            k.jar(q - V((0, 0, .8 + .5 * (i % 3))), .2)
        pegs(k, at, 1.0, .6, z, 7.5, .42)
    return k


def butterfly_tree(seed=4, tall=8.6):
    """What the butterflies sit on: bare boughs, spread wide. kit.json keeps where they end."""
    k = Kit(seed, .4, SKINS["open"])
    at = bole(k, 1.35, tall, top=.5, flare=1.5, roots=7, mat="cream", cut=False, bend=.5, sides=22, gap=0)
    ends = [k_ for k_ in boughs(k, at, tall, 5.2, 7, .5, 2.6)]
    for e in list(ends):
        for s in (-1, 1):
            q = e + V((k.r.uniform(-2.4, 2.4), k.r.uniform(-2.4, 2.4), k.r.uniform(-.6, 1.9)))
            k.tube([e.lerp(V((0, 0, tall)), .25), e.lerp(q, .5), q], [.2, .14, .04], "cream", sides=5)
            ends.append(q)
    k.tube([(.5, 0, tall - .4), (.4, .3, tall + 2), (.2, 0, tall + 4)], [.6, .35, .08], "cream", sides=7)
    ends.append(V((.2, 0, tall + 3.4)))
    k.ends = [[round(e.x, 2), round(e.z, 2), round(-e.y, 2)] for e in ends]
    for i in range(5):
        knob_root(k, way(i * 1.25) * 2.2, way(i * 1.25), 1.8, .26, "cream")
    return k


def seed_lamp(seed=2):
    """A bent stick and a great glowing seed on a thread. Its light is at (0, -.75, 2.45)."""
    k = Kit(seed, .5, SKINS["open"])
    k.tube([(0, 0, -.2), (.06, 0, 1.2), (-.03, 0, 2.5), (0, -.2, 3.2), (0, -.55, 3.35), (0, -.8, 3.1), (0, -.68, 2.95)], [.13, .1, .08, .065, .055, .04, .02], "@wall1", sides=6)
    k.tube([(0, -.75, 3.1), (0, -.75, 2.85)], .018, "rope", sides=3)
    k.tube([(0, -.75, q) for q in (2.88, 2.75, 2.5, 2.25, 2.08)], [.06, .2, .29, .2, .04], "glow", sides=9)
    for i in range(6):
        a = TAU * i / 6
        k.leaf((0, -.75, 2.9), (math.cos(a) * .7, math.sin(a) * .7, -.75), .48, .5, "leaf")
    for i in range(5):
        a = TAU * i / 5
        k.leaf((.02, 0, 1.3 + .25 * i), (math.cos(a * 2), math.sin(a * 2), .6), .3, .5)
    k.tuft((0, 0, 0), .55, 7)
    return k


def root_arch(seed=3, w=7.4):
    """A root that went over the road because the road was in the way. Room for a cart under it."""
    k = Kit(seed, .5, SKINS["open"])
    for j, (y, h, r) in enumerate(((0, 6.6, .95), (.9, 5.9, .5), (-.8, 5.5, .38))):
        pts = [V((-math.cos(math.pi * i / 12) * (w + .3 * j), y + .35 * math.sin(i * 1.1 + j), math.sin(math.pi * i / 12) ** .8 * h - (.6 if i in (0, 12) else 0))) for i in range(13)]
        k.tube(pts, [r * (1.5 if i in (0, 12) else 1.15 if i in (1, 11) else 1 - .2 * math.sin(math.pi * i / 12)) for i in range(13)], "@wall1", sides=9)
        if j == 0:
            for i in range(3, 10):
                p = pts[i]
                for m in range(2):
                    k.tuft(p + V((k.r.uniform(-.4, .4), k.r.uniform(-.4, .4), r * .75)), .6, 6)
                if i % 2:
                    k.tube([p - V((0, 0, .8)), p - V((0, 0, 1.5))], .02, "rope", sides=3, caps=False)
                    k.jar(p - V((0, 0, 1.72)), .2)
                else:
                    for m in range(3):
                        k.leaf(p + V((m * .3 - .3, 0, -.7)), (0, .05, -1), k.r.uniform(.9, 1.8), .25, "moss")
    for s in (-1, 1):
        for i in range(4):
            knob_root(k, (s * w, k.r.uniform(-.7, .9), .1), (s * k.r.uniform(.1, 1), k.r.uniform(-1, 1), 0), 1.7, .34)
        shelf(k, (s * (w - .7), -.3, 1.9), (-s, -.5, 0), .8, "coral", .15); shelf(k, (s * (w - .5), -.6, 1.2), (-s * .3, -1, 0), .55, "mustard", .12)
    return k


def manor_back(k, z):
    """Sir Ribbert's, from the side he would rather you didn't see it from: the same house, and nobody has painted this half."""
    reach.manor(k, z)
    k.r.seed(3)
    o = (0, 1, 0)
    for x, w, d, tall in ((-26.5, 3.9, 6.6, 10.6), (-15.5, 7.2, 5.3, 7.6), (0, 8.4, 6.4, 10.6), (15.5, 7.2, 5.3, 7.6), (26.5, 3.9, 6.6, 10.6)):
        n = int(w * 2 / .55)
        for i in range(n):                                                                 # boards, as far as the boards went
            u = x - w + (i + .5) * 2 * w / n
            top = tall * k.r.choice((.35, .5, .55, .7, .9, 1.0))
            if k.r.random() < .8:
                k.beam((u, d + .1, z - .2), (u + k.j(.1), d + .1, z + top), .5, .08, "tan" if k.r.random() < .25 else "@wall1", face=o, segs=1, up=True)
        for q in (2.2, 5.2, 8.4):
            if q < tall:
                k.beam((x - w, d + .2, z + q), (x + w, d + .2, z + q + k.j(.3)), .28, .12, "brown", face=o, segs=2)
        for i in range(max(1, int(w / 2.4))):                                              # windows cut where they were needed
            u = x - w + 1.5 + i * 2.7
            for q in (1.5, 4.2, 7.0):
                if q + 1 < tall and k.r.random() < .8:
                    round_window(k, (u + k.r.uniform(-.3, .3), d + .22, z + q + k.r.uniform(-.3, .3)), o, k.r.uniform(.38, .6), mat="brown", hood=k.r.random() < .5)
        for s in (-1, 1):                                                                  # props, in case
            k.beam((x + s * w * .7, d + 3.0, -.2), (x + s * w * .75, d + .2, z + tall * .62), .34, .3, "brown", face=o, segs=1)
    for x, tall in ((-10, 9.5), (7.6, 12.0), (21.5, 9)):                                   # the drains, which are where the smell is from
        k.tube([(x, 7.0, tall), (x + .2, 7.1, tall * .5), (x - .3, 7.3, 1.0), (x - .3, 8.6, .5)], [.3, .3, .34, .42], "@roof", sides=8, cap="ink")
        for q in (.3, .6, .9):
            k.tube([(x, 7.05, tall * q - .1), (x, 7.05, tall * q + .1)], .4, "mustard", sides=8)
    crook, k.crook = k.crook, 0
    for i, (a, b) in enumerate((((-21, 9.3, 4.4), (-11, 9.3, 4.6)), ((-7, 9.0, 5.4), (4, 9.2, 5.2)), ((10, 9.3, 4.6), (22, 9.3, 4.4)))):    # his smalls
        for p in (a, b):
            k.tube([(p[0], p[1], -.2), p], .1, "brown", sides=5)
        pts = k.drape(a, b, .9, .03, segs=13)
        for j, p in enumerate(pts[1:-1]):
            w, c = k.r.uniform(.3, .42), ("@cloth_a", "cream", "coral", "cream")[(i + j) % 4]
            if j % 3 == 0:                                                                 # drawers, very large
                k.poly([p + V((-w * 1.2, 0, 0)), p + V((w * 1.2, 0, 0)), p + V((w * 1.5, .05, -1.2)), p + V((.1, .05, -1.15)), p + V((0, .05, -.6)), p + V((-.1, .05, -1.15)), p + V((-w * 1.5, .05, -1.2))], c, thick=.05, towards=o)
            else:
                k.poly([p + V((-w, 0, 0)), p + V((w, 0, 0)), p + V((w, .05, -.9 - .3 * (j % 2))), p + V((-w, .05, -.9))], c, thick=.05, towards=o)
    k.crook = crook
    round_door(k, (0, 6.6, z + 1.25), o, 1.2)                                              # the tradesfrogs' door
    for x, s in ((-4.5, 1.5), (-5.9, .9), (4.9, 1.2)):                                     # spares
        frog(k, (x, 8.0, .05), s, "cream", turn=math.pi, crown=False)


PROPS = {"giant": giant, "giant_2": lambda: giant(5, 21, 2.5, False, 6), "giant_3": lambda: giant(9, 14, 1.7, True, 4), "seed_lamp": seed_lamp, "root_arch": root_arch, "butterfly_tree": butterfly_tree}
HOUSES = {"trunk_house": ("trunk_house", {}, False), "trunk_house_2": ("trunk_house", dict(r=2.1, tall=8.2, hat="crown", bend=-.6), False),
          "trunk_house_3": ("trunk_house", dict(r=2.5, tall=6.0, hat="cottage", bend=.2), False),
          "pods": ("pods", {}, False), "pods_2": ("pods", dict(n=3, flip=-1), False), "knees": ("knees", {}, False), "knees_2": ("knees", dict(w=2.1, d=1.9, up=2.9, hat="toadstool"), False),
          "burrow": ("burrow", {}, False), "burrow_2": ("burrow", dict(w=2.9, d=2.5, tall=3.5), False), "longleaf": ("longleaf", {}, False), "parasol": ("parasol", {}, False),
          "parasol_2": ("parasol", dict(tall=5.4, r=2.9), False), "knees_wet": ("knees", dict(w=2.3, d=2.0, up=1.2), True), "frog_porch": ("frog_porch", {}, False),
          "pie_window": ("pie_window", {}, False), "manor_back": ("manor_back", {}, False)}
FNS = {"trunk_house": trunk_house, "pods": pods, "knees": knees, "burrow": burrow, "longleaf": longleaf, "parasol": parasol, "frog_porch": frog_porch, "pie_window": pie_window, "manor_back": manor_back}
# The plot of one whose feet say too much or too little: its roots may run under the neighbours. Left, right, back, front.
BOX = {"trunk_house": [-3.1, 3.1, -2.7, 3.6], "trunk_house_2": [-2.8, 2.8, -2.4, 3.3], "trunk_house_3": [-3.2, 3.2, -2.9, 3.7], "knees_2": [-2.9, 2.9, -2.6, 5.8]}
ASKED = {"frog_porch", "pie_window", "manor_back"}


def make(name, seed, crook=.5, wet=False, **how):
    k = Kit(seed, crook, SKINS["open"])
    k.style = "cypress"
    FNS[name](k, WATER if wet else LAND, **how)
    return k
