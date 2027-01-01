"""Tidesend's houses, each a page of parts from parts.py in another order. `water` stands one on stilts, else it sits on land.
Metres; the front faces -y (+z in Godot)."""
import math
from mathutils import Vector
from kit import Kit
from parts import *

V = Vector
TAU = math.tau


def moss_along(k, h, side, ys, long=0.55):
    if k.style == "strand":                                          # a fringe hangs there already
        return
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


# --- Big shared blocks: several front doors to a floor

FRONT_DOORS = ("teal", "coral", "mustard", "green", "red", "cream", "brown")


def homes(k, d, z, xs, first, step, skip=()):
    """A floor of front doors along the wall at y = -d: each a door, its number, a window, and somebody's idea of cheerful."""
    face = {"w": 99, "front": -d - 0.02, "back": d, "deck": z, "prof": flat(99, z + 2.1)}
    for i, x in enumerate(xs):
        if i in skip:
            continue
        side = 1 if (i + first) % 3 else -1                          # some are the other way round
        door(k, face, x - side * step * 0.24, w=0.78, tall=1.55, mat=FRONT_DOORS[(i * 3 + first * 2 + k.r.randrange(2)) % 7])
        number(k, (x - side * step * 0.24, -d - 0.1, z + 1.9), i + 1)
        window(k, (x + side * step * 0.26, -d - 0.05, z + 1.12), (0, -1, 0), w=0.58, tall=0.58, shutters=(i + first) % 2, box=(i * 2 + first) % 5 == 0)


def other_wall(k, on):
    """From here on the walls wear the skin's odd colour: a floor somebody added later, with what paint they had."""
    k.skin = {"own": k.skin["wall"], **k.skin}
    k.skin["wall"] = k.skin["odd"][0] if on else k.skin["own"]


def gallery(k, x0, x1, d, z, out=1.35, gap=None, ends=()):
    """A shared walkway along the front, with a way through the rail where the stair arrives."""
    deck(k, x0, x1, -d - out, -d + 0.05, z)
    y = -d - out + 0.09
    for x in ends:
        rail_end(k, x, y, -d - 0.1, z)
    if gap is None:
        railing(k, x0 + 0.08, x1 - 0.08, y, z)
    else:
        for a, b in ((x0 + 0.08, gap[0]), (gap[1], x1 - 0.08)):
            if b - a > 0.4:
                railing(k, a, b, y, z)


def skirt(k, x0, x1, y0, y1, z):
    """An unseen slope off every side of the deck, so he can step up on to it from the ground anywhere."""
    low, out = -1.2, (z + 1.2) * 1.4
    if z > 1:
        return
    z += 0.035
    k.solid([(x0, y0, z), (x1, y0, z), (x1 + out, y0 - out, low), (x0 - out, y0 - out, low)], True)
    k.solid([(x1, y0, z), (x1, y1, z), (x1 + out, y1 + out, low), (x1 + out, y0 - out, low)], True)
    k.solid([(x1, y1, z), (x0, y1, z), (x0 - out, y1 + out, low), (x1 + out, y1 + out, low)], True)
    k.solid([(x0, y1, z), (x0, y0, z), (x0 - out, y0 - out, low), (x0 - out, y1 + out, low)], True)


def props_up(k, x0, x1, y, low, high, n):
    for i in range(n):
        x = x0 + (x1 - x0) * i / (n - 1)
        k.solid_wall((x - 0.07, y - 0.07), (x + 0.07, y + 0.07), low, high, True)
        k.beam((x + k.j(0.07), y, low), (x + k.j(0.07), y, high - 0.1), 0.13, 0.13, "trim", bow=0.02)
        if 0 < i < n - 1:
            k.beam((x, y, high - 0.55), (x + 0.42, y, high - 0.16), 0.08, 0.07, "trim", segs=1)


