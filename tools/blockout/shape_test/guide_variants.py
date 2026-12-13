#!/usr/bin/env python3
"""Preprocess blockout guides so the painting is less tied to the blockout's straight lines.
usage: guide_variants.py render_dir out_root scene_ids...
Makes out_root/<variant>/<scene>/{depth,edges}.png for variants: blur (depth blurred r6, edges unchanged),
softedge (edges blurred r4 and re-normalised, depth unchanged), warp (depth and edges both displaced by the same
low-frequency noise, about 16 px at 250 px wavelength)."""
import sys, os, numpy as np
from PIL import Image, ImageFilter
rd, out, *ids = sys.argv[1:]
def warp(im, seed):
    a = np.asarray(im.convert("L"), float); h, w = a.shape; r = np.random.default_rng(seed)
    def field(): return np.asarray(Image.fromarray((r.random((h // 250 + 3, w // 250 + 3)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255 * 2 - 1
    dx, dy = field() * 16, field() * 16
    yy, xx = np.mgrid[0:h, 0:w]; sx = np.clip(xx + dx, 0, w - 1).round().astype(int); sy = np.clip(yy + dy, 0, h - 1).round().astype(int)
    return Image.fromarray(a[sy, sx].astype(np.uint8)).convert("RGB")
for s in ids:
    d = Image.open(f"{rd}/{s}/depth.png").convert("RGB"); e = Image.open(f"{rd}/{s}/edges.png").convert("RGB")
    soft = e.filter(ImageFilter.GaussianBlur(4)); a = np.asarray(soft, float); a = np.clip(a / max(a.max(), 1) * 255 * 1.0, 0, 255).astype(np.uint8)
    V = {"blur": (d.filter(ImageFilter.GaussianBlur(6)), e), "softedge": (d, Image.fromarray(a)), "warp": (warp(d, 3), warp(e, 3))}
    for v, (dd, ee) in V.items():
        p = f"{out}/{v}/{s}"; os.makedirs(p, exist_ok=True); dd.save(p + "/depth.png"); ee.save(p + "/edges.png")
