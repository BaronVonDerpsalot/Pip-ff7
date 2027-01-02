"""The house parts, and SKINS, the colours they wear. A part gets `h`, the box it belongs to: half-width w, front and back (y),
deck (its floor's z) and prof, the roof line from left to right as (x, z) points. So one set of parts fits every box."""
import math
from mathutils import Vector
from kit import Kit

V = Vector
# One wall colour and one roof a house, with a stray board here and there: calm surfaces first, like the painted concepts.
SKINS = {
    "grey": {"wall": ["grey"] * 5 + ["grey2"], "odd": ["teal", "tan"], "trim": "brown", "door": "teal", "shutter": "teal",
             "deck": ["tan", "brown", "brown"], "roof": "rust", "patch": "tin", "cloth_a": "coral", "cloth_b": "cream", "sign": "coral"},
    "teal": {"wall": "teal", "odd": ["grey", "green"], "trim": "cream", "door": "red", "shutter": "cream",
             "deck": ["grey", "grey2"], "roof": "rust", "patch": "tin", "cloth_a": "mustard", "cloth_b": "cream", "sign": "mustard"},
    "mustard": {"wall": "mustard", "odd": ["tan", "grey"], "trim": "brown", "door": "green", "shutter": "green",
                "deck": ["grey2", "brown"], "roof": "tealtin", "patch": "rust", "cloth_a": "coral", "cloth_b": "cream", "sign": "red"},
    "coral": {"wall": "coral", "odd": ["tan", "red"], "trim": "cream", "door": "teal", "shutter": "teal",
              "deck": ["brown", "tan"], "roof": "tin", "patch": "rust", "cloth_a": "teal", "cloth_b": "cream", "sign": "cream"},
    "brown": {"wall": ["brown"] * 5 + ["tan"], "odd": ["grey2", "red"], "trim": "tan", "door": "mustard", "shutter": "mustard",
              "deck": ["grey", "grey2"], "roof": "mosstin", "patch": "rust", "cloth_a": "mustard", "cloth_b": "cream", "sign": "teal"},
    "red": {"wall": "red", "odd": ["brown", "coral"], "trim": "cream", "door": "mustard", "shutter": "cream",
            "deck": ["grey", "tan"], "roof": "tin", "patch": "rust", "cloth_a": "mustard", "cloth_b": "cream", "sign": "cream"},
    "cream": {"wall": "cream", "odd": ["tan", "grey"], "trim": "red", "door": "red", "shutter": "red",
              "deck": ["tan", "brown"], "roof": "tealtin", "patch": "tin", "cloth_a": "coral", "cloth_b": "cream", "sign": "teal"},
}
# The game's models leave their colours open: a face says which SLOT of the skin it wears, and plank_houses.gdshader looks it up.
SLOTS = ["wall0", "wall1", "odd0", "odd1", "trim", "door", "shutter", "deck0", "deck1", "roof", "patch", "cloth_a", "cloth_b", "sign"]
OPEN = {"wall": ["@wall0"] * 5 + ["@wall1"], "odd": ["@odd0", "@odd1"], "deck": ["@deck0", "@deck1"],
        **{s: "@" + s for s in SLOTS if s[-1] not in "01"}}
SKINS["open"] = OPEN


# Spawnbury's Strand: a seaside resort that was told to stand up straight. Striped fronts like bathing huts, plain pale sides, and a
# fringe round every roof like a lampshade's. wall1 is the second stripe, and the colour of the sides. (Its "red" is deep blue: atlas.PALETTES.)
def _strand(wall, trim, door, roof, patch, cloth, sign, pale="cream"):
    return {"wall": [wall, pale], "odd": [wall, pale], "trim": trim, "door": door, "shutter": wall if pale == "cream" else "cream", "deck": ["grey", "tan"],
            "roof": roof, "patch": roof if patch is None else patch, "cloth_a": cloth, "cloth_b": "cream", "sign": sign}


STRAND = {
    "blue": _strand("red", "cream", "mustard", "rust", None, "mustard", "mustard"),
    "rose": _strand("coral", "cream", "red", "rust", None, "red", "red"),
    "sea": _strand("teal", "cream", "coral", "mosstin", None, "coral", "coral"),
    "sand": _strand("mustard", "cream", "red", "tealtin", None, "red", "red"),
    "sage": _strand("green", "cream", "coral", "tin", None, "red", "red"),
    "grey": _strand("grey", "red", "red", "rust", None, "red", "red"),
}


# Bell Tower Quay: tarred walls, white trimmings, and a bright door. wall1 is the odd board somebody had left over.
def _quay(wall, other, door, shutter, roof, patch, cloth, sign, deck=("tan", "grey2")):
    return {"wall": [wall, other], "odd": [other, shutter], "trim": "cream", "door": door, "shutter": shutter, "deck": list(deck),
            "roof": roof, "patch": patch, "cloth_a": cloth, "cloth_b": "cream", "sign": sign}


QUAY = {
    "grey": _quay("grey", "grey2", "coral", "teal", "rust", "tin", "coral", "mustard"),
    "slate": _quay("grey", "brown", "mustard", "mustard", "tealtin", "rust", "mustard", "coral"),
    "tar": _quay("brown", "grey", "teal", "coral", "tin", "rust", "red", "mustard"),
    "pitch": _quay("brown", "grey2", "red", "green", "mosstin", "rust", "mustard", "teal"),
    "deep": _quay("teal", "grey", "mustard", "cream", "rust", "tealtin", "coral", "mustard"),
    "ox": _quay("red", "brown", "cream", "cream", "tin", "rust", "teal", "mustard"),
}


# Croaksworth's Reach: plaster the colours of sugared almonds, slate hats, and a door that cost more than the house. wall1 is its chimneys and sheds.
def _reach(wall, other, door, shutter, roof, patch, cloth, sign):
    return {"wall": [wall, other], "odd": [other, wall], "trim": "cream", "door": door, "shutter": shutter, "deck": ["tan", "grey2"],
            "roof": roof, "patch": patch, "cloth_a": cloth, "cloth_b": "cream", "sign": sign}


REACH = {
    "grey": _reach("grey", "coral", "green", "teal", "tin", "mosstin", "green", "mustard"),
    "rose": _reach("coral", "grey", "green", "green", "tin", "rust", "green", "mustard"),
    "sky": _reach("teal", "grey", "red", "red", "rust", "tin", "red", "mustard"),
    "butter": _reach("tan", "grey2", "red", "green", "tealtin", "tin", "green", "mustard"),
    "pistachio": _reach("grey2", "coral", "red", "red", "rust", "tealtin", "red", "mustard"),
    "swan": _reach("cream", "grey", "green", "green", "tealtin", "rust", "green", "mustard"),
}


# Cypress Banks: wall0 is limewash or willow, wall1 always bark, and the roof is whatever grew there.
def _cypress(wall, bark, door, roof, patch, cloth, trim="brown"):
    return {"wall": [wall, bark], "odd": [bark, wall], "trim": trim, "door": door, "shutter": "green", "deck": ["tan", "brown"],
            "roof": roof, "patch": patch, "cloth_a": cloth, "cloth_b": "cream", "sign": "mustard"}


