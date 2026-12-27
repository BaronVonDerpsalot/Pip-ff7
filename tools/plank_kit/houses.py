"""Tidesend's houses, each a page of parts from parts.py in another order. `water` stands one on stilts, else it sits on land.
Metres; the front faces -y (+z in Godot)."""
from mathutils import Vector
from kit import Kit
from parts import *

V = Vector


def moss_along(k, h, side, ys, long=0.55):
    x = side * (h["w"] + 0.33)
    for y in ys:
        k.moss((x, y, roof_z(h, side * h["w"]) - 0.17), long + k.r.uniform(0, 0.3), (side, 0, 0))


def vine_up(k, h, side, tall):
    """Something green, climbing the front corner and turning along the wall."""
    x, y, z = side * (h["w"] + 0.02), h["front"] - 0.13, h["deck"]
    k.vine([(x, y, z), (x - side * 0.08, y, z + tall * 0.55), (x + side * 0.02, y, z + tall), (x - side * 0.4, y + 0.02, z + tall + 0.2)], 0.15, 0.2)


def lamp(k, h, side=-1, over=0.5):
    """A jar under the front corner of the roof."""
    x, y = side * (h["w"] + 0.1), h["front"] - over - 0.12
    z = roof_z(h, side * h["w"])
    k.beam((x, h["front"], z - 0.14), (x, y - 0.05, z - 0.09), 0.07, 0.07, "trim", face=(0, 0, 1), segs=1)
    k.jar((x, y, z - 0.1))


def shack(k, z):
    """One room, a porch and a net on the rail."""
    w, y0 = 1.75, -2.8
    stilts(k, -w - .7, w + .7, y0, 1.65, z)
    deck(k, -w - .7, w + .7, y0, 1.65, z)
    ladder(k, 1.0, y0 - 0.05, z)
    railing(k, -w - 0.55, 0.35, y0 + 0.1, z)
    net(k, (-1.95, y0 + 0.03, z + 0.76), (-0.35, y0 + 0.03, z + 0.76), min(0.95, z + 0.45))
    start = k.mark()

    def fill(h):
        door(k, h, 0.75)
        awning(k, h, 0.75)
        window(k, (-0.8, h["front"] - 0.03, z + 1.15), (0, -1, 0), box=True)
        window(k, (w + 0.03, 0.05, z + 0.98), (1, 0, 0))
        window(k, (-w - 0.03, -0.1, z + 1.1), (-1, 0, 0), shutters=1)
        stovepipe(k, h, 0.75, 0.6)
        fish_sign(k, (-0.33, h["front"] - 0.09, z + 2.36), 0.4, "sign")
        lamp(k, h)
        moss_along(k, h, 1, (-1.25, 1.0, 1.65))
        moss_along(k, h, -1, (-1.25, 1.0, 1.65))
        vine_up(k, h, -1, 1.7)
        roof_moss(k, h, 1.2, -0.9)
    wing(k, w, 1.45, z, gable(w, 2.05, 1.7, 3.2, -0.35), fill=fill)
    lean(k, start, z, 3.2)
    p = V((w + 0.6, y0 + 0.15, z))
    k.beam(p, p + V((0.1 * k.crook, 0, 1.75)), 0.1, 0.1, "trim", bow=0.02)
    washing(k, p + V((0.09 * k.crook, 0, 1.65)), (w + 0.12 + 0.12 * k.crook, -1.5, z + 1.62))


