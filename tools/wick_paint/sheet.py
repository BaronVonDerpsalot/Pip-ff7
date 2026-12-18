"""Contact sheet: one tile per image, label under it. usage: sheet.py out.jpg cols tile_w path[:label] ..."""
import sys
from PIL import Image, ImageDraw
out, cols, tw = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); items = sys.argv[4:]
th = int(tw * 768 / 1344); rows = (len(items) + cols - 1) // cols
S = Image.new("RGB", (cols * tw, rows * (th + 14)), "white"); d = ImageDraw.Draw(S)
for i, it in enumerate(items):
    p, _, lab = it.partition(":"); x, y = (i % cols) * tw, (i // cols) * (th + 14)
    try: im = Image.open(p).convert("RGB").resize((tw, th))
    except Exception: im = Image.new("RGB", (tw, th), "grey")
    S.paste(im, (x, y)); d.text((x + 2, y + th + 1), lab or p.split("/")[-1], fill="black")
S.save(out, quality=82)
