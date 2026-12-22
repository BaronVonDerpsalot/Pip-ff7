#!/usr/bin/env python3
"""Cuts the ending's pictures (assets/ending/) from paintings already in the repo: the night village, the road, and the
little places behind each photo in the album. Copies, not links, because the Windows build leaves most of
assets/screens/ out. Run from the repo root: python3 tools/ending/make_art.py"""
import os
from PIL import Image, ImageEnhance

OUT = "assets/ending"
SCREEN = "assets/screens/{0}/{0}_bg.jpg"
LIGHTS = "assets/cinematics/festival_lights/{0}.jpg"

# Full-screen paintings: file, crop box as fractions (the edges lose the painter's made-up signatures).
FULL = {
    "village": (LIGHTS.format("village_pan"), (0.0, 0.0, 0.965, 0.965)),
    "road": (SCREEN.format("r12_leave_morning_01"), (0.045, 0.05, 0.955, 0.96)),
}
# Photo backdrops: file, centre x and y, width (fractions of the painting's width). Always 14:11.
PHOTOS = {
    "square": (LIGHTS.format("village_pan"), 0.46, 0.17, 0.42),
    "band": (LIGHTS.format("band_close"), 0.50, 0.24, 0.50),
    "hall": (LIGHTS.format("village_pan"), 0.80, 0.18, 0.36),
    "reeds": (SCREEN.format("h1_back_jetty_dusk_01"), 0.24, 0.32, 0.44),
    "jetty": (SCREEN.format("h1_back_jetty_dusk_01"), 0.52, 0.22, 0.42),
    "kitchen": (SCREEN.format("h1_hut_interior_night_01"), 0.30, 0.30, 0.46),
    "gate": (SCREEN.format("h1_festival_gate_dusk_01"), 0.50, 0.27, 0.56),
    "games": (SCREEN.format("h1_festival_games_dusk_01"), 0.32, 0.26, 0.46),
    "road": (SCREEN.format("r12_leave_morning_01"), 0.50, 0.26, 0.40),
}
SIZE = (560, 440)


def photo(path, cx, cy, w):
    im = Image.open(path).convert("RGB")
    bw = im.width * w
    bh = bw * SIZE[1] / SIZE[0]
    left = min(max(im.width * cx - bw / 2, 0), im.width - bw)
    top = min(max(im.width * cy - bh / 2, 0), im.height - bh)
    im = im.crop([round(v) for v in (left, top, left + bw, top + bh)]).resize(SIZE, Image.LANCZOS)
    im = ImageEnhance.Color(im).enhance(0.8)
    # An old print: warm, and never quite black.
    lut = []
    for lo, hi in ((34, 255), (24, 236), (30, 200)):
        lut += [round(lo + (hi - lo) * i / 255) for i in range(256)]
    return im.point(lut)


os.makedirs(OUT, exist_ok=True)
for name, (path, box) in FULL.items():
    im = Image.open(path).convert("RGB")
    im = im.crop([round(b * s) for b, s in zip(box, im.size * 2)]).resize((1920, 1080), Image.LANCZOS)
    im.save(f"{OUT}/{name}.jpg", quality=88)
for name, spec in PHOTOS.items():
    photo(*spec).save(f"{OUT}/photo_{name}.jpg", quality=86)
