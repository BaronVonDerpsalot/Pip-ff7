"""What stands along a road between two Tidesend districts (docs/recipes/road-dressing.md): what grows in the shade, what people dropped when
they ran, and the toll nobody pays. scripts/towns/road_dressing.gd puts them out. Metres, z up, fronts face -y."""
import math
from mathutils import Vector
from kit import Kit
from tad import ring_line
from waterside import pad, hang

V = Vector
UP = V((0, 0, 1))


def fern(seed=1, crook=1.0):
    """A shuttlecock of fronds, by the hundred: each a folded strip that arches over and comes to a point."""
    k = Kit(seed, crook, {})
    n = 8
    for i in range(n):
        a = math.tau * (i + k.r.uniform(-0.3, 0.3)) / n
        out, side = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        long, tall, u = k.r.uniform(0.55, 0.85), k.r.uniform(0.42, 0.68), k.r.uniform(0, 0.8)
        at = [(0.0, 0.0, 0.03), (0.35, 0.75, 0.15), (0.72, 1.0, 0.12), (1.0, 0.78, 0.0)]
        base = k.mark()
        for f, z, w in at:
            p = out * long * f + UP * tall * z
            k.verts += [p - side * w - UP * w * 0.35, p, p + side * w - UP * w * 0.35]
        for j in range(3):
            for h in (0, 1):
                b = base + j * 3 + h
                m = "leaf" if i % 3 else "moss"
                uv = [k.uv(m, u + 0.05 * j, 0.15 + 0.35 * h), k.uv(m, u + 0.05 * j, 0.5 + 0.35 * h), k.uv(m, u + 0.05 * (j + 1), 0.5 + 0.35 * h), k.uv(m, u + 0.05 * (j + 1), 0.15 + 0.35 * h)]
                k.bare |= {len(k.faces), len(k.faces) + 1}
                k.quad((b, b + 1, b + 4, b + 3), uv)
                k.quad((b + 1, b, b + 3, b + 4), [uv[1], uv[0], uv[3], uv[2]])
    return k


def toadstools(seed=2, crook=1.0):
    """A family of them, leaning on each other."""
    k = Kit(seed, crook, {})
    for i in range(6):
        a, r = i * 2.4 + seed, 0.07 + 0.075 * i
        p = V((math.cos(a) * r, math.sin(a) * r, 0))
        tall, wide = k.r.uniform(0.16, 0.42), k.r.uniform(0.10, 0.19)
        top = p + V((k.j(0.08), k.j(0.08), tall))
        k.tube([p - UP * 0.1, p.lerp(top, 0.6), top], [0.035, 0.028, 0.03], "cream", sides=5, caps=False)
        k.tube([top - UP * 0.03, top, top + UP * wide * 0.45, top + UP * wide * 0.72], [wide * 0.75, wide, wide * 0.68, 0.02], ["coral", "mustard", "coral"][i % 3], sides=8, cap="cream_dot")
    return k


def wildflowers(seed=11, crook=1.0):
    """A knot of them on long stalks, for a sunny bank."""
    k = Kit(seed, crook, {})
    for i in range(7):
        a, r = math.tau * i / 7 + k.r.uniform(-0.3, 0.3), k.r.uniform(0.08, 0.34)
        p = V((math.cos(a) * r, math.sin(a) * r, 0))
        top = p * 1.35 + UP * k.r.uniform(0.38, 0.68)
        k.tube([p, top], [0.012, 0.009], "leaf", sides=3, caps=False)
        k.leaf(p, p + UP * 0.5, 0.3, 0.3)
        for j in range(5):
            b = math.tau * j / 5 + a
            q = top + V((math.cos(b), math.sin(b), 0.25)) * 0.085
            k.poly([top, top + V((math.cos(b - 0.5), math.sin(b - 0.5), 0.5)) * 0.07, q + V((math.cos(b), math.sin(b), 0)) * 0.03, top + V((math.cos(b + 0.5), math.sin(b + 0.5), 0.5)) * 0.07], ["cream_dot", "cream_dot", "coral"][i % 3], towards=UP)
        k.blossom(top + UP * 0.01, 0.03, "glow")
    return k


