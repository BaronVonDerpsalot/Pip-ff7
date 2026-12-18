#!/usr/bin/env python3
"""THE-181: make a painted swatch tile without a visible seam. python3 seamless.py in.png out.png [size]
Method: wrap-blend. Roll the image by half, then cross-fade the original over it with a mask that is 1 in the middle and 0 at the
edges, so the seams (now in the middle of the rolled copy) are covered by the original's centre and the original's edges are
covered by the rolled copy's centre. Painted, low-contrast swatches survive this without ghosting."""
import sys
import numpy as np
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
size = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
im = Image.open(src).convert("RGB")
w, h = im.size
s = min(w, h)
im = im.crop(((w - s) // 2, (h - s) // 2, (w - s) // 2 + s, (h - s) // 2 + s))
a = np.asarray(im).astype(np.float32)
r = np.roll(np.roll(a, s // 2, 0), s // 2, 1)
t = np.linspace(0, 1, s, dtype=np.float32)
ramp = 1.0 - np.abs(t * 2.0 - 1.0)          # 0 at the edges, 1 in the middle
ramp = np.clip(ramp * 1.6, 0, 1) ** 1.2      # wide flat middle, soft sides
m = (ramp[:, None] * ramp[None, :])[..., None]
out = a * m + r * (1.0 - m)
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).resize((size, size), Image.LANCZOS).save(dst)
