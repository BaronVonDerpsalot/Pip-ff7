"""The little rooms behind Tidesend's windows (docs/recipes/window-rooms.md): each is built from the plank kit, then painted from just outside its
window by day, at dusk and with the lamp lit. The game never sees the models, only the pictures (scripts/towns/window_rooms.gdshader).

  python3 tools/plank_kit/rooms.py [names] [--out=assets/houses/windows] [--samples=24] [--sheet=/tmp/x.jpg]

--pack=1 only puts together again what is in --tmp. `--quick=1 --out=/tmp/x` is a small rough go at it. `--lights=lamp` only that picture. Names redo only those rooms. Writes rooms.webp (a row a room: day, dusk, lamp), things.webp (the same, only what stands in the middle of the
room, on nothing) and depth.png (how far in each place of the picture is). Blender's axes: x right, y into the room, z up; the window's middle is over x 0."""
import math, os, sys
import bpy
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import atlas
from kit import Kit, V

WIDE, HIGH, DEEP = 3.2, 2.4, 2.6     # metres; the same three in window_rooms.gdshader
EYE = 2.6                            # the painter's eye this far outside the window's wall, level with the room's middle
SILL = 1.15                          # the window's middle over the floor
MID = 1.25                           # how far in the things in the middle stand
ROOM, THING = (768, 576), (512, 384)
IN = (0, -1, 0)                      # towards the window
LEFT, RIGHT = (1, 0, 0), (-1, 0, 0)  # away from the left wall, away from the right
LIGHTS = ["day", "dusk", "lamp"]


# --- Bits of furniture ------------------------------------------------------------------------------------------------------------------

def shell(k, wall, floor="tan", roof="brown"):
    """Boards all round, with the front left open."""
    w = WIDE / 2
    for i in range(10):
        x = -w + WIDE * (i + 0.5) / 10
        k.beam((x, DEEP, 0), (x, DEEP, HIGH), WIDE / 10 - 0.012, 0.04, wall, face=IN, segs=1, bow=0, taper=0, ends=0, up=True)
    for s in (-1, 1):
        for i in range(9):
            y = DEEP * (i + 0.5) / 9
            k.beam((s * w, y, 0), (s * w, y, HIGH), DEEP / 9 - 0.012, 0.04, wall, face=(-s, 0, 0), segs=1, bow=0, taper=0, ends=0, up=True)
    for i in range(12):
        x = -w + WIDE * (i + 0.5) / 12
        k.beam((x, -0.1, 0), (x, DEEP, 0), WIDE / 12 - 0.01, 0.04, floor, face=(0, 0, 1), segs=1, bow=0, taper=0, ends=0)
        k.beam((x, -0.1, HIGH), (x, DEEP, HIGH), WIDE / 12 - 0.01, 0.04, roof, face=(0, 0, -1), segs=1, bow=0, taper=0, ends=0)
    for y in (0.5, 1.35, 2.2):
        k.beam((-w, y, HIGH - 0.09), (w, y, HIGH - 0.09), 0.13, 0.14, roof, face=(0, 0, -1), segs=1, bow=0, ends=0)
    k.beam((-w, DEEP - 0.04, 0.07), (w, DEEP - 0.04, 0.07), 0.14, 0.05, "cream", face=IN, segs=1, bow=0, ends=0)


def box(k, x, y, z, w, d, h, mat, rows=3):
    """A planked box, its foot's middle at x, y, z."""
    k.poly([(x - w / 2, y - d / 2, z + h - 0.02), (x + w / 2, y - d / 2, z + h - 0.02), (x + w / 2, y + d / 2, z + h - 0.02), (x - w / 2, y + d / 2, z + h - 0.02)], mat, towards=(0, 0, 1))
    for f, cx, cy, half, along in (((0, -1, 0), x, y - d / 2, w / 2, (1, 0, 0)), ((1, 0, 0), x + w / 2, y, d / 2, (0, 1, 0)), ((-1, 0, 0), x - w / 2, y, d / 2, (0, 1, 0))):
        for i in range(rows):
            c, a = V((cx, cy, z + h * (i + 0.5) / rows)), V(along) * half
            k.beam(c - a, c + a, h / rows - 0.012, 0.04, mat, face=f, segs=1, bow=0.002)


def pot(k, x, y, z, r, h, mat, lip=1.0, cap="ink"):
    k.tube([(x, y, z), (x, y, z + h * 0.5), (x, y, z + h)], [r * 0.82, r, r * lip], mat, sides=10, cap=cap)


def shelf(k, x0, x1, y, z, what, mats, deep=0.24):
    """A plank on the back wall, and a row of something on it."""
    k.beam((x0, y - deep / 2, z), (x1, y - deep / 2, z), deep, 0.045, "tan", face=(0, 0, 1), segs=1, bow=0.002)
    x = x0 + 0.08
    while x < x1 - 0.07:
        m = k.r.choice(mats)
        if what == "books":
            w, h = k.r.uniform(0.035, 0.07), k.r.uniform(0.2, 0.3)
            lean = 0.07 if k.r.random() < 0.12 else 0.0
            k.beam((x, y - deep / 2, z + 0.02), (x + lean, y - deep / 2, z + 0.02 + h), w, 0.17, m, face=IN, segs=1, bow=0, taper=0, ends=0)
            x += w + 0.008 + lean
        else:
            r = k.r.uniform(0.045, 0.075)
            pot(k, x + r, y - deep / 2, z + 0.02, r, k.r.uniform(0.1, 0.22), m, k.r.uniform(0.6, 1.05), "end")
            x += r * 2 + k.r.uniform(0.03, 0.09)


