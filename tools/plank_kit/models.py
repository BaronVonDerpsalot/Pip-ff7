"""Tidesend's boats and dock props, each its own function. The houses are in houses.py, their parts in parts.py."""
import math
from mathutils import Vector
from kit import Kit
from houses import HOUSES
from parts import deck, fish_sign, railing
from waterside import WATERSIDE

V = Vector


def skiff(seed=2, crook=1.0, paint="teal"):
    """A flat-bottomed bayou skiff: three lapped boards a side, a proud nose, oars and a jar on a stick."""
    k = Kit(seed, crook, {"paint": paint, "trim": "brown"})
    N, L = 8, 3.7
    beam = lambda t: (0.52 + 0.28 * math.sin(min(t / 0.45, 1) * math.pi / 2)) * (1 - max(0.0, (t - 0.42) / 0.58) ** 2.1) + 0.035
    keel = lambda t: 0.02 + 0.42 * max(0.0, (t - 0.45) / 0.55) ** 2.2 + 0.1 * max(0.0, 0.2 - t)
    sheer = lambda t: 0.55 + 0.52 * t ** 3 + 0.09 * (1 - t) ** 2

    def at(t, s, side, out=0.0):
        z = keel(t) + (sheer(t) - keel(t)) * s
        return V(((t - 0.5) * L + 0.12 * s * (t - 0.4), side * (beam(t) * (0.66 + 0.34 * s ** 0.8) + out), z))

    strakes = ["grey2", "grey", "paint"]
    for side in (-1, 1):
        for q, mat in enumerate(strakes):
            s0, s1 = q / 3 - (0.03 if q else 0), (q + 1) / 3
            m, u0, base = k.row(mat), k.r.uniform(0, 0.05), k.mark()
            for i in range(N + 1):
                t = i / N
                wob = k.j(0.012)
                k.verts += [at(t, s0, side, 0.045) + V((0, 0, wob)), at(t, s1, side, 0.02) + V((0, 0, wob)), at(t, s1, side, -0.03), at(t, s0, side, -0.03)]
            for i in range(N):
                a, b = base + i * 4, base + i * 4 + 4
                ua, ub = u0 + L / 4 * i / N, u0 + L / 4 * (i + 1) / N
                for e, f, v0, v1, mm in ((0, 1, 1, 0, m), (1, 2, 0.3, 0.1, m), (2, 3, 0, 1, "brown"), (3, 0, 0.1, 0.3, m)):
                    idx = (a + e, b + e, b + f, a + f)
                    uv = [k.uv(mm, ua, v0), k.uv(mm, ub, v0), k.uv(mm, ub, v1), k.uv(mm, ua, v1)]
                    if side > 0:
                        idx, uv = idx[::-1], uv[::-1]
                    k.quad(idx, uv)
        for i in range(N):                                           # the rail along the top
            a, b = at(i / N, 1, side, 0.0), at((i + 1) / N, 1, side, 0.0)
            k.beam(a - (b - a) * 0.02, b, 0.13, 0.065, "tan", face=(0, 0, 1), segs=1, bow=0, taper=0, ends=0, skip="" if i in (0, N - 1) else "e")
    for i in range(N):                                               # the floor, seen from above and below
        q = [at(i / N, 0, -1), at((i + 1) / N, 0, -1), at((i + 1) / N, 0, 1), at(i / N, 0, 1)]
        k.poly([p + V((0, 0, 0.05)) for p in q], "brown", towards=(0, 0, 1))
        k.poly(q, "dark", towards=(0, 0, -1))
    z0, z1, b0 = keel(0), sheer(0), beam(0)
    for i in range(3):                                               # the stern
        s = (i + 0.5) / 3
        p = at(0, s, 1)
        k.beam((p.x + 0.01, -p.y, p.z), (p.x + 0.01, p.y, p.z + k.j(0.015)), (z1 - z0) / 3 + 0.01, 0.07, ["grey2", "grey", "paint"][i], face=(-1, 0, 0), segs=1)
    nose = at(1, 1, 0)
    k.tube([at(0.93, 0, 0) - V((0, 0, 0.03)), at(1, 0.4, 0) + V((0.06, 0, 0)), nose + V((0.07, 0, 0.05)), nose + V((0.05, 0, 0.27)), nose + V((-0.05, 0, 0.36))],
           [0.055, 0.07, 0.075, 0.07, 0.04], "brown", sides=6)
    for t in (0.14, 0.42, 0.7):                                      # benches
        p = at(t, 0.72, 1)
        k.beam((p.x, -p.y - 0.0, p.z + k.j(0.02)), (p.x, p.y, p.z + k.j(0.02)), 0.3, 0.06, "tan", face=(0, 0, 1), segs=2, bow=0.008)
    k.coil(at(0.83, 0, 0) + V((0, 0, 0.22)), 0.17)
    for side, turn in ((1, 0.12), (-1, -0.05)):                      # oars, one stowed badly
        a, b = V((-1.95, side * 0.34, 0.78)), V((0.95, side * (0.28 + turn), 0.66))
        k.tube([a.lerp(b, 0.24), b], 0.03, "tan", sides=6)
        k.beam(a, a.lerp(b, 0.27), 0.17, 0.035, "coral" if side > 0 else "tan", face=(0, 0.3, 1), segs=2, taper=0.2)
    m = at(0.14, 0.7, 0) + V((-0.12, 0.3, 0))                        # the lamp on its bent stick
    tip = m + V((-0.1, 0.05 * crook, 1.2))
    k.tube([m - V((0, 0, 0.3)), m + V((0.03, 0, 0.6)), tip, tip + V((-0.18, 0, 0.08))], 0.03, "brown", sides=5)
    k.jar(tip + V((-0.18, 0, 0.08)), 0.15)
    p = [at(0.36, 0.45, -1, 0.05), at(0.5, 0.48, -1, 0.05), at(0.5, 0.82, -1, 0.045), at(0.37, 0.79, -1, 0.045)]
    k.poly(p, "tin", thick=0.02, towards=(0, -1, -0.2))              # a tin patch over yesterday's rock
    k.bend(0, lambda q: (q.x, q.y + 0.1 * crook * math.sin(q.x * 1.1) * 0.8 + 0.05 * crook * (q.z - 0.3), q.z + 0.035 * crook * q.y))
    return k