def two_storey(k, z):
    """The upstairs is bigger than the downstairs, and has a balcony to prove it."""
    w, y0 = 1.8, -2.7
    stilts(k, -w - .6, w + .6, y0, 1.6, z)
    deck(k, -w - .6, w + .6, y0, 1.6, z)
    ladder(k, -0.75, y0 - 0.05, z)
    start = k.mark()

    def down(h):
        door(k, h, -0.75)
        window(k, (0.8, h["front"] - 0.03, z + 1.15), (0, -1, 0), box=True)
        window(k, (w + 0.03, 0, z + 1.1), (1, 0, 0), shutters=1)
        window(k, (-w - 0.03, 0, z + 1.1), (-1, 0, 0))
        vine_up(k, h, 1, 1.9)
    wing(k, w, 1.4, z, flat(w, 2.2), fill=down, top=False)
    up, wu = z + 2.25, w + 0.22
    deck(k, -wu - 0.05, wu + 0.05, -2.35, 1.62, up)
    railing(k, -wu, wu, -2.27, up)
    for x in (-wu + 0.1, 0.1, wu - 0.1):
        k.beam((x, -1.45, z + 1.35), (x, -2.2, up - 0.15), 0.11, 0.1, "trim", face=(1, 0, 0), segs=1)

    def upstairs(h):
        door(k, h, 0.85, w=0.75, tall=1.45)
        window(k, (-0.75, h["front"] - 0.03, up + 1.0), (0, -1, 0))
        window(k, (wu + 0.03, 0.1, up + 0.9), (1, 0, 0))
        window(k, (-wu - 0.03, 0.1, up + 0.9), (-1, 0, 0), shutters=1)
        porthole(k, (0.15, h["front"] - 0.03, up + 2.3), (0, -1, 0), 0.24)
        porthole(k, (0.15, h["back"] + 0.03, up + 1.5), (0, 1, 0), 0.26)
        stovepipe(k, h, -0.8, 0.7)
        lamp(k, h, 1, 0.75)
        moss_along(k, h, -1, (-1.5, 1.4))
        moss_along(k, h, 1, (1.2, 1.7), 0.7)
        roof_moss(k, h, -1.3, -0.6, 0.45)
    wing(k, wu, 1.5, up, gable(wu, 1.75, 1.9, 3.05, 0.3), fill=upstairs, over=0.75)
    lean(k, start, z, 5.3, side=-1, by=0.85)
    net(k, (0.35, y0 + 0.05, z + 0.02), (w + 0.4, y0 + 0.05, z + 0.02), min(0.9, z - 0.05), strands=5)


def corner(k, z):
    """An L for the turn of a street: two wings and a porch in the elbow."""
    stilts(k, -3.0, 3.2, -3.0, 2.4, z)
    deck(k, -3.0, 3.2, -3.0, 2.4, z)
    ladder(k, 1.9, -3.05, z)
    start = k.mark()

    def main(h):                                                     # faces the front, on the left
        window(k, (0, h["front"] - 0.03, z + 1.15), (0, -1, 0), w=0.95, box=True)
        porthole(k, (0, h["front"] - 0.03, z + 2.5), (0, -1, 0), 0.24)
        window(k, (-h["w"] - 0.03, -0.8, z + 1.1), (-1, 0, 0))
        window(k, (-h["w"] - 0.03, 1.0, z + 1.1), (-1, 0, 0), shutters=1)
        window(k, (0.2, h["back"] + 0.03, z + 1.15), (0, 1, 0))
        lamp(k, h)
        moss_along(k, h, -1, (-2.2, 0.2, 2.2))
        vine_up(k, h, -1, 1.9)
        roof_moss(k, h, -0.8, -1.2, 0.5)
    wing(k, 1.4, 2.25, z, gable(1.4, 2.1, 2.1, 3.35, 0.0), at=(-1.4, 0), fill=main)

    def side(h):                                                     # faces right, behind the porch
        window(k, (0, h["front"] - 0.03, z + 1.1), (0, -1, 0))
        fish_sign(k, (0, h["front"] - 0.09, z + 2.2), 0.4, "sign")
        stovepipe(k, h, 0.6, 0.2)
    wing(k, 1.15, 1.5, z, gable(1.15, 2.0, 2.0, 2.95, 0.0), at=(1.35, 1.1), turn=90, fill=side)
    face = {"w": 1.4, "front": -0.05, "back": 2, "deck": z, "prof": flat(1.4, z + 2)}
    door(k, face, 0.72)
    window(k, (1.95, -0.08, z + 1.12), (0, -1, 0), shutters=1)
    porch_roof(k, 0.05, 3.0, -0.12, z + 2.05, 1.5, floor=z)
    lean(k, start, z, 3.4, by=0.8)
    railing(k, 2.4, 3.1, -2.9, z)
    k.tube([(0.35, -2.4, z), (0.35, -2.4, z + 0.3)], [0.2, 0.26], "coral", sides=8, cap="dark")
    k.moss((0.3, -2.4, z + 0.75), 0.42)