def fallen_log(seed=3, crook=1.0):
    """A trunk that came down years ago, hollow at one end, with moss along its back and things growing out of it."""
    k = Kit(seed, crook, {})
    pts = [V((-2.5, 0.1, 0.36)), V((-0.9, -0.05, 0.40)), V((0.8, 0.08, 0.38)), V((2.3, -0.08, 0.30))]
    k.tube(pts, [0.50, 0.45, 0.41, 0.34], "brown", sides=9, cap="dark")
    k.tube([(-2.56, 0.1, 0.36), (-2.5, 0.1, 0.36)], [0.50, 0.50], "tan", sides=9, cap="tan")
    k.tube([(-2.59, 0.1, 0.35), (-2.57, 0.1, 0.35)], 0.33, "dark", sides=8)
    k.tube([(1.2, 0.0, 0.55), (1.5, 0.35, 1.0), (1.75, 0.45, 1.3)], [0.15, 0.10, 0.04], "brown", sides=5)
    k.tube([(-0.3, 0.1, 0.6), (-0.5, -0.45, 0.95)], [0.13, 0.08], "brown", sides=5)
    for x in (-1.7, -0.7, 0.35, 1.45):
        pad(k, (x, k.j(0.08), 0.72), k.r.uniform(0.42, 0.62), 0.17, 7, "moss")
    for i in range(5):                                               # a stair of brackets up its side
        k.tube([(-1.3 + i * 0.24, -0.40, 0.28 + 0.09 * (i % 3)), (-1.3 + i * 0.24, -0.40, 0.33 + 0.09 * (i % 3))], [0.13, 0.08], "mustard", sides=7, cap="cream_dot")
    for x in (-2.2, -1.1, 0.4, 1.6, 2.2):
        k.tuft((x, -0.44, 0), 0.45, 5)
    return k


def boulder(seed=4, crook=1.0):
    """One big stone and a small one, mossed over the top."""
    k = Kit(seed, crook, {})
    for c, r, tall in ((V((0, 0, 0)), 0.85, 0.95), (V((0.95, -0.35, 0)), 0.42, 0.42)):
        rings, n, base = [(-0.35, 0.95), (0.25, 1.04), (0.72, 0.78), (0.98, 0.36)], 7, k.mark()
        lump = [k.r.uniform(0.82, 1.15) for _ in range(n)]
        for z, w in rings:
            for i in range(n):
                a = math.tau * i / n + z * 0.35
                k.verts.append(c + V((math.cos(a) * r * w * lump[i], math.sin(a) * r * w * lump[i] * 0.8, tall * (z + k.r.uniform(-0.05, 0.05)))))
        for j in range(3):
            for i in range(n):
                a, b, m = base + j * n, base + (j + 1) * n, (i + 1) % n
                mat = "moss" if j == 2 else "grey2_sh" if j == 0 else "grey2"
                u, v = 0.1 * i, 0.3
                k.quad((a + i, a + m, b + m, b + i), [k.uv(mat, u, v), k.uv(mat, u + 0.06, v), k.uv(mat, u + 0.06, v + 0.3), k.uv(mat, u, v + 0.3)])
        k.quad([base + 3 * n + i for i in range(n)], [k.uv("moss", 0.3 + 0.03 * i, 0.4) for i in range(n)])
    for i in range(5):
        a = math.tau * i / 5
        k.tuft((math.cos(a) * 0.9, math.sin(a) * 0.72, 0), 0.4, 4)
    return k


