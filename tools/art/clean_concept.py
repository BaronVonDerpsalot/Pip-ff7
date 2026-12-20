#!/usr/bin/env python3
"""THE-219: strip the ground patch, signature and background from a prop concept before Meshy image-to-3D.

  pip install "rembg[cpu]"   # first run downloads the isnet-general-use model (170 MB)
  python3 -I tools/art/clean_concept.py <in.png> <out.png> [<in.png> <out.png> ...]

Removes the background with rembg (isnet-general-use), drops faint alpha (< 200) where the baked ground and the
corner signature linger, crops to the object with a 40 px margin, centres it on a white square and saves 1024x1024.
Colour-keying the sand and grass by hand failed (it ate dark legs and grey hoops); this route kept them."""
import sys
import numpy as np
from PIL import Image
from rembg import new_session, remove

args = sys.argv[1:]
if not args or len(args) % 2:
    sys.exit(__doc__)
session = new_session("isnet-general-use")
for src, dst in zip(args[::2], args[1::2]):
    o = np.asarray(remove(Image.open(src).convert("RGB"), session=session)).copy()
    a = o[..., 3]
    a[a < 200] = 0
    a[a >= 200] = 255
    ys, xs = np.where(a > 0)
    if not len(xs):
        print("FAIL nothing left", src); continue
    img = Image.fromarray(o)
    w, h = img.size
    img = img.crop((max(xs.min() - 40, 0), max(ys.min() - 40, 0), min(xs.max() + 40, w), min(ys.max() + 40, h)))
    s = max(img.size)
    sq = Image.new("RGBA", (s, s), (255, 255, 255, 255))
    sq.alpha_composite(img, ((s - img.size[0]) // 2, (s - img.size[1]) // 2))
    sq.convert("RGB").resize((1024, 1024), Image.LANCZOS).save(dst)
    print("OK", dst)
