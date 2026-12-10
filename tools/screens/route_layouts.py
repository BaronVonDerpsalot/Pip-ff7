"""Rough colour layouts that pin a screen's walkable route, for bulk_paint.py --layout.

FLUX ignores route wording ("enters at the left edge and leaves at the top") about
half the time. Painting over a blurred colour block-in (marsh green, water, a dirt or
plank strip that runs where the route says) at denoise ~0.8 keeps the layout and
still repaints everything in the Ghibli style.

    python tools/screens/route_layouts.py --out <dir> [--only id,id]

Coordinates are fractions of the frame: x 0 left .. 1 right, y 0 top .. 1 bottom.
The top ~15% is sky and far treeline, so "leaves at the top" means reaching y ~0.17.
"""
import argparse
import os
import random

from PIL import Image, ImageDraw, ImageFilter

W, H = 1920, 1088
SKY, FAR, GRASS, WATER, DIRT, PLANK, HUMMOCK, STONE, MUD = (
    (150, 195, 235), (60, 95, 60), (95, 140, 70), (60, 100, 115), (175, 145, 100),
    (140, 100, 65), (125, 160, 80), (150, 150, 140), (95, 80, 60))

# id: list of (kind, args). kinds: water/hummock/mud ellipse (cx, cy, rx, ry);
# path/plank polyline [(x, y), ...]; stones [(x, y), ...]; box (x0, y0, x1, y1, colour)
LAYOUTS = {
    "m1_lilypad_pool_morning_01": [
        ("water", (0.52, 0.55, 0.30, 0.20)),
        ("path", [(0.12, 1.05), (0.2, 0.86), (0.45, 0.83), (0.74, 0.76), (0.86, 0.52), (0.93, 0.3), (1.05, 0.2)])],
    "m1_deeper_bog_day_03": [
        ("water", (0.6, 0.6, 0.26, 0.2)),
        ("path", [(-0.05, 0.72), (0.18, 0.74), (0.3, 0.5), (0.42, 0.32), (0.5, 0.17)])],
    "m1_slippery_gulch_day_01": [
        ("mud", (0.42, 0.72, 0.3, 0.22)),
        ("path", [(1.05, 0.5), (0.86, 0.52)]),
        ("plank", [(0.86, 0.52), (0.68, 0.6), (0.5, 0.72)])],
    "m1_first_tub_day_01": [
        ("water", (0.42, 0.55, 0.32, 0.24)),
        ("hummock", (0.42, 0.46, 0.08, 0.06)),
        ("box", (0.4, 0.38, 0.44, 0.45, (235, 235, 225))),
        ("path", [(0.25, 1.05), (0.45, 0.84), (0.78, 0.8), (1.05, 0.72)]),
        ("stones", [(0.43, 0.74), (0.42, 0.66), (0.43, 0.59), (0.42, 0.53)])],
    "m1_frog_log_afternoon_01": [
        ("water", (0.85, 0.8, 0.18, 0.15)),
        ("path", [(-0.05, 0.76), (0.25, 0.7), (0.45, 0.64)]),
        ("hummock", (0.5, 0.62, 0.2, 0.12)),
        ("box", (0.44, 0.6, 0.6, 0.66, (110, 75, 45))),
        ("path", [(0.55, 0.55), (0.56, 0.38), (0.55, 0.17)])],
    "m1_tub_loop_day_01": [
        ("water", (0.75, 0.6, 0.25, 0.25)),
        ("water", (0.2, 0.85, 0.2, 0.12)),
        ("plank", [(-0.05, 0.52), (0.22, 0.53), (0.38, 0.62), (0.47, 0.78), (0.5, 1.05)]),
        ("box", (0.47, 0.5, 0.58, 0.6, (235, 235, 225)))],
    "m1_camp_dawn_01": [
        ("water", (0.18, 0.6, 0.16, 0.2)), ("water", (0.85, 0.65, 0.16, 0.2)),
        ("hummock", (0.5, 0.58, 0.27, 0.22)),
        ("box", (0.63, 0.22, 0.68, 0.55, (85, 60, 40))),
        ("path", [(0.5, 1.05), (0.48, 0.72), (0.45, 0.45), (0.45, 0.17)])],
    "m1_deeper_bog_day_01": [
        ("water", (0.82, 0.55, 0.18, 0.16)), ("water", (0.15, 0.5, 0.14, 0.14)),
        ("plank", [(0.4, 1.05), (0.45, 0.72), (0.58, 0.45), (0.58, 0.17)])],
}
LAYOUTS["m1_camp_night_01"] = LAYOUTS["m1_camp_dawn_01"]