def cart_wreck(seed=5, crook=1.0):
    """A handcart that went over when whoever pulled it let go: on its side, a wheel in the air and its load down the bank."""
    k = Kit(seed, crook, {})
    k.start = k.mark()
    for i in range(6):                                               # the bed
        k.beam((-1.05, -0.5 + i * 0.2, 0.55), (1.05, -0.5 + i * 0.2, 0.55 + k.j(0.02)), 0.185, 0.06, "tan" if i % 3 else "grey", face=UP, segs=1)
    for y in (-0.62, 0.62):
        for j in range(2):
            k.beam((-1.1, y, 0.68 + 0.2 * j), (1.1, y, 0.68 + 0.2 * j + k.j(0.05)), 0.18, 0.05, "teal", face=(0, 1, 0), segs=1)
    for j in range(2):
        k.beam((-1.1, -0.6, 0.68 + 0.2 * j), (-1.1, 0.6, 0.68 + 0.2 * j), 0.18, 0.05, "teal", face=(1, 0, 0), segs=1)
    for y in (-0.4, 0.4):
        k.beam((0.9, y, 0.5), (2.3, y * 0.85, 0.42 + k.j(0.08)), 0.1, 0.08, "brown", face=UP, segs=2)
    for y in (-0.8, 0.8):
        wheel(k, V((-0.15, y, 0.5)), V((1, 0, 0)), UP, 0.5)
    k.tube([(-0.15, -0.8, 0.5), (-0.15, 0.8, 0.5)], 0.05, "iron", sides=6)
    a = math.radians(104)                                            # over it goes
    k.bend(k.start, lambda p: V((p.x, p.y * math.cos(a) + (p.z - 0.5) * math.sin(a), 0.74 - p.y * math.sin(a) + (p.z - 0.5) * math.cos(a) + 0.08 * p.x)))
    for i, (x, y) in enumerate(((0.3, 1.35), (0.95, 1.7), (-0.6, 1.6), (1.6, 1.25), (0.1, 2.15), (-1.2, 2.0), (0.75, 2.4))):   # turnips
        q = V((x, -y, 0.11))
        k.tube([q - UP * 0.1, q, q + UP * 0.1], [0.05, 0.15, 0.05], ["coral", "cream", "coral"][i % 3], sides=7)
        k.tuft(q + UP * 0.08, 0.2, 3)
    for x in (-1.0, 0.0, 1.0):
        k.tuft((x, 0.5, 0), 0.5, 5)
    return k


def wheel(k, c, across, up, r):
    k.tube(ring_line(c, across, up, r, 12), 0.055, "brown", sides=5, caps=False)
    for i in range(6):
        a = math.tau * i / 6 + 0.2
        k.tube([c, c + (across * math.cos(a) + up * math.sin(a)) * r], 0.028, "tan", sides=4, caps=False)


def cart_wheel(seed=6, crook=1.0):
    """The one that got away, lying in the grass."""
    k = Kit(seed, crook, {})
    wheel(k, V((0, 0, 0.16)), V((1, 0, 0.12)), V((0, 1, 0.1)), 0.5)
    k.tuft((0.3, 0.2, 0), 0.5, 6)
    k.tuft((-0.4, -0.1, 0), 0.4, 5)
    return k


def scarecrow(seed=7, crook=1.0):
    """Put out to keep the murk off: an oilskin on a cross, a bucket for a head, and a brave face painted on it."""
    k = Kit(seed, crook, {})
    k.tube([(0, 0, -0.4), (0.04, 0, 1.1), (0, 0, 1.9)], [0.07, 0.06, 0.05], "brown", sides=5)
    k.tube([(-0.78, 0, 1.38), (0, 0, 1.45), (0.80, 0, 1.58)], 0.045, "brown", sides=5)
    k.tube([(0, 0, 0.62), (0, 0, 1.1), (0, 0, 1.52), (0, 0, 1.62)], [0.42, 0.33, 0.28, 0.12], "mustard", sides=8)
    for s in (-1, 1):
        z = 1.45 + 0.09 * s
        k.tube([(s * 0.18, 0, 1.46), (s * 0.45, 0, z - 0.02), (s * 0.66, 0, z)], [0.15, 0.13, 0.15], "mustard", sides=6)
        for j in range(3):                                           # straw for fingers
            k.tube([(s * 0.64, 0, z), (s * (0.84 + 0.04 * j), -0.07 + 0.07 * j, z - 0.12 + 0.06 * j)], [0.02, 0.008], "tan", sides=3, caps=False)
    k.tube([(0, 0, 1.68), (0, 0, 1.70), (0, 0, 2.10)], [0.20, 0.21, 0.26], "tealtin", sides=9)
    k.tube(ring_line(V((0, 0, 1.92)), V((1, 0, 0)), V((0, 0, 1)), 0.30, 10)[:6], 0.014, "iron", sides=4)
    for s in (-1, 1):
        k.tube([(s * 0.09, -0.25, 1.96), (s * 0.09, -0.215, 1.96)], [0.045, 0.045], "cream_dot", sides=7)
        k.tube([(s * 0.085, -0.262, 1.955), (s * 0.085, -0.25, 1.955)], 0.02, "ink", sides=5)
        k.beam((s * 0.03, -0.24, 2.02), (s * 0.15, -0.235, 2.055), 0.025, 0.02, "ink", segs=1)   # cross about it
    for i in range(4):
        k.beam((-0.09 + i * 0.045, -0.225, 1.80 + 0.02 * (i % 2)), (-0.045 + i * 0.045, -0.225, 1.80 + 0.02 * ((i + 1) % 2)), 0.02, 0.02, "ink", segs=1)
    k.tube([(0.30, -0.02, 0.0), (0.30, -0.02, 0.05)], 0.001, "iron", sides=3)
    for x in (-0.25, 0.2):
        k.tuft((x, -0.08, 0), 0.4, 5)
    return k


