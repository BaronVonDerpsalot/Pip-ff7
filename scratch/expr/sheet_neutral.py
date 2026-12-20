import sys
from PIL import Image
d, out = sys.argv[1:3]
im = [Image.open(f"{d}/neutral_s{s}.png").convert("RGB").resize((416, 608)) for s in (101, 202, 303)]
s = Image.new("RGB", (416 * 3, 608), "white")
for i, x in enumerate(im): s.paste(x, (416 * i, 0))
s.save(out, quality=88)
