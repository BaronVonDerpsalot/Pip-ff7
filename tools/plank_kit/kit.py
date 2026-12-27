"""The plank kit's own geometry: beams, sheets, tubes and swatches, each a little off, all sharing one picture (atlas.py).
Metres, z up, the front faces -y (which Godot sees as +z). `crook` is the one crookedness setting: 0 straight, 1 as
designed, 2 about to fall over."""
import math, random
from mathutils import Vector
from atlas import ROWS, SIZE, SWATCHES

V = Vector
METRES = 4.0                       # how much plank one full row of the picture covers


class Kit:
    def __init__(self, seed=1, crook=1.0, skin=None):
        self.r, self.crook, self.skin = random.Random(seed), crook, skin or {}
        self.verts, self.faces, self.uvs = [], [], []

    # --- small helpers
    def j(self, amount):
        """A random nudge either way, scaled by the crookedness."""
        return self.r.uniform(-amount, amount) * self.crook

    def row(self, role):
        """The picture row for a role: a skin turns "wall" into a wood or a paint; a list picks one at random."""
        m = self.skin.get(role, role)
        return self.r.choice(m) if isinstance(m, (list, tuple)) else m

    def uv(self, mat, u, v):
        if mat in SWATCHES:
            top, h = ROWS["swatch"]
            return ((SWATCHES.index(mat) + 0.5) * 128 / SIZE, 1 - (top + h / 2) / SIZE)
        top, h = ROWS[mat]
        return (min(max(u, 0.002), 0.998), 1 - (top + 1 + v * (h - 2)) / SIZE)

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
    def beam(self, p0, p1, w, t, mat, face=(0, -1, 0), segs=2, bow=0.02, taper=0.06, ends=0.03, skip="", tide=False):
        """A plank from p0 to p1: w across, t thick, its broad side towards `face`. skip: b back, s sides, e ends."""
        p0, p1, mat = V(p0), V(p1), self.row(mat)
        d = p1 - p0
        length = d.length
        d.normalize()
        n = V(face)
        n = (n - d * n.dot(d)).normalized()
        s = d.cross(n)
        bs, bn, base = self.j(bow) * length, self.j(bow) * length, self.mark()
        span = min(length / METRES, 0.98)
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
            for k, (v0, v1) in enumerate(((0, 1), (0.12, 0.3), (1, 0), (0.3, 0.12))):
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

    def sheet(self, corner, along, across, mat, waves=5, segs=2, depth=0.035):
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

    def poly(self, points, mat, thick=0.0, towards=(0, -1, 0)):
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
            e = self.uv("dark", 0.3, 0.5)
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
