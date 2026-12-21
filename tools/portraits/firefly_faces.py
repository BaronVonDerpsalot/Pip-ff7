#!/usr/bin/env python3
"""Cuts Firefly's dialogue portraits out of her painted expression set (docs/recipes/character-expressions.md).

python3 -I tools/portraits/firefly_faces.py <set folder> <neutral.png> <outdir>
Drops the white paper and the floor shadow, crops to her head, wings and lit chest, and writes 400 px squares.
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

FACES = {"happy": "soft_smile", "worried": "worried", "surprised": "surprised", "angry": "angry", "sad": "sad", "laughing": "laughing"}
CROP = (0.10, 0.03, 0.90)  # left, top and right as shares of the width; it is a square


def cut(path: Path) -> Image.Image:
    im = Image.open(path).convert("RGB")
    w, h = im.size
    left, top, right = (round(v * w) for v in CROP)
    im = im.crop((left, top, right, top + right - left)).resize((800, 800), Image.LANCZOS)
    a = np.asarray(im).astype(int)
    paper = (a.min(2) > 226) & (a.max(2) - a.min(2) < 26)
    # Only paper joined to the edge goes, so the whites of her eyes and her teeth stay.
    out = np.zeros(paper.shape, bool)
    todo = deque((y, x) for y in range(800) for x in range(800) if (y in (0, 799) or x in (0, 799)) and paper[y, x])
    for p in todo:
        out[p] = True
    while todo:
        y, x = todo.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < 800 and 0 <= nx < 800 and paper[ny, nx] and not out[ny, nx]:
                out[ny, nx] = True
                todo.append((ny, nx))
    mask = Image.fromarray(np.where(out, 0, 255).astype("uint8")).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1))
    im.putalpha(mask)
    return im.resize((400, 400), Image.LANCZOS)


def main() -> None:
    folder, neutral, outdir = (Path(p) for p in sys.argv[1:4])
    outdir.mkdir(parents=True, exist_ok=True)
    cut(neutral).save(outdir / "firefly.png")
    for face, source in FACES.items():
        cut(folder / f"set_{source}.png").save(outdir / f"firefly_{face}.png")


if __name__ == "__main__":
    main()