def px(p):
    return p[0] * W, p[1] * H


def width_at(y, plank=False):
    w = W * (0.035 + 0.12 * max(0.0, (y - 0.15) / 0.85))
    return w * (0.55 if plank else 1.0)


def strip(d, pts, colour, plank=False):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = 60
        for i in range(n + 1):
            t = i / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            r = width_at(y, plank) / 2
            cx, cy = px((x, y))
            d.ellipse((cx - r, cy - r * 0.6, cx + r, cy + r * 0.6), fill=colour)


def ellipse(d, a, colour):
    cx, cy, rx, ry = a
    d.ellipse((px((cx - rx, cy - ry)) + px((cx + rx, cy + ry))), fill=colour)


def reeds(im, d, rnd, n=260):
    """Reed and grass clumps on the open ground, taller nearer the camera, so the
    painting keeps the marsh's framing instead of turning into a lawn."""
    for _ in range(n):
        x, y = rnd.random(), 0.18 + rnd.random() ** 0.7 * 0.85
        cx, cy = px((x, y))
        if im.getpixel((int(min(cx, W - 1)), int(min(cy, H - 1)))) != GRASS:
            continue
        h = H * (0.03 + 0.22 * (y - 0.18) ** 1.5)
        col = rnd.choice([(70, 100, 45), (85, 115, 50), (150, 140, 80), (60, 85, 40)])
        for _ in range(9):
            bx = cx + rnd.uniform(-h * 0.25, h * 0.25)
            d.line((bx, cy, bx + rnd.uniform(-h * 0.15, h * 0.15), cy - h * rnd.uniform(0.6, 1.0)), fill=col, width=max(2, int(h * 0.05)))


def layout(spec, seed=1, with_reeds=True, soften=True):
    im = Image.new("RGB", (W, H), GRASS)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W, int(H * 0.1)), fill=SKY)
    d.rectangle((0, int(H * 0.1), W, int(H * 0.16)), fill=FAR)
    rnd = random.Random(seed)
    for kind, a in spec:
        if kind in ("water", "hummock", "mud"):
            ellipse(d, a, {"water": WATER, "hummock": HUMMOCK, "mud": MUD}[kind])
    for kind, a in spec:  # keep clumps off the route: paint it after them, wider than drawn
        if kind in ("path", "plank"):
            strip(d, a, (1, 2, 3), plank=kind == "plank")
    if with_reeds:
        reeds(im, d, rnd)
    for kind, a in spec:
        if kind in ("water", "hummock", "mud"):
            ellipse(d, a, {"water": WATER, "hummock": HUMMOCK, "mud": MUD}[kind])
        elif kind == "path":
            strip(d, a, DIRT)
        elif kind == "plank":
            strip(d, a, PLANK, plank=True)
        elif kind == "stones":
            for x, y in a:
                r = width_at(y) * 0.18
                cx, cy = px((x, y))
                d.ellipse((cx - r, cy - r * 0.6, cx + r, cy + r * 0.6), fill=STONE)
        elif kind == "box":
            x0, y0, x1, y1, c = a
            d.rectangle(px((x0, y0)) + px((x1, y1)), fill=c)
    if not soften:
        return im
    im = im.filter(ImageFilter.GaussianBlur(4))
    noise = Image.effect_noise((W, H), 24).convert("RGB")
    return Image.blend(im, noise, 0.08)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--only")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for sid, spec in LAYOUTS.items():
        if a.only and sid not in a.only.split(","):
            continue
        layout(spec).save(os.path.join(a.out, sid + ".png"))
        print(sid)


if __name__ == "__main__":
    main()
