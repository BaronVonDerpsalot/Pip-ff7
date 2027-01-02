"""What grows and stands in the open country between Tidesend's districts (THE-486, docs/recipes/wild-country.md): flowers that stand over Pip's head, the trees
of each district's own side, old stones, and what people left. Metres, z up, fronts face -y. scripts/towns/wild_growth.gd puts them out by the thousand, so a
flower is a clump of them with no ink line, and as few triangles as it will bear. `@cloth_a` is a flower's own colour and `@cloth_b` its heart; a skin is a colour."""
import math
from mathutils import Vector
from kit import Kit
from parts import SKINS
from waterside import pad
from cypress import toadstool

V, TAU = Vector, math.tau
UP = V((0, 0, 1))


def new(seed, crook=.6):
    k = Kit(seed, crook, SKINS["open"])
    k.style = "wilds"
    return k


def polar(a, r, z=0.0):
    return V((math.cos(a) * r, math.sin(a) * r, z))


def bare(k, start):
    """No ink line round anything made since there were `start` faces."""
    k.bare |= set(range(start, len(k.faces)))


def disc(k, c, way, r, mat, points=0, inner=.62, dish=.0):
    """A flower's face seen from both sides: round, or with so many points."""
    c, n = V(c), V(way).normalized()
    s = n.orthogonal().normalized()
    t = n.cross(s)
    sides = points * 2 if points else 8
    turn = k.r.uniform(0, TAU)
    base = k.mark()
    k.verts.append(c)
    for i in range(sides):
        a = turn + TAU * i / sides
        q = r * (inner if points and i % 2 else 1.0)
        k.verts.append(c + (s * math.cos(a) + t * math.sin(a)) * q + n * dish * q)
    u = k.r.uniform(0, .9)
    for i in range(sides):
        b, d = base + 1 + i, base + 1 + (i + 1) % sides
        uv = [k.uv(mat, u, .25), k.uv(mat, u + .03, .8), k.uv(mat, u + .05, .8)]
        k.quad((base, b, d), uv)
        k.quad((base, d, b), [uv[0], uv[2], uv[1]])


def ball(k, c, r, mat, sides=6, squash=1.0, low=None):
    """A lump, five rings round."""
    c = V(c)
    k.tube([c + UP * z * r * squash for z in (-.92, -.5, .25, .78, 1.0)], [r * q for q in (.35, .86, .97, .6, .12)], mat, sides=sides, caps=False)


def spot(k, i, n, far, near=.1):
    return polar(TAU * (i * .618 + k.r.uniform(-.05, .05)), near + (far - near) * math.sqrt((i + .5) / n))


# --- Flowers, a clump at a time --------------------------------------------------------------------------------------------------------------------------

def daisies(seed=1, n=7, tall=.75):
    k = new(seed)
    for i in range(n):
        p = spot(k, i, n, .55)
        top = p * 1.3 + UP * tall * k.r.uniform(.65, 1.15)
        k.tube([p, top], [.016, .011], "leaf", sides=3, caps=False)
        way = V((k.r.uniform(-.5, .5), k.r.uniform(-.7, .2), 1))
        disc(k, top, way, .21, "@cloth_a", 7, .55)
        k.tube([top, top + way.normalized() * .045], [.075, .045], "@cloth_b", sides=5, caps=True, cap="@cloth_b")
        k.leaf(p, p * 2 + UP * .8, .34, .3)
    bare(k, 0)
    return k


def poppies(seed=2, n=7):
    """Cups on hairs."""
    k = new(seed)
    for i in range(n):
        p = spot(k, i, n, .6)
        top = p * 1.25 + V((k.j(.1), k.j(.1), k.r.uniform(.5, .95)))
        k.tube([p, p.lerp(top, .6) + V((k.j(.05), k.j(.05), 0)), top], [.014, .012, .012], "leaf", sides=3, caps=False)
        r = k.r.uniform(.16, .24)
        way = V((k.r.uniform(-.3, .3), k.r.uniform(-.4, .3), 1)).normalized()
        disc(k, top + way * .02, way, r * .9, "@cloth_a", 0, dish=.75)
        k.tube([top + way * .01, top + way * .07], [.045, .03], "@cloth_b", sides=5, caps=True, cap="@cloth_b")
    bare(k, 0)
    return k


