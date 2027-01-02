"""What the plaster, stone and brick districts of Tidesend share (Croaksworth's Reach and after it): smooth walls instead of boards, columns,
domes, slate and balconies. Same Kit, same picture, same rules as parts.py: metres, z up, fronts face -y. Recipe: docs/recipes/district-looks.md."""
import math
from kit import Kit
from parts import *

V, TAU = Vector, math.tau


def quadgrid(k, at, nu, nv, mat, out, uv):
    """A patch of wall: at(f, g) is a place for 0..1 each way, uv(f, g) where its paint is. Shared corners, so that it bends and its light is even."""
    base, mat = k.mark(), k.row(mat)
    for i in range(nu + 1):
        for j in range(nv + 1):
            k.verts.append(V(at(i / nu, j / nv)))
    p = k.verts
    for i in range(nu):
        for j in range(nv):
            idx = [base + i * (nv + 1) + j, base + (i + 1) * (nv + 1) + j, base + (i + 1) * (nv + 1) + j + 1, base + i * (nv + 1) + j + 1]
            fg = [(i / nu, j / nv), ((i + 1) / nu, j / nv), ((i + 1) / nu, (j + 1) / nv), (i / nu, (j + 1) / nv)]
            n = (p[idx[1]] - p[idx[0]]).cross(p[idx[2]] - p[idx[0]]) + (p[idx[2]] - p[idx[0]]).cross(p[idx[3]] - p[idx[0]])
            o = out(*fg[0]) if callable(out) else V(out)
            if n.dot(o) < 0:
                idx, fg = idx[::-1], fg[::-1]
            if len({tuple(round(c, 4) for c in p[q]) for q in idx}) < 3:
                continue
            k.quad(idx, [k.uv(mat, *uv(*q)) for q in fg])


def plaster(k, a, b, z0, z1, mat="@wall0", out=(0, -1, 0), damp=True, cols=None):
    """A smooth wall from a to b (x, y): one broad sweep of paint, damp at its foot and dark under its eaves."""
    a, b = V((*a, 0)), V((*b, 0))
    L = (b - a).length
    m = k.row(mat) + ("_up" if damp else "")
    n = cols or max(1, round(L / 3.2))
    q = k.r.uniform(.22, .3)
    lo, hi = (0.0, 1.0) if damp else (.1, .1 + min(.8, (z1 - z0) / 8))
    quadgrid(k, lambda f, g: a.lerp(b, f) + V((0, 0, z0 + (z1 - z0) * g)), n, max(1, round((z1 - z0) / 2.6)), m, out,
             lambda f, g: (lo + (hi - lo) * g, q + .5 * abs((f * L / 6.4) % 2 - 1)))


def room(k, w, d, z, tall, mat="@wall0", at=(0, 0), turn=0, fill=None, damp=True, lid=None, side=None):
    """One box with smooth walls. fill(h) hangs things on it, as parts.wing's does; lid is what its flat top is made of."""
    start = k.mark()
    h = {"w": w, "front": -d, "back": d, "deck": z, "prof": [(-w, z + tall), (w, z + tall)]}
    for a, b, o in (((-w, -d), (w, -d), (0, -1, 0)), ((w, -d), (w, d), (1, 0, 0)), ((w, d), (-w, d), (0, 1, 0)), ((-w, d), (-w, -d), (-1, 0, 0))):
        plaster(k, a, b, z, z + tall, mat if o == (0, -1, 0) or side is None else side, o, damp)
        k.solid_wall(a, b, z, z + tall)
    k.solid_floor(-w, w, -d, d, z + tall)
    if lid:
        quadgrid(k, lambda f, g: (-w + 2 * w * f, -d + 2 * d * g, z + tall), max(1, round(w / 2)), 1, k.row(lid), (0, 0, 1), lambda f, g: (.1 + .8 * f, .2 + .6 * g))
    if fill:
        fill(h)
    turned(k, start, at, turn)
    return h


def turned(k, start, at=(0, 0), turn=0, up=0.0):
    a = math.radians(turn)
    c, s = math.cos(a), math.sin(a)
    k.bend(start, lambda p: (p.x * c - p.y * s + at[0], p.x * s + p.y * c + at[1], p.z + up))


