#!/usr/bin/env python3
"""Flat pictures of his two eyes as Meshy painted them, for drawing EYES in tools/giant/build.py round the openings. A faint grid every 0.02 of his units.
  python3 scratch/giant/eyes.py <raw.glb> <out.png> <x of his eye> <y>"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "tools", "giant"))
import build
pos, nor, uv, tri, pic = build.head(sys.argv[1])
ex, ey, R = float(sys.argv[3]), float(sys.argv[4]), 0.10
f = pos[tri].mean(1)
spot = build.texel_places(pos, uv, tri[(abs(f[:, 1] - ey) < 0.15) & (abs(f[:, 0]) < 0.35) & (f[:, 2] > 0.1)], pic.size[0])
rgb = np.asarray(pic)
sheet = Image.new("RGB", (1400, 700))
for i, mx in enumerate((-ex, ex)):
    with np.errstate(invalid="ignore"):
        ok = (abs(spot[..., 0] - mx) < R) & (abs(spot[..., 1] - ey) < R)
    q, z = spot[ok], np.argsort(spot[ok][:, 2])
    im = np.zeros((700, 700, 3), np.uint8)
    im[(349 - (q[z, 1] - ey) / R * 349).astype(int), (350 + (q[z, 0] - mx) / R * 349).astype(int)] = rgb[ok][z]
    p = Image.fromarray(im).filter(ImageFilter.MaxFilter(5))
    d = ImageDraw.Draw(p)
    for k in range(-5, 6):
        c = 350 + k * 70
        d.line([c, 0, c, 700], fill=(0, 120, 255)); d.line([0, c, 700, c], fill=(0, 120, 255))
        d.text((c + 2, 2), "%.2f" % (mx + k * 0.02), fill=(255, 255, 0)); d.text((2, c + 2), "%.2f" % (ey - k * 0.02), fill=(255, 255, 0))
    sheet.paste(p, (i * 700, 0))
sheet.save(sys.argv[2])
print(pos.min(0), pos.max(0))
