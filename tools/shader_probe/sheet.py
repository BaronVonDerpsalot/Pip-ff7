#!/usr/bin/env python3
"""usage: sheet.py out.jpg cols label=png label=png ...  (tiles crops of the shots, each ~480 px wide)"""
import sys
from PIL import Image, ImageDraw
out, cols = sys.argv[1], int(sys.argv[2])
items = [a.split("=", 1) for a in sys.argv[3:]]
W = 480
tiles = []
for lab, p in items:
    im = Image.open(p).convert("RGB")
    im = im.resize((W, int(im.height * W / im.width)))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 8 + 7 * len(lab), 16], fill=(0, 0, 0))
    d.text((4, 2), lab, fill=(255, 255, 255))
    tiles.append(im)
rows = (len(tiles) + cols - 1) // cols
h = tiles[0].height
sheet = Image.new("RGB", (cols * W, rows * h), (30, 30, 30))
for i, t in enumerate(tiles):
    sheet.paste(t, ((i % cols) * W, (i // cols) * h))
sheet.save(out, quality=85)