def course(k, w, d, z, mat="trim", tall=.2, out=.12, c=(0, 0), back=True):
    """A band of stone round a box."""
    x, y = w + out, d + out
    for a, b, o in (((-x, -y), (x, -y), (0, -1, 0)), ((x, -y), (x, y), (1, 0, 0)), ((x, y), (-x, y), (0, 1, 0)), ((-x, y), (-x, -y), (-1, 0, 0))):
        if o == (0, 1, 0) and not back:
            continue
        n = V(o)
        p, q = V((a[0] + c[0], a[1] + c[1], z)) - n * out / 2, V((b[0] + c[0], b[1] + c[1], z)) - n * out / 2
        k.beam(p, q, tall, out, mat, face=o, segs=1, bow=0, taper=0, ends=0, skip="e")


def cornice(k, w, d, z, mat="trim", out=.45, teeth=True, c=(0, 0)):
    """Three steps of it, each further out than the last, and a row of teeth under the widest."""
    course(k, w, d, z + .1, mat, .2, out * .35, c)
    course(k, w, d, z + .32, mat, .22, out, c)
    if teeth:
        n = max(3, round(w * 2 / .62))
        for i in range(n):
            x = -w + 2 * w * (i + .5) / n
            k.beam((c[0] + x, c[1] - d - out * .42, z + .2), (c[0] + x + .01, c[1] - d - out * .42, z + .02), .22, out * .6, mat, segs=1, bow=0, skip="b")


def quoins(k, w, d, z, tall, mat="trim", c=(0, 0), step=.62):
    """Corner stones, long and short."""
    n = int(tall / step)
    for s in (-1, 1):
        for i in range(n):
            ln = .5 if i % 2 else .32
            q = z + step * (i + .5)
            k.beam((c[0] + s * (w + .05), c[1] - d - .05, q), (c[0] + s * (w + .05 - ln), c[1] - d - .05, q), step * .84, .1, mat, segs=1, bow=0, taper=.02, skip="b")
            k.beam((c[0] + s * (w + .05), c[1] - d - .09, q), (c[0] + s * (w + .05), c[1] - d + .75 - ln, q), step * .84, .1, mat, face=(s, 0, 0), segs=1, bow=0, taper=.02, skip="b")


def slates(k, a, b, c, d, rows, mat="@roof", cols=None):
    """A slope of overlapping slate from its eave a-b up to its top d-c (a under d, b under c)."""
    a, b, c, d = map(V, (a, b, c, d))
    n = (b - a).cross(d - a)
    n = (n if n.length > 1e-5 else (b - a).cross(c - a)).normalized()
    if n.z < 0:
        n = -n
    m = k.row(mat)
    for r in range(rows):
        f0, f1 = r / rows, min(1.0, (r + 1.12) / rows)
        p0, p1, q0, q1 = a.lerp(d, f0) + n * .09, b.lerp(c, f0) + n * .09, a.lerp(d, f1), b.lerp(c, f1)
        L = (p1 - p0).length
        cs = cols or max(1, round(L / 2.6))
        u0 = k.r.uniform(.02, .5)
        quadgrid(k, lambda f, g: p0.lerp(p1, f).lerp(q0.lerp(q1, f), g), cs, 1, m, n, lambda f, g: (u0 + .1 * g + .3 * f, .06 + .86 * ((f * cs) % 1.0 if 0 < f < 1 else f)))
        lip = V((0, 0, -.1)) - n * .05
        quadgrid(k, lambda f, g: p0.lerp(p1, f) + lip * g, 1, 1, "dark", -V((0, 0, 1)) + n, lambda f, g: (.1 + .5 * f, .5))


def hipped(k, w, d, z, rise, w2, d2, rows=4, mat="@roof", c=(0, 0), over=.4, lid="@roof"):
    """A roof with four slopes, up to a flat (or a ridge, or a point) half w2 by d2."""
    lo = [(-w - over, -d - over), (w + over, -d - over), (w + over, d + over), (-w - over, d + over)]
    hi = [(-w2, -d2), (w2, -d2), (w2, d2), (-w2, d2)]
    P = lambda q, h: (q[0] + c[0], q[1] + c[1], h)
    for i in range(4):
        j = (i + 1) % 4
        slates(k, P(lo[i], z), P(lo[j], z), P(hi[j], z + rise), P(hi[i], z + rise), rows, mat)
        k.beam(P(lo[i], z + .08), P(hi[i], z + rise + .08), .2, .12, "@patch", face=(lo[i][0], lo[i][1], 2), segs=1, bow=0)
    if lid and w2 > .1 and d2 > .1:
        quadgrid(k, lambda f, g: (c[0] - w2 + 2 * w2 * f, c[1] - d2 + 2 * d2 * g, z + rise), 1, 1, k.row(lid), (0, 0, 1), lambda f, g: (.1 + .5 * f, .1 + .8 * g))