CYPRESS = {
    "fox": _cypress("cream", "grey", "teal", "rust", "tin", "teal"),
    "plum": _cypress("cream", "grey2", "mustard", "tin", "rust", "coral"),
    "fern": _cypress("tan", "grey", "red", "tealtin", "rust", "red"),
    "moss": _cypress("cream", "brown", "coral", "mosstin", "rust", "coral", "grey2"),
    "berry": _cypress("teal", "grey2", "mustard", "rust", "tealtin", "mustard"),
    "grey": _cypress("cream", "grey2", "green", "tealtin", "mosstin", "mustard"),     # what the kit asks for when it isn't told
    "manor": {**REACH["swan"], "wall": ["cream", "grey"]},
}


# Sluice Works: one brick or the other, a door the colour of a signal, and a roof off a machine. wall1 is always the dark brick.
def _sluice(wall, odd, door, shutter, roof, patch, cloth):
    return {"wall": [wall, "grey2"], "odd": ["cream", odd], "trim": "cream", "door": door, "shutter": shutter, "deck": ["brown", "grey2"],
            "roof": roof, "patch": patch, "cloth_a": cloth, "cloth_b": "cream", "sign": "mustard"}


SLUICE = {
    "brick": _sluice("grey", "tan", "teal", "green", "tealtin", "mosstin", "coral"),
    "grey": _sluice("grey", "coral", "mustard", "brown", "tin", "tealtin", "teal"),
    "buff": _sluice("tan", "grey", "green", "green", "tin", "tealtin", "coral"),
    "glazed": _sluice("teal", "cream", "coral", "brown", "mosstin", "tin", "mustard"),
    "pale": _sluice("cream", "grey", "coral", "teal", "tealtin", "mosstin", "coral"),
}


# Sunken Quarter: white stone and wet stone, and a roof the colour of a shell. What grows on it brings its own colours.
def _sunken(wall, odd, door, shutter, roof, patch, cloth):
    return {"wall": [wall, "grey2"], "odd": [odd, "teal"], "trim": "cream", "door": door, "shutter": shutter, "deck": ["tan", "brown"],
            "roof": roof, "patch": patch, "cloth_a": cloth, "cloth_b": "cream", "sign": "mustard"}


SUNKEN = {
    "chalk": _sunken("grey", "tan", "teal", "green", "tealtin", "rust", "teal"),
    "grey": _sunken("grey", "tan", "mustard", "teal", "tin", "mosstin", "coral"),
    "rose": _sunken("tan", "grey", "teal", "green", "rust", "tealtin", "coral"),
    "foam": _sunken("grey", "teal", "coral", "brown", "mosstin", "tealtin", "red"),
    "sand": _sunken("tan", "grey", "red", "teal", "tin", "rust", "teal"),
}


# Floating Market: whatever paint there was, and then whatever paint there was after that.
def _market(wall, other, door, roof, patch, cloth):
    return {"wall": [wall, other], "odd": [other, wall], "trim": "cream", "door": door, "shutter": door, "deck": ["tan", "grey"],
            "roof": roof, "patch": patch, "cloth_a": cloth, "cloth_b": "cream", "sign": "mustard"}


MARKET = {
    "parrot": _market("teal", "brown", "coral", "rust", "tin", "coral"),
    "jam": _market("coral", "grey2", "teal", "tin", "mosstin", "teal"),
    "fig": _market("red", "brown", "mustard", "tealtin", "rust", "mustard"),
    "custard": _market("mustard", "grey2", "red", "mosstin", "rust", "red"),
    "milk": _market("cream", "grey2", "green", "rust", "tealtin", "coral"),
    "lime": _market("green", "brown", "coral", "mosstin", "tin", "mustard"),
    "grey": _market("grey", "brown", "teal", "tin", "rust", "coral"),
}


# The open country: a flower's colour, its heart's, and a second flower's.
def _wild(bloom, heart, other, leaf="green"):
    return {"wall": ["grey", "grey2"], "odd": ["grey2", "grey"], "trim": leaf, "door": bloom, "shutter": heart, "deck": ["brown", "tan"],
            "roof": "tin", "patch": other, "cloth_a": bloom, "cloth_b": heart, "sign": "cream"}


WILDS = {
    "grey": _wild("cream", "mustard", "mustard"), "white": _wild("cream", "mustard", "mosstin"), "gold": _wild("mustard", "brown", "coral"), "red": _wild("red", "brown", "coral"),
    "blue": _wild("teal", "cream", "tin"), "violet": _wild("tin", "mosstin", "teal"), "pink": _wild("mosstin", "cream", "red"), "mallow": _wild("rust", "mosstin", "tin"),
    "orange": _wild("coral", "mustard", "red"), "candy": _wild("red", "cream", "teal", "cream"), "sea": _wild("teal", "cream", "mustard", "cream"),
}


def slots(skin, skins=None):
    """The picture row for each slot of a skin, in SLOTS' order."""
    s = {k: v if isinstance(v, list) else [v] for k, v in (skins or SKINS)[skin].items()}
    return [s[n[:-1]][0 if n[-1] == "0" else -1] if n[-1] in "01" else s[n][0] for n in SLOTS]


WATER, LAND = 1.55, 0.45                          # how high the floor stands over the feet: on stilts, or on short stumps


# --- Roof lines, from left to right, measured up from the floor

def gable(w, left, right, ridge, at=0.0):
    return [(-w, left), (at, ridge), (w, right)]


def flat(w, tall):
    return [(-w, tall), (w, tall)]


def barn(w, eave, ridge):
    return [(-w, eave), (-w * 0.62, eave + (ridge - eave) * 0.68), (0, ridge), (w * 0.62, eave + (ridge - eave) * 0.68), (w, eave)]


def arch(w, eave, ridge, steps=6):
    return [(-w * math.cos(math.pi * i / steps), eave + (ridge - eave) * math.sin(math.pi * i / steps)) for i in range(steps + 1)]


def roof_z(h, x):
    p = h["prof"]
    for (x0, z0), (x1, z1) in zip(p, p[1:]):
        if x <= x1:
            return z0 + (z1 - z0) * (x - x0) / (x1 - x0)
    return p[-1][1]


# --- Standing on something

def stilts(k, x0, x1, y0, y1, z):
    """Posts under a deck: crooked and braced over the water, stumps on land."""
    wet = z > 1.0
    nx, ny = max(2, round((x1 - x0) / 2.3) + 1), max(2, round((y1 - y0) / 2.3) + 1)
    xs = [x0 + 0.25 + (x1 - x0 - 0.5) * i / (nx - 1) for i in range(nx)]
    ys = [y0 + 0.25 + (y1 - y0 - 0.5) * i / (ny - 1) for i in range(ny)]
    for i, x in enumerate(xs):
        for q, y in enumerate(ys):
            if 0 < i < nx - 1 and 0 < q < ny - 1:
                continue                                             # nobody sees the ones in the middle
            top = V((x, y, z - 0.12))
            if not wet:
                k.tube([(x + k.j(0.05), y + k.j(0.05), -4.0), top], [0.17, 0.14], "grey2", sides=6, caps=False)     # deep, for a slope
                continue
            low = V((x + (x - (x0 + x1) / 2) * 0.05 + k.j(0.16), y + k.j(0.16), 0))
            mid = low.lerp(top, 0.5) + V((k.j(0.07), k.j(0.07), 0))
            k.tube([low, mid, top], [0.15, 0.125, 0.13], "tide", sides=6, tide=True, caps=False)
            k.tube([low - V((0, 0, 2.5)), low], 0.15, "moss", sides=5, caps=False)                                       # on down to the bed
    if wet:
        f = ys[0] - 0.13
        for a, b in zip(xs, xs[1:]):
            k.beam((a, f, 0.75 + k.j(0.1)), (b, f, z - 0.3), 0.13, 0.05, "trim")
        for x, sx in ((xs[0] - 0.1, -1), (xs[-1] + 0.1, 1)):
            k.beam((x, ys[0], 0.8), (x, ys[-1], z - 0.35), 0.13, 0.05, "trim", face=(sx, 0, 0))