def barrel(seed=5, crook=1.0):
    k = Kit(seed, crook, {"stave": ["brown", "brown", "tan", "grey2"]})
    H, R, n = 0.95, 0.36, 12
    bulge = lambda f: R * (0.82 + 0.2 * math.sin(f * math.pi))
    for i in range(n):
        a0, a1 = math.tau * i / n + 0.012, math.tau * (i + 1) / n - 0.012
        top, m, base = H + k.j(0.05), k.row("stave"), k.mark()
        u = k.r.uniform(0, 0.7)
        rows = [0, 0.3, 0.7, 1]
        for f in rows:
            z = top * f
            for a, r in ((a0, bulge(f)), (a1, bulge(f)), (a1, bulge(f) - 0.05), (a0, bulge(f) - 0.05)):
                k.verts.append(V((math.cos(a) * r, math.sin(a) * r, z)))
        for q in range(3):
            a, b = base + q * 4, base + q * 4 + 4
            for e, (v0, v1) in enumerate(((0, 1), (0.1, 0.3), (1, 0), (0.3, 0.1))):
                g = (e + 1) % 4
                k.quad((a + e, a + g, b + g, b + e), [k.uv(m, u + rows[q] / 4, v0), k.uv(m, u + rows[q] / 4, v1), k.uv(m, u + rows[q + 1] / 4, v1), k.uv(m, u + rows[q + 1] / 4, v0)])
        a = base + 12
        k.quad((a, a + 1, a + 2, a + 3), [k.uv("end", 0, 0)] * 4)
    for f in (0.13, 0.36, 0.68, 0.9):
        t, d = k.j(0.02), 0.035
        base, s = k.mark(), 16
        for z, rr in ((f - d, 0.0), (f - d, 0.022), (f + d, 0.022), (f + d, 0.0)):
            for q in range(s):
                a = math.tau * q / s
                r = bulge(z) + rr
                k.verts.append(V((math.cos(a) * r, math.sin(a) * r, z * H + t * math.cos(a))))
        for q in range(3):
            for i in range(s):
                m, a, b = (i + 1) % s, base + q * s, base + (q + 1) * s
                k.quad((a + i, a + m, b + m, b + i), [k.uv("iron", i / s, 0.1), k.uv("iron", (i + 1) / s, 0.1), k.uv("iron", (i + 1) / s, 0.9), k.uv("iron", i / s, 0.9)])
    for i in range(4):                                               # the lid, set a little low
        y = -0.27 + 0.18 * i
        x = math.sqrt(max(0.0, 0.3 ** 2 - y * y)) + 0.02
        k.beam((-x, y, H - 0.09 + k.j(0.012)), (x, y, H - 0.09 + k.j(0.012)), 0.175, 0.03, "tan", face=(0, 0, 1), segs=1, bow=0, skip="b")
    k.poly([(math.cos(a) * 0.28, math.sin(a) * 0.28, 0.01) for a in [math.tau * i / 12 for i in range(12)]], "dark", towards=(0, 0, -1))
    k.bend(0, lambda p: (p.x + 0.07 * crook * p.z, p.y - 0.02 * crook * p.z, p.z))
    return k