def tenement(k, z, floors=3, doors=5):
    """Fifteen front doors: three floors of five, a walkway to each, and a stair wound round a mast at the end.
    Or any other number: two floors and three doors is the least."""
    k.thrift = k.climb = True
    step, n, d, tall, top = 2.05, doors, 1.55, 2.2, floors - 1
    half = step * n / 2
    end = half + 2.9
    s = n / 5                                                        # what is spread along the roof was set out for five doors
    stilts(k, -half - .25, end, -d - 1.6, d + .2, z)
    deck(k, -half - .25, end, -d - 1.6, d + .2, z)
    ladder(k, -step, -d - 1.65, z)
    skirt(k, -half - .25, end, -d - 1.6, d + .2, z)
    start = k.mark()
    xs = [-half + step * (i + 0.5) for i in range(n)]
    for f in range(floors):
        base, last = z + tall * f, f == top
        other_wall(k, f % 2 == 1)

        def fill(h, base=base, f=f, last=last):                      # in the wing's own frame: its front is the end of the block
            window(k, (0.1, h["front"] - 0.03, base + 1.1), (0, -1, 0), shutters=f % 3)
            if f % 2 == 0:
                window(k, (-0.1, h["back"] + 0.03, base + 1.1), (0, 1, 0), w=0.6, shutters=0)
            for i in range(f % 2, n, 2):
                window(k, (h["w"] + 0.03, -half + step * (i + 0.5), base + 1.1), (1, 0, 0), w=0.6, shutters=(i + f) % 3)
            if last:
                roof_moss(k, h, -0.8, 2.6 * s, 0.5)
                roof_moss(k, h, 0.9, -1.8 * s, 0.45)
                moss_along(k, h, -1, (-3.9 * s, 0.7 * s, 3.2 * s), 0.6)
        wing(k, d + 0.05 * f, half + 0.04 * f, base, gable(d + 0.05 * f, 2.1, 2.1, 3.3, 0.1) if last else flat(d + 0.05 * f, tall - 0.04), turn=90, at=((0, 0.28, -0.12, 0.2, -0.2)[f % 5] * k.crook, 0), top=last, fill=fill, sag=0.6)
        homes(k, d + 0.05 * f, base, xs, f, step)
        if f:
            gallery(k, -half - 0.1, half + 0.45, d, base, ends=(-half - 0.02,))
            props_up(k, -half + 0.05, half + 0.3, -d - 1.27, base - tall, base, max(3, n))
    flue = {"prof": [(-99, z + tall * top + 2.6), (99, z + tall * top + 2.6)]}
    for x in (-3.2, 0.6, 3.6) if n < 8 else (-3.2, -1.7, 0.6, 2.3, 3.6):
        stovepipe(k, flue, x * s, 0.55)
    mast = (half + 1.62, -d - 0.62, 0)
    spiral(k, mast, z, z + tall * top, turns=top, foot=-4.0 if z < 1 else -1.0)
    for f in range(1, floors):
        landing(k, mast, z + tall * f, before=(half, -d + 0.02), after=(half + 0.37, -d - 1.26), top=f == top)
    y = -d - 0.66
    k.walk((-step, -d - 3.4, 0), (-step, -d - 1.95, z), (-step, -d - 0.95, z), (half + 0.1, y, z))
    for f in range(top):
        spiral_walk(k, mast, z + tall * f, z + tall * (f + 1))
        k.walk((half + 0.1, y, z + tall * (f + 1)), (-half + 0.4, y, z + tall * (f + 1)), (half + 0.1, y, z + tall * (f + 1)))
    for f in reversed(range(top)):
        spiral_walk(k, mast, z + tall * f, z + tall * (f + 1), down=True)
        k.walk((half + 0.1, y, z + tall * f))
    washing(k, (-half + 0.6, -d - 1.33, z + tall + 0.7), (-half + 2.6, -d - 1.33, z + tall + 0.72))
    for f in range(2, floors):
        x = 1.0 if f % 2 == 0 else -half + 0.6
        washing(k, (x, -d - 1.33, z + tall * f + 0.7), (x + 2.0, -d - 1.33, z + tall * f + 0.72))

    def attic(h):
        window(k, (0, h["front"] - 0.03, h["deck"] + 1.45), (0, -1, 0), w=0.7, box=True)
        lamp(k, h, -1, 0.35)
    for x in (-1.4,) if n < 8 else (-5.6, 3.2):                      # and somebody in the roof
        wing(k, 0.8, 1.0, z + tall * top + 1.7, gable(0.8, 1.75, 1.75, 2.45, 0.05), at=(x, -0.75), fill=attic, over=0.35, eave=0.3)
    lean(k, start, z, tall * floors + 1.1, by=0.72 / max(1.0, s) ** 0.5)
    if n > 3:
        railing(k, -half - 0.15, -step - 0.7, -d - 1.5, z)
    post_rack(k, (half + 0.2 - n * 0.15, -d - 1.35, z), n, floors)


