"""Villager variation kit: builds the palette textures the recolour shader reads.

Run by hand after changing a colour below:  python tools/villager_palettes.py
Writes, in assets/creatures/palettes/:
  skins_frog.png, skins_squirrel.png  one row per skin colourway: [fur, belly]
  cloth.png                           one row per clothes colourway: [cloth main, cloth trim, hat]
and a swatch sheet, with Pip's orange for comparison, to docs/probes/villager-palettes.png (kept out of
assets/ so the game doesn't import it).

Every colour is held below Pip so he stays the brightest, most saturated thing on screen: Pip's body
texture averages luma 0.69 at full orange, so fur and cloth are kept to luma <= 0.52 and saturation <= 0.42,
bellies to luma <= 0.66 and saturation <= 0.25. A colour over the cap is pulled down and reported.
"""
import colorsys
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "creatures", "palettes")

# Dusty, muted colourways. Fur first, then belly.
SKINS = {
    "frog": [
        ("#6f8a72", "#d8d2b4"),  # pond green
        ("#7d8460", "#d6cfa8"),  # olive
        ("#5f7a78", "#cfd0c0"),  # slate teal
        ("#8a7a5a", "#dcd0b0"),  # mud brown
        ("#6c6f68", "#d2cdbd"),  # stone grey
        ("#8c8a5c", "#ddd5ae"),  # moss yellow
        ("#7a6a72", "#d7cbc4"),  # dusk mauve
        ("#56705a", "#c9cbb0"),  # deep reed
    ],
    "squirrel": [
        ("#8a5440", "#ddd0b8"),  # rust
        ("#6e5a4c", "#d6ccbc"),  # bark
        ("#7a7470", "#d8d4cc"),  # grey squirrel
        ("#94704e", "#e0d4b8"),  # tawny
        ("#5e4a42", "#cdbfae"),  # dark chestnut
        ("#8c6a5a", "#dccbbd"),  # dusty rose-brown
        ("#a08262", "#e2d6bf"),  # sand
        ("#6a5e56", "#cfc6b8"),  # mouse
    ],
}

# Clothes: main, trim, hat.
CLOTH = [
    ("#4f6a86", "#c2ad86", "#6a5a46"),  # dusty blue smock, cream trim, brown hat
    ("#7c3f3e", "#cdb88e", "#4a5c4e"),  # madder red, cream, pine
    ("#3f6a66", "#c4a87a", "#7c5a4e"),  # teal, sand, rust
    ("#9a8448", "#5a4a42", "#6a7a5a"),  # mustard, cocoa, sage
    ("#6a4e78", "#bfb6a0", "#5a4e44"),  # heather purple, oat, umber
    ("#506a3e", "#a8865a", "#8a6a50"),  # moss green, ochre, chestnut
    ("#8a5a3c", "#4e5a72", "#b39c74"),  # rust, slate, straw
    ("#5a6478", "#a6705a", "#6c7a5a"),  # slate, clay, sage
    ("#7a6a4e", "#7c3f3e", "#c2b08a"),  # oatmeal, madder, straw
    ("#3e4e66", "#b9a77e", "#7a5a46"),  # navy, straw, brown
    ("#6e4458", "#c0ae8c", "#4e4a40"),  # plum, cream, peat
    ("#6f7f86", "#8a5a44", "#9a8a6a"),  # dove grey-blue, rust, wheat
]

PIP = "#f09070"
PULLED = []


def rgb(hexs):
    return tuple(int(hexs[i:i + 2], 16) / 255 for i in (1, 3, 5))


def luma(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def cap(hexs, max_luma, max_sat, label):
    c = rgb(hexs)
    h, s, v = colorsys.rgb_to_hsv(*c)
    changed = False
    if s > max_sat:
        s, changed = max_sat, True
    c = colorsys.hsv_to_rgb(h, s, v)
    while luma(c) > max_luma:
        v *= 0.97
        c = colorsys.hsv_to_rgb(h, s, v)
        changed = True
    if changed:
        PULLED.append(f"{label} {hexs}")
    return tuple(round(x * 255) for x in c)


def write_rows(path, rows):
    img = Image.new("RGB", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            img.putpixel((x, y), c)
    img.save(path)


def main():
    os.makedirs(OUT, exist_ok=True)
    built = {}
    for fam, rows in SKINS.items():
        built[fam] = [(cap(f, 0.52, 0.42, f"{fam} fur"), cap(b, 0.66, 0.25, f"{fam} belly")) for f, b in rows]
        write_rows(os.path.join(OUT, f"skins_{fam}.png"), built[fam])
    cloth = [tuple(cap(c, 0.52, 0.42, "cloth") for c in row) for row in CLOTH]
    write_rows(os.path.join(OUT, "cloth.png"), cloth)

    # Preview: each set as swatch rows, Pip's orange on the left for scale.
    sw, pad = 48, 8
    sets = [("frog", built["frog"]), ("squirrel", built["squirrel"]), ("cloth", cloth)]
    height = pad + max(len(r) for _, r in sets) * (sw + 4) + 30
    width = pad + sw + 2 * pad + sum(len(r[0]) * sw + 3 * pad for _, r in sets)
    img = Image.new("RGB", (width, height), (40, 36, 34))
    d = ImageDraw.Draw(img)
    d.rectangle([pad, 30, pad + sw, 30 + sw], fill=tuple(round(x * 255) for x in rgb(PIP)))
    d.text((pad, 10), "Pip", fill=(230, 230, 230))
    x = pad + sw + 2 * pad
    for name, rows in sets:
        d.text((x, 10), name, fill=(230, 230, 230))
        for y, row in enumerate(rows):
            for i, c in enumerate(row):
                y0 = 30 + y * (sw + 4)
                d.rectangle([x + i * sw, y0, x + (i + 1) * sw - 2, y0 + sw], fill=c)
        x += len(rows[0]) * sw + 3 * pad
    img.save(os.path.join(HERE, "..", "docs", "probes", "villager-palettes.png"))
    if PULLED:
        print(f"{len(PULLED)} colours were over the cap and pulled down: " + ", ".join(PULLED), file=sys.stderr)
    print("wrote", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