def crate(seed=4, crook=1.0):
    k = Kit(seed, crook, {"slat": ["tan", "tan", "brown", "mustard"], "frame": "brown"})
    S, H = 0.42, 0.78
    k.poly([(-S + .06, -S + .06, H - .1), (S - .06, -S + .06, H - .1), (S - .06, S - .06, H - .1), (-S + .06, S - .06, H - .1)], "ink", towards=(0, 0, 1))
    for o in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        f, s = V((o[0], o[1], 0)), V((-o[1], o[0], 0))
        k.poly([f * (S - .05) + s * a * (S - .05) + V((0, 0, z)) for a, z in ((-1, .03), (1, .03), (1, H - .04), (-1, H - .04))], "ink", towards=f)
        for i in range(4):
            z = 0.1 + i * (H - 0.18) / 3.05
            k.beam(f * (S - 0.02) - s * S + V((0, 0, z + k.j(0.018))), f * (S - 0.02) + s * S + V((0, 0, z + k.j(0.018))), 0.165, 0.045, "slat", face=f, segs=1, skip="b", bow=0)
        for a in (-1, 1):
            k.beam(f * (S + 0.02) + s * a * (S - 0.05) + V((0, 0, 0)), f * (S + 0.02) + s * a * (S - 0.05 + k.j(0.02)) + V((0, 0, H + 0.02)), 0.13, 0.05, "frame", face=f, segs=1, bow=0)
        if o in ((0, -1), (1, 0)):
            k.beam(f * (S + 0.025) - s * (S - 0.12) + V((0, 0, 0.1)), f * (S + 0.025) + s * (S - 0.12) + V((0, 0, H - 0.1)), 0.11, 0.04, "frame", face=f, segs=1, bow=0)
    for i in range(4):
        x = -S + 0.105 + i * 0.21
        if i != 2:
            k.beam((x, -S - 0.03 + k.j(0.03), H + 0.02), (x + k.j(0.05), S + 0.03, H + 0.02 + k.j(0.02)), 0.19, 0.04, "slat", face=(0, 0, 1), segs=1)
    k.beam((-S + 0.5, -S - 0.1, H + 0.03), (-S + 0.72, S - 0.12, H + 0.14 * max(crook, 0.2)), 0.18, 0.04, "slat", face=(0, 0, 1), segs=1)       # the one that sprang
    k.bend(0, lambda p: (p.x + 0.09 * crook * p.z, p.y, p.z + 0.03 * crook * p.x * p.z))
    return k