def deck(k, x0, x1, y0, y1, z):
    """Boards that run out to a ragged front edge."""
    k.solid_floor(x0, x1, y0, y1, z + 0.035)
    n = max(2, round((y1 - y0) / 2.0) + 1)
    for i in range(n):
        y = y0 + 0.25 + (y1 - y0 - 0.5) * i / (n - 1)
        k.beam((x0 + 0.05, y, z - 0.13), (x1 - 0.05, y, z - 0.13), 0.16, 0.14, "trim")
    x = x0
    while x < x1 - 0.1:
        w = k.r.uniform(0.24, 0.34)
        if x1 - x - w < 0.15:
            w = x1 - x
        k.beam((x + w / 2, y0 + k.j(0.13), z + k.j(0.012)), (x + w / 2, y1 + k.j(0.08), z + k.j(0.012)), w - 0.02, 0.07, "deck",
               face=(0, 0, 1), segs=2, bow=0.004, skip="b")
        x += w


def ladder(k, x, y, z):
    """Down to the water, or two loose steps on land."""
    if z < 1.0:
        k.beam((x - 0.5, y - 0.2, z * 0.52), (x + 0.5, y - 0.2 + k.j(0.05), z * 0.52), 0.34, 0.09, "deck", face=(0, 0, 1), segs=1)
        for sx in (-0.36, 0.36):
            k.beam((x + sx, y - 0.2, 0), (x + sx, y - 0.2, z * 0.5), 0.2, 0.14, "trim", segs=1)
        return
    lean = 0.75
    for sx in (-0.3, 0.3):
        k.beam((x + sx + k.j(0.06), y - lean, 0.15), (x + sx, y, z + 0.2), 0.1, 0.08, "trim", bow=0.012)
    for i in range(5):
        f = (i + 0.7) / 5.4
        at = 0.15 + f * z + k.j(0.035)
        k.beam((x - 0.38, y - lean * (1 - f) - 0.05, at), (x + 0.38, y - lean * (1 - f) - 0.05, at), 0.13, 0.06, "deck", face=(0, -0.5, 1), segs=1)


def stairs(k, a, b, wide=0.8, inner=0.0):
    """An outside stair from a up to b, along x. `inner`: how much wider it is underfoot than it looks, to reach a wall that leans away."""
    a, b = V(a), V(b)
    n = max(3, round((b.z - a.z) / 0.28))
    side = V((0, wide / 2 + inner, 0.05))
    out = V((0, -wide / 2, 0.05))
    k.solid([a + side, b + side, b + out, a + out], True)
    k.solid([a + out, b + out, b + out + V((0, 0, 0.8)), a + out + V((0, 0, 0.8))], True)
    for y in (-wide / 2, wide / 2):
        k.beam(a + V((0, y, 0)), b + V((0, y, 0)), 0.2, 0.07, "trim", bow=0.006)
        if y < 0:
            k.beam(a + V((0, y, 0.75)), b + V((0, y, 0.75 + k.j(0.05))), 0.09, 0.07, "deck", bow=0.015)
            for f in (0.04, 0.5, 0.96):
                p = a.lerp(b, f) + V((0, y, 0))
                k.beam(p, p + V((k.j(0.05), 0, 0.78)), 0.08, 0.08, "trim", segs=1)
    for i in range(n):
        p = a.lerp(b, (i + 0.6) / n) + V((0, 0, 0.06 + k.j(0.02)))
        k.beam(p - V((0, wide / 2 + 0.05, 0)), p + V((0, wide / 2 + 0.05, 0)), 0.27, 0.05, "deck", face=(0, 0, 1), segs=1)


def spiral(k, c, z0, z1, r=1.2, turns=1, way=math.pi, hood=True, foot=None):
    """A stair wound round a mast from z0 to z1. `way` is the side it steps off at, in radians; a whole number of turns a floor
    brings every floor off at that same side. `foot` is how low the mast goes."""
    c = V(c)
    n = round((z1 - z0) / 0.25)
    at = lambda f, q, up=0.0: V((c.x + math.cos(way + math.tau * turns * (f - 1)) * q, c.y + math.sin(way + math.tau * turns * (f - 1)) * q, z0 + (z1 - z0) * f + up))
    top = z1 + (2.15 if hood else 1.0)
    low = z0 - 0.1 if foot is None else foot
    b = 0.08 * k.crook
    k.tube([(c.x, c.y, low), (c.x + b, c.y, z0 + (z1 - z0) * 0.5), (c.x - b * 0.4, c.y + b * 0.5, top)], [0.15, 0.125, 0.1], "trim", sides=7)
    half = 0.5 / n * 0.96
    q = math.tau / 6
    for i in range(6):                                               # the mast, the treads as one slope, and the outer rail
        a, b2 = [(c.x + math.cos(q * j) * 0.13, c.y + math.sin(q * j) * 0.13) for j in (i, i + 1)]
        k.solid_wall(a, b2, z0, z1 + 1.0, True)
    m = round(turns * 14)
    for i in range(m):
        f, g = i / m, (i + 1) / m
        k.solid([at(f, 0.1, 0.05), at(f, r + 0.05, 0.05), at(g, r + 0.05, 0.05), at(g, 0.1, 0.05)], True)
        if 0.12 < (f * turns) % 1.0 and (g * turns) % 1.0 > 0.12 and (g * turns) % 1.0 < 0.88:      # open where it meets a floor
            k.solid([at(f, r), at(g, r), at(g, r, 0.85), at(f, r, 0.85)], True)
    for i in range(1, n + 1):
        f = i / n
        k.poly([at(f - half, 0.08), at(f - half, r + k.j(0.04)), at(f + half, r + k.j(0.04)), at(f + half, 0.08)], "deck", thick=0.08, towards=(0, 0, 1), edge="deck")
        if i % 2 and 0.1 < (f * turns) % 1.0 < 0.9:                  # not the steps you leave by
            k.beam(at(f, r - 0.05), at(f, r - 0.02, 0.78), 0.07, 0.07, "trim", segs=1)
    for t in range(turns):                                           # the rail stops at every floor
        k.tube([at((t + 0.12 + 0.76 * i / 8) / turns, r - 0.02, 0.8 + k.j(0.025)) for i in range(9)], 0.05, "deck", sides=4)
    if hood:
        k.tube([(c.x, c.y, top - 0.3), (c.x + b, c.y, top + 0.12), (c.x + b * 2, c.y, top + 0.85)], [r + 0.3, r * 0.55, 0.04], "roof", sides=9, cap="dark")
        for i in range(3):
            a = way + 0.9 + math.tau * i / 3
            k.beam((c.x, c.y, top - 0.75), (c.x + math.cos(a) * r, c.y + math.sin(a) * r, top - 0.2), 0.07, 0.07, "trim", segs=1)


