#!/usr/bin/env python3
"""Contact sheets for prop concepts: one row per prop, one column per seed. Usage: prop_sheet.py <dir> <out_prefix> [rows_per_sheet=5]"""
import sys, os, re, glob
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]; per = int(sys.argv[3]) if len(sys.argv) > 3 else 5
ids = sorted({re.sub(r"_(stack|art)_s\d+\.png$", "", os.path.basename(p)) for p in glob.glob(d + "/*.png")})
T = 220
for n in range(0, len(ids), per):
    chunk = ids[n:n + per]; sheet = Image.new("RGB", (3 * T, len(chunk) * (T + 14)), "white"); dr = ImageDraw.Draw(sheet)
    for r, i in enumerate(chunk):
        dr.text((4, r * (T + 14) + 1), i, fill="black")
        for c, p in enumerate(sorted(glob.glob(f"{d}/{i}_*.png"))[:3]):
            sheet.paste(Image.open(p).convert("RGB").resize((T, T)), (c * T, r * (T + 14) + 14))
    sheet.save(f"{out}_{n // per + 1}.jpg", quality=85)