def frame(k, x, y, z, w, h, mat, back="cream", face=IN):
    """A picture in a frame. Gives what places a dot on it: at(across, up, out)."""
    o = V(face)
    s = V((0, 0, 1)).cross(o).normalized()
    at = lambda a, b, out=0.0: V((x, y, z)) + s * a + V((0, 0, b)) + o * (0.035 + out)
    k.poly([at(-w / 2, -h / 2), at(w / 2, -h / 2), at(w / 2, h / 2), at(-w / 2, h / 2)], back, towards=o)
    for a, b, c, d in ((-w / 2, -h / 2, -w / 2, h / 2), (w / 2, -h / 2, w / 2, h / 2), (-w / 2 - .03, h / 2, w / 2 + .03, h / 2), (-w / 2 - .03, -h / 2, w / 2 + .03, -h / 2)):
        k.beam(at(a, b, 0.01), at(c, d, 0.01), 0.055, 0.045, mat, face=o, segs=1, bow=0)
    return at


def oval(k, at, x, z, rx, rz, mat, out, n=14):
    k.poly([at(x + math.cos(math.tau * i / n) * rx, z + math.sin(math.tau * i / n) * rz, out) for i in range(n)], mat, towards=at(0, 0, 1) - at(0, 0, 0))


def rug(k, x, y, rx, ry, mats):
    for i, m in enumerate(mats):
        f = 1 - i / len(mats)
        k.poly([(x + math.cos(math.tau * q / 20) * rx * f, y + math.sin(math.tau * q / 20) * ry * f, 0.028 + i * 0.006) for q in range(20)], m, towards=(0, 0, 1))


def chair(k, x, y, turn, mat, seat=None, big=1.0):
    """A plain wooden one. turn 0 looks at the window."""
    c, s = math.cos(turn), math.sin(turn)
    at = lambda a, b, z: (x + (a * c - b * s) * big, y + (a * s + b * c) * big, z * big)
    f = (s, -c, 0)
    for a in (-0.18, 0.18):
        k.beam(at(a, -0.18, 0), at(a, -0.18, 0.44), 0.05 * big, 0.05 * big, mat, face=f, segs=1)
        k.beam(at(a, 0.18, 0), at(a * 1.06, 0.24, 0.98), 0.05 * big, 0.05 * big, mat, face=f, segs=1)
    for i in range(3):
        k.beam(at(-0.23, -0.15 + i * 0.15, 0.45), at(0.23, -0.15 + i * 0.15, 0.45), 0.14 * big, 0.04 * big, seat or mat, face=(0, 0, 1), segs=1)
    for z in (0.66, 0.88):
        k.beam(at(-0.22, 0.21 + (z - 0.66) * 0.15, z), at(0.22, 0.21 + (z - 0.66) * 0.15, z), 0.12 * big, 0.03 * big, mat, face=f, segs=1)


def table(k, x, y, w, d, h, mat):
    for i in range(3):
        k.beam((x - w / 2, y + d * (i - 1) / 3, h), (x + w / 2, y + d * (i - 1) / 3, h), d / 3 - 0.01, 0.05, mat, face=(0, 0, 1), segs=1, bow=0.002)
    for a in (-1, 1):
        for b in (-1, 1):
            k.beam((x + a * (w / 2 - 0.07), y + b * (d / 2 - 0.06), 0), (x + a * (w / 2 - 0.07), y + b * (d / 2 - 0.06), h - 0.02), 0.07, 0.07, mat, face=IN, segs=1)


def plant(k, x, y, z, size, mat="coral", leaves=11):
    pot(k, x, y, z, size * 0.3, size * 0.42, mat, 1.1)
    for i in range(leaves):
        a = math.tau * i / leaves + k.r.uniform(-0.3, 0.3)
        up = k.r.uniform(0.35, 1.5)
        k.leaf((x, y, z + size * 0.42), (math.cos(a), math.sin(a), up), size * k.r.uniform(0.6, 1.1), 0.45, "leaf" if i % 4 else "moss")


def hang(k, x, y, size, drop):
    """A lamp in a jar on a string. The lamp-lit picture gets its light from here."""
    k.tube([(x, y, HIGH - 0.1), (x, y, HIGH - drop)], 0.012, "iron", sides=4, caps=False)
    k.jar((x, y, HIGH - drop), size)
    return (x, y, HIGH - drop - size * 2.0)


# --- The rooms ------------------------------------------------------------------------------------------------------------------------------
# Each is a function of two kits: what is along the walls, and what stands in the middle. It gives where the lamp is.

def kitchen(k, m):
    shell(k, "teal", "tan")
    k.tube([(-1.1, 2.15, 0.1), (-1.1, 2.15, 0.16), (-1.1, 2.15, 0.82), (-1.1, 2.15, 0.88)], [0.3, 0.34, 0.34, 0.38], "iron", sides=12)
    k.beam((-1.1, 1.80, 0.34), (-1.1, 1.80, 0.6), 0.26, 0.04, "glow", face=IN, segs=1, bow=0)
    k.tube([(-1.1, 2.25, 0.88), (-1.1, 2.25, HIGH)], 0.085, "iron", sides=8)
    pot(k, -1.02, 2.05, 0.88, 0.19, 0.2, "coral", 1.05)
    box(k, 0.55, 2.3, 0, 1.7, 0.5, 0.82, "cream", 2)
    k.beam((-0.33, 2.28, 0.85), (1.43, 2.28, 0.85), 0.56, 0.05, "tan", face=(0, 0, 1), segs=1, bow=0)
    for x, r, h, c in ((-0.1, 0.1, 0.24, "mustard"), (0.18, 0.08, 0.16, "red"), (1.15, 0.13, 0.2, "teal")):
        pot(k, x, 2.3, 0.88, r, h, c, 0.8)
    for i in range(4):
        k.tube([(0.62, 2.25, 0.88 + i * 0.035), (0.62, 2.25, 0.91 + i * 0.035)], [0.13, 0.17], "cream", sides=14, cap="cloth")
    shelf(k, -0.3, 1.4, DEEP - 0.02, 1.42, "pots", ["cream", "mustard", "coral", "green", "tan"])
    shelf(k, -0.3, 1.4, DEEP - 0.02, 1.82, "pots", ["cream", "teal", "red", "green"])
    for i in range(4):                                                # pans on the left wall
        y = 0.55 + i * 0.3
        k.tube([(-1.55, y, 1.5), (-1.50, y, 1.5)], 0.11 + 0.015 * i, "iron", sides=12)
        k.beam((-1.54, y, 1.58), (-1.54, y, 1.85), 0.035, 0.02, "iron", face=LEFT, segs=1, bow=0)
    table(m, 0.15, MID, 1.15, 0.6, 0.72, "brown")
    chair(m, -0.72, MID + 0.05, -1.45, "red")
    chair(m, 1.02, MID + 0.02, 1.5, "red")
    pot(m, 0.1, MID, 0.75, 0.1, 0.2, "cream", 0.7)
    for i in range(7):
        m.leaf((0.1, MID, 0.95), (math.cos(i * 0.9), math.sin(i * 0.9), 1.4), 0.24, 0.35)
    for x in (-0.2, 0.42):
        m.tube([(x, MID - 0.1, 0.75), (x, MID - 0.1, 0.84)], [0.04, 0.05], "cream", sides=9, cap="cork")
    return hang(m, 0.15, MID, 0.15, 0.42)