def mansard(k, w, d, z, tall=2.3, inn=.75, cap=.9, c=(0, 0), mat="@roof", rows=4, crest="mustard"):
    """Nearly upright slate, then a flat hat on it, and gold along the edge where the two meet."""
    hipped(k, w, d, z, tall, w - inn, d - inn, rows, mat, c, over=.28, lid=None)
    course(k, w - inn, d - inn, z + tall + .06, "trim", .22, .2, c)
    hipped(k, w - inn, d - inn, z + tall + .12, cap, max(.15, w - inn - 1.7), max(.05, d - inn - 1.7), 2, mat, c, over=.08)
    if crest:
        n = max(3, round((w - inn) * 2 / .55))
        y = c[1] - d + inn - .1
        for i in range(n):
            x = c[0] - w + inn + 2 * (w - inn) * (i + .5) / n
            k.poly([(x - .2, y, z + tall + .15), (x + .2, y, z + tall + .15), (x + .07, y, z + tall + .42), (x, y, z + tall + .66), (x - .07, y, z + tall + .42)], crest, thick=.05, edge=crest)


def half_round(k, c, r, mat, towards, n=8, d=0.0, thick=0.0, edge="trim"):
    c, t = V(c), V(towards).normalized()
    s = V((0, 0, 1)).cross(t).normalized()
    k.poly([c + t * d + s * math.cos(math.pi * i / n) * r + V((0, 0, math.sin(math.pi * i / n) * r)) for i in range(n + 1)], mat, thick=thick, towards=t, edge=edge)


def arch_rim(k, c, r, mat, towards, wide=.16, deep=.14, n=7, d=.07):
    c, t = V(c), V(towards).normalized()
    s = V((0, 0, 1)).cross(t).normalized()
    p = [c + t * d + s * math.cos(math.pi * i / n) * r + V((0, 0, math.sin(math.pi * i / n) * r)) for i in range(n + 1)]
    for a, b in zip(p, p[1:]):
        k.beam(a, b, wide, deep, mat, face=t, segs=1, bow=0, ends=0, skip="be")


def pane(k, c, o, w, tall, box=False, bars=2, mat="trim"):
    """parts.window for a straight wall: the same glass, which panes.py looks for, in a frame with nothing at the back of it."""
    c, o = V(c), V(o).normalized()
    s, up = V((0, 0, 1)).cross(o).normalized(), V((0, 0, 1))
    at = lambda a, b, d=0.0: c + s * a + up * b + o * d
    k.poly([at(-w / 2, -tall / 2, .05), at(w / 2, -tall / 2, .05), at(w / 2, tall / 2, .05), at(-w / 2, tall / 2, .05)], "glass", towards=o)
    k.poly([at(-w / 2, -tall / 2, .055), at(-w * .05, -tall / 2, .055), at(-w / 2, tall * .15, .055)], "glow", towards=o)
    for a, b, p, q in ((-w / 2, -tall / 2, -w / 2, tall / 2), (w / 2, -tall / 2, w / 2, tall / 2), (-w / 2 - .05, tall / 2, w / 2 + .05, tall / 2)):
        k.beam(at(a, b, .07), at(p, q, .07), .1, .1, mat, face=o, segs=1, bow=0, skip="be")
    k.beam(at(-w / 2 - .13, -tall / 2, .11), at(w / 2 + .13, -tall / 2, .11), .1, .18, mat, face=o, segs=1, bow=0, skip="b")
    k.beam(at(0, -tall / 2, .07), at(0, tall / 2, .07), .05, .05, mat, face=o, segs=1, bow=0, skip="bes")
    if bars > 1:
        k.beam(at(-w / 2, 0, .075), at(w / 2, 0, .075), .05, .05, mat, face=o, segs=1, bow=0, skip="bes")
    if box:
        k.beam(at(-w / 2 - .04, -tall / 2 - .14, .2), at(w / 2 + .04, -tall / 2 - .14, .2), .19, .2, mat, face=o, segs=1, bow=0)
        for i in range(7):
            q = at(-w / 2 + w * (i + .5) / 7, -tall / 2 - .05, .2)
            k.leaf(q, o * k.r.uniform(.2, 1) + s * k.r.uniform(-.7, .7) + up * k.r.uniform(-.3, 1), k.r.uniform(.17, .28), .5)
            if i % 2:
                k.blossom(q + up * k.r.uniform(.1, .17) + o * .08, .06, "red_dot" if i == 3 else "cream_dot")


