"""Paints the two pictures every scripted outfit shares (docs/recipes/clothes-kit.md): python3 tools/clothes_kit/cloth.py
cloth.png is light and dark only where the cloth can be recoloured, and real paint where it can't (lace, reeds).
cloth_mask.png says which colour goes where: red the main cloth, green the trim, blue the metal.
REGIONS here and in scripts/clothes_kit.gd must agree: [x, y, wide, high] out of 1024."""
import math, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N, S = 1024, 2
OUT = pathlib.Path(__file__).parents[2] / "assets/clothes"
REGIONS = {
    "coat": (0, 0, 512, 512), "skirt": (512, 0, 512, 384), "shade": (512, 384, 512, 128), "pallu": (0, 512, 768, 160),
    "main": (0, 672, 256, 160), "trim": (256, 672, 256, 160), "lace": (512, 672, 256, 160), "metal": (768, 512, 256, 64),
    "reed": (768, 576, 256, 96), "waistcoat": (768, 672, 256, 256), "feather": (0, 832, 512, 96), "hat": (512, 832, 256, 192),
    "print": (0, 928, 512, 96),
}
# How light cloth at "1.0" is: the shader's own fur_key, so that it gives back the very colour asked for (pip_toon.gdshader, tint_areas).
KEY = 0.204
rng = np.random.default_rng(7)
light = np.ones((N * S, N * S), np.float32)
paint = Image.new("RGB", (N * S, N * S), "#f3e6c4")
mask = Image.new("RGB", (N * S, N * S), 0)
dm, dp = ImageDraw.Draw(mask), ImageDraw.Draw(paint)
AREA = {"main": (255, 0, 0), "trim": (0, 255, 0), "metal": (0, 0, 255), "paint": (0, 0, 0)}


def box(name):
    x, y, w, h = REGIONS[name]
    return x * S, y * S, w * S, h * S

def at(name):
    """u, v (0 to 1) over a region, and the slice of `light` it is."""
    x, y, w, h = box(name)
    v, u = np.mgrid[0:h, 0:w].astype(np.float32)
    return u / (w - 1), v / (h - 1), (slice(y, y + h), slice(x, x + w))

def fill(name, area, colour=None):
    x, y, w, h = box(name)
    dm.rectangle((x, y, x + w, y + h), fill=AREA[area])
    if colour: dp.rectangle((x, y, x + w, y + h), fill=colour)

def part(name, area, u0, v0, u1, v1, colour=None):
    x, y, w, h = box(name)
    r = (x + u0 * w, y + v0 * h, x + u1 * w, y + v1 * h)
    dm.rectangle(r, fill=AREA[area])
    if colour: dp.rectangle(r, fill=colour)

def mango(name, area, u, v, size, turn=0.0, hole=None, aspect=1.0):
    """The curled drop on printed cloth."""
    x, y, w, h = box(name)
    for k, a in ((1.0, area), (0.30, hole)):
        if a is None: continue
        pts = []
        for i in range(40):
            t = math.tau * i / 40
            r = 0.5 * (1 - 0.62 * max(math.cos(t), 0) ** 2)        # fat below, drawn in above
            px, py = math.sin(t) * r * 0.85, 0.18 - math.cos(t) * 0.5 * (1.35 if math.cos(t) > 0 else 0.9)
            px += 1.1 * max(-py - 0.05, 0) ** 2; py += 0.5 * max(-py - 0.30, 0)
            c, s_ = math.cos(turn), math.sin(turn)
            pts.append((x + u * w + (px * c - py * s_) * size * k * S * aspect, y + v * h + (px * s_ + py * c) * size * k * S))
        dm.polygon(pts, fill=AREA[a])

def dots(name, area, v, n, r, aspect=1.0):
    x, y, w, h = box(name)
    for i in range(n):
        cx, cy = x + (i + 0.5) / n * w, y + v * h
        dm.ellipse((cx - r * S * aspect, cy - r * S, cx + r * S * aspect, cy + r * S), fill=AREA[area])


fill("coat", "main")
for a in ((0.0, 0, 0.035, 1), (0.965, 0, 1, 1), (0, 0.955, 1, 1)): part("coat", "metal", *a)
for a in ((0.05, 0, 0.062, 0.93), (0.938, 0, 0.95, 0.93), (0.05, 0.915, 0.95, 0.93)): part("coat", "trim", *a)
fill("skirt", "main")
part("skirt", "metal", 0, 0.83, 1, 0.985); part("skirt", "trim", 0, 0.868, 1, 0.945); part("skirt", "metal", 0, 0.775, 1, 0.795)
dots("skirt", "metal", 0.9065, 12, 8)
for i in range(6):   # the skirt shows this picture four times, each the mirror of the last
    mango("skirt", "metal", (i + 0.5) / 6, 0.68, 44, 0.3)
    mango("skirt", "metal", (i + 0.0) / 6, 0.42, 24, -0.3)
    mango("skirt", "metal", (i + 0.5) / 6, 0.20, 16, 0.3)