def shop(k, z):
    """A hatch, a counter, a fish on a bracket. The keeper sleeps upstairs."""
    w, y0 = 2.1, -2.5
    stilts(k, -w - .5, w + .5, y0, 1.6, z)
    deck(k, -w - .5, w + .5, y0, 1.6, z)
    ladder(k, -0.4, y0 - 0.05, z)
    start = k.mark()
    gap = (-1.75, 0.45, 0.85, 1.85)

    def down(h):
        hatch(k, h, gap)
        door(k, h, 1.3, w=0.8)
        window(k, (w + 0.03, 0, z + 1.1), (1, 0, 0))
        window(k, (-w - 0.03, 0.1, z + 1.1), (-1, 0, 0), shutters=1)
        for i in range(5):                                           # the name, painted by a customer
            x = -1.45 + i * 0.36
            k.beam((x, h["front"] - 0.17, z + 2.5 + k.j(0.05)), (x + 0.1 + k.j(0.1), h["front"] - 0.17, z + 2.72 + k.j(0.05)), 0.07, 0.03, "cream_dot", segs=1, skip="be")
        k.beam((-1.75, h["front"] - 0.1, z + 2.6), (0.45, h["front"] - 0.1, z + 2.62 + k.j(0.06)), 0.46, 0.08, "sign", bow=0.004)
    wing(k, w, 1.4, z, flat(w, 2.9), gaps=[gap], fill=down, top=False)
    up = z + 2.9

    def loft(h):
        window(k, (0, h["front"] - 0.03, up + 0.85), (0, -1, 0), w=0.85, box=True)
        porthole(k, (0, h["back"] + 0.03, up + 0.9), (0, 1, 0))
        stovepipe(k, h, 1.1, 0.4)
        lamp(k, h, 1)
        moss_along(k, h, -1, (-1.1, 0.5, 1.5))
        moss_along(k, h, 1, (0.3, 1.4))
        roof_moss(k, h, -1.4, 0.4, 0.45)
    wing(k, w + 0.06, 1.46, up, barn(w + 0.06, 0.12, 2.05), fill=loft)
    hanging_sign(k, (w - 0.25, -1.45, z + 2.75))
    lean(k, start, z, 4.9, by=0.8)
    k.tube([(-w - 0.15, y0 + 0.4, z), (-w - 0.15, y0 + 0.4, z + 0.55)], [0.24, 0.3], "brown", sides=8, cap="glass")


def row(k, z):
    """Three front doors under one long roof, and none of them agree on a colour."""
    d, half = 1.5, 3.75
    stilts(k, -half - .3, half + .3, -2.7, d + .2, z)
    deck(k, -half - .3, half + .3, -2.7, d + .2, z)
    ladder(k, -1.25, -2.75, z)
    start = k.mark()

    def fill(h):                                                     # in the wing's own frame its long side is x = +w
        window(k, (0, h["front"] - 0.03, z + 1.15), (0, -1, 0))
        window(k, (0, h["back"] + 0.03, z + 1.15), (0, 1, 0))
        for i, y in enumerate((-2.2, 0.3, 2.6)):
            window(k, (h["w"] + 0.03, y, z + 1.1), (1, 0, 0), shutters=i % 3)
        roof_moss(k, h, 0.9, 1.5, 0.5)
        roof_moss(k, h, 0.7, -2.6, 0.35)
    wing(k, d, half, z, gable(d, 2.15, 2.15, 3.35, 0.0), turn=90, fill=fill)
    face = {"w": half, "front": -d - 0.02, "back": d, "deck": z, "prof": flat(half, z + 2.1)}
    for i, x in enumerate((-2.5, 0.0, 2.5)):
        door(k, face, x - 0.45, mat=("teal", "coral", "mustard")[(i + k.r.randrange(3)) % 3])
        window(k, (x + 0.6, -d - 0.05, z + 1.15), (0, -1, 0), w=0.6, shutters=(2, 1, 0)[i], box=i == 2)
        awning(k, face, x - 0.45, w=1.25, out=0.7, posts=False)
        k.jar((x + 0.12, -d - 0.32, z + 1.98), 0.12)
        k.beam((x + 0.12, -d, z + 1.98), (x + 0.12, -d - 0.36, z + 2.0), 0.05, 0.05, "trim", face=(0, 0, 1), segs=1)
    flue = {"prof": [(-9, z + 2.55), (9, z + 2.55)]}
    for x in (-1.2, 2.9):
        stovepipe(k, flue, x, 0.6)
    lean(k, start, z, 3.4, by=0.55)
    railing(k, -half - 0.15, -2.0, -2.6, z)
    railing(k, 0.6, half + 0.15, -2.6, z)
    washing(k, (0.7, -2.55, z + 0.95), (2.3, -2.55, z + 1.0))