def lamp_post(seed=6, crook=1.0):
    k = Kit(seed, crook, {})
    b = 0.16 * crook
    pts = [V((0, 0, -0.9)), V((b * 0.8, 0, 0.3)), V((-b * 0.4, 0.02, 1.4)), V((b * 0.5, 0, 2.35))]
    k.tube(pts, [0.12, 0.105, 0.09, 0.07], "tide", sides=6, tide=True)
    top = pts[3] - V((0, 0, 0.18))
    k.beam(top - V((0.22, 0, 0.0)), top + V((0.78, 0, 0.14)), 0.09, 0.09, "brown", bow=0.03)
    k.beam(top + V((0, 0, -0.42)), top + V((0.42, 0, 0.05)), 0.07, 0.06, "brown", segs=1)
    k.jar(top + V((0.7, 0, 0.1)), 0.24)
    k.jar(top + V((-0.17, 0, -0.03)), 0.15)
    for i in range(4):
        z = 0.5 + i * 0.055
        c = pts[1].lerp(pts[2], (z - 0.3) / 1.1)
        k.tube([(c.x + math.cos(a) * 0.125, c.y + math.sin(a) * 0.125, z + k.j(0.01)) for a in [math.tau * j / 8 for j in range(9)]], 0.03, "rope", sides=4, caps=False)
    k.moss(top + V((0.4, 0, 0.02)), 0.4)
    return k


def signpost(seed=8, crook=1.0):
    k = Kit(seed, crook, {})
    top = V((0.12 * crook, 0, 2.05))
    k.tube([(0, 0, -0.9), (-0.06 * crook, 0, 0.7), top], [0.11, 0.095, 0.08], "tide", sides=6, tide=True)
    fish_sign(k, (0.06, -0.13, 1.72), 0.62, "mustard")
    for z, d, m, tilt in ((1.22, 1, "teal", 0.09), (0.9, -1, "coral", -0.12)):
        w, q = 0.62, tilt * crook
        pts = [(-0.4, -0.12), (w - 0.2, -0.12), (w, 0.0), (w - 0.2, 0.12), (-0.4, 0.12)]
        k.poly([(d * x, -0.12, z + y + d * x * q) for x, y in pts], m, thick=0.05)
        for i in range(3):                                           # letters only a frog could read
            x = d * (-0.2 + i * 0.2)
            k.beam((x, -0.13, z - 0.055 + x * q), (x + k.j(0.05), -0.13, z + 0.055 + x * q), 0.03, 0.02, "cream_dot", segs=1, skip="be")
    return k


def crab_pot(seed=9, crook=1.0):
    """A pot of bent sticks and net, with its float and a coil of rope."""
    k = Kit(seed, crook, {})
    W, D, H = 0.45, 0.32, 0.5
    for y in (-D, 0, D):
        pts = [(math.cos(a) * W, y + k.j(0.02), math.sin(a) * H + 0.05) for a in [math.pi * i / 6 for i in range(7)]]
        k.tube(pts, 0.03, "brown", sides=5)
    for a in [math.pi * i / 6 for i in range(7)]:
        x, z = math.cos(a) * W, math.sin(a) * H + 0.05
        k.beam((x, -D - 0.06, z), (x + k.j(0.03), D + 0.06, z), 0.06, 0.03, "tan", face=(math.cos(a), 0, math.sin(a) + 0.01), segs=1)
    for i in range(4):
        x = -0.33 + i * 0.22
        k.beam((x, -D - 0.06, 0.04), (x, D + 0.06, 0.04), 0.16, 0.04, "grey", face=(0, 0, 1), segs=1)
    for y in (-D, D):
        for i in range(-3, 4):
            for s in (-1, 1):
                x0, x1 = i * 0.13, i * 0.13 + s * 0.42
                ends = []
                for f in [q / 10 for q in range(11)]:
                    x, z = x0 + (x1 - x0) * f, 0.05 + H * f
                    if (x / W) ** 2 + ((z - 0.05) / H) ** 2 < 0.98:
                        ends.append((x, y, z))
                if len(ends) > 2:
                    k.tube([ends[0], ends[-1]], 0.012, "rope", sides=3, caps=False)
    k.coil((0.85, -0.1, 0), 0.2, 3)
    k.tube([(0.85, -0.1, 0.17), (0.87, -0.12, 0.3), (0.89, -0.13, 0.42)], [0.1, 0.13, 0.08], "red_dot", sides=8)
    k.tube([(0.87, -0.12, 0.27), (0.878, -0.123, 0.34)], 0.137, "cream_dot", sides=8, caps=False)
    return k