def lupins(seed=3, n=6, tall=1.5):
    """Spires, in bands that pale towards the top."""
    k = new(seed)
    for i in range(n):
        p = spot(k, i, n, .55)
        h = tall * k.r.uniform(.6, 1.1)
        lean = V((k.j(.16), k.j(.16), 0))
        at = lambda f: p + lean * f + UP * h * f
        k.tube([at(0), at(.4)], [.022, .018], "leaf", sides=3, caps=False)
        for j, (a, b) in enumerate(((.34, .56), (.53, .75), (.72, 1.0))):
            r = .145 - .035 * j
            k.tube([at(a), at(a + .05), at(b)], [r * .5, r, r * .35], ["@cloth_a", "@cloth_a", "@cloth_b"][j], sides=5, caps=False)
        for j in range(2):
            k.leaf(at(.1), polar(k.r.uniform(0, TAU), 1, .6), .36, .4)
    bare(k, 0)
    return k


def tulips(seed=4, n=8):
    k = new(seed)
    for i in range(n):
        p = spot(k, i, n, .62)
        top = p * 1.05 + V((k.j(.05), k.j(.05), k.r.uniform(.42, .62)))
        k.tube([p, top], [.018, .015], "leaf", sides=3, caps=False)
        r = k.r.uniform(.12, .155)
        k.tube([top, top + UP * r * .7, top + UP * r * 1.9, top + UP * r * 2.5], [r * .35, r, r * .85, r * .25], "@cloth_a", sides=5, caps=False)
        k.leaf(p, p * .6 + polar(k.r.uniform(0, TAU), .25, 1), .46, .26)
    bare(k, 0)
    return k


def thrift(seed=5):
    """Sea pinks: a cushion stuck full of pompoms."""
    k = new(seed)
    k.tube([(0, 0, -.1), (0, 0, .08), (0, 0, .2), (0, 0, .25)], [.5, .48, .3, .05], "moss", sides=8, caps=False)
    for i in range(13):
        p = spot(k, i, 13, .46, .02)
        top = p * 1.25 + UP * (.42 - p.length * .25 + k.r.uniform(-.04, .05))
        k.tube([p + UP * .1, top], [.01, .01], "leaf", sides=3, caps=False)
        k.tube([top - UP * .02, top + UP * .04, top + UP * .09], [.04, .10, .03], "@cloth_a" if i % 4 else "@cloth_b", sides=5, caps=False)
    bare(k, 0)
    return k


def heather(seed=6):
    k = new(seed)
    for i in range(4):
        p = spot(k, i, 4, .5, .0)
        r = k.r.uniform(.26, .42)
        k.tube([p - UP * .1, p + UP * r * .5, p + UP * r * 1.1, p + UP * r * 1.5], [r * .9, r, r * .72, r * .1], ["@cloth_a", "@cloth_b", "@cloth_a", "moss"][i], sides=6, caps=False)
        for j in range(5):
            a = TAU * (j + k.r.random()) / 5
            k.leaf(p + polar(a, r * .55, r * .9), polar(a, .7, 1), .3, .28, "@cloth_a" if j % 2 else "@cloth_b")
    bare(k, 0)
    return k


def samphire(seed=7):
    """What the salt flats turn red with: fingers, by the handful."""
    k = new(seed)
    for i in range(11):
        p = spot(k, i, 11, .55)
        top = p * 1.35 + UP * k.r.uniform(.2, .42)
        k.tube([p - UP * .05, p.lerp(top, .6), top], [.035, .045, .012], "@cloth_a" if i % 3 else "@cloth_b", sides=4, caps=False)
    bare(k, 0)
    return k


def pampas(seed=8):
    """Grass that came back from its holidays with a plume."""
    k = new(seed)
    for i in range(14):
        a = TAU * (i + k.r.uniform(-.3, .3)) / 14
        h = k.r.uniform(.9, 1.5)
        k.leaf(polar(a, .1), polar(a, k.r.uniform(.5, .9), 1), h, .08, "leaf" if i % 3 else "moss")
    for i in range(6):
        a = TAU * i / 6 + k.r.uniform(-.3, .3)
        p, top = polar(a, .1), polar(a, k.r.uniform(.25, .6), k.r.uniform(1.5, 2.3))
        mid = p.lerp(top, .6) * .9 + UP * .1
        k.tube([p, mid], [.022, .016], "tan", sides=3, caps=False)
        d = (top - mid).normalized()
        k.tube([mid, mid + d * .22, top + d * .1, top + d * .45 + polar(a, .1, -.05)], [.04, .14, .11, .015], "@cloth_a", sides=5, caps=False)
    bare(k, 0)
    return k


# --- Flowers as tall as houses ---------------------------------------------------------------------------------------------------------------------------

