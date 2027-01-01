"""The plank kit's own geometry: beams, sheets, tubes and swatches, each a little off, all sharing one picture (atlas.py).
Metres, z up, the front faces -y (which Godot sees as +z). `crook` is the one crookedness setting: 0 straight, 1 as
designed, 2 about to fall over."""
import math, random
from mathutils import Vector
from atlas import H, ROWS, SWATCHES, W

V = Vector
METRES = 4.0                       # how much plank one full row of the picture covers


class Kit:
    def __init__(self, seed=1, crook=1.0, skin=None):
        self.thrift = False                                          # a big block: its boards bend less, and it costs about a sixth less
        self.r, self.crook, self.skin = random.Random(seed), crook, skin or {}
        self.verts, self.faces, self.uvs = [], [], []
        self.bare = set()                    # faces with no ink line: leaves, which are drawn from both sides

        self.style = ""                      # a district's own way of building (parts.STRAND), or Tidesend's plain one
        self.climb = False                   # a building Pip can climb: decks, stairs, rails and walls also make plain faces to walk on
        self.floors, self.rails = set(), set()                       # those faces, never drawn; the camera looks through `rails`
        self.doors = []                      # front doors, as [the corners of their boards, the corners of the knob], in places in `verts`
        self.trail = []                      # a walk over all of it, as places in `verts`, so it bends with the rest

    # --- what is solid
    def solid(self, points, rail=False):
        if self.climb:
            base = self.mark()
            self.verts += [V(p) for p in points]
            (self.rails if rail else self.floors).add(len(self.faces))
            self.quad(range(base, base + len(points)), [(0.5, 0.5)] * len(points))

    def solid_floor(self, x0, x1, y0, y1, z):
        n = max(1, round((x1 - x0) / 1.5))
        for i in range(n):
            a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            self.solid([(a, y0, z), (b, y0, z), (b, y1, z), (a, y1, z)])

    def solid_wall(self, a, b, z0, z1, rail=False):
        n = max(1, round(math.hypot(b[0] - a[0], b[1] - a[1]) / 1.5))
        for i in range(n):
            p, q = [(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f) for f in (i / n, (i + 1) / n)]
            self.solid([(*p, z0), (*q, z0), (*q, z1), (*p, z1)], rail)

    def walk(self, *points):
        for p in points:
            self.trail.append(self.mark())
            self.verts.append(V(p))

    def drawn(self):
        """The faces to draw, and the corners they use."""
        faces = [i for i in range(len(self.faces)) if i not in self.floors and i not in self.rails]
        return faces, [self.verts[v] for v in sorted({v for i in faces for v in self.faces[i]})]

    # --- small helpers
    def j(self, amount):
        """A random nudge either way, scaled by the crookedness."""
        return self.r.uniform(-amount, amount) * self.crook

    def row(self, role):
        """The picture row for a role: a skin turns "wall" into a wood or a paint; a list picks one at random."""
        m = self.skin.get(role, role)
        return self.r.choice(m) if isinstance(m, (list, tuple)) else m

    def uv(self, mat, u, v):
        if mat[0] == "@":                                             # an open slot: 8 + 4 a slot + 1 for `_up` or 2 for `_sh` + v
            from parts import SLOTS
            kind = 1 if mat.endswith("_up") else 2 if mat.endswith("_sh") else 0
            return (min(max(u, 0.002), 0.998), 8 + SLOTS.index(mat[1:-3] if kind else mat[1:]) * 4 + kind + min(max(v, 0.03), 0.97))
        if mat in SWATCHES:
            top, h = ROWS["swatch"]
            return ((SWATCHES.index(mat) + 0.5) * 128 / W, 1 - (top + h / 2) / H)
        top, h = ROWS[mat]
        return (min(max(u, 0.002), 0.998), 1 - (top + 1 + v * (h - 2)) / H)

    def quad(self, idx, uvs):
        self.faces.append(tuple(idx))
        self.uvs.append(list(uvs))

    def mark(self):
        return len(self.verts)

    def bend(self, start, fn):
        """Moves everything made since `start` (a mark) by a function of its place."""
        for i in range(start, len(self.verts)):
            self.verts[i] = V(fn(self.verts[i]))

    # --- shapes
    def beam(self, p0, p1, w, t, mat, face=(0, -1, 0), segs=2, bow=0.02, taper=0.06, ends=0.03, skip="", tide=False, up=False, shade=False):
        """A plank from p0 to p1: w across, t thick, its broad side towards `face`. skip: b back, s sides, e ends. up: a wall board, painted
        from its damp foot to the shade under the eaves; shade: one that is all in shade."""
        p0, p1, mat = V(p0), V(p1), self.row(mat)
        if (up or shade) and (mat[0] == "@" or mat + "_up" in ROWS):
            mat += "_up" if up else "_sh"
        tide = tide or up
        d = p1 - p0
        length = d.length
        if self.thrift:
            segs = min(segs, 1 if length < 3.5 else 2)
        d.normalize()
        n = V(face)
        n = (n - d * n.dot(d)).normalized()
        s = d.cross(n)
        bs, bn, base = self.j(bow) * length, self.j(bow) * length, self.mark()
        span = 1.0 if up else min(length / METRES, 0.98)
        u0 = 0.0 if tide else self.r.uniform(0, 0.99 - span)
        cut = [self.j(ends), self.j(ends)]
        for i in range(segs + 1):
            f = i / segs
            arch = 4 * f * (1 - f)
            c = p0 + d * length * f + s * bs * arch + n * bn * arch * 0.5
            hw = w / 2 * (1 + self.j(taper))
            skew = cut[0] * (1 - f) if i == 0 else cut[1] if i == segs else 0.0
            for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
                self.verts.append(c + s * hw * a + n * t / 2 * b + d * skew * a)
        for i in range(segs):
            a, b = base + i * 4, base + i * 4 + 4
            ua, ub = u0 + span * i / segs, u0 + span * (i + 1) / segs
            for k, (v0, v1) in enumerate(((0, 1), (0.2, 0.4), (1, 0), (0.4, 0.2))):
                if (k == 2 and "b" in skip) or (k in (1, 3) and "s" in skip):
                    continue
                m = (k + 1) % 4
                self.quad((a + k, a + m, b + m, b + k), [self.uv(mat, ua, v0), self.uv(mat, ua, v1), self.uv(mat, ub, v1), self.uv(mat, ub, v0)])
        if "e" not in skip:
            e = mat if mat in ("iron", "moss", "dark", "rope") or mat in SWATCHES else "end"
            q = [self.uv(e, 0.1, 0.4)] * 4
            self.quad((base + 3, base + 2, base + 1, base), q)
            a = base + segs * 4
            self.quad((a, a + 1, a + 2, a + 3), q)

    def tube(self, points, radii, mat, sides=6, caps=True, tide=False, cap=None):
        """A round thing through points; a post, a pipe, a rope, a pot."""
        points, mat = [V(p) for p in points], self.row(mat)
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * len(points)
        base, run, runs = self.mark(), 0.0, []
        side = None
        for i, p in enumerate(points):
            d = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            if side is None:
                side = d.orthogonal().normalized()
            side = (side - d * side.dot(d)).normalized()
            up = d.cross(side)
            if i:
                run += (p - points[i - 1]).length
            runs.append(run)
            for k in range(sides):
                a = math.tau * k / sides
                self.verts.append(p + (side * math.cos(a) + up * math.sin(a)) * radii[i])
        u0 = 0.0 if tide else self.r.uniform(0, max(0.0, 0.98 - run / METRES))
        around = 0.24 if sides <= 6 else 1.0 / sides * 2
        for i in range(len(points) - 1):
            for k in range(sides):
                a, b, m = base + i * sides, base + (i + 1) * sides, (k + 1) % sides
                v0, v1 = 0.12 + (k % 4) * 0.19, 0.12 + (k % 4) * 0.19 + 0.19
                ua, ub = u0 + runs[i] / METRES, u0 + runs[i + 1] / METRES
                self.quad((a + k, a + m, b + m, b + k), [self.uv(mat, ua, v0), self.uv(mat, ua, v1), self.uv(mat, ub, v1), self.uv(mat, ub, v0)])
        if caps:
            e = cap or (mat if mat in ("iron", "rope", "moss") or mat in SWATCHES else "end")
            q = [self.uv(e, 0.1, 0.5)] * sides
            self.quad([base + k for k in reversed(range(sides))], q)
            self.quad([base + (len(points) - 1) * sides + k for k in range(sides)], q)

    def sheet(self, corner, along, across, mat, waves=3, segs=2, depth=0.035):
        """A sheet of wavy tin: `along` runs down the slope, `across` along the eave. Both sides are drawn."""
        corner, along, across, mat = V(corner), V(along), V(across), self.row(mat)
        n = across.cross(along).normalized()
        if n.z < 0:
            n = -n
        L, cols = along.length / METRES, waves * 2
        u0 = self.r.uniform(0, max(0.0, 0.98 - L))
        curl = [self.r.uniform(0, 0.05) * self.crook for _ in range(2)]
        for flip in (0, 1):
            base = self.mark()
            for i in range(segs + 1):
                f = i / segs
                for k in range(cols + 1):
                    lift = depth * (0.5 if k % 2 else -0.5) - flip * 0.012
                    if i == segs:
                        lift += curl[0] * (k / cols) + curl[1] * (1 - k / cols)
                    self.verts.append(corner + along * f + across * (k / cols) + n * lift)
            for i in range(segs):
                for k in range(cols):
                    a, b = base + i * (cols + 1) + k, base + (i + 1) * (cols + 1) + k
                    idx = (a, a + 1, b + 1, b)
                    want = n if not flip else -n
                    p = self.verts
                    if (p[a + 1] - p[a]).cross(p[b] - p[a]).dot(want) < 0:
                        idx = (b, b + 1, a + 1, a)
                    at = {a: (i, k), a + 1: (i, k + 1), b: (i + 1, k), b + 1: (i + 1, k + 1)}
                    m = "dark" if flip else mat
                    self.quad(idx, [self.uv(m, u0 + L * at[q][0] / segs, at[q][1] / cols) for q in idx])

    def poly(self, points, mat, thick=0.0, towards=(0, -1, 0), edge="dark"):
        """A flat shape (a sign, a fish, a pane) facing `towards`, with a back and an edge if it is thick."""
        points, mat, t = [V(p) for p in points], self.row(mat), V(towards).normalized()
        area = V((0, 0, 0))
        for i, p in enumerate(points):
            area += (p - points[0]).cross(points[(i + 1) % len(points)] - points[0])
        if area.dot(t) < 0:
            points.reverse()
        n, base = len(points), self.mark()
        s = t.cross(V((0, 0, 1)) if abs(t.z) < 0.9 else V((1, 0, 0))).normalized()
        up = s.cross(t)
        us, vs = [p.dot(s) for p in points], [p.dot(up) for p in points]
        span = max(max(us) - min(us), 0.01)
        tall = max(max(vs) - min(vs), 0.01)
        u0 = self.r.uniform(0, max(0.0, 0.98 - span / METRES))
        q = [self.uv(mat, u0 + (u - min(us)) / METRES, 0.05 + 0.9 * (v - min(vs)) / tall) for u, v in zip(us, vs)]
        self.verts += points
        self.quad(range(base, base + n), q)
        if thick:
            self.verts += [p - t * thick for p in points]
            self.quad([base + n + i for i in reversed(range(n))], list(reversed(q)))
            e = self.uv(self.row(edge), 0.3, 0.5)
            for i in range(n):
                m = (i + 1) % n
                self.quad((base + m, base + i, base + n + i, base + n + m), [e] * 4)

    def moss(self, p, length, out=(0, -1, 0)):
        """A hank of hanging moss: three thin tapering tails."""
        p, o = V(p), V(out).normalized()
        s = o.cross(V((0, 0, 1)))
        for k in (-1, 0, 1):
            ln, x = length * self.r.uniform(0.55, 1.0), p + s * k * 0.07
            m = x + V((0, 0, -ln * 0.5)) + s * self.r.uniform(-0.04, 0.04)
            tip = x + V((0, 0, -ln)) + s * self.r.uniform(-0.06, 0.06)
            self.tube([x, m, tip], [0.055, 0.06, 0.008], "moss", sides=4, caps=False)

    def jar(self, p, size=0.16):
        """A jar lantern hanging from p, Tidesend's lamp."""
        p, s = V(p), size
        z = lambda h: p + V((0, 0, h * s))
        self.tube([p, z(-0.9)], 0.012, "iron", sides=4, caps=False)
        self.tube([z(-0.9), z(-1.25)], 0.42 * s, "iron", sides=8)
        self.tube([z(-1.25), z(-1.5), z(-2.6), z(-2.85)], [0.42 * s, 0.68 * s, 0.68 * s, 0.5 * s], "glow", sides=8)

    def drape(self, a, b, sag, radius, mat="rope", segs=5):
        a, b = V(a), V(b)
        pts = [a.lerp(b, i / segs) - V((0, 0, 4 * sag * (i / segs) * (1 - i / segs))) for i in range(segs + 1)]
        self.tube(pts, radius, mat, sides=4, caps=False)
        return pts

    def coil(self, p, radius, turns=3, thick=0.035):
        for t in range(turns):
            c = V(p) + V((self.j(0.02), self.j(0.02), thick * (1 + 1.7 * t)))
            rr = radius * (1 - 0.04 * t)
            self.tube([c + V((math.cos(a) * rr, math.sin(a) * rr, 0)) for a in [math.tau * i / 12 for i in range(13)]], thick, "rope", sides=5, caps=False)

    # --- Green things
    def leaf(self, p, way, length, wide=0.4, mat="leaf"):
        """One folded leaf from p along `way`, seen from both sides."""
        p, d = V(p), V(way).normalized()
        s = d.cross(V((0, 0, 1)))
        s = s.normalized() if s.length > 0.01 else V((1, 0, 0))
        n = s.cross(d)
        base, half = self.mark(), length * wide / 2
        m = p + d * length * 0.45
        self.verts += [p, m + s * half + n * half * 0.5, p + d * length - n * length * 0.12, m - s * half + n * half * 0.5, m]
        u = self.r.uniform(0, 0.9)
        for a, b, v in ((0, 1, 0.2), (1, 2, 0.2), (2, 3, 0.8), (3, 0, 0.8)):
            uv = [self.uv(mat, u + 0.04 * i, v) for i in range(3)]
            self.bare |= {len(self.faces), len(self.faces) + 1}
            self.quad((base + a, base + b, base + 4), uv)
            self.quad((base + b, base + a, base + 4), uv)

    def tuft(self, p, size=0.5, blades=7):
        """Grass, as it grows round the foot of anything left alone."""
        for i in range(blades):
            a = math.tau * (i + self.r.uniform(-0.3, 0.3)) / blades
            out = self.r.uniform(0.25, 0.7)
            self.leaf(V(p) + V((math.cos(a), math.sin(a), 0)) * size * 0.12, (math.cos(a) * out, math.sin(a) * out, 1), size * self.r.uniform(0.6, 1.1), 0.2, "moss" if i % 3 == 0 else "leaf")

    def sprig(self, p, way, length, pairs=4, size=0.2):
        """A stem with leaves in pairs, the plant the concepts put beside every wall."""
        p, d = V(p), V(way).normalized()
        s = d.cross(V((0, 1, 0))).normalized()
        tip = p + d * length
        self.tube([p, p.lerp(tip, 0.55) + s * self.j(0.05), tip], [0.02, 0.015, 0.008], "leaf", sides=3, caps=False)
        for i in range(pairs):
            q, f = p.lerp(tip, (i + 1) / (pairs + 0.6)), 1 - 0.45 * i / pairs
            for sx in (-1, 1):
                self.leaf(q, s * sx + d * 0.7 + V((0, self.r.uniform(-0.5, 0.5), 0)), size * f * self.r.uniform(0.85, 1.15), 0.5)
        self.leaf(tip, d, size * 0.7, 0.5)

    def vine(self, points, step=0.2, size=0.2, out=(0, -1, 0)):
        """Leaves climbing a line."""
        points, o = [V(p) for p in points], V(out).normalized()
        self.tube(points, 0.018, "brown", sides=3, caps=False)
        for a, b in zip(points, points[1:]):
            d = (b - a).normalized()
            s = d.cross(o)
            for i in range(max(1, round((b - a).length / step))):
                f = (i + self.r.uniform(0.2, 0.8)) * step / (b - a).length
                sx = self.r.choice((-1, 1))
                self.leaf(a.lerp(b, min(f, 1)) + o * 0.03, s * sx + o * 0.5 + d * self.r.uniform(-0.5, 0.4), size * self.r.uniform(0.7, 1.2), 0.62)

    def blossom(self, p, size=0.07, mat="red_dot"):
        p = V(p)
        self.tube([p - V((0, 0, size * 0.5)), p + V((0, 0, size * 0.5))], [size * 0.6, size], mat, sides=5)