def landing(k, c, z, r=1.2, way=math.pi, before=(0, 0), after=(0, 0), top=False):
    """Where a spiral meets a walkway: a rail from each corner of the walkway (`before` and `after` the way off, going round) to the
    stair's own, so nobody slips through between. At the top the last step goes on a little, to a rail across it."""
    turn = math.tau / 7
    at = lambda a, q: (c[0] + math.cos(way + a) * q, c[1] + math.sin(way + a) * q)
    rail_to(k, before, at(-turn, r), z)
    rail_to(k, after, at(turn, r), z)
    if top:
        for i in range(2):
            a, b = turn * i / 2, turn * (i + 1) / 2
            q = [(*at(a, 0.08), z), (*at(a, r + 0.03), z), (*at(b, r + 0.03), z), (*at(b, 0.08), z)]
            k.poly(q, "deck", thick=0.08, towards=(0, 0, 1), edge="deck")
            k.solid([(x, y, u + 0.04) for x, y, u in q], True)
        rail_to(k, at(turn, 0.1), at(turn, r), z)
        w = (math.cos(way) * 0.3, math.sin(way) * 0.3)               # and one floor under the seam with the walkway: a hand's gap there let him through
        k.solid([(x, y, z + 0.04) for x, y in (at(0, r * 0.5), at(0, r + 0.4), (after[0] + w[0], after[1] + w[1]), at(turn, r + 0.03))], True)


def spiral_walk(k, c, z0, z1, r=1.2, way=math.pi, down=False):
    """The way up one turn of a spiral, for the trail."""
    for i in range(1, 16):
        f = (16 - i) / 16 if down else i / 16
        a = way + math.tau * f
        k.walk((c[0] + math.cos(a) * r * 0.6, c[1] + math.sin(a) * r * 0.6, z0 + (z1 - z0) * f))


def number(k, c, n):
    """The address, for a postman who can only count: a plate with that many strokes on it."""
    x, y, z = c
    k.beam((x - 0.16, y - 0.05, z), (x + 0.16, y - 0.05, z + k.j(0.04)), 0.2, 0.03, "cream_dot", segs=1, skip="b")
    for i in range(n):
        q = x + (i - (n - 1) / 2) * 0.055
        k.poly([(q - 0.012, y - 0.075, z - 0.06), (q + 0.012, y - 0.075, z - 0.06), (q + 0.02, y - 0.075, z + 0.06), (q - 0.004, y - 0.075, z + 0.06)], "ink", towards=(0, -1, 0))


def post_rack(k, c, cols, rows):
    """Everybody's letters, in one place, on two sticks."""
    x, y, z = c
    w = cols * 0.3
    k.solid_wall((x - w / 2, y - 0.1), (x + w / 2, y - 0.1), z, z + 1.3, True)
    for sx in (-1, 1):
        k.beam((x + sx * w / 2, y, z), (x + sx * w / 2 + k.j(0.06), y, z + 0.75 + rows * 0.24), 0.08, 0.08, "trim", segs=1)
    for i in range(cols):
        for j in range(rows):
            u, v = x - w / 2 + (i + 0.5) * 0.3, z + 0.72 + j * 0.24
            k.beam((u - 0.13, y - 0.04, v), (u + 0.13, y - 0.04, v + k.j(0.02)), 0.21, 0.22, k.r.choice(["teal", "coral", "mustard", "cream", "green"]), segs=1, skip="b")
            k.poly([(u - 0.08, y - 0.16, v + 0.02), (u + 0.08, y - 0.16, v + 0.02), (u + 0.08, y - 0.16, v + 0.05), (u - 0.08, y - 0.16, v + 0.05)], "ink", towards=(0, -1, 0))
    k.sheet((x - w / 2 - 0.12, y + 0.16, z + 0.72 + rows * 0.24 + 0.06), V((0, -0.46, -0.1)), V((w + 0.24, 0, k.j(0.05))), "roof")


# --- Walls. A gap is an opening in a front wall: (x0, x1, z0, z1), z up from the floor

def shell(k, h, gaps=()):
    """A dark box just inside the planks, so the gaps between them read as shadow, with a hollow behind each opening."""
    i, y0, y1, z = 0.09, h["front"] + 0.09, h["back"] - 0.09, h["deck"]
    w = h["w"] - i

    def slab(x0, x1, low, y, out):
        xs = [x0] + [p[0] for p in h["prof"] if x0 < p[0] < x1] + [x1]
        eave = min(roof_z(h, x) for x in xs) - 0.09
        n = max(1, round((eave - low) / 0.6))
        for i in range(n):                                           # in rows, so it bends along with the boards when the house leans
            a, b = low + (eave - low) * i / n, low + (eave - low) * (i + 1) / n
            k.poly([(x0, y, a), (x1, y, a), (x1, y, b), (x0, y, b)], "ink", towards=(0, out, 0))
        if max(roof_z(h, x) for x in xs) - 0.09 > eave + 0.01:
            top = [(x, y, roof_z(h, x) - 0.09) for x in reversed(xs) if roof_z(h, x) - 0.09 > eave + 0.01]
            k.poly([(x0, y, eave), (x1, y, eave)] + top, "ink", towards=(0, out, 0))
    x = -w
    for g0, g1, a, b in sorted(gaps):
        slab(x, g0, z, y0, -1)
        if a > 0.05:
            k.poly([(g0, y0, z), (g1, y0, z), (g1, y0, z + a), (g0, y0, z + a)], "ink")
        slab(g0, g1, z + b, y0, -1)
        x, deep = g1, min(1.0, (y1 - y0) * 0.6)
        q = [(g0, z + a), (g1, z + a), (g1, z + b), (g0, z + b)]
        k.poly([(u, y0 + deep, v) for u, v in q], "dark", towards=(0, -1, 0))
        for (u0, v0), (u1, v1), t in ((q[0], q[1], (0, 0, 1)), (q[1], q[2], (-1, 0, 0)), (q[2], q[3], (0, 0, -1)), (q[3], q[0], (1, 0, 0))):
            k.poly([(u0, y0, v0), (u1, y0, v1), (u1, y0 + deep, v1), (u0, y0 + deep, v0)], "brown" if t[2] > 0 else "dark", towards=t)
    slab(x, w, z, y0, -1)
    slab(-w, w, z, y1, 1)
    for s in (-1, 1):
        top = roof_z(h, s * w) - 0.09
        n = max(1, round((top - z) / 0.6))
        for i in range(n):
            a, b = z + (top - z) * i / n, z + (top - z) * (i + 1) / n
            k.poly([(s * w, y0, a), (s * w, y1, a), (s * w, y1, b), (s * w, y0, b)], "ink", towards=(s, 0, 0))


