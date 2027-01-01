#!/usr/bin/env python3
"""ROUGH new shapes for the Strand's front, for one picture to nod at (THE-449, docs/plans/strand-buildings.md). Not the game's models:
the real ones go in tools/plank_kit/houses.py. Needs `pip install bpy pillow`.
  python3 scratch/strand/shapes.py <dir>      writes <dir>/<name>.glb and <dir>/kit.json"""
import json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tools/plank_kit"))
args, sys.argv = sys.argv[1:], [sys.argv[0], "doors", "--out=/nowhere"]   # build.py runs its main() when imported
src = open(os.path.join(sys.path[0], "build.py")).read().rsplit("\nmain()", 1)[0]
build = {"__name__": "build", "__file__": os.path.join(sys.path[0], "build.py")}
exec(compile(src, "build.py", "exec"), build)
from houses import *
from parts import *
from kit import Kit

TAU = math.tau


def drum(k, c, z0, high, r, mats, sides=12):
    """A round wall of upright boards about c."""
    at = lambda a, rad, up: V((c[0] + math.sin(a) * rad, c[1] - math.cos(a) * rad, up))
    k.tube([(c[0], c[1], z0), (c[0], c[1], z0 + high)], r - 0.12, "ink", sides=sides, caps=False)
    for i in range(sides * 2):
        a = TAU * (i + 0.5) / (sides * 2)
        k.beam(at(a, r - 0.04, z0), at(a, r - 0.04, z0 + high), TAU * r / (sides * 2) * 1.03, 0.07, mats[i // 2 % 2], face=at(a, 1, 0) - V((c[0], c[1], 0)), segs=2, bow=0.004, skip="be", ends=0.01, up=True)
    return at


def cone(k, c, z0, low, top, high, sides=12, mats=("@roof", "@cloth_b"), hem=True):
    """The lampshade's roof, about c: striped panels, a fringe and a knob."""
    at = lambda a, rad, up: V((c[0] + math.sin(a) * rad, c[1] - math.cos(a) * rad, up))
    for i in range(sides):
        a, b, m = TAU * (i - 0.5) / sides, TAU * (i + 0.5) / sides, TAU * i / sides
        o = V((math.sin(m), -math.cos(m), 0.5))
        k.poly([at(a, low, z0), at(b, low, z0), at(b, top, z0 + high), at(a, top, z0 + high)], mats[i % 2], thick=0.05, towards=o)
        if hem:
            fringe(k, at(a, low, z0), at(b, low, z0), (o.x, o.y, 0), drop=0.24, each=0.48, mats=("@cloth_a", "@cloth_a"))
    t = z0 + high
    k.tube([(c[0], c[1], t - 0.05), (c[0], c[1], t + 0.3), (c[0], c[1], t + 0.45), (c[0], c[1], t + 0.62)], [0.08, 0.08, 0.2, 0.04], "mustard", sides=8)


def villa(k, z):
    """The Duchess's: three floors dead in the middle, a round tower each side, and steps to be looked down from."""
    stilts(k, -6.2, 6.2, -3.9, 2.6, z); deck(k, -6.2, 6.2, -3.9, 2.6, z)
    start, w = k.mark(), 2.9
    def floor(zz, mid):
        def fill(h):
            for x in (-1.9, 1.9) if mid else (-1.9, 0, 1.9):
                window(k, (x, h["front"] - .03, zz + 1.25), (0, -1, 0), w=.8, tall=1.0, box=not mid)
            for x in (-1.2, 1.2):
                window(k, (x, h["back"] + .03, zz + 1.25), (0, 1, 0))
        return fill
    def ground(h):
        floor(z, True)(h); double_doors(k, h, 0, 1.6, 1.95)
    wing(k, w, 2.0, z, flat(w, 2.6), gaps=[(-.8, .8, 0, 1.95)], fill=ground, top=False)
    b = z + 2.65
    deck(k, -w - .1, w + .1, -3.3, 2.1, b); railing(k, -w, w, -3.2, b)
    for x in (-2.7, -1.0, 1.0, 2.7):
        k.beam((x, -3.15, z), (x, -3.15, b - .1), .16, .16, "trim")
    wing(k, w, 2.0, b, flat(w, 2.5), fill=floor(b, False), top=False)
    c = b + 2.55
    def attic(h):
        window(k, (0, h["front"] - .03, c + 1.1), (0, -1, 0), w=1.1, tall=1.1, shutters=0)
        fish_sign(k, (0, h["front"] - .1, c + 2.15), .55, "sign")
    wing(k, w, 2.0, c, gable(w, .7, .7, 3.0), fill=attic, over=.7)
    for s in (-1, 1):
        q = (s * 4.35, -.5)
        at = drum(k, q, z, 6.3, 1.55, ("@wall0", "@wall1"))
        for up in (1.3, 3.9):
            for a in (0, s * TAU / 4, s * TAU / 8):
                window(k, at(a, 1.56, z + up), at(a, 1, 0) - V((*q, 0)), w=.62, tall=.95, shutters=0)
        k.tube([(*q, z + 2.6), (*q, z + 2.75)], 1.68, "trim", sides=12)
        cone(k, q, z + 6.2, 2.05, .25, 2.5)
    lean(k, start, z, 9.0, by=.25)


def hat_shop(k, z):
    """Miss Tuffet's: a round shop that is wearing one of her own hats, a straw boater."""
    stilts(k, -2.3, 2.3, -2.9, 2.1, z); deck(k, -2.3, 2.3, -2.9, 2.1, z); ladder(k, 0, -2.95, z)
    start, r = k.mark(), 1.7
    at = drum(k, (0, 0), z, 2.6, r, ("@wall0", "@wall1"))
    f = r * math.cos(math.pi / 12)
    door(k, {"w": r, "front": -f - .02, "back": f, "deck": z, "prof": flat(r, z + 2.6)}, 0)
    for i in (1, 2, 4, 5):
        window(k, at(TAU * i / 6, f + .03, z + 1.35), at(TAU * i / 6, 1, 0), w=.8, tall=.95, shutters=0)
    t, hat = z + 2.6, k.mark()
    k.tube([(0, 0, t), (0, 0, t + .16)], [3.1, 3.1], "mustard", sides=20)          # brim
    k.tube([(0, 0, t + .16), (0, 0, t + .85)], 1.98, "@cloth_a", sides=20)          # ribbon
    k.tube([(0, 0, t + .85), (0, 0, t + 1.65), (0, 0, t + 1.75)], [1.9, 1.84, 1.6], "mustard", sides=20)
    for s, l in ((-.5, 1.5), (.35, 1.2)):                                           # its tails, and a feather
        k.poly([(1.9, -.7, t + .8), (1.95, -.35, t + .2), (3.0 + s * .3, -.5 + s, t + .22), (2.9, -.9 + s, t + .5)], "@cloth_a", thick=.04, towards=(.3, -1, .6))
    k.leaf((1.5, -1.2, t + .5), (.5, -.15, 1.3), 2.4, .22, "cream")
    k.bend(hat, lambda p: (p.x, p.y, p.z + .1 * p.x + .05))
    lean(k, start, z, 4.5, by=.3)


def guesthouse(k, z, floors=3, top="gable"):
    """Tall, thin and full of somebody's aunts: a bay window on every floor, one over the other."""
    w = 1.95
    stilts(k, -w - .2, w + .2, -2.9, 2.0, z); deck(k, -w - .2, w + .2, -2.9, 2.0, z); ladder(k, -1.05, -2.95, z)
    start = k.mark()
    for n in range(floors):
        zz, last = z + 2.3 * n, n == floors - 1
        def fill(h, zz=zz, n=n):
            if n == 0:
                door(k, h, -1.05); awning(k, h, -1.05, w=1.3)
            else:
                window(k, (-1.1, h["front"] - .03, zz + 1.2), (0, -1, 0), w=.62, tall=.95, shutters=0, box=n == 1)
            window(k, (-w - .03, 0, zz + 1.2), (-1, 0, 0)); window(k, (w + .03, 0, zz + 1.2), (1, 0, 0)); window(k, (0, h["back"] + .03, zz + 1.2), (0, 1, 0))
        prof = flat(w, 2.25) if not last else {"gable": gable(w, 2.1, 2.1, 3.7), "arch": arch(w, 1.9, 3.3), "barn": barn(w, 2.0, 3.6)}[top]
        wing(k, w, 1.7, zz, prof, fill=fill, top=last, over=.35)
    x, y = .75, -1.72                                                                 # the bay
    high = 2.3 * (floors - 1) + 1.95
    pts = [(x - .95, y), (x - .55, y - .6), (x + .55, y - .6), (x + .95, y)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        o = V((y1 - y0, x0 - x1, 0)).normalized()
        k.poly([(x0, y0, z), (x1, y1, z), (x1, y1, z + high), (x0, y0, z + high)], "@wall1", towards=o)
        for n in range(floors):
            window(k, ((x0 + x1) / 2, (y0 + y1) / 2, z + 2.3 * n + 1.2), o, w=.8 if abs(o.x) < .1 else .42, tall=1.05, shutters=0)
            k.beam((x0, y0, z + 2.3 * n + .35), (x1, y1, z + 2.3 * n + .35), .22, .08, "@wall0", face=o, segs=1)
    for px, py in pts:
        k.beam((px, py, z), (px, py, z + high), .11, .11, "trim")
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        k.poly([(x0, y0 - .1, z + high), (x1, y1 - .1, z + high), (x, y + .05, z + high + .6)], "@roof", thick=.05, towards=(0, -1, 1))
    lean(k, start, z, 2.3 * floors + 1, side=-1 if top == "arch" else 1, by=.5)


def net_loft(k, z):
    """Where the nets go up to dry: one room wide, four high, black with tar, and a hoist at the top."""
    w = 1.1
    stilts(k, -w - .2, w + .2, -1.9, 1.3, z); deck(k, -w - .2, w + .2, -1.9, 1.3, z)
    start = k.mark()
    for n in range(3):
        zz = z + 2.15 * n
        def fill(h, zz=zz, n=n):
            door(k, h, 0, w=.85, tall=1.5)
            if n: window(k, (w + .03, 0, zz + 1.1), (1, 0, 0), shutters=0)
        wing(k, w, 1.1, zz, flat(w, 2.1) if n < 2 else gable(w, 2.0, 2.0, 3.1), fill=fill, top=n == 2, over=.35, eave=.25)
    k.beam((0, -1.0, z + 7.1), (0, -2.3, z + 7.15), .16, .14, "trim", face=(1, 0, 0), segs=1)
    k.tube([(0, -2.15, z + 7.1), (0, -2.15, z + 3.2)], .025, "rope", sides=4)
    k.tube([(0, -2.15, z + 3.2), (0, -2.15, z + 2.6)], [.1, .3], "rope", sides=7)
    lean(k, start, z, 7.5, side=-1, by=1.1)


def tearoom(k, z):
    """Long, low and nearly all window, under one round roof, with a veranda for not being seen on."""
    w = 4.3
    stilts(k, -w - .3, w + .3, -3.4, 2.0, z); deck(k, -w - .3, w + .3, -3.4, 2.0, z); ladder(k, 0, -3.45, z)
    start = k.mark()
    def fill(h):
        door(k, h, 0, w=1.0)
        for x in (-3.5, -2.5, -1.5, 1.5, 2.5, 3.5):
            window(k, (x, h["front"] - .03, z + 1.25), (0, -1, 0), w=.8, tall=1.25, shutters=0)
        porthole(k, (0, h["front"] - .03, z + 2.95), (0, -1, 0), .45)
        for s in (-1, 1):
            window(k, (s * (w + .03), 0, z + 1.25), (s, 0, 0), w=1.3, tall=1.1, shutters=0)
    wing(k, w, 1.6, z, arch(w, 2.35, 3.9, 8), fill=fill, over=.4)
    porch_roof(k, -w, w, -1.65, z + 2.35, 1.6, floor=z)
    at = drum(k, (0, 0), z + 3.8, .7, .75, ("@wall1", "@wall1"), 8); cone(k, (0, 0), z + 4.45, 1.1, .1, 1.1, 8)
    lean(k, start, z, 5.0, by=.3)


SHAPES = {"villa": (villa, {}), "hat_shop": (hat_shop, {}), "guesthouse": (guesthouse, {}), "guesthouse_2": (guesthouse, dict(top="arch", floors=3)),
          "guesthouse_3": (guesthouse, dict(top="barn", floors=2)), "net_loft": (net_loft, {}), "tearoom": (tearoom, {})}

out = os.path.abspath(args[0])
os.makedirs(out, exist_ok=True)
found = {}
for i, (name, (fn, how)) in enumerate(SHAPES.items()):
    k = Kit(500 + i, 0.55, SKINS["open"])
    k.style = "strand"
    fn(k, LAND, **how)
    found[name] = {"model": name, "water": False, **build["export_game"](k, name, out)}
json.dump({"models": found}, open(os.path.join(out, "kit.json"), "w"))