def boathouse(k, z):
    """A barn roof, big doors that never quite shut, and a slip down to the water."""
    w = 2.35
    stilts(k, -w - .4, w + .4, -2.8, 2.6, z)
    deck(k, -w - .4, w + .4, -2.8, 2.6, z)
    start = k.mark()
    gap = (-1.25, 1.25, 0.0, 2.15)

    def fill(h):
        double_doors(k, h, 0, 2.5, 2.15)
        window(k, (0, h["front"] - 0.03, z + 3.1), (0, -1, 0), w=0.8, shutters=2)
        k.beam((0, h["front"] + 0.3, z + 4.05), (0, h["front"] - 1.1, z + 4.12), 0.15, 0.13, "trim", face=(1, 0, 0), segs=1)
        k.tube([(0, h["front"] - 0.95, z + 4.05), (0.03, h["front"] - 0.97, z + 2.5)], 0.02, "rope", sides=4, caps=False)
        k.tube([(0.03, h["front"] - 0.97, z + 2.52), (0.05, h["front"] - 0.97, z + 2.32), (-0.07, h["front"] - 0.97, z + 2.3)], 0.03, "iron", sides=4)
        for y in (-0.9, 1.0):
            window(k, (w + 0.03, y, z + 1.15), (1, 0, 0), shutters=1)
        porthole(k, (-w - 0.03, -0.8, z + 1.25), (-1, 0, 0))
        porthole(k, (-w - 0.03, 0.8, z + 1.25), (-1, 0, 0))
        window(k, (0, h["back"] + 0.03, z + 1.6), (0, 1, 0), w=0.9)
        lamp(k, h)
        moss_along(k, h, 1, (-1.9, 0.1, 2.0))
        moss_along(k, h, -1, (-1.7, 1.9))
        vine_up(k, h, 1, 1.6)
        roof_moss(k, h, -1.5, 0.8, 0.55)
    wing(k, w, 2.3, z, barn(w, 2.0, 4.35), gaps=[gap], fill=fill)
    fish_vane(k, (0, 1.6, z + 4.4))
    lean(k, start, z, 4.4, side=-1, by=0.7)
    for i in range(4):                                               # the slip
        x = -0.82 + i * 0.55
        k.beam((x, -2.75, z - 0.03), (x + k.j(0.06), -4.7, 0.05), 0.53, 0.07, "deck", face=(0, -0.5, 1), bow=0.004)
    for f in (0.3, 0.62, 0.9):
        k.beam((-1.05, -2.75 - 1.95 * f, z - (z - 0.05) * f + 0.03), (1.05, -2.75 - 1.95 * f, z - (z - 0.05) * f + 0.03), 0.11, 0.06, "trim", face=(0, -0.5, 1), segs=1)