def plank_wall(k, h, y, out, gaps=()):
    """Upright planks up to the roof line; about one in sixteen came from somewhere else."""
    x, z, n = -h["w"], h["deck"], 0
    strand = k.style == "strand"
    even = 2 * h["w"] / max(3, 2 * round(h["w"] / 0.36) + 1)          # an odd number of stripes, so both corners match
    while x < h["w"] - 0.05:
        w = even if strand else k.r.uniform(0.22, 0.36)
        stripe = round((x + h["w"]) / even) if strand else 0
        for g in gaps:                                               # a plank ends where an opening starts or stops
            for e in g[:2]:
                if x + 0.02 < e < x + w + 0.12:
                    w = e - x
        if h["w"] - x - w < 0.15:
            w = h["w"] - x
        c = x + w / 2
        mat = "odd" if k.r.random() < 0.06 else "wall"
        if strand:
            mat = "@wall0" if stripe % 2 == 0 and out < 0 else "@wall1"
        top = min(roof_z(h, x + 0.03), roof_z(h, x + w - 0.03)) - 0.03
        runs = [(z + 0.02 - k.r.uniform(0, 0.06) * k.crook, top)]
        for g0, g1, a, b in gaps:
            if g0 - 0.01 <= c <= g1 + 0.01:
                runs = ([(runs[0][0], z + a)] if a > 0.05 else []) + [(z + b, top)]
        for lo, hi in runs:
            if hi - lo > 0.05:
                k.beam((c + k.j(0.015), y, lo), (c + (k.j(0.03) if len(runs) == 1 else 0), y, hi), w - 0.012, 0.07, mat, face=(0, out, 0),
                       segs=3 if hi - lo > 1 else 1, bow=0.006, skip="be", ends=0.02, up=len(runs) == 1, shade=len(runs) > 1 and lo > z + 1)
        x += w


def side_wall(k, h, side):
    """Lapped boards along the side, each leaning on the one below."""
    z, top, x = h["deck"] + 0.02, roof_z(h, side * h["w"]), side * h["w"]
    while z < top - 0.06:
        t = min(k.r.uniform(0.24, 0.32), top - z)
        mat = "odd" if k.r.random() < 0.05 else "wall"
        if k.style == "strand":
            mat = "@wall1"
        a, b = h["front"] - k.r.uniform(-0.02, 0.05), h["back"] + k.r.uniform(-0.02, 0.05)
        if k.r.random() < 0.45:                                      # two short boards instead of one long one
            m = a + (b - a) * k.r.uniform(0.35, 0.65)
            runs = [(a, m - 0.012), (m + 0.012, b)]
        else:
            runs = [(a, b)]
        for p, q in runs:
            k.beam((x, p, z + t / 2 + k.j(0.025)), (x, q, z + t / 2 + k.j(0.025)), t + 0.02, 0.07, mat if len(runs) == 1 or k.style == "strand" else ("odd" if k.r.random() < 0.08 else "wall"),
                   face=(side, 0, -0.16), segs=2, bow=0.004, skip="be", shade=z + t > top - 0.3)
        z += t - 0.01


def corners(k, h):
    for sx in (-1, 1):
        for y, o in ((h["front"], -1), (h["back"], 1)):
            x = sx * h["w"]
            k.beam((x + sx * 0.02, y + o * 0.02, h["deck"] - 0.02), (x + sx * 0.02, y + o * 0.02, roof_z(h, x) - 0.02), 0.17, 0.17, "trim", face=(0, o, 0), bow=0.008)

# --- The roof

def fringe(k, a, b, out, drop=0.24, each=0.34, mats=("@cloth_a", "@cloth_b")):
    """A lampshade's edge hung from a to b: a band of cloth cut into scallops, in two colours by turns."""
    a, b, o = V(a), V(b), V(out).normalized()
    n = max(2, round((b - a).length / each))
    d, down = (b - a) / n, V((0, 0, -1))
    k.beam(a + o * 0.03, b + o * 0.03, 0.09, 0.05, mats[0], face=o, segs=1, bow=0.0, skip="b")
    for i in range(n):
        p = a + d * i
        cut = [p, *[p + d * f + down * drop * g for f, g in ((0.0, 0.3), (0.2, 0.82), (0.5, 1.0), (0.8, 0.82), (1.0, 0.3))], p + d]
        for side in (1, -1):
            k.poly([c + o * 0.008 * side for c in cut], mats[i % 2], towards=o * side)


def valance(k, h, y0, y1, eave):
    """The fringe round a whole roof: along both eaves, and up and down the gable at the front."""
    p = h["prof"]
    for (x, z), (nx, nz), s in ((p[0], p[1], -1), (p[-1], p[-2], 1)):
        way = V((x - nx, 0, z - nz)).normalized()
        e = V((x, 0, z + 0.06)) + way * eave
        if way.z <= 0.05:
            fringe(k, e + V((0, y0, 0)), e + V((0, y1, 0)), (s, 0, 0))
    for (x0, z0), (x1, z1) in zip(p, p[1:]):
        fringe(k, (x0, y0 - 0.05, z0 - 0.06), (x1, y0 - 0.05, z1 - 0.06), (0, -1, 0), drop=0.2)


def roof(k, h, over=0.5, eave=0.42):
    """Boards underneath, then sheets of tin laid by somebody in a hurry. Works along any roof line."""
    y0, y1, p = h["front"] - over - 0.12, h["back"] + over, h["prof"]
    n_seg = len(p) - 1
    for s in range(n_seg):
        a, b = V((p[s][0], 0, p[s][1] + 0.06)), V((p[s + 1][0], 0, p[s + 1][1] + 0.06))
        side = 1 if a.z >= b.z else -1                               # which way it falls
        top, low = (a, b) if side > 0 else (b, a)
        d = (low - top).normalized()
        outer = s == (n_seg - 1 if side > 0 else 0)
        slope = (low - top) + d * (eave if outer else 0.07)
        n = V((-d.z, 0, d.x)) if d.x > 0 else V((d.z, 0, -d.x))
        level = min(s, n_seg - 1 - s)                                # sheets nearer the ridge lie over the ones below
        boards = max(1, round(slope.length / 0.65))
        for i in range(boards):
            q = top + slope * ((i + 0.5) / boards)
            k.beam((q.x, y0 + 0.05 + k.j(0.05), q.z), (q.x, y1 - 0.05 + k.j(0.05), q.z), slope.length / boards, 0.06, "dark", face=-n, segs=3, bow=0.0, skip="bse")
        for y in (y0, y1):                                           # the boards that close the gable ends
            e = top + V((0, y, -0.03))
            k.beam(e - d * 0.1, e + slope * 1.02 + V((0, 0, k.j(0.05) if outer else 0)), 0.2, 0.07, "trim", face=(0, -1 if y == y0 else 1, 0), segs=2, bow=0.008)
        rows = 2 if slope.length > 1.5 else 1
        for row in reversed(range(rows)):
            y, count = y0 - 0.06, 0
            while y < y1 - 0.05:
                w = min(k.r.uniform(0.78, 0.95), y1 + 0.08 - y)
                if w < 0.35:
                    break
                start = 0.0 if row == 0 else 0.47 + k.j(0.04)
                ln = slope.length * (1.0 if rows == 1 else 0.56 if row == 0 else 0.55) + k.j(0.1 if outer else 0.03)
                turn = k.j(0.055 if rows > 1 else 0.03)
                lift = 0.075 + (0.045 if row == 0 and rows > 1 else 0.0) + (count % 2) * 0.022 + level * 0.03
                k.sheet(top + slope * start + V((0, y, 0)) + n * lift, (d + V((0, turn, 0))).normalized() * ln, V((0, 1, turn * side * -0.3)) * w,
                        "patch" if k.r.random() < 0.07 else "roof", waves=3, segs=2 if rows > 1 else 1)
                y += w - 0.1
                count += 1
    if k.style == "strand":
        valance(k, h, y0, y1, eave)
    for i in range(1, n_seg):                                        # ridges, capped in short bent lengths
        if p[i][1] <= max(p[i - 1][1], p[i + 1][1]):
            continue
        y = y0 - 0.1
        while y < y1:
            ln = min(k.r.uniform(0.9, 1.2), y1 + 0.12 - y)
            for o in (p[i - 1], p[i + 1]):
                d = V((o[0] - p[i][0], 0, o[1] - p[i][1])).normalized()
                m = V((p[i][0], 0, p[i][1] + 0.23)) + d * 0.13
                n = V((-d.z, 0, d.x)) if d.x > 0 else V((d.z, 0, -d.x))
                k.beam(m + V((0, y, k.j(0.02))), m + V((0, y + ln, k.j(0.02))), 0.3, 0.025, "tin", face=n, segs=1, bow=0.0)
            y += ln - 0.08