def sash(k, c, out=(0, -1, 0), w=.9, tall=1.5, top="flat", sill=True, box=False, balcony=False, key="mustard"):
    """A tall window in a stone frame. top: flat, arch (a shell over it), peak (a little gable) or none."""
    c, o = V(c), V(out).normalized()
    s, up = V((0, 0, 1)).cross(o).normalized(), V((0, 0, 1))
    pane(k, c, o, w, tall, box, bars=2 if w > .7 else 1)
    t = c + up * (tall / 2 + .1)
    if top == "arch":
        half_round(k, t, w * .5 + .03, "@shutter", o, d=.05)
        arch_rim(k, t, w * .5 + .06, "trim", o)
        for i in (1, 2, 3):
            a = math.pi * i / 4
            k.beam(t + o * .08, t + o * .08 + (s * math.cos(a) + up * math.sin(a)) * w * .46, .06, .04, "trim", face=o, segs=1, skip="be")
        k.tube([t + o * .05 + up * (w * .5 + .06), t + o * .2 + up * (w * .5 + .06)], .11, key, sides=6)
    elif top == "peak":
        k.poly([t - s * (w * .5 + .25) + o * .2, t + s * (w * .5 + .25) + o * .2, t + up * .42 + o * .2], "trim", thick=.2, towards=o, edge="trim")
        k.tube([t + up * .17 + o * .18, t + up * .17 + o * .26], .1, key, sides=6)
    elif top == "flat":
        k.beam(t - s * (w * .5 + .2) + o * .1 + up * .06, t + s * (w * .5 + .2) + o * .1 + up * .06, .17, .22, "trim", face=o, segs=1, bow=0)
        k.beam(t + o * .12 - up * .04, t + o * .12 + up * .2, .18, .2, key, face=o, segs=1, bow=0)
    if balcony:
        b = c - up * (tall / 2 + .12)
        W = w * .5 + .42
        k.beam(b - s * W + o * .35, b + s * W + o * .35, .7, .14, "trim", face=(0, 0, 1), segs=1, bow=0)
        for i in range(7):                                                              # a belly of gilt iron
            q = b + s * (W * (i / 3 - 1)) + o * .62
            k.tube([q, q + o * .16 + up * .28, q + up * .8], .032, "mustard", sides=3, caps=False)
        k.beam(b - s * W + o * .62 + up * .8, b + s * W + o * .62 + up * .8, .07, .09, "@shutter", face=o, segs=1, bow=0)
        for sx in (-1, 1):
            k.beam(b + s * W * sx + o * .05 + up * .8, b + s * W * sx + o * .62 + up * .8, .07, .07, "@shutter", face=s * sx, segs=1, bow=0)
            k.tube([b + s * W * .7 * sx + o * .03 - up * .55, b + s * W * .7 * sx + o * .35 - up * .35, b + s * W * .7 * sx + o * .55 - up * .06], [.1, .11, .07], "trim", sides=5)


def column(k, p, r, tall, mat="trim", sides=10, gold=True, flare=1.5):
    """Base, swelling shaft and a curly head."""
    p = V(p)
    z = lambda q: p + V((0, 0, q))
    k.beam(z(.09) - V((r * flare, 0, 0)), z(.09) + V((r * flare, 0, 0)), .18, r * 2 * flare, mat, segs=1, bow=0)
    k.tube([z(.18), z(.3), z(.42)], [r * 1.3, r * 1.3, r * 1.02], mat, sides=sides, caps=False)
    k.tube([z(.4), z(tall * .35), z(tall * .7), z(tall - r * 1.8)], [r, r * 1.03, r * .95, r * .82], mat, sides=sides, caps=False, tide=False)
    k.tube([z(tall - r * 1.8), z(tall - r * 1.5), z(tall - r * .5), z(tall - r * .35)], [r * .95, r * .98, r * 1.35, r * 1.2], "mustard" if gold else mat, sides=sides, caps=False)
    k.beam(z(tall - r * .18) - V((r * flare, 0, 0)), z(tall - r * .18) + V((r * flare, 0, 0)), r * .36, r * 2 * flare, mat, segs=1, bow=0)