def toll_bar(seed=8, crook=1.0):
    """The arm of an old toll, stuck up in the air: striped, on a post with a stone to weigh it. The arm leans over +x."""
    k = Kit(seed, crook, {})
    k.beam((0, 0, -0.5), (0.02, 0, 1.25), 0.26, 0.24, "brown", segs=1)
    k.tube([(0, -0.24, 1.05), (0, 0.24, 1.05)], 0.07, "iron", sides=7)
    way = V((math.cos(math.radians(62)), 0, math.sin(math.radians(62))))
    c = V((0, -0.2, 1.05))
    for i in range(6):
        k.beam(c + way * (i * 0.78 - 0.1), c + way * (i * 0.78 + 0.68), 0.17 - 0.008 * i, 0.1, "coral" if i % 2 else "cream", segs=1, bow=0)
    k.beam(c - way * 0.95, c - way * 0.05, 0.18, 0.11, "brown", segs=1)
    k.tube([c - way * 0.95 - UP * 0.28, c - way * 0.95 - UP * 0.05, c - way * 0.95 + UP * 0.2], [0.17, 0.27, 0.15], "grey2", sides=7)
    k.vine([(0.0, -0.16, 0.0), (0.09, -0.16, 0.6), (-0.05, -0.16, 1.1)], 0.16, 0.16)
    return k


def driftwood(seed=9, crook=1.0):
    """What the tide carried up the road, bleached."""
    k = Kit(seed, crook, {})
    k.tube([(-1.5, 0.1, 0.12), (-0.4, -0.1, 0.24), (0.6, 0.05, 0.2), (1.5, 0.3, 0.46)], [0.09, 0.17, 0.15, 0.04], "grey_sh", sides=6)
    k.tube([(-0.3, -0.05, 0.25), (-0.2, 0.5, 0.45), (0.15, 0.75, 0.75)], [0.10, 0.07, 0.02], "grey_sh", sides=5)
    k.tube([(0.5, 0, 0.22), (0.9, -0.5, 0.35)], [0.09, 0.02], "grey_sh", sides=5)
    k.tube([(-0.9, -0.55, 0.05), (0.3, -0.7, 0.07)], [0.06, 0.03], "grey_sh", sides=5)
    return k


def sign_board(seed=10, crook=1.0):
    """A board on two sticks, with room for two lines of paint. Its face is 1.5 by 0.62 m, its middle 1.18 m up."""
    k = Kit(seed, crook, {})
    for x in (-0.52, 0.55):
        k.beam((x, 0.05, -0.4), (x + k.j(0.06), 0.05, 1.5), 0.10, 0.08, "brown", segs=1)
    for i in range(2):
        k.beam((-0.77, -0.02, 1.02 + i * 0.32), (0.77, -0.02, 1.02 + i * 0.32 + k.j(0.03)), 0.31, 0.05, "cream", segs=1, bow=0)
    k.tuft((-0.5, -0.05, 0), 0.4, 6)
    k.tuft((0.55, -0.05, 0), 0.4, 6)
    return k


# --- More kinds of tree (THE-436) ------------------------------------------------------------------------------------------------------

def willow(seed=21, crook=1.0):
    """A leaning trunk and a round head, with long green tails that come nearly to the ground."""
    k = Kit(seed, crook, {})
    head = V((0.7 * crook, 0.1, 4.2))
    k.tube([(0, 0, -1.4), (0, 0, 0.1), (0.15 * crook, 0, 1.8), head * 0.8], [0.7, 0.5, 0.34, 0.24], "tan", sides=7, caps=False)
    for i in range(5):
        a = math.tau * i / 5 + k.r.uniform(-0.3, 0.3)
        tip = head + V((math.cos(a) * 1.7, math.sin(a) * 1.7, k.r.uniform(-0.2, 0.5)))
        k.tube([head * 0.8, head.lerp(tip, 0.5) + V((0, 0, 0.6)), tip], [0.18, 0.11, 0.05], "tan", sides=5, caps=False)
        pad(k, tip, 1.25, 0.8, 8)
        hang(k, tip, 1.3, 9, 2.7)
    pad(k, head + V((0, 0, 0.6)), 1.7, 1.2, 9)
    return k