def sunflower(seed=10, tall=2.7):
    k = new(seed)
    top = V((k.j(.15), -.1, tall))
    k.tube([(0, 0, -.1), (k.j(.1), .06, tall * .5), top + V((0, .08, -.06)), top + V((0, -.06, .05))], [.06, .05, .045, .04], "leaf", sides=5, caps=False)
    for i in range(5):
        a = i * 2.4 + seed
        k.leaf((0, .02, tall * (.2 + .13 * i)), polar(a, 1, .25), .75 - .07 * i, .62)
    way = V((k.j(.15), -1, .28)).normalized()
    c = top + way * .06
    disc(k, c - way * .02, way, .52, "@cloth_a", 11, .68, .1)
    disc(k, c, way, .42, "@patch", 9, .7, .16)
    k.tube([c - way * .05, c + way * .07, c + way * .11], [.25, .24, .1], "brown", sides=9, caps=True, cap="@cloth_b")
    return k


def bellflower(seed=11, tall=3.3, bells=4):
    """It bows to whoever goes by (wild_plant.gdshader). Its bells are big enough to shelter under."""
    k = new(seed)
    pts = [V((0, 0, -.1)), V((.05, .1, tall * .45)), V((.1, -.05, tall * .82)), V((.05, -.55, tall)), V((0, -1.1, tall * .93)), V((-.02, -1.45, tall * .8))]
    k.tube(pts, [.085, .07, .055, .045, .035, .025], "leaf", sides=5, caps=False)
    for i in range(6):
        a = TAU * i / 6 + .3
        k.leaf(polar(a, .05), polar(a, .8, .8), k.r.uniform(.8, 1.2), .3)
    k.lights = []
    for i in range(bells):
        f = i / max(bells - 1, 1)
        root = pts[2].lerp(pts[3], .4).lerp(pts[5], f) + UP * (.28 * math.sin(f * 3.14))
        drop = root + V((.16 * (-1) ** i, 0, -.24))
        s = .36 - .06 * f
        k.tube([root, drop], [.02, .016], "leaf", sides=3, caps=False)
        k.tube([drop + UP * .03, drop - UP * s * .25, drop - UP * s * .95, drop - UP * s * 1.4, drop - UP * s * 1.5], [s * .2, s * .55, s * .68, s * 1.05, s * 1.12], "@cloth_a", sides=8, caps=False)
        k.tube([drop - UP * s * 1.48, drop - UP * s * 1.1, drop - UP * s * .4], [s * 1.08, s * .66, s * .3], "@cloth_b", sides=8, caps=False)     # its lining
        k.tube([drop - UP * s * .5, drop - UP * s * 1.6], [.02, .05], "glow", sides=4, caps=False)
        k.lights.append((*(drop - UP * s * 1.3), .8))
    return k


def dandelion(seed=12, tall=1.9):
    """A clock with every hour still on it."""
    k = new(seed)
    c = V((k.j(.12), k.j(.12), tall))
    k.tube([(0, 0, -.1), c * .5 + V((.06, 0, 0)), c], [.045, .035, .03], "leaf", sides=5, caps=False)
    for i in range(7):
        a = TAU * i / 7
        k.leaf(polar(a, .04), polar(a, 1, .35), k.r.uniform(.6, .85), .26)
    ball(k, c, .09, "tan", 5)
    for i in range(26):
        z = 1 - 2 * (i + .5) / 26
        a = i * 2.4
        d = V((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z))
        k.tube([c + d * .08, c + d * .4], [.006, .006], "cream", sides=3, caps=False)
        disc(k, c + d * .40, d, .13, "@cloth_b", 4, .28, .25)
    bare(k, 0)
    k.lights = [(*c, 1.0)]
    return k


# --- Bushes and trees ------------------------------------------------------------------------------------------------------------------------------------

def great_cap(seed=18, tall=4.2, r=1.9, n=3):
    """Toadstools the size of bandstands, in a family."""
    k = new(seed)
    for i in range(n):
        f = (1, .62, .4)[i]
        p = polar(i * 2.5 + seed, 0 if i == 0 else r * (.75 + .2 * i))
        h, lean = tall * f, V((k.j(.5), k.j(.5), 0)) * f
        k.tube([p - UP * .2, p + lean * .3 + UP * h * .35, p + lean * .8 + UP * h * .7, p + lean + UP * h], [.34 * f, .25 * f, .2 * f, .24 * f], "cream", sides=7, caps=False)
        k.tube([p + lean * .8 + UP * h * .74, p + lean * .8 + UP * h * .66], [.24 * f, .42 * f], "cream", sides=8, caps=False)        # its frill
        c = p + lean
        toadstool(k, (c.x, c.y), h, r * f, r * .62 * f, mat="@cloth_a" if i != 1 else "@patch", spots=(9, 6, 5)[i], sides=12 if i == 0 else 9)
    k.lights = [(lean.x, lean.y, tall - .4, 1.5)]
    return k