def bedroom(k, m):
    shell(k, "cream", "brown", "tan")
    for x in (-1.35, 0.55):                                           # the bed, along the back
        k.beam((x, 2.1, 0), (x, 2.1, 0.95 if x < 0 else 0.7), 0.9, 0.07, "brown", face=(1, 0, 0), segs=1, bow=0)
    box(k, -0.4, 2.1, 0.12, 1.85, 0.86, 0.3, "tan", 1)
    cols = ["coral", "mustard", "teal", "cream", "red", "green"]
    for i in range(7):                                                # patchwork
        for j in range(4):
            x, y = -0.75 + i * 0.185, 1.72 + j * 0.21
            k.beam((x, y, 0.56), (x + 0.18, y, 0.56), 0.205, 0.06, cols[(i * 2 + j * 3) % 6], face=(0, 0, 1), segs=1, bow=0, ends=0, taper=0)
        k.beam((-0.75 + i * 0.185, 1.63, 0.36), (-0.57 + i * 0.185, 1.63, 0.36), 0.38, 0.03, cols[(i * 5 + 1) % 6], face=IN, segs=1, bow=0, ends=0, taper=0)
    k.tube([(-1.08, 1.75, 0.62), (-1.08, 2.1, 0.66), (-1.08, 2.45, 0.62)], [0.1, 0.16, 0.1], "cloth", sides=8)
    box(k, 1.15, 2.3, 0, 0.62, 0.5, 0.95, "teal", 3)
    for z in (0.17, 0.48, 0.79):
        k.tube([(1.15, 2.05, z), (1.15, 2.0, z)], 0.03, "glow", sides=8)
    plant(k, 1.15, 2.3, 0.95, 0.42, "mustard")
    at = frame(k, -0.35, DEEP - 0.02, 1.62, 0.8, 0.5, "brown", "teal")
    oval(k, at, 0.0, -0.17, 0.38, 0.07, "teal_sh", 0.006)
    oval(k, at, 0.18, 0.1, 0.07, 0.07, "glow", 0.006)
    k.poly([at(-0.25, -0.13, 0.012), at(0.05, -0.13, 0.012), at(0.1, -0.06, 0.012), at(-0.3, -0.06, 0.012)], "red", towards=IN)
    k.poly([at(-0.1, -0.05, 0.012), at(0.07, -0.05, 0.012), at(-0.1, 0.17, 0.012)], "cream_dot", towards=IN)
    for i, c in enumerate(("coral", "cloth", "mustard")):             # coats on the right wall
        y = 0.6 + i * 0.34
        k.poly([(1.52, y - 0.05, 1.75), (1.52, y + 0.05, 1.75), (1.50, y + 0.15, 1.05), (1.50, y - 0.15, 1.05)], c, thick=0.05, towards=RIGHT)
    k.beam((1.57, 0.4, 1.77), (1.57, 1.5, 1.77), 0.1, 0.04, "tan", face=RIGHT, segs=1, bow=0)
    rug(k, 0.1, 1.0, 0.85, 0.5, ("red", "cream", "teal", "cream", "coral"))
    for x in (-0.08, 0.14):                                           # slippers, left neatly
        m.tube([(x, 0.95, 0.06), (x, 1.05, 0.08), (x, 1.14, 0.07)], [0.05, 0.065, 0.05], "coral", sides=8)
    table(m, -1.05, MID - 0.15, 0.5, 0.42, 0.55, "tan")
    m.tube([(-1.05, MID - 0.15, 0.58), (-1.05, MID - 0.15, 0.8)], [0.07, 0.05], "teal", sides=9)
    m.tube([(-1.05, MID - 0.15, 0.78), (-1.05, MID - 0.15, 1.0)], [0.2, 0.11], "glow", sides=12)
    return (-1.05, MID - 0.15, 0.92)


def nets(k, m):
    shell(k, "grey2", "grey", "grey2")
    for i in range(9):                                                # a net all over the back wall
        k.drape((-1.5 + i * 0.16, DEEP - 0.08, 2.15), (-0.6 + i * 0.22, DEEP - 0.1, 0.7), 0.06, 0.011)
        k.drape((-0.1 + i * 0.16, DEEP - 0.09, 2.15), (-1.45 + i * 0.16, DEEP - 0.1, 0.75), 0.06, 0.011)
    for x, z, r, c in ((-1.2, 1.75, 0.13, "red_dot"), (-0.62, 1.2, 0.11, "cream_dot"), (0.2, 1.68, 0.15, "glass"), (-0.2, 1.95, 0.1, "red_dot"), (0.75, 1.3, 0.12, "glow")):
        k.tube([(x, 2.45, z - r), (x, 2.45, z - r * 0.6), (x, 2.45, z), (x, 2.45, z + r * 0.6), (x, 2.45, z + r)], [r * 0.3, r * 0.8, r, r * 0.8, r * 0.3], c, sides=10)
    for x, y, c in ((-1.15, 2.1, "brown"), (-0.45, 2.25, "tan")):
        k.tube([(x, y, 0), (x, y, 0.36), (x, y, 0.72)], [0.26, 0.32, 0.26], c, sides=12, cap="ink")
        for z in (0.14, 0.58):
            k.tube([(x, y, z - 0.03), (x, y, z + 0.03)], 0.31, "iron", sides=12, caps=False)
    k.coil(V((1.05, 2.1, 0.05)), 0.33, 5, 0.045)
    for i, c in enumerate(("red", "teal", "mustard")):                # oars against the right wall
        y = 0.9 + i * 0.42
        k.tube([(1.28, y, 0.02), (1.5, y, 1.5)], 0.028, "tan", sides=6)
        k.beam((1.49, y, 1.45), (1.56, y, 2.05), 0.17, 0.03, c, face=RIGHT, segs=1)
    for i in range(3):
        k.coil(V((-1.38, 0.8 + i * 0.45, 0.04)), 0.14, 3, 0.03)
    box(m, -0.5, MID, 0, 0.5, 0.44, 0.42, "tan")
    m.tube([(0.5, MID, 0), (0.5, MID, 0.45)], [0.2, 0.17], "brown", sides=10)
    for i in range(6):                                                # the one being mended, in a heap over the box
        m.drape((-0.75 + i * 0.07, MID - 0.24, 0.05), (0.45 - i * 0.05, MID - 0.18, 0.5), 0.12 + 0.02 * i, 0.012)
    return hang(m, 0.2, MID, 0.17, 0.35)


