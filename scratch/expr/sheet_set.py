#!/usr/bin/env python3
"""sheet_set.py <setdir> <ffdir> <out.jpg>: neutral + 4 earlier Kontext + the 16 set_* images, labelled, 5 columns."""
import sys, glob, os
from PIL import Image, ImageDraw
sd, fd, out = sys.argv[1:4]
items = [("neutral", f"{fd}/neutral_s101.png")] + [(k, f"{fd}/kontext_{k}.png") for k in ("happy", "sad", "angry", "surprised")]
items += [(os.path.basename(p)[4:-4], p) for p in sorted(glob.glob(f"{sd}/set_*.png"))]
W, H, C = 280, 280, 5
R = (len(items) + C - 1) // C
s = Image.new("RGB", (W * C, (H + 18) * R), "white"); d = ImageDraw.Draw(s)
for i, (n, p) in enumerate(items):
    im = Image.open(p).convert("RGB"); im.thumbnail((W, H))
    x, y = (i % C) * W, (i // C) * (H + 18)
    s.paste(im, (x + (W - im.width) // 2, y + 18)); d.text((x + 6, y + 3), n, fill="black")
s.save(out, quality=88)