def lookout(k, z):
    """Three small rooms piled up by somebody who wanted to see the tide first."""
    stilts(k, -2.0, 2.9, -2.0, 1.6, z)
    deck(k, -2.0, 2.9, -2.0, 1.6, z)
    ladder(k, -0.3, -2.05, z)
    start = k.mark()

    def low(h):
        door(k, h, -0.3)
        window(k, (-h["w"] - 0.03, 0, z + 1.15), (-1, 0, 0))
        window(k, (0.2, h["back"] + 0.03, z + 1.15), (0, 1, 0), shutters=1)
        fish_sign(k, (0.85, h["front"] - 0.09, z + 1.35), 0.3, "sign")
        vine_up(k, h, -1, 2.2)
    wing(k, 1.35, 1.2, z, flat(1.35, 2.35), fill=low, top=False)
    a = z + 2.4
    deck(k, -1.45, 2.75, -1.35, 1.35, a)
    railing(k, 1.65, 2.7, -1.28, a)
    k.beam((2.6, -1.15, z), (2.62, -1.15, a - 0.1), 0.13, 0.13, "trim", bow=0.02)
    k.beam((2.6, 1.15, z), (2.62, 1.15, a - 0.1), 0.13, 0.13, "trim", bow=0.02)
    for sx in (-0.26, 0.26):
        k.beam((2.0 + sx, -1.75, z), (2.0 + sx + k.j(0.04), -1.38, a + 0.55), 0.09, 0.07, "trim", bow=0.01)
    for i in range(8):
        f = (i + 0.7) / 9.4
        k.beam((1.68, -1.79 + 0.37 * f, z + f * 2.95), (2.32, -1.79 + 0.37 * f, z + f * 2.95 + k.j(0.03)), 0.1, 0.05, "deck", segs=1)

    def mid(h):
        window(k, (0, h["front"] - 0.03, a + 1.05), (0, -1, 0), w=0.8)
        window(k, (-h["w"] - 0.03, 0, a + 1.05), (-1, 0, 0), shutters=1)
        porthole(k, (0, h["back"] + 0.03, a + 1.1), (0, 1, 0))
    wing(k, 1.2, 1.1, a, flat(1.2, 1.95), at=(-0.1, 0), fill=mid, top=False)
    b = a + 2.0
    deck(k, -1.75, 1.55, -1.7, 1.55, b)
    railing(k, -1.7, 1.5, -1.62, b)

    def top(h):
        for o, c in (((0, -1, 0), (0, h["front"] - 0.03, b + 0.95)), ((1, 0, 0), (h["w"] + 0.03, 0, b + 0.95)), ((-1, 0, 0), (-h["w"] - 0.03, 0, b + 0.95)), ((0, 1, 0), (0, h["back"] + 0.03, b + 0.95))):
            window(k, c, o, w=1.1, tall=0.8, shutters=0)
        lamp(k, h, -1, 0.55)
        moss_along(k, h, 1, (-0.9, 1.0), 0.6)
    wing(k, 1.05, 1.0, b, gable(1.05, 1.65, 1.6, 2.6, 0.1), at=(-0.1, 0), fill=top, over=0.55)
    fish_vane(k, (0, 0.2, b + 2.6))
    lean(k, start, z, 7.0, side=1, by=1.25)