def longhouse(k, z):
    """Eight front doors under one great barn roof, and the stair out in the middle where everybody can see who comes home."""
    k.thrift = k.climb = True
    step, n, d, tall = 2.2, 4, 1.7, 2.25
    half, out = step * n / 2, 1.35
    mast = -d - out - 1.17
    stilts(k, -half - .3, half + .3, mast - 1.35, d + .2, z)
    deck(k, -half - .3, half + .3, mast - 1.35, d + .2, z)
    ladder(k, -1.75, mast - 1.4, z)
    skirt(k, -half - .3, half + .3, mast - 1.35, d + .2, z)
    start = k.mark()
    xs = [-half + step * (i + 0.5) for i in range(n)]
    for f in range(2):
        base = z + tall * f

        def fill(h, base=base, f=f):
            window(k, (0, h["front"] - 0.03, base + 1.1), (0, -1, 0), shutters=2 - f, box=not f)
            window(k, (0, h["back"] + 0.03, base + 1.1), (0, 1, 0), shutters=f)
            for i in range(n):
                if (i + f) % 2:
                    window(k, (h["w"] + 0.03, -half + step * (i + 0.5), base + 1.1), (1, 0, 0), w=0.65, shutters=1)
            if f:
                for y, q in ((h["front"] - 0.03, -1), (h["back"] + 0.03, 1)):
                    porthole(k, (0, y, base + 2.75), (0, q, 0), 0.3)
                roof_moss(k, h, -0.9, -1.7, 0.55)
                roof_moss(k, h, 1.0, 2.4, 0.5)
                moss_along(k, h, -1, (-3.4, -1.0, 2.6), 0.6)
        wing(k, d + 0.06 * f, half + 0.05 * f, base, barn(d + 0.06, 2.1, 3.95) if f else flat(d, tall - 0.04), turn=90, top=bool(f), fill=fill, sag=0.7)
        homes(k, d + 0.06 * f, base, xs, f + 1, step)
    up = z + tall
    gallery(k, -half - 0.1, half + 0.1, d, up, out, gap=(-0.75, 0.75), ends=(-half - 0.02, half + 0.02))
    props_up(k, -half + 0.05, half - 0.05, -d - out + 0.12, z, up, 6)
    spiral(k, (0, mast, 0), z, up, turns=1, way=math.pi / 2, foot=-4.0 if z < 1 else -1.0)
    landing(k, (0, mast), up, way=math.pi / 2, before=(0.75, -d - out + 0.09), after=(-0.75, -d - out + 0.09), top=True)
    y = -d - 0.68
    k.walk((-1.75, mast - 3.2, 0), (-1.75, mast - 1.7, z), (-1.75, y, z), (0, y, z))
    spiral_walk(k, (0, mast), z, up, way=math.pi / 2)
    k.walk((0, y, up), (-half + 0.4, y, up), (half - 0.4, y, up), (0.3, y, up), (-0.3, y, up), (0, -d - out - 0.1, up))
    spiral_walk(k, (0, mast), z, up, way=math.pi / 2, down=True)
    k.walk((0, y, z))
    flue = {"prof": [(-99, up + 3.3), (99, up + 3.3)]}
    for x in (-2.6, 1.7):
        stovepipe(k, flue, x, 0.5)
    fish_vane(k, (3.9, 0, up + 3.95))
    washing(k, (1.2, -d - out + 0.02, up + 0.72), (3.4, -d - out + 0.02, up + 0.74))
    lean(k, start, z, 6.2, side=-1, by=0.8)
    post_rack(k, (2.6, mast - 0.8, z), 4, 2)
    railing(k, 1.2, half + 0.15, mast - 1.25, z)


