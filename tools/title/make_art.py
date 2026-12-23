"""Draws the title's two pictures: the hand-lettered "Pip" and the willow's leaves.
    python3 tools/title/make_art.py        (needs pillow and numpy; writes assets/title/)
The letters are brush strokes: a path, a width along it, a wobble, then paint, shade and ink on top."""
import math, random, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "assets" / "title"
S = 2                       # drawn this many times bigger, then shrunk
W, H = 1100, 760


def curve(pts, n=90):
    """Catmull-Rom through (x, y, half width)."""
    p = [pts[0], *pts, pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = (np.array(q, float) for q in p[i - 1:i + 3])
        for k in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * k + (2 * a - 5 * b + 4 * c - d) * k * k + (3 * b - a - 3 * c + d) * k ** 3))
    out.append(np.array(p[-2], float))
    return out


def brush(draw, pts, seed, grow=0.0, off=(0, 0)):
    rnd = random.Random(seed)
    ph = [rnd.random() * 6.28 for _ in range(3)]
    for i, (x, y, r) in enumerate(curve(pts)):
        r = r * (1 + 0.026 * math.sin(i * 0.05 + ph[0]) + 0.008 * math.sin(i * 0.11 + ph[1])) + grow
        x += 1.4 * math.sin(i * 0.04 + ph[2]) + off[0]
        y += off[1]
        draw.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=255)


# Each stroke: points (x, y, half the brush's width) in a 1100 x 760 picture.
STROKES = [
    # P: the stem, leaning a touch, then the bowl, begun left of the stem with a curl
    [(262, 150, 34), (250, 300, 40), (238, 450, 41), (232, 592, 33)],
    [(112, 236, 15), (150, 158, 30), (262, 112, 38), (390, 122, 44), (462, 214, 47), (426, 322, 44), (330, 372, 34), (262, 366, 22)],
    # i
    [(574, 334, 33), (562, 430, 38), (562, 530, 37), (606, 588, 25), (654, 566, 12)],
    # p: the stem drops under the line, and its tail runs back under the whole word
    [(730, 330, 32), (726, 450, 38), (722, 580, 36), (706, 676, 25), (640, 706, 18), (500, 690, 14), (360, 684, 11), (220, 706, 6)],
    [(736, 392, 22), (800, 334, 33), (886, 338, 41), (930, 430, 43), (886, 530, 40), (804, 562, 31), (740, 534, 20)],
]


def layer(grow=0.0, off=(0, 0)):
    im = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(im)
    for i, s in enumerate(STROKES):
        brush(d, s, i, grow, off)
    return im


def noise(cells, seed):
    rng = np.random.default_rng(seed)
    small = Image.fromarray((rng.random((max(2, H // cells), max(2, W // cells))) * 255).astype("uint8"))
    return np.asarray(small.resize((W * S, H * S), Image.BICUBIC), dtype=np.float32) / 255.0


def logo():
    body = layer()
    ink = layer(11)
    drop = layer(12, (7, 12)).filter(ImageFilter.GaussianBlur(5 * S))
    m = np.asarray(body, np.float32)[..., None] / 255.0
    y = np.linspace(0, 1, H * S, dtype=np.float32)[:, None, None]
    top, mid, low = (np.array(c, np.float32) for c in ([255, 248, 222], [255, 222, 138], [238, 150, 72]))
    k = np.clip((y - 0.14) / 0.72, 0, 1)
    paint = np.where(k < 0.5, top + (mid - top) * (k * 2), mid + (low - mid) * (k * 2 - 1))
    paint = paint * (0.93 + 0.10 * noise(70, 1)[..., None] + 0.05 * noise(16, 2)[..., None])      # pools of wash
    # shade along the lower right of every stroke, light along the upper left
    inner = np.asarray(body.filter(ImageFilter.GaussianBlur(9 * S)), np.float32) / 255.0
    d = 9 * S
    slope = np.roll(np.roll(inner, d, 0), d, 1) - np.roll(np.roll(inner, -d, 0), -d, 1)
    paint = paint * (1 + 0.24 * np.clip(-slope, -1, 1)[..., None] * -1)
    paint = np.clip(paint, 0, 255)
    inkc = np.array([54, 33, 38], np.float32)
    im = paint * m + inkc * (1 - m)
    a = np.maximum(np.asarray(ink, np.float32), np.asarray(drop, np.float32) * 0.5)
    # under the soft drop the colour is the ink's
    out = np.dstack([im, a]).astype("uint8")
    pic = Image.fromarray(out, "RGBA").resize((W, H), Image.LANCZOS)
    # dry-brush glints, by hand
    g = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    for pts in ([(236, 190, 5), (228, 300, 7), (222, 380, 3)], [(300, 92, 3), (380, 100, 6), (430, 142, 3)],
                [(546, 366, 4), (538, 430, 6), (538, 480, 3)], [(706, 366, 4), (702, 440, 6), (700, 500, 3)], [(834, 316, 3), (884, 316, 5), (914, 350, 3)]):
        for x, yy, r in curve(pts, 40):
            gd.ellipse([(x - r) * S, (yy - r) * S, (x + r) * S, (yy + r) * S], fill=(255, 255, 246, 190))
    pic.alpha_composite(g.resize((W, H), Image.LANCZOS))
    pic.save(OUT / "pip_logo.png")


def strand():
    rnd = random.Random(7)
    w, h, k = 128, 768, 3
    im = Image.new("RGBA", (w * k, h * k), (110, 140, 60, 0))
    d = ImageDraw.Draw(im)
    greens = [(104, 142, 58), (128, 164, 68), (152, 184, 84), (92, 126, 60), (176, 198, 104)]
    for lane, start in ((0.34, 0.0), (0.64, 0.03), (0.5, 0.0)):
        end = rnd.uniform(0.86, 0.985)
        ph = rnd.random() * 6
        def at(t):
            return ((lane + 0.05 * math.sin(t * 5 + ph)) * w * k, t * h * k)
        d.line([at(start + (end - start) * i / 60) for i in range(61)], fill=(112, 104, 58, 255), width=5)
        t = start
        side = 1
        while t < end:
            x, y = at(t)
            long = rnd.uniform(44, 74) * k * (1 - 0.35 * t) * 0.75
            a = math.radians(rnd.uniform(18, 40)) * side
            tip = (x + math.sin(a) * long, y + math.cos(a) * long)
            nx, ny = math.cos(a), -math.sin(a)
            fat = rnd.uniform(4.2, 6.4) * k
            mid = (x + (tip[0] - x) * 0.42, y + (tip[1] - y) * 0.42)
            c = greens[rnd.randrange(5)]
            left, right = (mid[0] + nx * fat, mid[1] + ny * fat), (mid[0] - nx * fat, mid[1] - ny * fat)
            d.polygon([(x, y), left, tip, right], fill=(*c, 255))
            d.polygon([(x, y), left, tip], fill=(*(min(255, int(v * 1.14)) for v in c), 255))
            t += rnd.uniform(0.010, 0.017)
            side = -side
    im = im.resize((w, h), Image.LANCZOS)
    im.save(OUT / "willow_strand.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    logo()
    strand()