def library(k, m):
    shell(k, "green", "brown")
    books = ["red", "teal", "mustard", "cream", "coral", "brown", "green", "grey2"]
    for x in (-1.56, -0.52, 0.52, 1.56):
        k.beam((x, 2.42, 0), (x, 2.42, 2.15), 0.3, 0.06, "brown", face=LEFT, segs=1, bow=0)
    for z in (0.12, 0.52, 0.92, 1.32, 1.72):
        for x in (-1.04, 0, 1.04):
            shelf(k, x - 0.48, x + 0.48, DEEP - 0.04, z, "books", books, 0.3)
    k.beam((-1.6, 2.42, 2.13), (1.6, 2.42, 2.13), 0.34, 0.06, "brown", face=(0, 0, 1), segs=1, bow=0)
    rug(k, 0.1, 1.15, 1.1, 0.65, ("mustard", "red", "mustard", "red", "teal"))
    for s, n in ((-1.3, 6), (1.25, 9)):                               # the ones that don't fit
        for i in range(n):
            k.beam((s - 0.15, 1.95 + k.r.uniform(-.03, .03), 0.05 + i * 0.065), (s + 0.15, 1.95, 0.05 + i * 0.065), 0.24, 0.055, k.r.choice(books), face=(0, 0, 1), segs=1, bow=0)
    y = MID + 0.05                                                    # an armchair, a good one
    box(m, -0.3, y, 0.1, 0.72, 0.6, 0.34, "coral", 1)
    m.beam((-0.3, y + 0.3, 0.3), (-0.3, y + 0.38, 1.12), 0.72, 0.14, "coral", face=IN, segs=1)
    for x in (-0.68, 0.08):
        m.beam((x, y - 0.3, 0.52), (x, y + 0.3, 0.52), 0.15, 0.3, "coral", face=(0, 0, 1), segs=1)
    m.tube([(0.6, y, 0), (0.6, y, 0.04)], 0.16, "iron", sides=12)
    m.tube([(0.6, y, 0), (0.6, y, 1.42)], 0.02, "iron", sides=6)
    m.tube([(0.6, y, 1.34), (0.6, y, 1.66)], [0.25, 0.13], "glow", sides=14)
    return (0.6, y, 1.48)


def bath(k, m):
    shell(k, "teal", "cream", "cream")
    at = frame(k, -0.7, DEEP - 0.02, 1.5, 0.5, 0.66, "mustard", "glass")
    k.poly([at(-0.18, -0.25, 0.005), at(-0.02, -0.25, 0.005), at(0.2, 0.27, 0.005), at(0.08, 0.27, 0.005)], "tin", towards=IN)
    box(k, -0.7, 2.32, 0, 0.72, 0.46, 0.78, "cream", 2)
    k.tube([(-0.7, 2.3, 0.78), (-0.7, 2.3, 0.9)], [0.16, 0.25], "cloth", sides=14, cap="glass")
    k.beam((0.25, DEEP - 0.07, 1.55), (1.45, DEEP - 0.07, 1.55), 0.05, 0.04, "tan", face=IN, segs=1)
    for x, w, c, l in ((0.5, 0.36, "coral", 0.75), (0.92, 0.3, "cream", 0.6), (1.28, 0.24, "mustard", 0.85)):
        k.poly([(x - w / 2, DEEP - 0.12, 1.57), (x + w / 2, DEEP - 0.12, 1.57), (x + w / 2, DEEP - 0.13, 1.57 - l), (x - w / 2, DEEP - 0.13, 1.57 - l)], c, thick=0.03, towards=IN)
    shelf(k, -1.45, -1.1, DEEP - 0.02, 1.2, "pots", ["mustard", "red", "cream"])
    for i in range(3):                                                # ducks up the left wall, flying
        y, z = 0.75 + i * 0.42, 1.35 + i * 0.17
        k.poly([(-1.55, y - 0.15, z), (-1.55, y, z - 0.07), (-1.55, y + 0.13, z + 0.02), (-1.55, y + 0.02, z + 0.15), (-1.55, y - 0.02, z + 0.04)], "mustard", thick=0.03, towards=LEFT)
    rug(k, 0.1, 0.55, 0.5, 0.26, ("coral", "cream"))
    c = [(math.cos(math.tau * i / 20), math.sin(math.tau * i / 20)) for i in range(20)]
    for z0, z1, a, b in ((0.1, 0.3, 0.72, 0.85), (0.3, 0.6, 0.85, 0.95)):    # a tin bath
        for i in range(20):
            p, q = c[i], c[(i + 1) % 20]
            f = (p[0], p[1], 0)
            m.poly([(0.1 + p[0] * 0.8 * a, MID + p[1] * 0.4 * a, z0), (0.1 + q[0] * 0.8 * a, MID + q[1] * 0.4 * a, z0), (0.1 + q[0] * 0.8 * b, MID + q[1] * 0.4 * b, z1), (0.1 + p[0] * 0.8 * b, MID + p[1] * 0.4 * b, z1)], "tin", towards=f)
    m.tube([(0.1 + x * 0.78, MID + y * 0.4, 0.61) for x, y in c + c[:1]], 0.03, "iron", sides=6, caps=False)
    m.poly([(0.1 + x * 0.76, MID + y * 0.38, 0.56) for x, y in c], "cloth", towards=(0, 0, 1))
    for i in range(16):                                               # more bubbles than anybody needs
        x, y, r = m.r.uniform(-0.5, 0.65), MID + m.r.uniform(-0.2, 0.2), m.r.uniform(0.06, 0.15)
        m.tube([(x, y, 0.55), (x, y, 0.57 + r * 0.6), (x, y, 0.57 + r * 1.2), (x, y, 0.57 + r * 1.55)], [r, r, r * 0.75, r * 0.25], "cream_dot", sides=9)
    for x in (-0.45, 0.65):
        m.beam((x, MID - 0.15, 0), (x, MID - 0.15, 0.16), 0.08, 0.08, "iron", face=IN, segs=1)
    return hang(m, -0.5, MID, 0.14, 0.4)