def porch_roof(k, x0, x1, y, z, out=1.2, floor=None):
    """Tin along a wall, on sticks down to the floor below."""
    x = x0
    while x < x1 - 0.2:
        w = min(k.r.uniform(0.8, 1.0), x1 - x + 0.05)
        k.sheet((x, y - 0.02, z + 0.1 + k.j(0.02)), V((k.j(0.06), -out, -0.4 + k.j(0.04))), V((w, 0, k.j(0.04))), "roof")
        x += w - 0.09
    k.beam((x0, y - out * 0.82, z - 0.3), (x1, y - out * 0.82, z - 0.3), 0.11, 0.09, "trim", bow=0.008)
    if k.style == "strand":
        fringe(k, (x0, y - out - 0.02, z - 0.28), (x1, y - out - 0.02, z - 0.28), (0, -1, 0))
    if floor is not None:
        n = max(2, round((x1 - x0) / 1.7) + 1)
        for i in range(n):
            x = x0 + 0.08 + (x1 - x0 - 0.16) * i / (n - 1)
            k.beam((x + k.j(0.09), y - out * 0.84, floor), (x, y - out * 0.82, z - 0.32), 0.11, 0.11, "trim", bow=0.02)


# --- Things on walls and decks

def awning(k, h, x, w=1.5, out=0.95, posts=True):
    z = h["deck"] + 2.02
    y = h["front"]
    if k.style == "strand":                                          # striped cloth on a frame, and its edge cut like the roofs'
        n, lip = 4, V((0, -out, -0.42))
        for i in range(n):
            a = V((x - w / 2 + w * i / n, y - 0.02, z + 0.16))
            k.poly([a, a + V((w / n, 0, 0)), a + V((w / n, 0, 0)) + lip, a + lip], ("@cloth_a", "@cloth_b")[i % 2], thick=0.03, towards=(0, -0.4, 1), edge="cloth")
        fringe(k, V((x - w / 2, y - 0.03, z + 0.14)) + lip, V((x + w / 2, y - 0.03, z + 0.14)) + lip, (0, -1, 0), drop=0.17, each=w / n)
        for sx in (-1, 1):
            k.beam((x + sx * w * 0.46, y, z - 0.45), (x + sx * w * 0.46, y - out * 0.95, z - 0.27), 0.05, 0.05, "trim", face=(sx, 0, 0), segs=1)
        return
    k.sheet((x - w / 2, y - 0.02, z + 0.12), V((k.j(0.08), -out, -0.38)), V((w * 0.55, 0, k.j(0.08))), "roof")
    k.sheet((x - w / 2 + w * 0.47, y - 0.02, z + 0.14), V((k.j(0.08), -out * 0.94, -0.36)), V((w * 0.55, 0, k.j(0.08))), "roof")
    for sx in (-1, 1) if posts else ():
        k.beam((x + sx * w * 0.42 + k.j(0.1), y - out * 0.86, h["deck"]), (x + sx * w * 0.42, y - out * 0.8, z - 0.24), 0.1, 0.1, "trim", bow=0.03)


def door(k, h, x, w=0.85, tall=1.62, mat="door"):
    y, z, t, boards = h["front"] - 0.05, h["deck"] + 0.04, k.j(0.05), k.mark()
    for i in range(4):
        c = x - w / 2 + w * (i + 0.5) / 4
        k.beam((c, y - 0.02, z), (c + t, y - 0.02, z + tall + k.j(0.04)), w / 4 - 0.01, 0.06, mat, skip="b", bow=0.003)
    boards = range(boards, k.mark())
    for q in (0.3, 1.25):
        k.beam((x - w * 0.46, y - 0.07, z + q), (x + w * 0.46, y - 0.07, z + q + k.j(0.06)), 0.13, 0.04, mat, segs=1)
    for sx in (-1, 1):
        k.beam((x + sx * (w / 2 + 0.05), y - 0.05, z - 0.03), (x + sx * (w / 2 + 0.05) + t, y - 0.05, z + tall + 0.05), 0.13, 0.1, "trim", bow=0.01)
    k.beam((x - w / 2 - 0.2, y - 0.07, z + tall + 0.1 + k.j(0.05)), (x + w / 2 + 0.2, y - 0.07, z + tall + 0.1 + k.j(0.05)), 0.16, 0.12, "trim")
    knob = k.mark()
    k.tube([(x + w * 0.3, y - 0.07, z + 0.78), (x + w * 0.3, y - 0.15, z + 0.78)], 0.045, "iron", sides=6)
    k.doors.append((boards, range(knob, k.mark())))


def window(k, c, out, w=0.72, tall=0.62, shutters=2, box=False):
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
    if box:
        k.beam(at(-w / 2 - 0.04, -tall / 2 - 0.14, 0.2), at(w / 2 + 0.04, -tall / 2 - 0.14, 0.2), 0.19, 0.2, "trim", face=o, segs=1)
        for i in range(7):
            q = at(-w / 2 + w * (i + 0.5) / 7, -tall / 2 - 0.05, 0.2)
            k.leaf(q, o * k.r.uniform(0.2, 1) + s * k.r.uniform(-0.7, 0.7) + up * k.r.uniform(-0.3, 1), k.r.uniform(0.17, 0.28), 0.5)
            if i % 2:
                k.blossom(q + up * k.r.uniform(0.1, 0.17) + o * 0.08, 0.05, "red_dot" if i == 3 else "cream_dot")
    for i in range(shutters):
        sx = (-1, 1)[i]
        droop = sx * -k.crook * (0.22 if i == 1 else 0.03)
        for q in range(2):
            m = sx * (w / 2 + 0.16 + q * 0.17)
            dz = -abs(droop) * (0.16 + q * 0.17) * 1.2
            k.beam(at(m + droop * tall / 2, -tall / 2 + dz, 0.08), at(m - droop * tall / 2, tall / 2 + dz, 0.08), 0.165, 0.05, "shutter", face=o, segs=1)
        m = sx * (w / 2 + 0.245)
        k.beam(at(m - 0.15, 0.12, 0.12), at(m + 0.15, 0.12 + droop * 0.3, 0.12), 0.08, 0.03, "shutter", face=o, segs=1)