def hut(k, z):
    """The toll hut, the ferryman's, the bait seller's: a lean-to with a window to be charged through."""
    w = 1.15
    stilts(k, -w - .4, w + .5, -1.9, 1.15, z)
    deck(k, -w - .4, w + .5, -1.9, 1.15, z)
    ladder(k, 0.75, -1.95, z)
    start = k.mark()
    gap = (-0.95, 0.05, 0.9, 1.6)

    def fill(h):
        hatch(k, h, gap)
        door(k, h, 0.62, w=0.68, tall=1.5)
        window(k, (w + 0.03, 0, z + 1.35), (1, 0, 0), shutters=1)
        porthole(k, (0, h["back"] + 0.03, z + 1.4), (0, 1, 0), 0.24)
        stovepipe(k, h, -0.6, 0.45)
        moss_along(k, h, -1, (-0.9, 0.9), 0.4)
        roof_moss(k, h, 0.5, 0.0, 0.4)
    wing(k, w, 0.95, z, [(-w, 2.0), (w, 2.85)], gaps=[gap], fill=fill, over=0.42, eave=0.36)
    lean(k, start, z, 2.9, side=-1, by=1.1)
    p = V((-w - 0.2, -1.75, z))                                      # a bell to ring for service
    k.beam(p, p + V((-0.08 * k.crook, 0, 1.5)), 0.1, 0.1, "trim", bow=0.02)
    k.beam(p + V((-0.1, 0, 1.45)), p + V((0.38, 0, 1.5)), 0.07, 0.07, "trim", segs=1)
    q = p + V((0.26, 0, 1.46))
    k.tube([q, q - V((0, 0, 0.1)), q - V((0, 0, 0.24)), q - V((0, 0, 0.3))], [0.03, 0.08, 0.11, 0.16], "mustard", sides=8, cap="ink")


def winch_house(k, z):
    """All cranks and levers: a wheel each side and a chain down into the water."""
    w = 2.2
    stilts(k, -w - 1.0, w + 1.0, -2.5, 1.7, z)
    deck(k, -w - 1.0, w + 1.0, -2.5, 1.7, z)
    ladder(k, 1.2, -2.55, z)
    start = k.mark()

    def fill(h):
        door(k, h, 1.2, w=0.9)
        window(k, (-0.75, h["front"] - 0.03, z + 1.3), (0, -1, 0), w=1.3, tall=0.75, shutters=1)
        porthole(k, (0, h["front"] - 0.03, z + 2.95), (0, -1, 0), 0.34)
        window(k, (0, h["back"] + 0.03, z + 1.3), (0, 1, 0))
        wheel(k, (w + 0.38, 0, z + 1.35), 1.05, (1, 0, 0))
        wheel(k, (-w - 0.38, 0, z + 1.35), 1.05, (-1, 0, 0))
        stovepipe(k, h, 0.9, 0.7)
        moss_along(k, h, 1, (1.5,))
        lamp(k, h, -1)
        roof_moss(k, h, 1.5, -0.5, 0.45)
        vine_up(k, h, 1, 1.4)
    wing(k, w, 1.45, z, barn(w, 2.45, 3.9), fill=fill)
    lean(k, start, z, 3.9, by=0.75)
    for i, x in enumerate((-2.55, -2.1, -1.65)):                     # flood, drain, hold
        k.beam((x, -2.1, z), (x, -2.1, z + 0.35), 0.16, 0.2, "iron", segs=1)
        tip = V((x + (0.25, -0.05, -0.3)[i], -2.12, z + 1.05))
        k.tube([(x, -2.1, z + 0.3), tip], 0.035, "iron", sides=5)
        k.tube([tip - V((0, 0, 0.05)), tip + V((0, 0, 0.09))], 0.085, ("red_dot", "glow", "teal")[i], sides=6)
    k.beam((-0.3, -2.7, z + 0.05), (0.3, -2.7, z + 0.05), 0.2, 0.2, "trim", segs=1)
    k.drape((0, -2.8, z + 0.02), (0.05, -2.95, 0.0), 0.02, 0.05, "iron", segs=4)