def birch(seed=23, crook=1.0):
    """Thin, pale and nicked, with small clumps of yellow leaves high up: two stems from one foot."""
    k = Kit(seed, crook, {})
    for lean, tall, r in ((0.45, 7.2, 0.24), (-0.7, 5.6, 0.18)):
        pts = [V((0, 0, -1.0)), V((0, 0, 0.1)), V((lean * 0.35, 0, tall * 0.5)), V((lean * crook, 0.1, tall))]
        k.tube(pts, [r * 1.3, r, r * 0.75, 0.05], "cream", sides=6, caps=False)
        for j in range(7):                                          # the dark nicks in its bark
            z = 0.4 + j * tall * 0.11
            x = lean * 0.35 * min(1.0, z / (tall * 0.5))
            k.beam((x - r * 0.8, -r * 0.9, z), (x + r * 0.3, -r * 0.9, z + 0.04), 0.07, 0.04, "dark", segs=1, bow=0, skip="bse")
        for j in range(9):
            a = seed + j * 2.4 + lean
            c = pts[2].lerp(pts[3], 0.15 + 0.85 * j / 8) + V((math.cos(a), math.sin(a), 0)) * (0.75 - 0.05 * j)
            k.tube([V((c.x * 0.5 + pts[2].x * 0.5, c.y * 0.5, c.z - 0.3)), c], [0.035, 0.012], "cream", sides=3, caps=False)
            pad(k, c, 0.46 - 0.02 * j, 0.55, 6, "mustard" if j % 3 == 0 else "leaf")
    return k


def blossom_tree(seed=25, crook=1.0):
    """Low and wide, and pink and cream all over."""
    k = Kit(seed, crook, {})
    fork = V((-0.25 * crook, 0, 1.7))
    k.tube([(0, 0, -1.2), (0, 0, 0.1), fork], [0.55, 0.4, 0.27], "brown", sides=7, caps=False)
    for i in range(5):
        a = math.tau * i / 5 + k.r.uniform(-0.3, 0.3)
        out = k.r.uniform(1.3, 2.0)
        tip = fork + V((math.cos(a) * out, math.sin(a) * out, k.r.uniform(1.0, 1.9)))
        k.tube([fork, fork.lerp(tip, 0.5) + V((0, 0, -0.1)), tip], [0.2, 0.12, 0.05], "brown", sides=5, caps=False)
        for j in range(3):                                           # green heaps, never one smooth cap, and white flower all over them
            b = a + j * 2.1
            c = tip + V((math.cos(b) * 0.6, math.sin(b) * 0.6, k.r.uniform(-0.2, 0.45)))
            pad(k, c, k.r.uniform(0.65, 0.85), 0.55, 6)
            for n in range(5):
                q = b + n * 1.3
                k.blossom(c + V((math.cos(q) * 0.62, math.sin(q) * 0.62, k.r.uniform(0.1, 0.5))), 0.17, "cream_dot")
    pad(k, fork + V((0, 0, 2.2)), 1.2, 0.85, 7)
    for n in range(12):
        k.blossom(fork + V((k.r.uniform(-1.0, 1.0), k.r.uniform(-1.0, 1.0), k.r.uniform(2.7, 3.1))), 0.18, "cream_dot")
    for i in range(9):                                              # and what has come down
        a, r = k.r.uniform(0, math.tau), k.r.uniform(0.6, 2.2)
        k.blossom((math.cos(a) * r, math.sin(a) * r, 0.05), 0.07, "cream_dot")
    return k


def rowan(seed=27, crook=1.0):
    """A straight little one with a full round head, loaded with red berries."""
    k = Kit(seed, crook, {})
    top = V((0.15 * crook, 0, 3.6))
    k.tube([(0, 0, -1.0), (0, 0, 0.1), (0.05, 0, 2.0), top], [0.38, 0.27, 0.2, 0.1], "grey2", sides=7, caps=False)
    for c, wide, tall in (((0, 0, 2.9), 1.75, 1.0), ((0.5, 0.3, 3.9), 1.35, 0.95), ((-0.45, -0.2, 4.3), 1.0, 0.95)):
        pad(k, V(c), wide, tall, 9)
        for j in range(6):
            a = j * 1.1 + wide
            q = V(c) + V((math.cos(a) * wide * 0.92, math.sin(a) * wide * 0.92, k.r.uniform(-0.1, 0.35)))
            for n in range(3):
                k.blossom(q + V((k.j(0.14), k.j(0.14), -0.05 * n)), 0.085, "red_dot")
    return k