def plants(k, m):
    shell(k, "tan", "grey")
    for x, z, s, c in ((-1.25, 0, 0.95, "coral"), (-0.72, 0, 0.7, "teal"), (-0.15, 0, 1.0, "mustard"), (0.5, 0, 0.8, "coral"), (1.1, 0, 1.05, "red")):
        plant(k, x, 2.15, z, s, c, 16)
    for z in (1.15, 1.72):
        k.beam((-1.5, DEEP - 0.16, z), (1.5, DEEP - 0.16, z), 0.28, 0.045, "brown", face=(0, 0, 1), segs=1, bow=0.002)
        for i in range(7):
            plant(k, -1.3 + i * 0.43, DEEP - 0.17, z + 0.02, k.r.uniform(0.28, 0.46), k.r.choice(("coral", "cream", "teal", "mustard")), 9)
    for s in (-1, 1):
        k.vine([(s * 1.54, 0.5, 0.1), (s * 1.54, 0.9, 1.0), (s * 1.54, 1.3, 1.7), (s * 1.5, 1.9, 2.25)], 0.11, 0.2, (-s, 0, 0))
        plant(k, s * 1.3, 1.5, 0, 0.6, "cream", 12)
    for x, y, s in ((-0.85, 1.2, 0.42), (0.85, 1.05, 0.5)):           # hanging ones
        m.tube([(x, y, HIGH - 0.1), (x, y, 1.75)], 0.01, "rope", sides=4, caps=False)
        pot(m, x, y, 1.58, 0.14, 0.17, "coral", 1.1)
        for i in range(12):
            a = math.tau * i / 12
            m.leaf((x + math.cos(a) * 0.1, y + math.sin(a) * 0.1, 1.72), (math.cos(a), math.sin(a), m.r.uniform(-1.6, 0.5)), s * m.r.uniform(0.6, 1), 0.35)
    chair(m, 0.0, MID, 0.25, "teal")                                  # nobody has sat here for some time
    plant(m, 0.0, MID - 0.02, 0.47, 0.6, "mustard", 14)
    return hang(m, 0.3, MID, 0.14, 0.3)


def portraits(k, m):
    """Somebody is very fond of one fish."""
    shell(k, "red", "brown")

    def fish(x, z, w, h, mat, back, face=IN, y=DEEP - 0.02):
        at = frame(k, x, y, z, w, h, mat, back, face)
        s = min(w / 0.5, h / 0.36)
        oval(k, at, 0.03 * s, 0, 0.14 * s, 0.075 * s, "mustard", 0.006)
        k.poly([at(-0.09 * s, 0, 0.008), at(-0.19 * s, 0.07 * s, 0.008), at(-0.16 * s, 0, 0.008), at(-0.19 * s, -0.07 * s, 0.008)], "mustard", towards=face)
        oval(k, at, 0.1 * s, 0.02 * s, 0.022 * s, 0.022 * s, "cream_dot", 0.012, 8)
        oval(k, at, 0.104 * s, 0.02 * s, 0.01 * s, 0.01 * s, "ink", 0.016, 6)

    for x, z, w, h, c, b in ((0, 1.5, 1.0, 0.72, "mustard", "teal"), (-1.05, 1.72, 0.5, 0.38, "brown", "cream"), (-1.05, 1.2, 0.6, 0.42, "cream", "teal"),
                             (1.05, 1.75, 0.55, 0.4, "cream", "cream"), (1.05, 1.24, 0.5, 0.36, "brown", "teal"), (-0.4, 0.82, 0.42, 0.3, "cream", "cream"), (0.35, 0.84, 0.5, 0.36, "brown", "cream")):
        fish(x, z, w, h, c, b)
    for s in (-1, 1):
        for y, z, w, h in ((0.75, 1.45, 0.5, 0.38), (1.45, 1.6, 0.6, 0.44), (2.1, 1.35, 0.45, 0.34)):
            fish(s * (WIDE / 2 - 0.02), z, w, h, "cream" if y > 1 else "brown", "teal" if y < 2 else "cream", (-s, 0, 0), y)
    k.beam((-1.6, DEEP - 0.05, 0.5), (1.6, DEEP - 0.05, 0.5), 0.07, 0.05, "cream", face=IN, segs=1, bow=0)
    rug(k, 0, 1.3, 0.9, 0.55, ("teal", "cream", "teal"))
    m.tube([(0, MID + 0.1, 0), (0, MID + 0.1, 0.06), (0, MID + 0.1, 0.1), (0, MID + 0.1, 0.72)], [0.24, 0.24, 0.08, 0.07], "brown", sides=12)
    m.tube([(0, MID + 0.1, 0.72), (0, MID + 0.1, 0.77)], 0.3, "brown", sides=14)                      # and here he is
    m.tube([(0, MID + 0.1, 0.77), (0, MID + 0.1, 0.84), (0, MID + 0.1, 1.0), (0, MID + 0.1, 1.12), (0, MID + 0.1, 1.17)], [0.12, 0.21, 0.24, 0.19, 0.15], "glass", sides=14, cap="cloth")
    m.poly([(0.05 + math.cos(math.tau * i / 12) * 0.1, MID - 0.15, 0.98 + math.sin(math.tau * i / 12) * 0.055) for i in range(12)], "mustard", towards=IN)
    m.poly([(-0.03, MID - 0.15, 0.98), (-0.12, MID - 0.15, 1.04), (-0.1, MID - 0.15, 0.98), (-0.12, MID - 0.15, 0.92)], "mustard", towards=IN)
    m.poly([(0.1 + math.cos(math.tau * i / 8) * 0.016, MID - 0.155, 1.0 + math.sin(math.tau * i / 8) * 0.016) for i in range(8)], "ink", towards=IN)
    return hang(m, 0, MID, 0.13, 0.3)