def jar_post(seed=29):
    """A stake the tide has been at, and a jar on it, so that somebody can find the way home over the flats."""
    k = new(seed, 1)
    k.tube([(0, 0, -.6), (.03, 0, 1.0), (.08, 0, 2.3)], [.1, .085, .07], "brown", sides=6)
    k.tube([(.07, 0, 2.1), (.07, -.42, 2.25)], .03, "iron", sides=4, caps=False)
    k.jar((.07, -.42, 2.25), .2)
    k.coil((.05, 0, 1.2), .11, 2)
    k.lights = [(.07, -.42, 1.85, 1.6)]
    return k


def rose_bush(seed=13):
    k = new(seed)
    for x, y, w, h in ((0, 0, .85, .95), (.6, .2, .55, .62), (-.55, .15, .6, .7)):
        pad(k, (x, y, .3), w, h, 7)
    for i in range(15):
        a, z = i * 2.4, .25 + .85 * (i / 15)
        p = polar(a, (1.02 - .6 * max(0, z - .5)), z) * 1.0 + V((0, .05, 0))
        d = V((p.x, p.y, .4)).normalized()
        k.tube([p - d * .05, p + d * .05, p + d * .1], [.06, .12, .05], "@cloth_a" if i % 4 else "@cloth_b", sides=5, caps=True, cap="@cloth_b")
    return k


def clipped(seed=14, kind="balls"):
    """Hedge that has been told."""
    k = new(seed, .2)
    if kind == "balls":
        k.tube([(0, 0, -.1), (0, 0, 2.5)], [.08, .05], "brown", sides=5, caps=False)
        for z, r in ((.62, .68), (1.62, .48), (2.35, .3)):
            ball(k, (0, 0, z), r, "leaf", 9)
    elif kind == "cone":
        for i, (z, r) in enumerate(((.0, .95), (.75, .74), (1.45, .52), (2.1, .3))):
            k.tube([(0, 0, z), (0, 0, z + .12), (0, 0, z + .95)], [r * .9, r, r * .35], "leaf" if i % 2 else "moss", sides=9, caps=False)
        ball(k, (0, 0, 3.15), .17, "mustard", 6)
    else:
        k.beam((-2, 0, 0), (2, 0, 0), 1.3, 1.0, "leaf", face=(0, 0, 1), segs=2, bow=0)
    return k


def rose_arch(seed=15, wide=6.4, tall=4.6):
    """Over a road."""
    k = new(seed, .4)
    w = wide / 2
    pts = [V((-w, 0, 0)), V((-w, 0, tall * .45)), V((-w * .8, 0, tall * .78)), V((-w * .35, 0, tall * .97)), V((w * .35, 0, tall * .97)), V((w * .8, 0, tall * .78)), V((w, 0, tall * .45)), V((w, 0, 0))]
    for y in (-.45, .45):
        k.tube([p + V((0, y, 0)) for p in pts], .05, "cream", sides=5, caps=False)
    for a, b in zip(pts, pts[1:]):
        n = max(2, round((b - a).length / .75))
        for i in range(n):
            p = a.lerp(b, (i + .5) / n)
            pad(k, p + V((k.j(.1), k.j(.1), -.2)), k.r.uniform(.5, .68), k.r.uniform(.4, .6), 6)
            for j in range(3):
                d = V((k.r.uniform(-.8, .8), k.r.choice((-1, 1)), k.r.uniform(-.3, .8))).normalized()
                q = p + d * .52
                k.tube([q - d * .05, q + d * .05, q + d * .1], [.06, .13, .05], ["@cloth_a", "@cloth_a", "@patch"][j], sides=5, caps=True, cap="@cloth_b")
    return k


