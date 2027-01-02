"""Paints the one picture every plank-kit model shares, in the manner of the game's Ghibli-style concepts: calm flat colour, broad
soft washes, a few short nicks, thin warm-brown lines, damp at the foot and shade under the eaves. All drawn here, no generator.

  python3 tools/plank_kit/atlas.py out.png [seed]"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter

W, H, SS = 1024, 2048, 2     # final pixels, and how much bigger it is drawn before shrinking
INK = "#4a2c20"              # the line: warm dark brown, never black
# Woods and paints come three ways: plain; `_up`, one whole board from its damp foot to the shade under the eaves; `_sh`, in shade.
WOOD = {"grey": "#b0a793", "grey2": "#968e7e", "brown": "#85583a", "tan": "#b78a58"}
PAINT = {"teal": "#5fa197", "mustard": "#d6a245", "coral": "#cb6750", "red": "#a8452f", "green": "#6c8a54", "cream": "#e2d5b4"}
TIN = {"rust": "#b45a33", "tin": "#96a39d", "tealtin": "#528f84", "mosstin": "#77874f"}
# A district's own paint: the same picture, strip for strip, in other colours, so every model and the shader fit it as they are.
PALETTES = {
    "strand": {"grey": "#cfc3a9", "grey2": "#b7ab95", "brown": "#9c7552", "tan": "#d3b384", "teal": "#7fb9b4", "mustard": "#e6bd62", "coral": "#e0917f",
               "red": "#34588f", "green": "#9db58a", "cream": "#f3ead2", "rust": "#3f6398", "tin": "#dccfae", "tealtin": "#6fa9ab", "mosstin": "#c98275"},
    # Bell Tower Quay: boards tarred blue-black and brown-black, like net huts, under copper, slate and verdigris, with one bright door each
    "quay": {"grey": "#4b5467", "grey2": "#5b6274", "brown": "#5d4842", "tan": "#a98a63", "teal": "#2f7f88", "mustard": "#f2b93f", "coral": "#ee6f4e",
             "red": "#b8352f", "green": "#4c7d5c", "cream": "#f1e6c9", "rust": "#bd6340", "tin": "#73879a", "tealtin": "#58a698", "mosstin": "#858a52"},
    # Croaksworth's Reach: sugared almonds. grey lilac, grey2 pistachio, tan butter, coral rose, teal sky; red is aubergine, green is swan-pond green, and the tins are slates
    "reach": {"grey": "#cfb4dc", "grey2": "#a7cf93", "brown": "#8a5b46", "tan": "#f6d27a", "teal": "#86c3d8", "mustard": "#f2b632", "coral": "#f39c8e",
              "red": "#7a2f5e", "green": "#15705a", "cream": "#fcf3df", "rust": "#6a5596", "tin": "#4f6b92", "tealtin": "#2f8f86", "mosstin": "#c27a6c"},
    # Cypress Banks: bark, limewash and willow, and the loud colours things go when they grow on a tree. tin is plum toadstool, rust fox, tealtin fern, mosstin moss
    "cypress": {"grey": "#9d8f7b", "grey2": "#7b6c60", "brown": "#69452f", "tan": "#cfa566", "teal": "#4d9a92", "mustard": "#f0ac38", "coral": "#e2703f",
                "red": "#a93a3c", "green": "#64934a", "cream": "#f3e8cc", "rust": "#b4562c", "tin": "#85649a", "tealtin": "#3f8f78", "mosstin": "#8ba643"},
    # Sluice Works: grey is red brick, grey2 the dark sort, tan bare copper, teal copper gone green; red is the murk behind the doors; the tins are slate, verdigris, copper and rust
    "sluice": {"grey": "#bd6a4c", "grey2": "#74494a", "brown": "#5e4136", "tan": "#dc9254", "teal": "#62b8a2", "mustard": "#edb640", "coral": "#ea5c3a",
               "red": "#5d2f70", "green": "#3c6b58", "cream": "#f0e4c9", "rust": "#b9603a", "tin": "#5f7288", "tealtin": "#4aa893", "mosstin": "#cf8c4c"},
    # Sunken Quarter: grey is white stone, grey2 the same wet, brown driftwood, teal sea glass, red anemone; the tins are the insides of shells
    "sunken": {"grey": "#dfe6df", "grey2": "#9fb7b6", "brown": "#7c6a66", "tan": "#eed9bd", "teal": "#74cfc6", "mustard": "#edc056", "coral": "#f57f6c",
               "red": "#c9457f", "green": "#3d7d66", "cream": "#f8f2e4", "rust": "#ee9aa4", "tin": "#8b9bd6", "tealtin": "#43b2b0", "mosstin": "#b78ad4"},
    # Floating Market: plain wood in the grey, and everything else as loud as it would go
    "market": {"grey": "#cba87e", "grey2": "#a67c5d", "brown": "#6f453b", "tan": "#f0cd90", "teal": "#2fa9a6", "mustard": "#ffc13b", "coral": "#f46a4e",
               "red": "#a9356f", "green": "#649f4e", "cream": "#fff0d2", "rust": "#dc5340", "tin": "#4b70b8", "tealtin": "#2d9d8c", "mosstin": "#8f62b3"},
    # The country between them: grey is old stone, and nearly all the rest is flowers. teal is cornflower, red poppy; the tins are mallow, lupin, verdigris and sea pink
    "wilds": {"grey": "#b4b0a4", "grey2": "#918e86", "brown": "#7a5638", "tan": "#dca564", "teal": "#6f9fe0", "mustard": "#f7c437", "coral": "#f58a5c",
              "red": "#d93a3f", "green": "#6d9a55", "cream": "#fdf6e0", "rust": "#b24a86", "tin": "#8c74cf", "tealtin": "#58a898", "mosstin": "#ee94b8"},
}
ROWS, _y = {}, 0
for _n in [*WOOD, *PAINT]:
    for _k in ("", "_up", "_sh"):
        ROWS[_n + _k] = (_y, 46)
        _y += 46
for _n, _h in [("tide", 46), *((t, 96) for t in TIN), ("rope", 32), ("iron", 32), ("moss", 46), ("leaf", 46), ("dark", 32), ("swatch", 32)]:
    ROWS[_n] = (_y, _h)
    _y += _h
SWATCHES = ["glow", "glass", "ink", "end", "cloth", "cork", "red_dot", "cream_dot"]      # 128 px each along the swatch row
SWATCH_COLOURS = ["#ffc94f", "#3d5a5e", "#33231c", "#c99c66", "#ede0c0", "#c98549", "#c4513a", "#f2e6c8"]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) if isinstance(h, str) else h


def mix(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(rgb(a), rgb(b)))


class Row:
    """One strip, painted at SS times its size."""
    def __init__(self, r, h, base):
        self.r, self.w, self.h = r, W * SS, h * SS
        self.img = Image.new("RGB", (self.w, self.h), rgb(base))

    def wash(self, colour, n, size, strength):
        """Broad soft patches, laid on wet."""
        r, q = self.r, 4
        m = Image.new("L", (self.w // q, self.h // q), 0)
        d = ImageDraw.Draw(m)
        for _ in range(n):
            x, y = r.uniform(0, self.w) / q, r.uniform(0, self.h) / q
            sx, sy = size * self.h / q * r.uniform(1.5, 5), size * self.h / q * r.uniform(0.3, 0.8)
            d.ellipse([x - sx, y - sy, x + sx, y + sy], fill=int(255 * strength * r.uniform(0.5, 1)))
        self.over(colour, m.filter(ImageFilter.GaussianBlur(self.h / q * 0.1)))

    def over(self, colour, mask):
        self.img.paste(Image.new("RGB", self.img.size, rgb(colour)), (0, 0), mask.resize(self.img.size, Image.BILINEAR))

    def ramp(self, colour, stops):
        """Colour laid along the board: (place, strength) pairs, with a hand-painted wobble to its edge."""
        w, h = 256, 8
        m = Image.new("L", (w, h))
        for y in range(h):
            off = self.r.uniform(-0.02, 0.02)
            for x in range(w):
                t = x / w + off
                v = stops[-1][1]
                for (a, p), (b, q) in zip(stops, stops[1:]):
                    if t <= b:
                        v = p + (q - p) * max(0.0, min(1.0, (t - a) / (b - a)))
                        break
                m.putpixel((x, y), int(255 * v))
        self.over(colour, m)

    def line(self, x0, x1, y, colour, width, amp=0.03):
        n = max(2, int((x1 - x0) / 40))
        at, pts = 0.0, []
        for i in range(n + 1):
            at = at * 0.85 + self.r.uniform(-amp, amp) * self.h * 0.6
            pts.append((x0 + (x1 - x0) * i / n, y + at))
        ImageDraw.Draw(self.img).line(pts, fill=rgb(colour), width=max(1, round(width)), joint="curve")

    def nicks(self, n, colour):
        """Short strokes, thick in the middle, the way the concepts mark wood."""
        d = ImageDraw.Draw(self.img)
        for _ in range(n):
            x, y = self.r.uniform(0, self.w), self.r.uniform(0.12, 0.88) * self.h
            ln, t = self.r.uniform(14, 60), self.r.uniform(1.5, 3.5)
            d.polygon([(x, y), (x + ln * 0.4, y - t * 0.6), (x + ln, y + self.r.uniform(-2, 2)), (x + ln * 0.45, y + t * 0.6)], fill=rgb(colour))

    def chips(self, n, colour, line, xs=(0, 1)):
        d = ImageDraw.Draw(self.img)
        for _ in range(n):
            x = self.r.uniform(*xs) * self.w
            y = self.h * self.r.choice([self.r.uniform(-0.02, 0.1), self.r.uniform(0.9, 1.02), self.r.uniform(0.2, 0.8)])
            sx, sy = self.h * self.r.uniform(0.12, 0.5), self.h * self.r.uniform(0.05, 0.13)
            p = [(x + math.cos(a) * sx * self.r.uniform(0.6, 1.1), y + math.sin(a) * sy * self.r.uniform(0.6, 1.1)) for a in [i / 8 * math.tau for i in range(8)]]
            d.polygon(p, fill=rgb(colour), outline=rgb(line))

    def edges(self, light, ink):
        self.line(0, self.w, self.h * 0.12, light, self.h * 0.05, 0.008)
        for y in (0.012, 0.988):
            self.line(0, self.w, y * self.h, ink, self.h * 0.055, 0.008)


def board(r, h, base, paint, kind):
    warm = mix(base, "#5a3226", 0.45)                                # shadows go warm and dark, lights go creamy
    light = mix(base, "#fff0cf", 0.35)
    s = Row(r, h, base)
    s.wash(light, 7, 0.5, 0.55)
    s.wash(warm, 6, 0.5, 0.35)
    for _ in range(3 if paint else 5):                               # grain: a few long quiet lines
        x = r.uniform(-0.1, 0.8) * s.w
        s.line(x, x + r.uniform(0.15, 0.5) * s.w, r.uniform(0.2, 0.85) * s.h, mix(base, warm, 0.55), 2, 0.05)
    s.nicks(12 if paint else 16, mix(base, INK, 0.55))
    if paint:
        s.chips(7, "#a59a85", mix(base, INK, 0.5))
    else:
        d = ImageDraw.Draw(s.img)
        for _ in range(3):
            x, y, q = r.uniform(0, s.w), r.uniform(0.35, 0.65) * s.h, s.h * 0.09
            d.ellipse([x - q * 1.7, y - q, x + q * 1.7, y + q], fill=mix(base, INK, 0.5))
    if kind == "_up":
        if paint:
            s.chips(9, "#a59a85", mix(base, INK, 0.5), (0, 0.14))
        s.ramp("#5e6b3a", [(0, 0.62), (0.05, 0.5), (0.17, 0.0), (1, 0.0)])
        s.ramp("#4b3050", [(0, 0.0), (0.72, 0.0), (0.84, 0.34), (1, 0.6)])
    s.edges(light, mix(base, INK, 0.75))
    if kind == "_sh":
        s.over("#4b3050", Image.new("L", (8, 8), 105))
    return s.img


def tin(r, h, base):
    """Sheet iron: `u` runs down the slope. The waves are in the model, so the paint only stains and rusts."""
    s = Row(r, h, base)
    warm, light = mix(base, "#5a2c22", 0.4), mix(base, "#fff0cf", 0.35)
    s.wash(light, 9, 0.3, 0.5)
    s.wash(warm, 7, 0.3, 0.45)
    s.wash("#a9522d", 7, 0.22, 0.5)
    for _ in range(9):                                               # runs of rust
        x = r.uniform(0, 0.9) * s.w
        s.line(x, x + r.uniform(0.04, 0.16) * s.w, r.uniform(0.05, 0.95) * s.h, mix(base, "#8c3f24", 0.6), s.h * r.uniform(0.015, 0.05), 0.006)
    s.nicks(12, mix(base, INK, 0.45))
    d = ImageDraw.Draw(s.img)
    for i in range(3):
        y = s.h * (i + 0.5) / 3
        for x in range(60, s.w, 340):                                # nail heads
            d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=mix(base, INK, 0.7))
    return s.img


def special(r, name, h):
    if name == "tide":                                               # a post in the tide, read from the foot up
        s = Row(r, h, "#a3957d")
        s.wash("#6f5f4d", 7, 0.5, 0.4)
        s.nicks(12, "#5d4a3b")
        s.ramp("#5f6a3c", [(0, 1), (0.2, 0.95), (0.27, 0.5), (0.33, 0), (1, 0)])
        s.ramp("#34442c", [(0, 1), (0.1, 0.85), (0.19, 0.2), (0.25, 0), (1, 0)])
        for _ in range(26):
            x = r.uniform(0, 0.2) * s.w
            s.line(x, x + r.uniform(20, 70), r.uniform(0.05, 0.95) * s.h, r.choice(["#7d8d4b", "#46572f"]), r.choice([4, 6, 8]))
        return s.img
    if name == "rope":
        s = Row(r, h, "#c9a469")
        d = ImageDraw.Draw(s.img)
        for x in range(-s.h, s.w, 34):
            d.line([(x, s.h), (x + s.h * 0.8, 0)], fill=rgb("#8a6238"), width=6)
        return s.img
    if name == "iron":
        s = Row(r, h, "#5f554f")
        s.wash("#94502f", 10, 0.5, 0.75)
        s.wash("#7d736b", 6, 0.5, 0.6)
        return s.img
    if name in ("moss", "leaf"):
        s = Row(r, h, "#82944f" if name == "moss" else "#6c9447")
        s.wash("#a9b765", 12, 0.5, 0.7)
        s.wash("#4f6c36", 12, 0.5, 0.7)
        for _ in range(40 if name == "moss" else 0):
            x = r.uniform(0, 1) * s.w
            s.line(x, x + r.uniform(50, 160), r.uniform(0, 1) * s.h, r.choice(["#5f7638", "#a3b266"]), 5, 0.04)
        return s.img
    if name == "dark":
        s = Row(r, h, "#4d3a30")
        s.wash("#3b2a24", 9, 0.5, 0.6)
        return s.img
    s = Row(r, h, INK)
    d = ImageDraw.Draw(s.img)
    for i, c in enumerate(SWATCH_COLOURS):
        d.rectangle([i * 128 * SS, 0, (i + 1) * 128 * SS, s.h], fill=rgb(c))
    return s.img


def paint(path, seed=7, palette=""):
    own = PALETTES.get(palette, {})
    wood, coats, tins = ({n: own.get(n, c) for n, c in t.items()} for t in (WOOD, PAINT, TIN))
    out = Image.new("RGB", (W, H), rgb("#85583a"))
    for name, (top, h) in ROWS.items():
        r = random.Random(f"{seed} {name}")
        base, _, kind = name.partition("_")
        kind = "_" + kind if kind else ""
        if base in WOOD or base in PAINT:
            img = board(r, h, (wood.get(base) or coats[base]), base in PAINT, kind)
        elif name in TIN:
            img = tin(r, h, tins[name])
        else:
            img = special(r, name, h)
        out.paste(img.resize((W, h), Image.LANCZOS), (0, top))
    out.quantize(256, dither=Image.Dither.NONE).save(path)
    return path


if __name__ == "__main__":
    paint(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 7)
