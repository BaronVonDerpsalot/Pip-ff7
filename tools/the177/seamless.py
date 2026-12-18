#!/usr/bin/env python3
"""Make a texture tile seamlessly: roll by half, then blend the original back in over the seams with a soft cross mask.
Usage: python3 seamless.py in.png out.png [size=1024]"""
import sys
from PIL import Image, ImageChops
import numpy as np
im = Image.open(sys.argv[1]).convert("RGB"); n = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
im = im.resize((n, n), Image.LANCZOS)
a = np.asarray(im, np.float32)
r = np.roll(np.roll(a, n // 2, 0), n // 2, 1)
y, x = np.mgrid[0:n, 0:n].astype(np.float32)
dx = np.abs(x - n / 2) / (n / 2); dy = np.abs(y - n / 2) / (n / 2)   # 0 at centre of the original, 1 at its edges
w = np.clip(1.0 - np.maximum(dx, dy) * 1.0, 0, 1) ** 0.7              # weight of the original: strong in the middle, zero at the edges
w = np.clip(w * 1.6, 0, 1)[..., None]
out = a * w + r * (1 - w)
Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(sys.argv[2])
