"""Lift dark (or light) writing off a photo of a wall into a white-on-clear stencil for the game.

python3 tools/graffiti/trace.py photo.jpg out.png --crop x0,y0,x1,y1 [--light] [--width 768]
Crop so that only the writing is inside: anything else dark in there comes along. Recipe: docs/recipes/graffiti.md
"""
import argparse
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as nd

a = argparse.ArgumentParser()
a.add_argument("photo")
a.add_argument("out")
a.add_argument("--crop", required=True)
a.add_argument("--light", action="store_true", help="the writing is lighter than the wall")
a.add_argument("--width", type=int, default=768)
a.add_argument("--lo", type=float, default=0.30, help="contrast where ink starts to show")
a.add_argument("--hi", type=float, default=0.60, help="contrast where ink is solid")
o = a.parse_args()

im = ImageOps.exif_transpose(Image.open(o.photo)).convert("L")
im = im.crop([int(v) for v in o.crop.split(",")])
g = np.asarray(im, np.float32) / 255.0
if o.light:
    g = 1.0 - g
wall = np.percentile(g, 75)
ink = np.percentile(g, 2)
k = np.clip(((wall - g) / (wall - ink) - o.lo) / (o.hi - o.lo), 0, 1)
# Fill flaked paint inside a stroke, then drop specks and stains.
k = np.maximum(k, nd.grey_closing(k, size=(7, 7)))
lab, n = nd.label(k > 0.15)
solid = nd.sum(k > 0.9, lab, range(1, n + 1))
keep = np.isin(lab, 1 + np.flatnonzero(solid > k.size * 0.0012))
k = nd.gaussian_filter(k * keep, 0.8)
ys, xs = np.where(k > 0.05)
pad = 12
k = np.pad(k[ys.min():ys.max() + 1, xs.min():xs.max() + 1], pad)
al = Image.fromarray((k * 255).astype(np.uint8))
al = al.resize((o.width, round(o.width * al.height / al.width)), Image.LANCZOS)
out = Image.new("RGBA", al.size, (255, 255, 255, 0))
out.putalpha(al)
out.save(o.out)
print(out.size, "pieces kept", int((solid > g.size * 0.0012).sum()))
