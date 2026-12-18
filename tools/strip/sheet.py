"""Before/after contact sheet: sheet.py before_dir after_dir out.jpg name... (each row: before | after, 672 px wide each)"""
import sys, numpy as np
from PIL import Image
b, a, o = sys.argv[1:4]; rows = []
for n in sys.argv[4:]:
    rows.append(np.concatenate([np.asarray(Image.open(f"{d}/{n}.png").convert("RGB").resize((672, 384))) for d in (b, a)], 1))
Image.fromarray(np.concatenate(rows, 0)).save(o, quality=82)