def clocks(k, m):
    """Nobody in here agrees what time it is, and there is one chair, which looks at the window."""
    shell(k, "mustard", "brown", "brown")

    def clock(x, y, z, r, mat, face, t):
        o = V(face)
        s = V((0, 0, 1)).cross(o).normalized()
        at = lambda a, b, out=0.0: V((x, y, z)) + s * a + V((0, 0, b)) + o * out
        k.tube([at(0, 0, 0.0), at(0, 0, 0.07)], r * 1.14, mat, sides=18)
        oval(k, at, 0, 0, r * 0.94, r * 0.94, "cream_dot", 0.075, 18)
        for l, w, a in ((0.55, 0.11, t / 12), (0.82, 0.07, t % 1)):
            d = V((0, 0, 0)) + s * math.sin(math.tau * a) + V((0, 0, math.cos(math.tau * a)))
            k.beam(at(0, 0, 0.085), at(0, 0, 0.085) + d * r * l, r * w, 0.01, "ink", face=face, segs=1, bow=0, ends=0)

    for i, (x, z, r, c) in enumerate(((-1.25, 1.95, 0.2, "red"), (-0.75, 1.6, 0.26, "teal"), (-0.2, 1.95, 0.17, "brown"), (0.25, 1.5, 0.3, "brown"), (0.85, 1.9, 0.22, "teal"), (1.3, 1.5, 0.19, "red"),
                                      (-1.3, 1.3, 0.16, "cream"), (-0.35, 1.18, 0.16, "coral"), (0.8, 1.2, 0.17, "cream"))):
        clock(x, DEEP - 0.03, z, r, c, IN, 1.3 + i * 2.37)
    for s in (-1, 1):
        for i, (y, z, r) in enumerate(((0.7, 1.7, 0.2), (1.25, 1.4, 0.24), (1.8, 1.8, 0.2))):
            clock(s * (WIDE / 2 - 0.03), y, z, r, ("teal", "coral", "brown")[i], (-s, 0, 0), 4.1 + i * 3.3 + s)
    for x, c in ((-1.2, "brown"), (1.2, "red")):                       # two tall ones, not speaking
        box(k, x, 2.35, 0, 0.42, 0.34, 1.0, c, 1)
    rug(k, 0, 1.2, 0.6, 0.4, ("red", "brown"))
    chair(m, 0, MID + 0.05, 0, "cream", "red", 1.1)
    return hang(m, -0.62, MID, 0.13, 0.5)


ROOMS = {f.__name__: f for f in (kitchen, bedroom, nets, library, bath, plants, portraits, clocks)}


# --- Painting them ----------------------------------------------------------------------------------------------------------------------------

def paint(image, glowing):
    """The kit's one picture on everything. `glow` swatches shine when the lamp is on."""
    mat = bpy.data.materials.new("kit")
    mat.use_nodes = True
    n, l = mat.node_tree.nodes, mat.node_tree.links
    shade = n["Principled BSDF"]
    shade.inputs["Roughness"].default_value = 1.0
    shade.inputs["Specular IOR Level"].default_value = 0.0
    tex = n.new("ShaderNodeTexImage")
    tex.image = image
    l.new(tex.outputs["Color"], shade.inputs["Base Color"])
    uv, cut = n.new("ShaderNodeUVMap"), n.new("ShaderNodeSeparateXYZ")
    l.new(uv.outputs["UV"], cut.inputs[0])
    low, left = n.new("ShaderNodeMath"), n.new("ShaderNodeMath")
    low.operation = left.operation = "LESS_THAN"
    low.inputs[1].default_value = 1 - (atlas.ROWS["swatch"][0]) / atlas.H
    left.inputs[1].default_value = 128 / atlas.W
    l.new(cut.outputs["Y"], low.inputs[0])
    l.new(cut.outputs["X"], left.inputs[0])
    both = n.new("ShaderNodeMath")
    both.operation = "MULTIPLY"
    l.new(low.outputs[0], both.inputs[0])
    l.new(left.outputs[0], both.inputs[1])
    much = n.new("ShaderNodeMath")
    much.operation = "MULTIPLY"
    much.inputs[1].default_value = glowing
    l.new(both.outputs[0], much.inputs[0])
    l.new(tex.outputs["Color"], shade.inputs["Emission Color"])
    l.new(much.outputs[0], shade.inputs["Emission Strength"])
    # the light sits inside its jar: what shines lets it out
    path, out_, clear, mix = n.new("ShaderNodeLightPath"), n.new("ShaderNodeMath"), n.new("ShaderNodeBsdfTransparent"), n.new("ShaderNodeMixShader")
    out_.operation = "MULTIPLY"
    l.new(both.outputs[0], out_.inputs[0])
    l.new(path.outputs["Is Shadow Ray"], out_.inputs[1])
    l.new(out_.outputs[0], mix.inputs[0])
    l.new(shade.outputs[0], mix.inputs[1])
    l.new(clear.outputs[0], mix.inputs[2])
    l.new(mix.outputs[0], n["Material Output"].inputs["Surface"])
    return mat


