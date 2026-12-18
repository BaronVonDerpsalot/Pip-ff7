#!/usr/bin/env python3
"""THE-182: cut a FLUX concept on a plain white background out as a transparent PNG, cropped to the subject.
python3 cutout.py in.png out.png [max_px=512]. Alpha = how far each pixel is from white, with a soft edge; the white fringe is pulled out of the colour."""
import sys
import numpy as np
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
mx = int(sys.argv[3]) if len(sys.argv) > 3 else 512
a = np.asarray(Image.open(src).convert("RGB")).astype(np.float32) / 255.0
d = 1.0 - a.min(axis=2)                       # distance from white
alpha = np.clip((d - 0.06) / 0.14, 0, 1)
# fill pinholes inside the subject: anything enclosed counts as subject (grow then shrink)
from PIL import ImageFilter
al = Image.fromarray((alpha * 255).astype(np.uint8))
al = al.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
alpha = np.asarray(al).astype(np.float32) / 255.0
col = np.where(alpha[..., None] > 0.02, (a - (1 - alpha[..., None])) / np.maximum(alpha[..., None], 0.02), a)
rgba = np.dstack([np.clip(col, 0, 1), alpha])
im = Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")
ys, xs = np.where(alpha > 0.1)
im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
r = mx / max(im.size)
if r < 1:
    im = im.resize((max(1, int(im.width * r)), max(1, int(im.height * r))), Image.LANCZOS)
im.save(dst)
print(dst, im.size)
