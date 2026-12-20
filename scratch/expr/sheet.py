#!/usr/bin/env python3
"""sheet.py <dir> <out.jpg>: rows = neutral | i2i 0.5 | i2i 0.6 | kontext, columns = happy sad angry surprised."""
import sys
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]
cols = ["happy", "sad", "angry", "surprised"]
rows = [("i2i5", "img2img 0.5"), ("i2i6", "img2img 0.6"), ("kontext", "Kontext")]
W, H = 300, 438
sheet = Image.new("RGB", (W * 5 + 90, H * 3 + 30), "white")
dr = ImageDraw.Draw(sheet)
for i, c in enumerate(cols): dr.text((90 + W * (i + 1) + 10, 8), c, fill="black")
for r, (p, label) in enumerate(rows):
    dr.text((4, 30 + H * r + H // 2), label, fill="black")
    for i, c in enumerate(cols):
        im = Image.open(f"{d}/{p}_{c}.png").convert("RGB").resize((W, H))
        sheet.paste(im, (90 + W * (i + 1), 30 + H * r))
n = Image.open(f"{d}/neutral_s101.png").convert("RGB").resize((W, H))
sheet.paste(n, (90, 30 + H)); dr.text((100, 8), "neutral (s101)", fill="black")
sheet.save(out, quality=88)