def seapine(seed=16, tall=6.5):
    """An umbrella pine the wind has been at for a hundred years."""
    k = new(seed)
    lean = 1.9
    at = lambda f: V((lean * f ** 1.5 + .2 * math.sin(f * 5), .1 * math.sin(f * 4), tall * f))
    k.tube([at(f) - UP * (.3 if f == 0 else 0) for f in (0, .15, .45, .75, .95)], [.42, .3, .22, .16, .1], "brown", sides=7, caps=False)
    for f, a, r, w in ((.78, .3, 1.5, 1.5), (.82, 2.9, .9, 1.15), (.96, 1.2, .9, 1.45), (.92, 4.6, 1.2, 1.3), (1.06, 0, .6, 1.25)):
        c = at(min(f, 1)) + polar(a, r, max(0, f - 1) * tall + .2)
        k.tube([at(min(f, 1) - .1), c], [.1, .05], "brown", sides=4, caps=False)
        pad(k, c, w, .62, 8, "@trim")
    return k


# --- Stones and leavings ---------------------------------------------------------------------------------------------------------------------------------

def stone(seed=20, tall=3.2, wide=1.1, glyph=True):
    """Somebody stood it up, and nobody knows why."""
    k = new(seed, 1)
    zs = (-.5, tall * .3, tall * .7, tall * .94, tall)
    sides, base = 6, k.mark()
    lump = [k.r.uniform(.8, 1.15) for _ in range(sides)]
    for j, z in enumerate(zs):
        f = (1.1, 1.0, .9, .68, .3)[j]
        for i in range(sides):
            a = TAU * i / sides + .2
            k.verts.append(V((math.cos(a) * wide * .62 * lump[i] * f + .16 * j * k.crook * .3, math.sin(a) * wide * .36 * lump[i] * f, z + (.16 * math.cos(a) if 0 < j < 4 else 0))))
    u = k.r.uniform(0, .5)
    for j in range(len(zs) - 1):
        for i in range(sides):
            n = (i + 1) % sides
            m = "grey" if (i + j) % 3 else "grey2"
            a, b = base + j * sides, base + (j + 1) * sides
            k.quad((a + i, a + n, b + n, b + i), [k.uv(m, u, .1), k.uv(m, u + .1, .1), k.uv(m, u + .1, .9), k.uv(m, u, .9)])
    k.quad([base + 4 * sides + i for i in range(sides)], [k.uv("moss", u, .5)] * sides)
    pad(k, (.16 * 4 * .3, 0, tall - .04), wide * .42, .2, 6, "moss")
    if glyph:                                                        # a spiral cut in its face, which is what lights up at night
        c = V((.1, -wide * .4, tall * .56))
        pts = [c + V((math.cos(t * .9) * .028 * t, -.0 - .012 * t * .2, math.sin(t * .9) * .034 * t)) for t in range(1, 11)]
        k.tube(pts, .028, "@cloth_b", sides=4, caps=False)
    return k


def dolmen(seed=23):
    """Two and a lid, over a path."""
    k = new(seed, 1)
    for x in (-2.5, 2.5):
        k.tube([(x, 0, -.4), (x * 1.02, .05, 1.6), (x * .96, 0, 3.5)], [.85, .74, .62], "grey", sides=6)
    k.tube([(-3.9, .1, 3.75), (-1.5, 0, 3.95), (1.4, .05, 4.0), (3.8, -.1, 3.8)], [.55, .72, .7, .5], "grey2", sides=6)
    for x in (-2.6, -.6, 1.3, 2.9):
        pad(k, (x, k.j(.1), 4.45), k.r.uniform(.6, .9), .28, 7, "moss")
    return k


def wall(seed=24, long=4.4):
    """Dry stone, with a dip where everybody climbs over."""
    k = new(seed, 1)
    x = -long / 2
    while x < long / 2 - .1:
        w = k.r.uniform(.45, .75)
        f = abs(x + w / 2) / (long / 2)
        for j in range(3 if f > .22 else 2):
            z, ww = .28 * j, w * k.r.uniform(.9, 1.0)
            k.beam((x + k.j(.05), k.j(.04), z + .14), (x + ww, k.j(.04), z + .14 + k.j(.03)), .27, .5 - .08 * j, "grey" if k.r.random() < .6 else "grey2", segs=1, bow=0, skip="")
        x += w
    for i in range(3):
        k.tuft((k.r.uniform(-2, 2), -.3, 0), .5, 4)
    return k


def pinwheel_post(seed=25, tall=3.4):
    k = new(seed, .3)
    k.tube([(0, 0, -.2), (0, 0, tall)], [.055, .045], "@trim", sides=5, caps=False)
    for i in range(5):                                               # a stripe, as on a stick of rock
        k.tube([(0, 0, .3 + i * .6), (0, 0, .55 + i * .6)], .062, "@cloth_a", sides=5, caps=False)
    k.tube([(0, .05, tall), (0, -.22, tall)], .035, "iron", sides=4, caps=False)
    return k


