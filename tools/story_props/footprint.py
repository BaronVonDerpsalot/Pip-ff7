#!/usr/bin/env python3
"""Draws Pip's first footprint (Cutscene.PROPS "footprint"): a wet dent in the mud with a heel, a ball and three toes,
a ragged edge, a raised rim and water coming in. Needs numpy and Pillow.   python3 tools/story_props/footprint.py [out.png]
"""
import sys
import numpy as np
from PIL import Image

W, H, S = 200, 150, 3
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/props/story/footprint.png"
rng = np.random.default_rng(7)
y, x = np.mgrid[0:H * S, 0:W * S] / S


def wave(scale, seed):
    """Smooth noise, about -1 to 1, with bumps `scale` pixels across."""
    g = np.random.default_rng(seed).uniform(-1, 1, (int(H / scale) + 3, int(W / scale) + 3))
    im = Image.fromarray(((g + 1) * 127.5).astype(np.uint8)).resize((W * S, H * S), Image.BICUBIC)
    return np.asarray(im) / 127.5 - 1


jx, jy = x + wave(13, 1) * 3.2 + wave(5, 2) * 1.1, y + wave(13, 3) * 3.2 + wave(5, 4) * 1.1


def blob(cx, cy, rx, ry):
    """Distance to an ellipse's edge in pixels, about: negative inside."""
    return (np.hypot((jx - cx) / rx, (jy - cy) / ry) - 1) * min(rx, ry)


def join(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


foot = join(blob(100, 112, 33, 21), blob(100, 82, 47, 26), 14)
for cx, cy, rx, ry in [(58, 43, 14, 13), (99, 32, 16.5, 14), (142, 42, 14, 13)]:
    foot = np.minimum(foot, blob(cx, cy, rx, ry))


def over(base, col, a):
    a = np.clip(a, 0, 1)[..., None]
    out = a + base[..., 3:] * (1 - a)
    rgb = (np.array(col) / 255 * a + base[..., :3] * base[..., 3:] * (1 - a)) / np.maximum(out, 1e-6)
    return np.concatenate([rgb, out], -1)


soft = lambda d, w: np.clip(0.5 - d / w, 0, 1)
im = np.zeros((H * S, W * S, 4))
im = over(im, (92, 66, 44), soft(foot - 9, 9) * 0.55)                         # damp mud round it
im = over(im, (196, 164, 122), soft(np.abs(foot - 4.5) - 1.8, 2.5) * (0.35 + 0.65 * (jy > 78)))   # the squeezed-up rim, lit below
im = over(im, (66, 45, 32), soft(foot, 1.6))                                  # the dent
im = over(im, (44, 30, 26), soft(foot + 1, 2) * soft(-(np.roll(foot, 6 * S, 0) + 1), 5) * 0.9)     # its far wall, in shade
water = foot + 6 + wave(17, 6) * 3
im = over(im, (84, 104, 106), soft(water, 2.5) * 0.92)                        # water coming in
im = over(im, (142, 172, 178), soft(water + 5, 3) * soft(-(wave(20, 8) * 9 + (jy - jx * 0.35 - 40) % 34 - 12), 4) * 0.8)  # sky in it
im = over(im, (240, 250, 250), soft(np.abs(water + 1.5) - 0.5, 1.2) * (wave(15, 9) > 0.1) * 0.9)
Image.fromarray((im * 255).astype(np.uint8), "RGBA").resize((W, H), Image.LANCZOS).save(OUT)