def flight(k, x, y0, y1, z0, z1, side):
    """A stair up an end wall, from y0 to y1, standing out at `side`."""
    start = k.mark()
    stairs(k, (0, 0, z0), (abs(y1 - y0), 0, z1), 1.15, inner=0.4)
    m = 1 if y1 > y0 else -1                                         # turned so its rail is on the outside
    k.bend(start, lambda p: (x + side * -p.y, y0 + m * p.x, p.z))


def warren(k, z):
    """Four floors, and the stair goes round and round the outside of the house to reach them."""
    k.thrift = k.climb = True
    step, n, d, tall = 2.1, 4, 2.15, 2.15
    half, out = step * n / 2, 1.35
    wide = half + 1.45
    stilts(k, -wide, wide, -d - 1.6, d + 1.5, z)
    deck(k, -wide, wide, -d - 1.6, d + 1.5, z)
    ladder(k, 0.0, -d - 1.65, z)
    skirt(k, -wide, wide, -d - 1.6, d + 1.5, z)
    start = k.mark()
    xs = [-half + step * (i + 0.5) for i in range(n)]
    for f in range(4):
        base, last = z + tall * f, f == 3
        w = d + 0.04 * f
        other_wall(k, f == 1)

        def fill(h, base=base, f=f, last=last):
            for y in (-1.0, 1.0):
                if f % 2:
                    window(k, (y, h["front"] - 0.03, base + 1.15), (0, -1, 0), w=0.6, shutters=1)
                    window(k, (y, h["back"] + 0.03, base + 1.15), (0, 1, 0), w=0.6, shutters=1)
            for i in range(f % 2, n, 2):
                window(k, (h["w"] + 0.03, -half + step * (i + 0.5), base + 1.1), (1, 0, 0), w=0.65, shutters=f % 3)
            if last:
                roof_moss(k, h, -1.2, 1.6, 0.55)
                roof_moss(k, h, 1.1, -1.5, 0.5)
                moss_along(k, h, -1, (-2.8, 1.9), 0.6)
        wing(k, w, half + 0.03 * f, base, gable(w, 2.0, 2.0, 3.5, -0.15) if last else flat(w, tall - 0.04), turn=90, at=((0, -0.22, 0.2, -0.05)[f] * k.crook, 0), top=last, fill=fill, sag=0.7)
        if f == 2:                                                   # its doors are round the back: windows here
            for i, x in enumerate(xs):
                window(k, (x, -w - 0.05, base + 1.1), (0, -1, 0), w=0.8, shutters=2 - i % 3, box=i in (1, 2))
        else:
            homes(k, w, base, xs, f, step)
    for f, back in ((1, False), (2, True), (3, False)):              # landings: front, back, front
        base = z + tall * f
        mark = k.mark()
        gallery(k, -wide, wide, d, base, out, ends=(-wide + 0.08, wide - 0.08))
        props_up(k, -half + 0.05, half - 0.05, -d - out + 0.12, base - (tall if f == 1 or back else tall * 2), base, 4)
        if back:
            for x in (-1.6, 1.4):
                door(k, {"front": -d - 0.12, "deck": base}, x, mat="mustard" if x < 0 else "teal")
            k.bend(mark, lambda p: (-p.x, -p.y, p.z))
    e = half + 0.78
    rail_to(k, (half - 0.1, -d + 0.02), (wide - 0.08, -d - 0.04), z + tall * 3)      # the far end of the top walkway, where no stair goes on
    flight(k, -e, d + 0.3, -d - 0.05, z, z + tall, -1)
    flight(k, e, -d - 0.05, d + 0.1, z + tall, z + tall * 2, 1)
    flight(k, -e, d + 0.1, -d - 0.05, z + tall * 2, z + tall * 3, -1)
    y = -d - 0.68
    k.walk((0, -d - 3.4, 0), (0, -d - 1.95, z), (0, y, z), (-half + 0.5, y, z), (-wide + 0.35, y, z), (-wide - 0.6, y, z), (-wide - 0.6, d + 1.2, z), (-e + 0.45, d + 1.2, z), (-e, d + 0.4, z))
    u, t1, t2, t3 = d + 0.8, z + tall, z + tall * 2, z + tall * 3        # right out to the rail before each turn, so he clears the corner
    k.walk((-e, -u, t1), (-e + 0.6, y, t1), (e - 0.6, y, t1), (e, -u, t1), (e, u, t2), (e - 0.6, -y, t2), (-e + 0.6, -y, t2), (-e, u, t2), (-e, -u, t3), (-e + 0.6, y, t3), (e, y, t3))
    k.walk((-e + 0.6, y, t3), (-e, -u, t3), (-e, -d - 0.5, t3), (-e, u, t2), (-e + 0.6, -y, t2), (e - 0.6, -y, t2), (e, u, t2), (e, d + 0.5, t2), (e, -u, t1), (e - 0.6, y, t1), (-e + 0.6, y, t1), (-e, -u, t1), (-e, -d - 0.5, t1), (-e, d + 0.8, z))
    flue = {"prof": [(-99, z + tall * 3 + 2.7), (99, z + tall * 3 + 2.7)]}
    for x in (-2.4, 2.9):
        stovepipe(k, flue, x, 0.6)
    fish_vane(k, (-3.6, 0, z + tall * 3 + 3.45))
    washing(k, (-2.8, -d - out + 0.02, z + tall + 0.72), (-0.8, -d - out + 0.02, z + tall + 0.74))
    tank = V((1.2, -0.3, z + tall * 3 + 3.2))                       # rain, for whoever is up first
    for x, y in ((-0.5, -0.4), (0.5, -0.4), (0.5, 0.4), (-0.5, 0.4)):
        k.beam(tank + V((x, y, -0.8)), tank + V((x * 0.9, y * 0.9, 0.35)), 0.1, 0.1, "trim", segs=1)
    k.tube([tank + V((0, 0, 0.35)), tank + V((0.03, 0, 0.8)), tank + V((0.06, 0, 1.35))], [0.68, 0.74, 0.66], "deck", sides=10)
    k.tube([tank + V((0.06, 0, 1.33)), tank + V((0.1, 0, 1.85))], [0.82, 0.05], "roof", sides=10)
    lean(k, start, z, 9.9, side=1, by=0.62)
    post_rack(k, (half - 0.7, -d - 1.35, z), 4, 4)
    railing(k, -wide + 0.1, -0.8, -d - 1.5, z)


