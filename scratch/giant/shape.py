#!/usr/bin/env python3
"""His two eyes as they are modelled, lit from above, before there is any paint: for drawing EYES in tools/giant/build.py. A faint grid every 0.02.
  python3 scratch/giant/shape.py <raw.glb> <out.png> <x of his eye> <y> [half width]"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "tools", "art3d"))
import ready
g = ready.Glb(sys.argv[1]); a = g.prims()[0]
pos = g.read(a["attributes"]["POSITION"]).astype(float)
tri = g.read(a["indices"]).reshape(-1, 3).astype(int)
ex, ey, R = float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5]) if len(sys.argv) > 5 else 0.10
S = 700
nor = np.asarray(ready.corner_normals(pos.astype(np.float32), tri.reshape(-1).astype(np.uint32)), float)
sheet = Image.new("RGB", (2 * S, S))
for i, mx in enumerate((-ex, ex)):
    deep, lit = np.full((S, S), -9.0), np.zeros((S, S, 3))
    px = np.stack([(pos[:, 0] - mx) / R * S / 2 + S / 2, S / 2 - (pos[:, 1] - ey) / R * S / 2], 1)
    for t in tri[(abs(pos[tri][:, :, 0] - mx) < R * 1.1).any(1) & (abs(pos[tri][:, :, 1] - ey) < R * 1.1).any(1)]:
        p, q, r = px[t]
        lo, hi = np.clip(np.floor(np.min([p, q, r], 0)).astype(int), 0, S), np.clip(np.ceil(np.max([p, q, r], 0)).astype(int) + 1, 0, S)
        d = (q[1] - r[1]) * (p[0] - r[0]) + (r[0] - q[0]) * (p[1] - r[1])
        if (hi <= lo).any() or abs(d) < 1e-9: continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        u = ((q[1] - r[1]) * (x - r[0]) + (r[0] - q[0]) * (y - r[1])) / d
        v = ((r[1] - p[1]) * (x - r[0]) + (p[0] - r[0]) * (y - r[1])) / d
        w = 1 - u - v
        z = u * pos[t[0], 2] + v * pos[t[1], 2] + w * pos[t[2], 2]
        box = (slice(lo[1], hi[1]), slice(lo[0], hi[0]))
        ok = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6) & (z > deep[box])
        deep[box][ok] = z[ok]
        lit[box][ok] = (u[..., None] * nor[t[0]] + v[..., None] * nor[t[1]] + w[..., None] * nor[t[2]])[ok]
    lit /= np.maximum(np.linalg.norm(lit, axis=2, keepdims=True), 1e-9)
    im = np.clip(lit @ np.array([0.25, 0.75, 0.6]) * 150 + 80, 0, 255)
    im = Image.fromarray(np.repeat(im[..., None], 3, 2).astype(np.uint8)); d = ImageDraw.Draw(im)
    n = int(R / 0.02)
    for k in range(-n, n + 1):
        c = S / 2 + k * 0.02 / R * S / 2
        d.line([c, 0, c, S], fill=(60, 110, 190)); d.line([0, c, S, c], fill=(60, 110, 190))
        d.text((c + 2, 2), "%.2f" % (mx + k * 0.02), fill=(255, 255, 0)); d.text((2, c + 2), "%.2f" % (ey - k * 0.02), fill=(255, 255, 0))
    sheet.paste(im, (i * S, 0))
sheet.save(sys.argv[2])