def grand(k, z):
    """What a frog cousin thinks a manor is: two storeys, a wing, a porch and a tower room."""
    stilts(k, -3.6, 4.4, -3.2, 2.2, z)
    deck(k, -3.6, 4.4, -3.2, 2.2, z)
    ladder(k, -0.75, -3.25, z)
    start = k.mark()
    w, up = 2.4, z + 2.35

    def down(h):
        double_doors(k, h, 0, 1.5, 1.75)
        for x in (-1.6, 1.6):
            window(k, (x, h["front"] - 0.03, z + 1.15), (0, -1, 0), shutters=1 if x < 0 else 2, w=0.6)
        window(k, (-w - 0.03, 0, z + 1.15), (-1, 0, 0))
        window(k, (0, h["back"] + 0.03, z + 1.15), (0, 1, 0))
        vine_up(k, h, -1, 2.0)
    wing(k, w, 1.8, z, flat(w, 2.3), at=(-0.75, 0), gaps=[(-0.75, 0.75, 0, 1.75)], fill=down, top=False)

    def upstairs(h):
        for x in (-1.45, 0.0, 1.45):
            window(k, (x, h["front"] - 0.03, up + 0.95), (0, -1, 0), w=0.62, shutters=2 if x else 0, box=x == 0)
        fish_sign(k, (0, h["front"] - 0.09, up + 2.1), 0.55, "sign")
        window(k, (-w - 0.03, 0, up + 0.95), (-1, 0, 0), shutters=1)
        window(k, (0, h["back"] + 0.03, up + 1.1), (0, 1, 0))
        stovepipe(k, h, -1.3, 0.9)
        lamp(k, h, -1)
        moss_along(k, h, -1, (-1.6, 1.7), 0.7)
        roof_moss(k, h, 1.4, 0.9, 0.5)
    wing(k, w + 0.05, 1.85, up, gable(w + 0.05, 1.75, 1.75, 3.2, 0.0), at=(-0.75, 0), fill=upstairs)

    def side(h):
        window(k, (0, h["front"] - 0.03, z + 1.15), (0, -1, 0), w=0.9, box=True)
        window(k, (h["w"] + 0.03, 0, z + 1.15), (1, 0, 0), shutters=1)
        window(k, (0, h["back"] + 0.03, z + 1.15), (0, 1, 0), shutters=0)
        lamp(k, h, 1)
    wing(k, 1.2, 1.35, z, [(-1.2, 3.1), (1.2, 2.15)], at=(2.8, 0.35), fill=side)
    porch_roof(k, -3.3, 1.75, -1.85, z + 2.3, 1.15, floor=z)
    lean(k, start, z, 5.6, side=-1, by=0.65)
    railing(k, -3.45, -1.5, -3.1, z)
    railing(k, 0.0, 4.2, -3.1, z)


def houseboat(k, z):
    """A flat barge with a round-topped cabin. The waterline is about 0.35 up."""
    L, B, H = 3.4, 1.35, 0.85
    for i in range(3):                                               # the hull, in three lapped boards
        a, b = i * H / 3, (i + 1) * H / 3
        push, m = 0.11 * (i + 0.5), ("dark", "grey2", "wall")[i]
        for sy in (-1, 1):
            k.beam((-L - push, sy * (B + push * 0.4), (a + b) / 2), (L + push, sy * (B + push * 0.4), (a + b) / 2 + k.j(0.015)), H / 3 + 0.05, 0.09, m, face=(0, sy, -0.2), segs=4, bow=0.004)
        for sx in (-1, 1):
            k.beam((sx * (L + push), -B - push * 0.4, (a + b) / 2), (sx * (L + push), B + push * 0.4, (a + b) / 2), H / 3 + 0.05, 0.09, m, face=(sx, 0, -0.35), segs=1)
    k.poly([(-L, -B, 0.01), (L, -B, 0.01), (L, B, 0.01), (-L, B, 0.01)], "dark", towards=(0, 0, -1))
    deck(k, -L - 0.3, L + 0.3, -B - 0.12, B + 0.12, H)
    start = k.mark()

    def fill(h):                                                     # the wing is turned, so its right side is the boat's front
        door(k, h, 0.0, w=0.75, tall=1.5)
        porthole(k, (0, h["back"] + 0.03, H + 1.2), (0, 1, 0), 0.26)
        for y in (-1.2, 0.0, 1.2):
            window(k, (h["w"] + 0.03, y, H + 0.95), (1, 0, 0), w=0.6, tall=0.55, shutters=2 if y == 0 else 0)
            porthole(k, (-h["w"] - 0.03, y, H + 1.0), (-1, 0, 0), 0.22)
        lamp(k, h, 1, 0.4)
    # turn -90 would face it to the stern; +90 puts the door towards +x, the bow
    wing(k, 1.05, 1.95, H, arch(1.05, 1.5, 2.15), at=(-0.75, 0), turn=90, fill=fill, over=0.4, eave=0.22, sag=0.5)
    stovepipe(k, {"prof": [(-9, H + 2.05), (9, H + 2.05)]}, -1.7, 0.2)
    lean(k, start, H, 2.2, by=0.6)
    for x in (-1.2, 0.2):                                            # pots of something green on the roof
        k.tube([(x, 0.05, H + 2.2), (x, 0.05, H + 2.48)], [0.15, 0.2], "coral", sides=7, cap="dark")
        k.moss((x - 0.02, -0.12, H + 2.62), 0.4)
    k.beam((2.9, -0.9, H), (2.95, -0.9, H + 1.5), 0.09, 0.09, "trim", bow=0.02)
    washing(k, (2.94, -0.9, H + 1.45), (1.4, -1.0, H + 1.5))
    k.coil((2.5, 0.75, H + 0.04), 0.26)
    k.tube([(3.35, 0.95, H), (3.38, 0.95, H + 0.4)], [0.09, 0.11], "iron", sides=6)
    for x in (-2.4, 0.4, 2.3):                                       # floats to save the paint
        k.drape((x, -B - 0.15, H), (x, -B - 0.24, 0.45), 0.0, 0.015, segs=1)
        k.tube([(x, -B - 0.26, 0.55), (x, -B - 0.27, 0.4), (x, -B - 0.26, 0.2)], [0.08, 0.14, 0.08], "red_dot" if x < 1 else "cork", sides=7)


