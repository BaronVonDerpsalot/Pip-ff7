"""Builds the band's low-poly instruments (fiddle, bow, reed pipe, drum stick) as glbs with a tiny painted palette.

    python3 tools/instruments/make_instruments.py        # writes assets/creatures/props/{fiddle,fiddle_bow,reed_pipe,drum_stick}.glb

Sizes are in creature heights. Each lies along +x (the neck of the fiddle, the bell of the pipe, the tip of the stick and bow)
with its strings or holes facing +y. KitBand (scripts/kit_band.gd) puts them in hands and plays them.
"""
import io, json, struct
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets/creatures/props"
PALETTE = {"wood": (176, 92, 44), "wood_light": (214, 138, 70), "dark": (66, 40, 32), "string": (240, 226, 190),
           "reed": (196, 178, 92), "reed_dark": (132, 118, 58), "red": (178, 52, 46), "cream": (238, 222, 184)}
NAMES = list(PALETTE)


class Build:
    def __init__(self):
        self.v, self.n, self.uv, self.i = [], [], [], []

    def tri(self, a, b, c, col):
        a, b, c = map(np.asarray, (a, b, c))
        n = np.cross(b - a, c - a)
        size = np.linalg.norm(n)
        if size < 1e-12:
            return
        k = len(self.v)
        self.v += [a, b, c]
        self.n += [n / size] * 3
        self.uv += [((NAMES.index(col) + 0.5) / len(NAMES), 0.5)] * 3
        self.i += [k, k + 1, k + 2]

    def loft(self, rings, col, caps=True):
        """Skins a list of rings (same number of points, counter-clockwise seen from the far end), closed at both ends."""
        for r0, r1 in zip(rings, rings[1:]):
            m = len(r0)
            for j in range(m):
                a, b, c, d = r0[j], r0[(j + 1) % m], r1[(j + 1) % m], r1[j]
                self.tri(a, b, c, col)
                self.tri(a, c, d, col)
        if caps:
            for ring, flip in ((rings[0], True), (rings[-1], False)):
                mid = np.mean(ring, axis=0)
                for j in range(len(ring)):
                    a, b = ring[j], ring[(j + 1) % len(ring)]
                    self.tri(mid, b, a, col) if flip else self.tri(mid, a, b, col)

    def rod(self, points, radii, col, sides=6):
        """A tube along +x through points."""
        rings = []
        for p, r in zip(points, radii):
            t = np.arange(sides) * 2 * np.pi / sides
            rings.append([np.array([p[0], p[1] + r * np.cos(a), p[2] + r * np.sin(a)]) for a in t])
        self.loft(rings, col)

    def box(self, lo, hi, col):
        (x0, y0, z0), (x1, y1, z1) = lo, hi
        ring = lambda x: [np.array(p) for p in ((x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1))]
        self.loft([ring(x0), ring(x1)], col)

    def save(self, name):
        img = Image.new("RGB", (len(NAMES) * 8, 8))
        for k, c in enumerate(NAMES):
            img.paste(PALETTE[c], (k * 8, 0, k * 8 + 8, 8))
        png = io.BytesIO()
        img.save(png, "PNG")
        v, n = np.array(self.v, "<f4"), np.array(self.n, "<f4")
        parts = [v.tobytes(), n.tobytes(), np.array(self.uv, "<f4").tobytes(), np.array(self.i, "<u2").tobytes(), png.getvalue()]
        views, blob = [], b""
        for p in parts:
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(p)})
            blob += p + b"\0" * (-len(p) % 4)
        count = len(self.v)
        acc = lambda view, kind, comp=5126: {"bufferView": view, "componentType": comp, "count": count, "type": kind}
        doc = {"asset": {"version": "2.0", "generator": "tools/instruments"}, "scene": 0, "scenes": [{"nodes": [0]}],
               "nodes": [{"mesh": 0, "name": name}],
               "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}]}],
               "materials": [{"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0}}],
               "textures": [{"source": 0}], "images": [{"bufferView": 4, "mimeType": "image/png"}],
               "accessors": [acc(0, "VEC3") | {"min": v.min(0).tolist(), "max": v.max(0).tolist()}, acc(1, "VEC3"), acc(2, "VEC2"), acc(3, "SCALAR", 5123)],
               "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
        js = json.dumps(doc, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        out = struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)) + struct.pack("<I4s", len(js), b"JSON") + js
        out += struct.pack("<I4s", len(blob), b"BIN\0") + blob
        (OUT / f"{name}.glb").write_bytes(out)
        print(name, count // 3, "triangles")


def fiddle():
    b = Build()
    # half the outline: x along the body, half-width; pinched at the waist
    half = [(-0.17, 0.035), (-0.155, 0.075), (-0.115, 0.1), (-0.07, 0.092), (-0.035, 0.062), (0.0, 0.062), (0.03, 0.08), (0.07, 0.08), (0.1, 0.055), (0.112, 0.02)]
    outline = [(x, w) for x, w in half] + [(x, -w) for x, w in reversed(half)]
    ring = lambda y, k: [np.array([(x + 0.03) * k - 0.03, y, z * k]) for x, z in outline]
    b.loft([ring(-0.028, 0.94), ring(-0.02, 1.0), ring(0.02, 1.0)], "wood")
    b.loft([ring(0.02, 0.97), ring(0.03, 0.9)], "wood_light")
    for s in (-1, 1):   # sound holes
        b.box((-0.05, 0.029, s * 0.036 - 0.004), (0.0, 0.034, s * 0.036 + 0.004), "dark")
    b.box((-0.035, 0.03, -0.03), (-0.025, 0.052, 0.03), "cream")       # bridge
    b.box((-0.15, 0.03, -0.014), (-0.08, 0.042, 0.014), "dark")        # tailpiece
    b.box((0.03, 0.028, -0.013), (0.3, 0.046, 0.013), "dark")          # fingerboard
    b.box((0.1, 0.004, -0.012), (0.31, 0.029, 0.012), "wood")          # neck
    b.box((0.3, -0.006, -0.016), (0.37, 0.034, 0.016), "wood")         # peg box
    b.rod([(0.36, 0.0, 0), (0.385, -0.006, 0), (0.4, -0.012, 0)], [0.026, 0.028, 0.012], "wood_light")
    for k, x in enumerate((0.318, 0.348)):
        b.box((x - 0.005, 0.01, -0.045), (x + 0.005, 0.022, 0.045), "dark")
    for z in (-0.009, -0.003, 0.003, 0.009):
        b.box((-0.1, 0.05, z - 0.0012), (0.3, 0.053, z + 0.0012), "string")
    b.save("fiddle")


def bow():
    b = Build()
    b.rod([(0, 0.02, 0), (0.12, 0.028, 0), (0.3, 0.03, 0), (0.44, 0.022, 0), (0.47, 0.004, 0)], [0.011, 0.009, 0.008, 0.008, 0.006], "wood", 5)
    b.box((0.02, -0.006, -0.008), (0.065, 0.02, 0.008), "dark")
    b.box((0.03, -0.006, -0.007), (0.465, 0.0, 0.007), "string")
    b.save("fiddle_bow")


def pipe():
    b = Build()
    b.rod([(0, 0, 0), (0.05, 0, 0)], [0.012, 0.016], "cream")
    b.rod([(0.05, 0, 0), (0.1, 0, 0), (0.3, 0, 0), (0.33, 0, 0)], [0.022, 0.024, 0.027, 0.03], "reed", 8)
    for x in (0.1, 0.2, 0.3):
        b.rod([(x - 0.006, 0, 0), (x + 0.006, 0, 0)], [0.031, 0.031], "red", 8)
    b.rod([(0.33, 0, 0), (0.37, 0, 0), (0.4, 0, 0)], [0.03, 0.045, 0.07], "reed", 8)
    b.rod([(0.399, 0, 0), (0.402, 0, 0)], [0.055, 0.055], "dark", 8)
    for x in (0.125, 0.15, 0.175, 0.225, 0.25, 0.275):
        b.box((x - 0.006, 0.02, -0.006), (x + 0.006, 0.0295, 0.006), "dark")
    b.save("reed_pipe")


def stick():
    b = Build()
    b.rod([(0, 0, 0), (0.24, 0, 0)], [0.014, 0.01], "wood_light")
    b.rod([(0.23, 0, 0), (0.245, 0, 0), (0.275, 0, 0), (0.29, 0, 0)], [0.012, 0.028, 0.028, 0.012], "red")
    b.save("drum_stick")


if __name__ == "__main__":
    fiddle(); bow(); pipe(); stick()