def pinwheel_sails(seed=26, r=.95):
    """It turns about its own y (wild_plant.gdshader)."""
    k = new(seed, 0)
    for i in range(6):
        a = TAU * i / 6
        d, s = V((math.cos(a), 0, math.sin(a))), V((-math.sin(a), 0, math.cos(a)))
        b = k.mark()
        k.verts += [V((0, 0, 0)), d * r * .55 + s * r * .02, d * r, d * r * .62 + s * r * .46 + V((0, -.16, 0))]
        m = ("@cloth_a", "@cloth_b", "@patch")[i % 3]
        uv = [k.uv(m, .1, .2), k.uv(m, .2, .3), k.uv(m, .3, .5), k.uv(m, .2, .9)]
        for f in ((0, 1, 3), (1, 2, 3)):
            k.quad([b + j for j in f], [uv[j] for j in f])
            k.quad([b + j for j in reversed(f)], [uv[j] for j in reversed(f)])
    k.tube([(0, .03, 0), (0, -.1, 0)], .1, "mustard", sides=6, caps=True, cap="mustard")
    return k


def pipes(seed=27):
    """The Works used to go further than this: brick piers, a copper main, and a cowl on the end that still lets off."""
    k = new(seed, .5)
    for x in (-2.6, 0, 2.6):
        for j in range(3):
            k.beam((x - .42, 0, .18 + .34 * j), (x + .42, 0, .18 + .34 * j), .33, .8, "red", segs=1, bow=0)
        k.beam((x - .5, 0, 1.14), (x + .5, 0, 1.14), .16, .95, "grey2", segs=1, bow=0)
    k.tube([(-3.7, 0, 1.5), (2.3, .0, 1.5), (3.0, 0, 1.62), (3.3, 0, 2.2), (3.3, 0, 3.0)], [.3, .3, .31, .3, .28], "tan", sides=8)
    for x in (-3.4, -1.3, 1.3):
        k.tube([(x - .1, 0, 1.5), (x + .1, 0, 1.5)], .38, "tealtin", sides=8)
    k.tube([(3.3, 0, 3.0), (3.3, 0, 3.15), (3.3, 0, 3.5)], [.42, .6, .1], "tealtin", sides=8)
    k.tube([(-1.3, -.3, 1.5), (-1.3, -.55, 1.5)], .05, "iron", sides=4)
    k.tube([(-1.3 + math.cos(TAU * i / 8) * .28, -.55, 1.5 + math.sin(TAU * i / 8) * .28) for i in range(9)], .04, "red", sides=4, caps=False)
    k.smoke = [(3.3, 0, 3.5)]
    return k


def signpost(seed=28):
    """Which way it points is nobody's business now: both its arms have been turned to face each other."""
    k = new(seed)
    k.tube([(0, 0, -.2), (.06, 0, 3.0)], [.09, .07], "brown", sides=6)
    for z, s, m in ((2.6, 1, "@cloth_a"), (2.15, -1, "@cloth_b")):
        k.poly([(.0, -.1, z - .17), (s * 1.2, -.1, z - .15), (s * 1.5, -.1, z + .02), (s * 1.2, -.1, z + .18), (0, -.1, z + .17)], m, .06)
    return k


PROPS = {"daisies": daisies, "poppies": poppies, "lupins": lupins, "tulips": tulips, "thrift": thrift, "heather": heather, "samphire": samphire, "pampas": pampas,
         "sunflower": sunflower, "bellflower": bellflower, "bellflower_2": lambda: bellflower(31, 4.6, 5), "dandelion": dandelion,
         "great_cap": great_cap, "great_cap_2": lambda: great_cap(35, 3.0, 1.7, 2), "jar_post": jar_post, "rose_bush": rose_bush, "clipped": clipped, "clipped_2": lambda: clipped(14, "cone"), "rose_arch": rose_arch, "seapine": seapine, "seapine_2": lambda: seapine(33, 5.0),
         "stone": stone, "stone_2": lambda: stone(21, 2.3, 1.4), "stone_3": lambda: stone(22, 4.1, 1.2), "dolmen": dolmen, "wall": wall,
         "pinwheel_post": pinwheel_post, "pinwheel_sails": pinwheel_sails, "pipes": pipes, "signpost": signpost}
HOUSES, ASKED = {}, set()


def make(name, seed, **how):
    raise KeyError(name)