def privy(k, z):
    """Every town needs one, and this is Pip's game."""
    w = 0.62
    stilts(k, -0.95, 0.95, -1.45, 0.85, z)
    deck(k, -0.95, 0.95, -1.45, 0.85, z)
    ladder(k, 0.0, -1.5, z)
    start = k.mark()

    def fill(h):
        door(k, h, 0.0, w=0.74, tall=1.55)
        fish_sign(k, (0.02, h["front"] - 0.1, z + 1.22), 0.17, "ink")
        porthole(k, (w + 0.03, 0, z + 1.6), (1, 0, 0), 0.15)
        k.tube([(-w - 0.12, 0.3, z + 0.1), (-w - 0.12, 0.3, z + 2.5), (-w - 0.3 * k.crook, 0.3, z + 3.0)], 0.07, "iron", sides=6)
        k.tube([(-w - 0.3 * k.crook, 0.3, z + 3.05), (-w - 0.3 * k.crook, 0.3, z + 3.2)], [0.16, 0.02], "rust", sides=7)
        vine_up(k, h, 1, 1.5)
    wing(k, w, 0.6, z, gable(w, 1.95, 1.8, 2.5, -0.1), fill=fill, over=0.3, eave=0.28)
    lean(k, start, z, 2.5, by=1.5)
    k.jar((-0.75, -1.1, z + 1.3), 0.13)
    k.beam((-0.75, -1.1, z), (-0.75, -1.1, z + 1.32), 0.08, 0.08, "trim", bow=0.03)


HOUSE_FNS = {f.__name__: f for f in (shack, two_storey, corner, shop, row, boathouse, lookout, hut, winch_house, grand, houseboat, privy)}


def make(name):
    def build(seed=3, crook=1.0, skin="grey", water=True):
        k = Kit(seed, crook, SKINS[skin])
        HOUSE_FNS[name](k, WATER if water else LAND)
        if not water:                                                # what grows round it, along the front and the sides
            xs, ys = [v.x for v in k.verts if v.z < 0.3], [v.y for v in k.verts if v.z < 0.3]
            x0, x1, y0, y1 = min(xs), max(xs), max(min(ys), -3.0), max(ys)
            garden(k, [(x0 + 0.1, y0 + 0.2), (x1 - 0.1, y0 + 0.2), (x0 + (x1 - x0) * 0.27, y0 + 0.15), (x0, (y0 + y1) / 2), (x1, (y0 + y1) / 2 + 0.5)])
        return k
    return build


HOUSES = {n: make(n) for n in HOUSE_FNS}