def ink():
    """The line: a twin a little fatter, seen only from its inside."""
    mat = bpy.data.materials.new("ink")
    mat.use_nodes = True
    n, l = mat.node_tree.nodes, mat.node_tree.links
    n.clear()
    out, mix, geo = n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeMixShader"), n.new("ShaderNodeNewGeometry")
    dark, clear = n.new("ShaderNodeBsdfDiffuse"), n.new("ShaderNodeBsdfTransparent")
    dark.inputs["Color"].default_value = (0.06, 0.022, 0.014, 1)
    l.new(geo.outputs["Backfacing"], mix.inputs[0])
    l.new(clear.outputs[0], mix.inputs[1])
    l.new(dark.outputs[0], mix.inputs[2])
    l.new(mix.outputs[0], out.inputs["Surface"])
    return mat


def stand(kit, name, image, glowing):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in kit.verts], [], kit.faces)
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", [c for face in kit.uvs for uv in face for c in uv])
    mesh.materials.append(paint(image, glowing))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    fat = bpy.data.meshes.new(name + "_ink")
    fat.from_pydata([tuple(v) for v in kit.verts], [], [f for i, f in enumerate(kit.faces) if i not in kit.bare])
    fat.update()
    grown = [v.co + v.normal * 0.009 for v in fat.vertices]
    for v, g in zip(fat.vertices, grown):
        v.co = g
    fat.materials.append(ink())
    line = bpy.data.objects.new(name + "_ink", fat)
    line.visible_shadow = line.visible_diffuse = False
    bpy.context.scene.collection.objects.link(line)
    return [obj, line]


def lamp(kind, name, energy, colour, at=(0, 0, 0), to=None, size=0.1):
    d = bpy.data.lights.new(name, kind)
    d.energy, d.color = energy, colour
    if kind == "AREA":
        d.shape, d.size, d.size_y = "RECTANGLE", 0.8, 0.7
    elif kind == "POINT":
        d.shadow_soft_size = size
    elif kind == "SUN":
        d.angle = 0.03
    o = bpy.data.objects.new(name, d)
    o.location = at
    if to is not None:
        o.rotation_euler = (V(to) - V(at)).to_track_quat("-Z", "Y").to_euler()
    o.visible_camera = False
    bpy.context.scene.collection.objects.link(o)


def front():
    """The window's own wall, which the painter looks through: only the daylight minds it."""
    w, t = 0.40, 0.35
    holes = [(-9, -w, -9, 9), (w, 9, -9, 9), (-w, w, -9, SILL - t), (-w, w, SILL + t, 9), (-0.03, 0.03, SILL - t, SILL + t), (-w, w, SILL - 0.03, SILL + 0.03)]
    verts, faces = [], []
    for a, b, c, d in holes:
        faces.append(tuple(range(len(verts), len(verts) + 4)))
        verts += [(a, -0.03, c), (b, -0.03, c), (b, -0.03, d), (a, -0.03, d)]
    mesh = bpy.data.meshes.new("front")
    mesh.from_pydata(verts, [], faces)
    mat = bpy.data.materials.new("front")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.5, 0.42, 0.33, 1)
    mesh.materials.append(mat)
    o = bpy.data.objects.new("front", mesh)
    o.visible_camera = False
    bpy.context.scene.collection.objects.link(o)


def shoot(path, size, samples, clear=False, depth=False):
    s = bpy.context.scene
    s.render.resolution_x, s.render.resolution_y = size
    s.render.film_transparent = clear
    s.cycles.samples = samples
    s.render.image_settings.file_format = "OPEN_EXR" if depth else "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)


def build(name, light, glow):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device, s.cycles.use_denoising, s.cycles.max_bounces = "CPU", True, 5
    s.cycles.sample_clamp_indirect = 2.0
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("w")
    s.world.use_nodes = True
    image = bpy.data.images.load(glow["picture"])
    seed = 400 + list(ROOMS).index(name)
    k, m = Kit(seed, 0.9), Kit(seed + 50, 0.9)
    at = ROOMS[name](k, m)
    walls = stand(k, "walls", image, {"day": 0.05, "dusk": 1.1, "lamp": 2.2}[light])
    things = stand(m, "things", image, {"day": 0.05, "dusk": 1.1, "lamp": 2.2}[light])
    front()
    air = s.world.node_tree.nodes["Background"]
    if light == "day":
        air.inputs[0].default_value, air.inputs[1].default_value = (0.75, 0.87, 1.0, 1), 0.34
        lamp("AREA", "sky", 62, (0.82, 0.92, 1.0), (0, -0.12, SILL), (0, 2, SILL - 0.4))
        lamp("SUN", "sun", 5.5, (1.0, 0.86, 0.62), (1.7, -1.5, 3.1), (0, 0.5, 0))
    elif light == "dusk":
        air.inputs[0].default_value, air.inputs[1].default_value = (0.62, 0.45, 0.72, 1), 0.2
        lamp("AREA", "sky", 16, (1.0, 0.66, 0.5), (0, -0.12, SILL), (0, 2, SILL))
        lamp("SUN", "sun", 7.0, (1.0, 0.42, 0.14), (1.5, -3, 2.0), (0, 0, SILL - 0.1))
        lamp("POINT", "lamp", 15, (1.0, 0.60, 0.25), at)
    else:
        air.inputs[0].default_value, air.inputs[1].default_value = (0.25, 0.32, 0.6, 1), 0.10
        lamp("AREA", "fill", 9, (1.0, 0.70, 0.42), (0, -0.12, SILL + 0.2), (0, 2, SILL - 0.3))   # or what stands before the lamp is black
        lamp("POINT", "lamp", 24 if name == "bedroom" else 62, (1.0, 0.62, 0.28), at)
    eye = bpy.data.cameras.new("eye")
    eye.sensor_fit = "HORIZONTAL"
    eye.angle = 2 * math.atan(WIDE / 2 / EYE)
    cam = bpy.data.objects.new("eye", eye)
    cam.location, cam.rotation_euler = (0, -EYE, HIGH / 2), (math.pi / 2, 0, 0)
    s.collection.objects.link(cam)
    s.camera = cam
    return walls, things


