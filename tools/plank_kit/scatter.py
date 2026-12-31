"""What grows wild on a Tidesend town's bare ground (docs/recipes/town-scatter.md). scripts/towns/town_scatter.gd strews it about by the
hundred, so each is a few hundred triangles at most. The rocks beside them are made in the game. Metres, z up, fronts face -y."""
import math
from mathutils import Vector
from kit import Kit
from waterside import pad

V = Vector


def bush(seed=1, crook=1.0):
    """A low round shrub: three cushions of leaves, leaning together. About 1.7 m across."""
    k = Kit(seed, crook, {})
    a0 = k.r.uniform(0, math.tau)
    for i, (r, wide, tall) in enumerate(((0.0, 0.62, 0.62), (0.52, 0.48, 0.42), (0.58, 0.36, 0.3))):
        a = a0 + i * 2.3
        pad(k, (math.cos(a) * r, math.sin(a) * r, 0.36 - 0.1 * i), wide, tall, 7)
    return k


def gorse(seed=3, crook=1.0):
    """A taller one, thin and spiky, with yellow flowers at the tips."""
    k = Kit(seed, crook, {})
    for i in range(5):
        a = math.tau * (i + k.r.uniform(-0.25, 0.25)) / 5
        out = k.r.uniform(0.3, 0.62)
        tip = V((math.cos(a) * out, math.sin(a) * out, k.r.uniform(0.7, 1.15)))
        k.tube([tip * 0.08, tip * 0.55 + V((0, 0, 0.12)), tip], [0.045, 0.03, 0.012], "brown", sides=3, caps=False)
        for j in range(9):
            q = tip * (0.3 + 0.75 * j / 9) + V((k.j(0.06), k.j(0.06), 0.06))
            b = a + j * 2.4
            k.leaf(q, (math.cos(b), math.sin(b), 0.9), k.r.uniform(0.26, 0.4), 0.34, "moss" if j % 3 == 0 else "leaf")
        for j in range(4):
            k.blossom(tip + V((k.j(0.13), k.j(0.13), 0.02 + 0.07 * j)), 0.055, "glow")
    return k


def scrub(seed=5, crook=1.0):
    """What is left of a shrub after a dry year: a fan of bare twigs in a tuft of grass."""
    k = Kit(seed, crook, {})
    for i in range(7):
        a = math.tau * (i + k.r.uniform(-0.3, 0.3)) / 7
        out, up = k.r.uniform(0.25, 0.55), k.r.uniform(0.35, 0.75)
        tip = V((math.cos(a) * out, math.sin(a) * out, up))
        k.tube([(0, 0, -0.05), tip * 0.6, tip], [0.03, 0.02, 0.006], "tan", sides=3, caps=False)
        side = V((-math.sin(a), math.cos(a), 0.8)) * 0.18
        k.tube([tip * 0.55, tip * 0.6 + side], [0.014, 0.005], "tan", sides=3, caps=False)
    k.tuft((0.05, 0, 0), 0.42, 6)
    return k


SCATTER = {f.__name__: f for f in (bush, gorse, scrub)}
SCATTER["bush_2"] = lambda: bush(seed=9)