def fish_sign(k, c, size, mat="mustard", towards=(0, -1, 0)):
    """A hand-cut wooden fish."""
    c, t = V(c), V(towards).normalized()
    s = V((0, 0, 1)).cross(t).normalized()
    out = [(-1, 0.02), (-0.72, 0.3), (-0.2, 0.42), (0.32, 0.26), (0.62, 0.06), (1.0, 0.36), (0.88, 0.0), (1.02, -0.34), (0.62, -0.08), (0.3, -0.27), (-0.25, -0.38), (-0.75, -0.24)]
    k.poly([c + s * x * size + V((0, 0, z * size)) for x, z in out], mat, thick=0.06, towards=t)
    e = c + s * -0.66 * size + V((0, 0, 0.08 * size)) + t * 0.01
    k.tube([e, e + t * 0.02], 0.09 * size, "cream_dot", sides=8)
    k.tube([e + t * 0.02, e + t * 0.03], 0.045 * size, "ink", sides=6)


def stovepipe(k, h, x, y):
    z = roof_z(h, x)
    a = V((x, y, z - 0.1))
    b = a + V((0.02, 0, 0.62))
    c = b + V((0.16 * k.crook, 0.02, 0.32))
    d = c + V((0.05 - 0.08 * k.crook, 0, 0.42))
    k.tube([a, b, c, d], [0.13, 0.13, 0.125, 0.12], "iron", sides=8)
    k.tube([b - V((0, 0, 0.05)), b + V((0, 0, 0.05))], 0.155, "tin", sides=8)
    k.tube([d + V((0, 0, 0.06)), d + V((0.03 * k.crook, 0, 0.24))], [0.25, 0.03], "rust", sides=8, cap="iron")


def railing(k, x0, x1, y, z):
    k.solid_wall((x0, y), (x1, y), z, z + 0.8, True)
    n = max(2, round((x1 - x0) / 0.8) + 1)
    for i in range(n):
        x = x0 + (x1 - x0) * i / (n - 1)
        k.beam((x, y, z - 0.1), (x + k.j(0.07), y + k.j(0.05), z + 0.78 + k.j(0.05)), 0.1, 0.1, "trim", bow=0.01)
    k.beam((x0 - 0.12, y - 0.02, z + 0.72 + k.j(0.06)), (x1 + 0.12, y - 0.02, z + 0.72 + k.j(0.06)), 0.11, 0.08, "deck", segs=3, bow=0.018)
    k.beam((x0 - 0.05, y - 0.05, z + 0.4 + k.j(0.06)), (x1 + 0.05, y - 0.05, z + 0.4 + k.j(0.06)), 0.09, 0.05, "deck", segs=2, bow=0.018)


def rail_end(k, x, y0, y1, z):
    """The same rail across the end of a walkway."""
    start = k.mark()
    railing(k, y0, y1, 0.0, z)
    k.bend(start, lambda p: (x - p.y, p.x, p.z))


def rail_to(k, a, b, z):
    """A short rail between any two places."""
    start, d = k.mark(), V((b[0] - a[0], b[1] - a[1], 0))
    railing(k, 0.0, d.length, 0.0, z)
    d.normalize()
    k.bend(start, lambda p: (a[0] + d.x * p.x - d.y * p.y, a[1] + d.y * p.x + d.x * p.y, p.z))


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
        k.tube([p - V((0.06, 0, 0)), p + V((0.06, 0, 0))], 0.055, "red_dot" if i % 2 else "cork", sides=6)


def washing(k, a, b):
    pts = k.drape(a, b, 0.13, 0.012)
    for i, (mat, w, ln) in enumerate((("cloth_a", 0.42, 0.5), ("cloth_b", 0.34, 0.62))):
        p = pts[1 + i * 2]
        d = (V(b) - V(a)).normalized()
        o = d.cross(V((0, 0, 1)))
        c = [p, p + d * w, p + d * (w + k.j(0.05)) - V((0, 0, ln)) + o * 0.05, p + d * k.j(0.05) - V((0, 0, ln * 0.93)) + o * 0.08]
        k.poly(c, mat, thick=0.02, towards=o)

def porthole(k, c, out, r=0.28):
    c, o = V(c), V(out).normalized()
    ring = [i * math.tau / 10 for i in range(11)]
    s, up = V((0, 0, 1)).cross(o).normalized(), V((0, 0, 1))
    k.poly([c + o * 0.05 + (s * math.cos(a) + up * math.sin(a)) * r for a in ring[:-1]], "glass", towards=o)
    k.poly([c + o * 0.055 + (s * math.cos(a) + up * math.sin(a)) * r * 0.9 for a in ring[5:9]], "glow", towards=o)
    k.tube([c + o * 0.06 + (s * math.cos(a) + up * math.sin(a)) * r for a in ring], 0.06, "trim", sides=5, caps=False)


def hatch(k, h, gap):
    """A shop's opening: a counter, a flap held up on two sticks, and something for sale."""
    x0, x1, a, b = gap
    y, z = h["front"], h["deck"]
    k.beam((x0 - 0.12, y - 0.2, z + a), (x1 + 0.12, y - 0.2, z + a + k.j(0.04)), 0.6, 0.08, "deck", face=(0, 0, 1), segs=2, bow=0.004)
    for x in (x0 + 0.1, x1 - 0.1):
        k.beam((x, y - 0.42, z + a - 0.03), (x, y - 0.03, z + a - 0.45), 0.08, 0.07, "trim", face=(1, 0, 0), segs=1)
    n = max(2, round((x1 - x0) / 0.32))
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        k.beam((x, y - 0.05, z + b + 0.03), (x + k.j(0.03), y - 0.88 + k.j(0.03), z + b + 0.42), (x1 - x0) / n - 0.012, 0.05, "shutter", face=(0, 0.4, 1), segs=1)
    for x in (x0 + 0.06, x1 - 0.06):
        k.beam((x, y - 0.1, z + a + 0.05), (x + k.j(0.05), y - 0.74, z + b + 0.32), 0.05, 0.05, "trim", segs=1)
        k.beam((x + (-0.1 if x < 0.5 * (x0 + x1) else 0.1), y - 0.05, z + a), (x + (-0.1 if x < 0.5 * (x0 + x1) else 0.1), y - 0.05, z + b + 0.05), 0.12, 0.1, "trim", segs=1)
    x = x0 + 0.18
    while x < x1 - 0.12:                                             # the goods
        kind, p = k.r.choice(["jar", "fish", "pot", "pie"]), V((x, y - 0.22 + k.j(0.06), z + a + 0.05))
        if kind == "jar":
            k.tube([p, p + V((0, 0, 0.22)), p + V((0, 0, 0.27))], [0.09, 0.09, 0.05], k.r.choice(["glow", "red_dot", "glass"]), sides=6)
        elif kind == "fish":
            fish_sign(k, p + V((0.04, 0, 0.13)), 0.18, k.r.choice(["coral", "teal", "tin"]))
        elif kind == "pot":
            k.tube([p, p + V((0, 0, 0.12)), p + V((0, 0, 0.2))], [0.07, 0.12, 0.08], "coral", sides=7, cap="ink")
        else:
            k.tube([p, p + V((0, 0, 0.07)), p + V((0, 0, 0.12))], [0.1, 0.14, 0.05], "cork", sides=8, cap="cream_dot")
        x += 0.3
    for i in range(2):
        k.jar((x0 + (x1 - x0) * (0.3 + 0.4 * i), y - 0.45, z + b + 0.16), 0.12)