def pediment(k, w, y, z, rise, deep=.5, mat="@wall0", at=0.0, badge=None):
    """The low gable over columns: its face, its two slopes, and something proud in the middle."""
    k.poly([(at - w, y, z), (at + w, y, z), (at, y, z + rise)], mat, thick=.12)
    k.beam((at - w - .2, y - .12, z), (at + w + .2, y - .12, z), .24, deep * .7, "trim", segs=1, bow=0)
    for s in (-1, 1):
        k.beam((at + s * (w + .25), y - .1 + deep * .2, z + .08), (at, y - .1 + deep * .2, z + rise + .2), .26, deep, "trim", segs=1, bow=0)
    if badge:
        badge(V((at, y - .12, z + rise * .4)))


def balustrade(k, a, b, z, tall=.85, every=.42, mat="trim", ends=True):
    a, b = V((*a, z)), V((*b, z))
    d = b - a
    n = max(1, round(d.length / every))
    o = d.normalized().cross(V((0, 0, 1)))
    k.beam(a + V((0, 0, .06)), b + V((0, 0, .06)), .12, .24, mat, face=o, segs=1, bow=0)
    k.beam(a + V((0, 0, tall)), b + V((0, 0, tall)), .13, .28, mat, face=o, segs=1, bow=0)
    for i in range(n):
        p = a + d * ((i + .5) / n)
        k.tube([p + V((0, 0, q)) for q in (.1, tall * .38, tall * .72, tall - .05)], [.06, .125, .05, .08], mat, sides=5, caps=False)
    if ends:
        for p in (a, b):
            k.beam(p, p + V((0, 0, tall + .12)), .3, .3, mat, face=o, segs=1, bow=0)
    k.solid_wall((a.x, a.y), (b.x, b.y), z, z + tall, True)


def steps(k, x0, x1, y, z, n=4, tread=.36, mat="trim", z0=0.0, flare=.25, toward=-1):
    """Stone steps from the ground (z0) up to z at y, each wider than the one above."""
    for i in range(n):
        q = z - (z - z0) * (i + 1) / (n + 1)
        o, e = y + toward * tread * (i + .5), flare * (i + 1)
        k.beam((x0 - e, o, q), (x1 + e, o, q), tread * 1.12, (z - z0) / (n + 1) * 1.9, mat, face=(0, 0, 1), segs=1, bow=0, taper=0)


def dome(k, c, z, r, high, sides=12, mats=("@roof", "@roof"), rings=5, rib="mustard", bulge=0.0, top=True):
    """Gores up to a point; bulge makes an onion of it."""
    prof = []
    for i in range(rings + 1):
        t = i / rings
        q = math.cos(t * math.pi / 2) ** (.8 if not bulge else 1.0)
        prof.append((r * (q + bulge * math.sin(t * math.pi) * (1 - t)), z + high * (math.sin(t * math.pi / 2) if not bulge else t ** .9)))
    at = lambda a, q: V((c[0] + math.sin(a) * q[0], c[1] - math.cos(a) * q[0], q[1]))
    for i in range(sides):
        a, b = TAU * (i - .5) / sides, TAU * (i + .5) / sides
        m = k.row(mats[i % len(mats)])
        mid = V((math.sin((a + b) / 2), -math.cos((a + b) / 2), .6))
        quadgrid(k, lambda f, g: at(a, prof[round(g * rings)]).lerp(at(b, prof[round(g * rings)]), f), 1, rings, m, mid, lambda f, g: (.9 - .8 * g, .15 + .7 * f))
        if rib and i % (1 if sides <= 8 else 2) == 0:
            k.tube([at(a, (q[0] + .04, q[1] + .02)) for q in prof], .055, rib, sides=3, caps=False)
    if top:
        t = z + high
        k.tube([(c[0], c[1], t + q) for q in (-.1, .12, .3, .5, .62, 1.15)], [.18, .2, .1, .24, .1, .015], "mustard", sides=8)
    return at