def depth_of(name, tmp, glow):
    """How far in, 0 at the window's wall and 1 at the back: only what is along the walls."""
    walls, things = build(name, "day", glow)
    for o in things + walls[1:]:
        o.hide_render = True
    s = bpy.context.scene
    far = bpy.data.materials.new("far")
    far.use_nodes = True
    n, l = far.node_tree.nodes, far.node_tree.links
    n.clear()
    geo, cut, out, shine = n.new("ShaderNodeNewGeometry"), n.new("ShaderNodeSeparateXYZ"), n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeEmission")
    l.new(geo.outputs["Position"], cut.inputs[0])
    l.new(cut.outputs["Y"], shine.inputs["Color"])
    l.new(shine.outputs[0], out.inputs["Surface"])
    walls[0].data.materials[0] = far
    s.cycles.use_denoising, s.cycles.max_bounces, s.cycles.pixel_filter_type = False, 0, "BOX"
    s.cycles.filter_width = 0.01
    s.world.node_tree.nodes["Background"].inputs[0].default_value = (DEEP, DEEP, DEEP, 1)     # a chink between two boards
    s.world.node_tree.nodes["Background"].inputs[1].default_value = 1
    path = os.path.join(tmp, "depth.exr")
    shoot(path, (ROOM[0] // 2, ROOM[1] // 2), 1, depth=True)
    img = bpy.data.images.load(path)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(ROOM[1] // 2, ROOM[0] // 2, -1)[::-1, :, 0]
    return Image.fromarray((np.clip(a / DEEP, 0, 1) * 255 + 0.5).astype(np.uint8))


def spread(img):
    """Gives the clear parts their nearest neighbours' colour, so that no dark rim comes in from them."""
    a = np.asarray(img).astype(np.float32)
    rgb, cover = a[..., :3] * (a[..., 3:] / 255), a[..., 3:] / 255
    out, have = np.where(cover > 0.02, rgb / np.maximum(cover, 1e-3), 0), (cover > 0.02).astype(np.float32)
    for _ in range(12):
        s = sum(np.roll(out * have, d, x) for d in (-1, 1) for x in (0, 1))
        c = sum(np.roll(have, d, x) for d in (-1, 1) for x in (0, 1))
        new = (have < 0.5) & (c > 0)
        out, have = np.where(new, s / np.maximum(c, 1), out), np.maximum(have, new)
    return Image.fromarray(np.dstack([np.clip(out, 0, 255), a[..., 3]]).astype(np.uint8), "RGBA")


def main():
    args = sys.argv[1:]
    opt = dict(a[2:].split("=", 1) for a in args if a.startswith("--"))
    names = [a for a in args if not a.startswith("--")] or list(ROOMS)
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.abspath(opt.get("out", os.path.join(here, "../../assets/houses/windows")))
    tmp = opt.get("tmp", "/tmp/window_rooms")
    samples = int(opt.get("samples", 24))
    if "quick" in opt:                                                # a look at them, a third of the size, for --sheet
        global ROOM, THING
        ROOM, THING, tmp = (256, 192), (256, 192), tmp + "_quick"
    os.makedirs(out, exist_ok=True)
    os.makedirs(tmp, exist_ok=True)
    glow = {"picture": atlas.paint(os.path.join(tmp, "kit.png"))}
    for name in [] if "pack" in opt else names:                       # --pack=1: only put together what is painted already
        depth_of(name, tmp, glow).save(os.path.join(tmp, f"{name}_depth.png"))
        for light in opt.get("lights", ",".join(LIGHTS)).split(","):
            walls, things = build(name, light, glow)
            for o in things:
                o.visible_camera = False
            shoot(os.path.join(tmp, f"{name}_{light}.png"), ROOM, samples)
            for o in things:
                o.visible_camera = True
            for o in walls:
                o.visible_camera = False
            bpy.context.scene.world.cycles_visibility.camera = False
            shoot(os.path.join(tmp, f"{name}_{light}_things.png"), THING, samples, clear=True)
        print("ROOM", name, flush=True)
    if opt.get("sheet"):
        sheet = Image.new("RGB", (3 * 320, 240 * len(names)))
        for i, name in enumerate(names):
            for j, light in enumerate(LIGHTS):
                a = Image.open(os.path.join(tmp, f"{name}_{light}.png")).convert("RGB")
                b = Image.open(os.path.join(tmp, f"{name}_{light}_things.png")).resize(ROOM)
                a.paste(b, (0, 0), b)
                sheet.paste(a.resize((320, 240), Image.LANCZOS), (j * 320, i * 240))
        sheet.save(opt["sheet"], quality=88)
    if not all(os.path.exists(os.path.join(tmp, f"{r}_{x}_things.png")) for r in ROOMS for x in LIGHTS):
        return print("Not every room has been painted yet: no pictures written for the game")
    n = len(ROOMS)
    big, small, far = Image.new("RGB", (ROOM[0] * 3, ROOM[1] * n)), Image.new("RGBA", (THING[0] * 3, THING[1] * n)), Image.new("L", (ROOM[0] // 2, ROOM[1] // 2 * n))
    for i, name in enumerate(ROOMS):
        far.paste(Image.open(os.path.join(tmp, f"{name}_depth.png")), (0, ROOM[1] // 2 * i))
        for j, light in enumerate(LIGHTS):
            big.paste(Image.open(os.path.join(tmp, f"{name}_{light}.png")).convert("RGB"), (ROOM[0] * j, ROOM[1] * i))
            small.paste(spread(Image.open(os.path.join(tmp, f"{name}_{light}_things.png")).convert("RGBA")), (THING[0] * j, THING[1] * i))
    big.save(os.path.join(out, "rooms.webp"), quality=90, method=6)
    small.save(os.path.join(out, "things.webp"), quality=90, method=6, exact=True)
    far.save(os.path.join(out, "depth.png"), optimize=True)


if __name__ == "__main__":
    main()