fill("shade", "main")
part("shade", "metal", 0, 0, 1, 0.07); part("shade", "metal", 0, 0.86, 1, 1); part("shade", "trim", 0, 0.79, 1, 0.83)
for i in range(10):
    mango("shade", "metal", (i + 0.5) / 10, 0.48, 30, 0.2, None, 0.8)
    part("shade", "trim", i / 10 - 0.004, 0.07, i / 10 + 0.004, 0.79)
fill("pallu", "main")
for a in ((0, 0, 1, 0.13), (0, 0.87, 1, 1), (0.9, 0, 1, 1)): part("pallu", "metal", *a)
part("pallu", "trim", 0.925, 0.0, 0.965, 1)
for i in range(15): mango("pallu", "metal", 0.04 + i * 0.058, 0.5 + (0.13 if i % 2 else -0.13), 24, 1.2)
fill("main", "main"); fill("trim", "trim"); fill("metal", "metal")
fill("lace", "paint", "#fbf4e2"); fill("waistcoat", "paint", "#f1e3c0"); fill("feather", "paint", "#fbf3df"); fill("reed", "paint", "#a5b45a")
fill("hat", "main"); fill("print", "main")
for i in range(12): mango("print", "metal", (i + 0.5) / 12, 0.5, 24, 0.2)

# Painted light: calm broad washes, and folds where cloth folds.
def wash(name, much=0.10, stretch=(5, 5)):
    u, v, s = at(name)
    h, w = u.shape
    n = Image.fromarray((rng.random((stretch[1], stretch[0])) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    f = np.asarray(n, np.float32) / 255 - 0.5
    light[s] *= 1 + np.round(f * 2 * 4) / 4 * much   # steps, as a brush leaves
def folds(name, n, much, start=0.0, sharp=3.0, lean=0.0):
    u, v, s = at(name)
    grow = np.clip((v - start) / max(1 - start, 0.01), 0, 1)
    w = np.cos(math.tau * (u * n + lean * v + 0.12 * np.sin(v * 5 + u * 9)))
    light[s] *= 1 - much * grow * np.clip(w, 0, 1) ** sharp
def foot(name, much=0.18, where=0.75, top=0.0):
    u, v, s = at(name)
    light[s] *= 1 - much * np.clip((v - where) / (1 - where), 0, 1) - top * np.clip(1 - v / 0.12, 0, 1)
for r in REGIONS: wash(r, 0.10)
folds("coat", 9, 0.34, 0.2); foot("coat", 0.16, 0.7, 0.12)
folds("skirt", 4, 0.34, 0.0); foot("skirt", 0.12, 0.6, 0.2)
folds("shade", 10, 0.14, 0.0, 6.0); foot("shade", 0.10, 0.5)
u, v, s = at("pallu")
for c in (0.27, 0.48, 0.70): light[s] *= 1 - 0.22 * np.exp(-((v - c - 0.03 * np.sin(u * 17)) / 0.025) ** 2)
folds("main", 5, 0.14, 0.0, 3.0); folds("hat", 3, 0.14, 0.0, 2.0); foot("hat", 0.18, 0.72)
folds("trim", 4, 0.08, 0.0); folds("lace", 9, 0.16, 0.1); folds("waistcoat", 2, 0.05, 0.0)
u, v, s = at("waistcoat")
light[s] *= 1 - 0.20 * np.exp(-((u - 0.5) / 0.012) ** 2)
for c in (0.24, 0.76):
    light[s] *= 1 - 0.30 * ((np.abs(v - 0.70 - 0.05 * np.abs(u - c)) < 0.010) & (np.abs(u - c) < 0.11))
light[s] *= 1 - 0.14 * np.clip((np.abs(u - 0.5) - 0.3) / 0.2, 0, 1)
u, v, s = at("feather")
light[s] *= 1 - 0.28 * np.exp(-((v - 0.5) / 0.03) ** 2) - 0.14 * (np.cos(math.tau * (u * 22 - np.abs(v - 0.5) * 5)) > 0.82)
u, v, s = at("reed")
light[s] *= 1 - 0.22 * (np.cos(math.tau * u * 14) > 0.7)
u, v, s = at("coat")
light[s] *= 1 - 0.28 * np.exp(-((u - 0.5) / 0.006) ** 2) * (v > 0.35)   # the seam down his back

light = np.clip(light, 0.45, 1.3)
m = np.asarray(mask, np.float32) / 255
base = (np.asarray(paint, np.float32) / 255) ** 2.2
out = base * light[..., None]
for i, k in enumerate(("main", "trim", "metal")):
    out = out * (1 - m[..., i:i + 1]) + (KEY * light)[..., None] * m[..., i:i + 1]
img = Image.fromarray((np.clip(out, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).resize((N, N), Image.LANCZOS)
OUT.mkdir(parents=True, exist_ok=True)
img.save(OUT / "cloth.png", optimize=True)
mask.resize((N, N), Image.LANCZOS).save(OUT / "cloth_mask.png", optimize=True)