def hanging_sign(k, c, out=(0, -1, 0), size=0.42, mat="sign"):
    """A fish on a bracket, broadside to the street."""
    c, o = V(c), V(out).normalized()
    k.beam(c, c + o * 1.05 + V((0, 0, 0.06)), 0.08, 0.08, "trim", face=(0, 0, 1), segs=1)
    k.beam(c - V((0, 0, 0.4)), c + o * 0.5, 0.06, 0.05, "trim", face=(1, 0, 0), segs=1)
    s = o.cross(V((0, 0, 1)))
    for f in (0.35, 0.85):
        k.tube([c + o * f, c + o * f - V((0, 0, 0.28))], 0.014, "iron", sides=3, caps=False)
    m = c + o * 0.6 - V((0, 0, 0.46))
    fish_sign(k, m + s * 0.03, size, mat, towards=s)
    fish_sign(k, m - s * 0.035, size, mat, towards=-s)


def fish_vane(k, p):
    p = V(p)
    k.tube([p - V((0, 0, 0.2)), p + V((0.05 * k.crook, 0, 0.75))], 0.03, "iron", sides=4)
    fish_sign(k, p + V((0.05 * k.crook, 0, 0.85)), 0.36, "tin")
    fish_sign(k, p + V((0.05 * k.crook, 0.07, 0.85)), 0.36, "tin", towards=(0, 1, 0))


def double_doors(k, h, x, w, tall):
    """Boathouse doors, one standing open."""
    y, z = h["front"] - 0.05, h["deck"]
    k.beam((x - w / 2 - 0.25, y - 0.06, z + tall + 0.08), (x + w / 2 + 0.25, y - 0.06, z + tall + 0.08 + k.j(0.05)), 0.2, 0.14, "trim")
    for sx in (-1, 1):
        hinge, leaf = V((x + sx * w / 2, y, z)), w / 2
        way = V((-sx, 0, 0)) if sx < 0 else V((0.45, -0.9, 0)).normalized()
        f = V((0, -1, 0)) if sx < 0 else V((-0.9, -0.45, 0)).normalized()
        for i in range(4):
            q = hinge + way * leaf * (i + 0.5) / 4
            k.beam(q + V((0, 0, 0.06)), q + V((0, 0, tall + k.j(0.04))), leaf / 4 - 0.01, 0.06, "door", face=f, bow=0.003)
        for g in (0.25, 0.78):
            k.beam(hinge + way * 0.05 + f * 0.05 + V((0, 0, tall * g)), hinge + way * leaf * 0.95 + f * 0.05 + V((0, 0, tall * g)), 0.14, 0.04, "door", face=f, segs=1)
        k.beam(hinge + V((0, -0.02, 0)), hinge + V((0, -0.02, tall + 0.05)), 0.16, 0.14, "trim", bow=0.006)


def wheel(k, c, r, out=(1, 0, 0), spokes=6):
    """A great winch wheel flat against a wall."""
    c, o = V(c), V(out).normalized()
    s, up = V((0, 0, 1)).cross(o).normalized(), V((0, 0, 1))
    at = lambda a, q: c + (s * math.cos(a) + up * math.sin(a)) * q
    k.tube([at(math.tau * i / 14, r) for i in range(15)], 0.085, "brown", sides=5, caps=False)
    for i in range(spokes):
        a = math.tau * (i + 0.2) / spokes
        k.beam(at(a, 0.05), at(a, r * 1.16), 0.1, 0.07, "tan", face=o, segs=1)
    k.tube([c - o * 0.3, c + o * 0.16], 0.15, "iron", sides=8)


# --- Putting a box together

def wing(k, w, d, z, prof, at=(0, 0), turn=0, gaps=(), fill=None, top=True, over=0.5, eave=0.42, sag=1.0):
    """One box of a house: walls, corners, its roof, and whatever `fill(h)` hangs on it. Made facing -y, then turned and moved."""
    start = k.mark()
    h = {"w": w, "front": -d, "back": d, "deck": z, "prof": [(x, z + q) for x, q in prof]}
    shell(k, h, gaps)
    plank_wall(k, h, -d, -1, gaps)
    plank_wall(k, h, d, 1)
    side_wall(k, h, -1)
    side_wall(k, h, 1)
    corners(k, h)
    lid = min(q[1] for q in h["prof"])
    for a, b in (((-w, -d), (w, -d)), ((w, -d), (w, d)), ((w, d), (-w, d)), ((-w, d), (-w, -d))):
        k.solid_wall(a, b, z, lid)
    k.solid_floor(-w, w, -d, d, lid)
    if top:
        roof(k, h, over, eave)
    if fill:
        fill(h)
    peak, low = max(q[1] for q in h["prof"]), min(q[1] for q in h["prof"])

    def fn(p):
        if top and p.z > low - 0.2:                                  # the ridge sags between its ends
            f = min(1.0, (p.z - low + 0.2) / (peak - low + 0.2))
            p = V((p.x, p.y, p.z - 0.075 * sag * k.crook * d * f * max(0.0, 1 - (p.y / (d + over)) ** 2)))
        a = math.radians(turn)
        return (p.x * math.cos(a) - p.y * math.sin(a) + at[0], p.x * math.sin(a) + p.y * math.cos(a) + at[1], p.z)
    k.bend(start, fn)
    return h


def lean(k, start, z0, tall, side=1, by=1.0):
    """What the years did to it: everything since `start` leans, swells towards the top and twists, the more the higher."""
    c = k.crook * by

    def fn(p):
        f = max(0.0, (p.z - z0) / tall)
        swell, a = 1 + 0.09 * c * min(f, 1.0), 0.08 * c * f * side
        x, y = p.x * swell, p.y * swell
        x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
        return (x + side * c * (0.27 * f + 0.15 * math.sin(f * 3.0)) * tall / 3.2, y - 0.07 * c * f, p.z - 0.025 * c * f * p.x * side)
    k.bend(start, fn)


def roof_moss(k, h, x, y, size=0.4):
    """A cushion of moss on the tin, with something growing out of it."""
    if k.style == "strand":                                          # somebody up there sweeps
        return
    p = V((x, y, roof_z(h, x) + 0.2))
    k.tube([p - V((0, 0, 0.08)), p + V((0, 0, 0.03)), p + V((0, 0, 0.09))], [size * 0.8, size * 0.7, size * 0.3], "moss", sides=7)
    k.tuft(p + V((0, 0, 0.05)), size * 0.55, 5)


def garden(k, spots, size=0.55):
    """Grass and sprigs round the feet of a house on land, at ground level."""
    for i, (x, y) in enumerate(spots):
        k.tuft((x, y, 0), size, 6)
        if i % 2 == 0:
            k.sprig((x + 0.18, y + 0.05, 0), (k.r.uniform(-0.25, 0.25), -0.1, 1), size * k.r.uniform(1.3, 2.0), 4, 0.24)
        if i % 3 == 0:
            k.blossom((x - 0.12, y - 0.1, size * 0.75), 0.055, "cream_dot")