def urn(k, p, s=1.0, mat="trim", plant="ball"):
    """A stone urn, and what the gardener did in it: ball, balls, cone, spill or none."""
    p = V(p)
    z = lambda q: p + V((0, 0, q * s))
    k.tube([z(q) for q in (0, .1, .2, .42, .62, .7)], [.24 * s, .2 * s, .1 * s, .3 * s, .38 * s, .42 * s], mat, sides=9, cap="ink")
    if plant == "ball":
        bush(k, z(1.12), .5 * s)
    elif plant == "balls":
        k.tube([z(.6), z(2.6)], .05 * s, "brown", sides=4)
        for q, r in ((1.1, .46), (1.85, .36), (2.45, .25)):
            bush(k, z(q), r * s)
    elif plant == "cone":
        k.tube([z(q) for q in (.66, .8, 2.3)], [.3 * s, .48 * s, .03 * s], "leaf", sides=8)
    elif plant == "spill":
        for i in range(9):
            a = TAU * i / 9
            k.leaf(z(.68), (math.cos(a), math.sin(a), .5), .6 * s, .4)
            if i % 2:
                k.blossom(z(.85) + V((math.cos(a), math.sin(a), 0)) * .24 * s, .1 * s, "red_dot" if i % 4 == 1 else "cream_dot")


def bush(k, c, r, mat="leaf", sides=8, squash=1.0):
    """A ball somebody clips every morning."""
    c = V(c)
    k.tube([c + V((0, 0, r * squash * q)) for q in (-.95, -.6, 0, .6, .95)], [r * .32, r * .8, r, r * .8, r * .3], mat, sides=sides)


def frog(k, p, s=1.0, mat="mustard", turn=0.0, mouth=False, crown=True):
    """A frog who has done well: sitting up very straight, chin out. `mouth`: it is open, and something comes out of it."""
    start = k.mark()
    k.tube([(0, .12 * s, 0), (0, .1 * s, .28 * s), (0, 0, .62 * s), (0, -.1 * s, .82 * s)], [.44 * s, .5 * s, .38 * s, .28 * s], mat, sides=9)     # body
    head = k.mark()                                                                     # wide and flat, and mostly mouth
    k.tube([(0, 0, .8 * s), (0, -.04 * s, .9 * s), (0, -.06 * s, 1.0 * s)], [.3 * s, .44 * s, .47 * s], mat, sides=10, cap="ink")
    lift = .1 * s if mouth else 0.0
    k.tube([(0, -.05 * s, 1.02 * s + lift), (0, -.03 * s, 1.12 * s + lift), (0, .03 * s, 1.26 * s)], [.47 * s, .42 * s, .2 * s], mat, sides=10, cap="ink" if mouth else None)
    k.tube([(0, -.05 * s, .985 * s), (0, -.05 * s, 1.03 * s + lift)], .455 * s, "ink" if not mouth else "coral", sides=10, caps=False)
    k.bend(head, lambda p: (p.x * 1.18, p.y * 1.02, p.z))
    for x in (-1, 1):
        k.tube([(x * .24 * s, -.06 * s, 1.16 * s), (x * .25 * s, -.1 * s, 1.34 * s), (x * .25 * s, -.1 * s, 1.44 * s)], [.15 * s, .16 * s, .07 * s], mat, sides=7)
        k.tube([(x * .25 * s, -.2 * s, 1.33 * s), (x * .25 * s, -.27 * s, 1.33 * s)], .075 * s, "ink", sides=6)
        k.tube([(x * .3 * s, -.22 * s, .66 * s), (x * .42 * s, -.34 * s, .36 * s), (x * .32 * s, -.44 * s, .03 * s)], [.11 * s, .09 * s, .08 * s], mat, sides=5)
        k.tube([(x * .42 * s, .1 * s, .32 * s), (x * .62 * s, -.16 * s, .3 * s), (x * .6 * s, -.02 * s, .05 * s)], [.2 * s, .19 * s, .1 * s], mat, sides=6)
        for i in (-1, 0, 1):
            k.beam((x * .32 * s, -.42 * s, .04 * s), ((x * .32 + i * .13) * s, -.66 * s, .03 * s), .09 * s, .05 * s, mat, face=(0, 0, 1), segs=1)
    if crown:
        n = 7
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n
            g = lambda q, h, r=.17: (math.sin(q) * r * s, math.cos(q) * r * s + .02 * s, h * s)
            k.poly([g(a, 1.24), g(b, 1.24), g(b, 1.36, .2), g((a + b) / 2, 1.52, .24), g(a, 1.36, .2)], "coral", thick=.03 * s, towards=(math.sin((a + b) / 2), math.cos((a + b) / 2), 0), edge="coral")
    turned(k, start, (0, 0), math.degrees(turn))
    q = V(p)
    k.bend(start, lambda v: v + q)


