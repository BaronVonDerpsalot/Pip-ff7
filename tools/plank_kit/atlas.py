"""Paints the one picture every plank-kit model shares: planks in several woods and flaking paints, tin, rope, moss and
flat swatches, with the drawn dark edges the toon look wants. No downloads and no generator: it is all drawn here.

  python3 tools/plank_kit/atlas.py out.png [seed]"""
import random, sys
from PIL import Image, ImageDraw

SIZE, SS = 1024, 2          # final pixels, and how much bigger it is drawn before shrinking
# name: (top, height) in final pixels. Every row runs the full width, along the plank.
ROWS = {}
_y = 0
for _name, _h in [("grey", 64), ("grey2", 64), ("brown", 64), ("tan", 64), ("tide", 64), ("teal", 64), ("mustard", 64),
                  ("coral", 64), ("rust", 128), ("tin", 128), ("rope", 32), ("iron", 32), ("moss", 64), ("dark", 32),
                  ("swatch", 32), ("tealtin", 64)]:
    ROWS[_name] = (_y, _h)
    _y += _h
SWATCHES = ["glow", "glass", "ink", "end", "cloth", "cork", "red", "cream"]      # 128 px each along the swatch row
SWATCH_COLOURS = ["#ffd866", "#3f5f6b", "#2b231f", "#c79a63", "#efe2c4", "#cf8a4a", "#c8553d", "#f4ead0"]

WOOD = {"grey": ("#aaa08c", "#7c7263", "#c6bda8"), "grey2": ("#948c7e", "#6a6257", "#b1a897"),
        "brown": ("#8c6443", "#5f402b", "#aa8057"), "tan": ("#bd8f5c", "#8b6239", "#d9b07b"),
        "dark": ("#4a3c33", "#33281f", "#5d4c40")}
PAINT = {"teal": ("#4faaa3", "#36827f", "#74c6bb"), "mustard": ("#dda83f", "#b17f27", "#f0c766"),
         "coral": ("#d9735a", "#ad5140", "#ee957a")}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def wander(r, n, step, amp):
    """A line that strays: n heights, each a small step from the last, pulled back towards 0."""
    out, y = [], 0.0
    for _ in range(n):
        y = y * 0.9 + r.uniform(-step, step)
        out.append(max(-amp, min(amp, y)))
    return out


def streak(d, r, y, x0, x1, colour, width, amp):
    n = max(2, int((x1 - x0) / 24))
    w = wander(r, n + 1, amp * 0.5, amp)
    d.line([(x0 + (x1 - x0) * i / n, y + w[i]) for i in range(n + 1)], fill=colour, width=max(1, int(width)), joint="curve")


def wood(d, r, top, h, colours, edges=True):
    base, dark, light = map(rgb, colours)
    W = SIZE * SS
    d.rectangle([0, top, W, top + h], fill=base)
    for _ in range(int(h / 7)):                                      # broad soft bands of lighter and darker wood
        x = r.uniform(-0.1, 0.9) * W
        c = tuple(int(b + (o - b) * 0.35) for b, o in zip(base, r.choice([dark, light])))
        streak(d, r, top + r.uniform(0.1, 0.9) * h, x, x + r.uniform(0.15, 0.5) * W, c, h * r.uniform(0.06, 0.16), h * 0.05)
    for _ in range(int(h / 6)):                                      # grain
        x = r.uniform(-0.1, 0.95) * W
        streak(d, r, top + r.uniform(0.08, 0.92) * h, x, x + r.uniform(0.06, 0.35) * W, dark, r.choice([2, 2, 3]), h * 0.04)
    for _ in range(5):                                               # knots
        x, y, s = r.uniform(0, W), top + r.uniform(0.3, 0.7) * h, h * r.uniform(0.07, 0.13)
        d.ellipse([x - s * 2.4, y - s * 1.5, x + s * 2.4, y + s * 1.5], outline=dark, width=2)
        d.ellipse([x - s * 1.2, y - s * 0.8, x + s * 1.2, y + s * 0.8], fill=dark)
    if edges:
        edge(d, r, top, h, light, tuple(int(c * 0.55) for c in dark))


def edge(d, r, top, h, light, ink):
    W = SIZE * SS
    streak(d, r, top + h * 0.09, 0, W, light, h * 0.045, h * 0.012)
    for y in (top + h * 0.015, top + h * 0.985):
        streak(d, r, y, 0, W, ink, h * 0.06, h * 0.015)


def blob(r, x, y, sx, sy, n=9):
    import math
    return [(x + math.cos(i / n * math.tau) * sx * r.uniform(0.6, 1.1), y + math.sin(i / n * math.tau) * sy * r.uniform(0.6, 1.1))
            for i in range(n)]


def painted(d, r, top, h, colours):
    base, dark, light = map(rgb, colours)
    W = SIZE * SS
    d.rectangle([0, top, W, top + h], fill=base)
    for _ in range(9):
        x = r.uniform(-0.1, 0.9) * W
        streak(d, r, top + r.uniform(0.1, 0.9) * h, x, x + r.uniform(0.1, 0.4) * W, r.choice([dark, light]), h * r.uniform(0.03, 0.08), h * 0.04)
    for _ in range(26):                                              # flakes, mostly at the edges, down to grey wood
        x, y = r.uniform(0, W), top + h * r.choice([r.uniform(0, 0.15), r.uniform(0.85, 1), r.uniform(0.1, 0.9)])
        p = blob(r, x, y, h * r.uniform(0.12, 0.6), h * r.uniform(0.05, 0.14))
        d.polygon(p, fill=rgb("#a99e8a"), outline=dark)
    edge(d, r, top, h, light, tuple(int(c * 0.5) for c in dark))


