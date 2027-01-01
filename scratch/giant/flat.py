#!/usr/bin/env python3
"""Straight-on pictures of a raw head, paint only: front and side, with a grid every 0.1 of his units.
  python3 scratch/giant/flat.py <raw.glb> <out.png>"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "tools", "giant"))
import build, trimesh
pos, nor, uv, tri, pic = build.head(sys.argv[1])
a = np.asarray(pic); S = 700
m = trimesh.Trimesh(pos, tri, process=False)
p, f = trimesh.sample.sample_surface(m, 1500000, seed=1)
b = trimesh.triangles.points_to_barycentric(m.triangles[f], p)
t = (uv[tri[f]] * b[..., None]).sum(1)
c = a[np.clip((t[:, 1] * a.shape[0]).astype(int), 0, a.shape[0] - 1), np.clip((t[:, 0] * a.shape[1]).astype(int), 0, a.shape[1] - 1)]
sheet = Image.new("RGB", (2 * S, S))
for i, (h, d) in enumerate(((p[:, 0], p[:, 2]), (-p[:, 2], p[:, 0]))):
    im = np.zeros((S, S, 3), np.uint8); o = np.argsort(d)
    im[np.clip((S / 2 - p[o, 1] * S / 2).astype(int), 0, S - 1), np.clip((S / 2 + h[o] * S / 2).astype(int), 0, S - 1)] = c[o]
    im = Image.fromarray(im); g = ImageDraw.Draw(im)
    for k in range(-9, 10):
        q = S / 2 + k * S / 20
        g.line([q, 0, q, S], fill=(0, 120, 255)); g.line([0, q, S, q], fill=(0, 120, 255)); g.text((2, q + 1), "%.1f" % (-k / 10), fill=(255, 255, 0)); g.text((q + 1, 2), "%.1f" % (k / 10), fill=(255, 255, 0))
    sheet.paste(im, (i * S, 0))
sheet.save(sys.argv[2]); print(pos.min(0), pos.max(0))