def jetty(seed=11, crook=1.0, length=4.0):
    """One length of jetty; they join end to end. Planks run across, one is missing, one has slid."""
    k = Kit(seed, crook, {"plank": ["grey", "grey", "grey2", "brown"]})
    for x in (-0.62, 0.62):
        for y in (-length / 2 + 0.4, length / 2 - 0.4):
            up = 0.55 if (x > 0) == (y > 0) else 0.1
            k.tube([(x * 1.12 + k.j(0.08), y + k.j(0.08), -1.55), (x * 1.08, y, -0.4), (x * 1.08 + k.j(0.07), y, up)], [0.12, 0.11, 0.105], "tide", sides=6, tide=True)
        k.beam((x * 0.86, -length / 2, -0.13), (x * 0.86, length / 2, -0.13), 0.13, 0.14, "brown", face=(x, 0, 0), bow=0.004)
    y, i = -length / 2, 0
    while y < length / 2 - 0.08:
        w = min(k.r.uniform(0.2, 0.3), length / 2 - y)
        gone, slid = i == 5 and crook > 0.3, 0.2 * crook if i == 9 else 0.0
        if not gone:
            k.beam((-0.8 + k.j(0.09) + slid, y + w / 2 + k.j(0.012), k.j(0.015)), (0.8 + k.j(0.09) + slid, y + w / 2 + k.j(0.03), k.j(0.02)), w - 0.02, 0.06, "plank", face=(0, 0, 1), segs=2, bow=0.008)
        y += w
        i += 1
    k.bend(0, lambda p: (p.x, p.y, p.z + 0.05 * crook * math.sin(p.y * 2.2) * min(1.0, max(0.0, p.z + 0.6))))
    return k


def ferry(seed=12, crook=1.0):
    """The rope ferry: a raft on barrels, with rails and the winding post. Its deck is at 0.25, its water at about 0.""" 
    k = Kit(seed, crook, {"deck": ["tan", "brown", "grey"], "trim": "brown"})
    for y in (-1.15, 1.15):
        for x in (-1.75, 0.0, 1.75):
            k.tube([(x - 0.7, y, -0.12), (x - 0.35, y, -0.12), (x + 0.35, y, -0.12), (x + 0.7, y, -0.12)], [0.27, 0.33, 0.33, 0.27], ["red", "brown", "teal"][k.r.randrange(3)], sides=8)
    deck(k, -2.5, 2.5, -1.6, 1.6, 0.21)
    for y in (-1.45, 1.45):
        railing(k, -1.9, 1.9, y, 0.22)
    k.tube([(0.6, -1.2, 0.2), (0.62, -1.2, 1.7)], [0.11, 0.09], "brown", sides=6)
    k.tube([(0.45, -1.2, 1.25), (0.8, -1.2, 1.25)], 0.16, "rope", sides=8)
    k.jar((0.62, -1.42, 1.66), 0.17)
    k.beam((0.62, -1.15, 1.66), (0.62, -1.5, 1.7), 0.06, 0.06, "trim", face=(0, 0, 1), segs=1)
    k.coil((-1.4, 0.9, 0.24), 0.24)
    return k


PROPS = {"ferry": ferry, "skiff": skiff, "barrel": barrel, "crate": crate, "lamp_post": lamp_post, "signpost": signpost, "crab_pot": crab_pot, "jetty": jetty}
MODELS = {**HOUSES, **PROPS, **WATERSIDE}