def tin(d, r, top, h, base, dark, light, spots, ridges):
    base, dark, light = map(rgb, (base, dark, light))
    W = SIZE * SS
    d.rectangle([0, top, W, top + h], fill=base)
    for _ in range(int(h / 6)):                                      # stains running down the slope
        x = r.uniform(-0.05, 0.95) * W
        streak(d, r, top + r.uniform(0, 1) * h, x, x + r.uniform(0.05, 0.3) * W, rgb(r.choice(spots)), h * r.uniform(0.02, 0.09), h * 0.015)
    for _ in range(12):
        x, y = r.uniform(0, W), top + r.uniform(0.05, 0.95) * h
        d.polygon(blob(r, x, y, h * r.uniform(0.08, 0.3), h * r.uniform(0.03, 0.1)), fill=rgb(r.choice(spots)))
    for i in range(ridges + 1):
        streak(d, r, top + h * i / ridges, 0, W, dark, h * 0.022, h * 0.006)
        if i < ridges:
            streak(d, r, top + h * (i + 0.45) / ridges, 0, W, light, h * 0.02, h * 0.005)


def paint(path, seed=7):
    r = random.Random(seed)
    img = Image.new("RGB", (SIZE * SS, SIZE * SS), rgb("#8c6443"))
    d = ImageDraw.Draw(img)
    at = lambda n: (ROWS[n][0] * SS, ROWS[n][1] * SS)
    W = SIZE * SS
    # tin goes first, and each row after covers what strays over its edge
    tin(d, r, *at("rust"), "#c0602f", "#74331f", "#dd8748", ["#a34a26", "#d97b3c", "#8a3d24", "#e19a58"], 8)
    tin(d, r, *at("tin"), "#98a3a0", "#59635f", "#bcc6c0", ["#7f8b88", "#b0693f", "#adb7b2", "#c17d4b"], 8)
    tin(d, r, *at("tealtin"), "#5f9f97", "#35625f", "#86bfb3", ["#4d8780", "#b0693f", "#73b0a6"], 8)
    for n, c in WOOD.items():
        wood(d, r, *at(n), c)
    for n, c in PAINT.items():
        painted(d, r, *at(n), c)
    # a post that stands in the tide: slime at the foot, a pale salt line, dry wood above. It is read from the foot up.
    top, h = at("tide")
    wood(d, r, top, h, ("#9a8a72", "#6c5c49", "#b9a98d"), edges=False)
    for x1, c in [(0.30, "#6e6a4a"), (0.245, "#4d5a35"), (0.12, "#36432c")]:
        n = 16
        d.polygon([(0, top)] + [(W * (x1 + r.uniform(-0.012, 0.02)), top + h * i / n) for i in range(n + 1)] + [(0, top + h)], fill=rgb(c))
    for _ in range(60):
        x = r.uniform(0, 0.24) * W
        streak(d, r, top + r.uniform(0, 1) * h, x, x + r.uniform(0.01, 0.05) * W, rgb(r.choice(["#6b7d3f", "#2c3825", "#86964d"])), r.choice([3, 5, 7]), h * 0.03)
    for _ in range(14):
        x, y = r.uniform(0.17, 0.25) * W, top + r.uniform(0, 1) * h
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=rgb("#d8cfb4"), outline=rgb("#6c5c49"), width=2)          # barnacles
    top, h = at("rope")
    d.rectangle([0, top, W, top + h], fill=rgb("#d0a869"))
    for x in range(-h, W, 20):
        d.line([(x, top + h), (x + h * 0.7, top)], fill=rgb("#8a6435"), width=5)
        d.line([(x + 8, top + h), (x + 8 + h * 0.7, top)], fill=rgb("#e8c88d"), width=3)
    top, h = at("iron")
    d.rectangle([0, top, W, top + h], fill=rgb("#5d5450"))
    for _ in range(40):
        x = r.uniform(0, W)
        d.polygon(blob(r, x, top + r.uniform(0.1, 0.9) * h, h * r.uniform(0.2, 0.9), h * 0.15), fill=rgb(r.choice(["#8f4d2d", "#746a64", "#4a4240", "#a86237"])))
    top, h = at("moss")
    d.rectangle([0, top, W, top + h], fill=rgb("#7f9350"))
    for _ in range(420):
        x = r.uniform(-0.02, 1) * W
        streak(d, r, top + r.uniform(0, 1) * h, x, x + r.uniform(20, 120), rgb(r.choice(["#5f7638", "#98ab63", "#6d8443", "#b0be7c"])), r.choice([4, 6, 8]), h * 0.04)
    top, h = at("swatch")
    for i, c in enumerate(SWATCH_COLOURS):
        d.rectangle([i * 128 * SS, top, (i + 1) * 128 * SS, top + h], fill=rgb(c))
    img.resize((SIZE, SIZE), Image.LANCZOS).quantize(256, dither=Image.Dither.NONE).save(path)
    return path


if __name__ == "__main__":
    paint(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 7)