def snag(seed=29, crook=1.0):
    """What is left of a great one: bare crooked arms, a nest, and moss hanging off."""
    k = Kit(seed, crook, {})
    fork = V((0.4 * crook, 0, 3.0))
    k.tube([(0, 0, -1.4), (0, 0, 0.1), (-0.1, 0, 1.6), fork], [0.9, 0.62, 0.4, 0.3], "grey", sides=7, caps=False)
    ends = []
    for i in range(4):
        a = math.tau * i / 4 + seed + k.r.uniform(-0.3, 0.3)
        out, up = k.r.uniform(1.2, 2.3), k.r.uniform(1.2, 3.4)
        tip = fork + V((math.cos(a) * out, math.sin(a) * out, up))
        elbow = fork.lerp(tip, 0.5) + V((math.cos(a) * 0.5, math.sin(a) * 0.5, -0.4 * crook))
        k.tube([fork, elbow, tip], [0.24, 0.13, 0.025], "grey", sides=5, caps=False)
        k.tube([elbow, elbow + V((k.j(0.7), k.j(0.7), k.r.uniform(0.6, 1.1)))], [0.08, 0.015], "grey", sides=4, caps=False)
        ends.append(elbow)
    for p in ends[:3]:
        hang(k, p, 0.5, 4, 1.5)
    n = ends[3] + V((0, 0, 0.25))
    for i in range(3):
        k.tube(ring_line(n + V((0, 0, i * 0.07)), V((1, 0, 0)), V((0, 1, 0)), 0.42 - i * 0.03, 10), 0.06, "tan", sides=4, caps=False)
    return k


def stool_tree(seed=31, crook=1.0):
    """A toadstool that did not know when to stop: taller than a house, spotted, with two small ones at its foot."""
    k = Kit(seed, crook, {})
    for x, y, tall, wide in ((0.0, 0.0, 4.6, 2.3), (1.4, -0.6, 1.9, 0.9), (-1.1, -0.9, 1.1, 0.6)):
        bow = V((0.25 * crook * wide / 2, 0, 0))
        k.tube([(x, y, -0.6), (x, y, 0.1), V((x, y, tall * 0.5)) + bow, (x, y, tall)], [wide * 0.24, wide * 0.19, wide * 0.13, wide * 0.15], "cream", sides=8, caps=False)
        rings = [(-0.02, 0.15), (0.0, 1.0), (0.16, 0.93), (0.36, 0.66), (0.48, 0.3), (0.52, 0.03)]
        pts = [V((x, y, tall + z * wide)) for z, _ in rings]
        k.tube(pts, [wide * r for _, r in rings], "red", sides=14, caps=False)
        for j in range(11):
            a, r = j * 2.4, 0.22 + 0.6 * ((j * 0.37) % 1.0)
            z = tall + wide * (0.52 - 0.4 * r * r)
            k.blossom((x + math.cos(a) * r * wide, y + math.sin(a) * r * wide, z + 0.03), wide * 0.065, "cream_dot")
    return k


def stump(seed=33, crook=1.0):
    """A cut stump, for leaving a thing on."""
    k = Kit(seed, crook, {})
    k.tube([(0, 0, -0.4), (0, 0, 0.06), (0, 0, 0.55)], [0.55, 0.44, 0.36], "brown", sides=9, caps=False)
    k.tube([(0, 0, 0.52), (0, 0, 0.57)], [0.36, 0.35], "end", sides=9)
    for i in range(4):
        a = i * 1.7 + 0.4
        k.tube([(math.cos(a) * 0.3, math.sin(a) * 0.3, 0.16), (math.cos(a) * 0.82, math.sin(a) * 0.82, -0.05)], [0.14, 0.03], "brown", sides=5, caps=False)
    k.tuft((0.4, -0.25, 0), 0.35, 5)
    return k


ROAD = {f.__name__: f for f in (fern, toadstools, wildflowers, fallen_log, boulder, cart_wreck, cart_wheel, scarecrow, toll_bar, driftwood, sign_board,
                               willow, birch, blossom_tree, rowan, snag, stool_tree, stump)}