def swan(k, p, s=1.0, mat="cream", turn=0.0, wings=.6):
    """Stone, plaster or clipped out of a hedge. Looks the way a duchess does at a bus."""
    start = k.mark()
    k.tube([(0, .95 * s, .42 * s), (0, .6 * s, .36 * s), (0, 0, .34 * s), (0, -.5 * s, .44 * s), (0, -.72 * s, .6 * s)], [.04 * s, .3 * s, .44 * s, .34 * s, .16 * s], mat, sides=9)
    neck = [(0, -.6 * s, .5 * s), (0, -.82 * s, .85 * s), (0, -.66 * s, 1.2 * s), (0, -.46 * s, 1.48 * s), (0, -.52 * s, 1.74 * s), (0, -.74 * s, 1.8 * s)]
    k.tube(neck, [.2 * s, .14 * s, .11 * s, .1 * s, .13 * s, .11 * s], mat, sides=7)
    k.tube([(0, -.8 * s, 1.79 * s), (0, -1.05 * s, 1.68 * s)], [.08 * s, .02 * s], "mustard" if mat == "cream" else mat, sides=6)
    for x in (-1, 1):
        k.tube([(x * .1 * s, -.74 * s, 1.84 * s), (x * .14 * s, -.75 * s, 1.84 * s)], .03 * s, "ink", sides=5)
        for i in range(4):                                                              # feathers, like a fan half shut
            a = .25 + i * .28
            k.poly([(x * .36 * s, -.3 * s, .45 * s), (x * (.5 + .1 * i) * s, .1 * s, (.35 + .2 * i) * s), (x * (.44 + .1 * i) * s, (.5 + .35 * math.cos(a)) * s, (.5 + wings * math.sin(a) * 1.1) * s),
                    (x * .32 * s, .35 * s, .55 * s)], mat, thick=.05 * s, towards=(x, 0, .3), edge=mat)
    turned(k, start, (0, 0), math.degrees(turn))
    q = V(p)
    k.bend(start, lambda v: v + q)


def front_door(k, h, x, w=1.1, tall=2.1, mat="door", fan=True):
    """parts.door, stood up straight, with a fan of glass over it."""
    crook, k.crook = k.crook, 0
    door(k, h, x, w=w, tall=tall, mat=mat)
    k.crook = crook
    if fan:
        c = V((x, h["front"] - .02, h["deck"] + tall + .22))
        half_round(k, c, w * .58, "glow", (0, -1, 0), d=.03)
        arch_rim(k, c, w * .6, "trim", (0, -1, 0), .16, .16)
        for i in (1, 2, 3):
            a = math.pi * i / 4
            k.beam(c + V((0, -.07, 0)), c + V((math.cos(a) * w * .56, -.07, math.sin(a) * w * .56)), .05, .04, "trim", segs=1, skip="be")


def chimney(k, x, y, z, tall=1.6, pots=2, mat="@wall1"):
    k.beam((x, y, z), (x, y, z + tall), .55 + .3 * pots, .7, mat, segs=1, bow=0)
    k.beam((x - .35 - .17 * pots, y, z + tall), (x + .35 + .17 * pots, y, z + tall), .2, .86, "trim", segs=1, bow=0)
    for i in range(pots):
        q = x + (i - (pots - 1) / 2) * .42
        k.tube([(q, y, z + tall + .05), (q, y, z + tall + .6), (q, y, z + tall + .68)], [.15, .12, .16], "coral", sides=7, cap="ink")


def garland(k, a, b, sag=.5, n=7, mats=("red_dot", "cream_dot"), leaves=True):
    """Greenery looped along a wall, with flowers."""
    pts = k.drape(a, b, sag, .045, "leaf", segs=6)
    for i in range(n):
        f = (i + .5) / n * 6
        p = pts[int(f)].lerp(pts[int(f) + 1], f % 1)
        if leaves:
            k.leaf(p, (k.r.uniform(-1, 1), -.6, k.r.uniform(-1, .4)), .26, .5)
        k.blossom(p + V((0, -.07, 0)), .075, mats[i % len(mats)])