def lampshade(k, z):
    """The Strand's own: a round room on a striped drum, under a roof that is, when you come down to it, a lampshade."""
    stilts(k, -2.3, 2.3, -2.9, 2.1, z)
    deck(k, -2.3, 2.3, -2.9, 2.1, z)
    ladder(k, 0.0, -2.95, z)
    start = k.mark()
    sides, r, tall = 12, 1.75, 2.5
    at = lambda a, rad, up: V((math.sin(a) * rad, -math.cos(a) * rad, up))
    flat_r = r * math.cos(math.pi / sides)

    def drum(z0, high, rad, mats):
        k.tube([(0, 0, z0), (0, 0, z0 + high)], rad - 0.12, "ink", sides=sides, caps=False)
        for i in range(sides * 2):                                   # two boards a side
            a = math.tau * (i + 0.5) / (sides * 2)
            p = at(a, rad - 0.04, z0)
            k.beam(p, p + V((0, 0, high)), math.tau * rad / (sides * 2) * 1.03, 0.07, mats[i // 2 % 2], face=at(a, 1, 0), segs=2, bow=0.004, skip="be", ends=0.01, up=True)

    def shade(z0, low, top, high):
        """Panels from a wide hem to a narrow neck, a fringe round the hem, a hoop at the neck and a knob."""
        for i in range(sides):
            a, b = math.tau * (i - 0.5) / sides, math.tau * (i + 0.5) / sides
            m = (low * 0.8 + top * 0.2, z0 + high * 0.42)
            for (r0, h0), (r1, h1) in (((low, z0), m), (m, (top, z0 + high))):
                k.poly([at(a, r0, h0), at(b, r0, h0), at(b, r1, h1), at(a, r1, h1)], ("@roof", "@cloth_b")[i % 2], thick=0.05, towards=at((a + b) / 2, 1, 0.5))
            k.beam(at(a, low, z0 + 0.02), at(a, m[0], m[1] + 0.04), 0.07, 0.05, "trim", face=at(a, 1, 0.4), segs=1, bow=0.0)
            k.beam(at(a, m[0], m[1] + 0.02), at(a, top, z0 + high + 0.02), 0.06, 0.05, "trim", face=at(a, 1, 0.3), segs=1, bow=0.0)
            fringe(k, at(a, low, z0), at(b, low, z0), at((a + b) / 2, 1, 0), drop=0.26, each=0.48, mats=("@cloth_a", "@cloth_a"))
        t = z0 + high
        k.tube([(0, 0, t - 0.02), (0, 0, t + 0.12)], top + 0.06, "trim", sides=sides)
        k.tube([(0, 0, t + 0.1), (0, 0, t + 0.3), (0, 0, t + 0.42), (0, 0, t + 0.56), (0, 0, t + 0.64)], [0.07, 0.07, 0.2, 0.17, 0.04], "mustard", sides=8)

    drum(z, tall, r, ("@wall0", "@wall1"))
    face = {"w": r, "front": -flat_r - 0.02, "back": flat_r, "deck": z, "prof": flat(r, z + tall)}
    door(k, face, 0.0, w=0.84)
    awning(k, face, 0.0, w=1.3, out=0.75)
    for turn in (1, 2, 3, 4, 5):
        a = math.tau * turn / 6
        o = at(a, 1, 0)
        window(k, at(a, flat_r + 0.03, z + 1.3), o, w=0.62, shutters=0, box=turn in (1, 5))
    deckz = z + tall
    k.tube([(0, 0, deckz - 0.04), (0, 0, deckz + 0.08)], r + 0.16, "trim", sides=sides)
    drum(deckz + 0.08, 0.95, r * 0.86, ("@wall1", "@wall1"))         # a low ring of windows, lit, with the shade sitting over it
    for i in range(sides):
        a = math.tau * i / sides
        window(k, at(a, r * 0.86 * math.cos(math.pi / sides) + 0.05, deckz + 0.5), at(a, 1, 0), w=0.5, tall=0.5, shutters=0)
    shade(deckz + 0.92, 2.25, 0.85, 1.7)
    k.solid_wall((-r, -r), (r, -r), z, z + tall)
    lean(k, start, z, 5.6, by=0.35)
    k.jar((0.75, -flat_r - 0.35, z + 1.9), 0.13)


# --- The Strand's front (docs/plans/strand-buildings.md): a villa, a hat, guesthouses, net lofts and a tearoom ---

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


HOUSE_FNS = {f.__name__: f for f in (shack, two_storey, corner, shop, row, boathouse, lookout, hut, winch_house, grand, houseboat, privy, tenement, longhouse, warren, lampshade,
                                      villa, hat_shop, guesthouse, net_loft, tearoom)}


def make(name):
    def build(seed=3, crook=1.0, skin="grey", water=True, style="", **size):   # size: a tenement's floors and doors
        k = Kit(seed, crook, SKINS[skin])
        k.style = style
        HOUSE_FNS[name](k, WATER if water else LAND, **size)
        if not water:                                                # what grows round it, along the front and the sides
            feet = [v for v in k.drawn()[1] if v.z < 0.6]
            xs, ys = [v.x for v in feet], [v.y for v in feet]
            x0, x1, y0, y1 = min(xs), max(xs), max(min(ys), -3.0), max(ys)
            garden(k, [(x0 + 0.1, y0 + 0.2), (x1 - 0.1, y0 + 0.2), (x0 + (x1 - x0) * 0.27, y0 + 0.15), (x0, (y0 + y1) / 2), (x1, (y0 + y1) / 2 + 0.5)])
        return k
    return build


HOUSES = {n: make(n) for n in HOUSE_FNS}
