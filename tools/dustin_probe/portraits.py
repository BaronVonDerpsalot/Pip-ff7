"""Draws the two dialogue pictures of whoever lives in the bins (scripts/bin_dweller.gd): the town's hedgehog in a bin with its
lid on his head, and the bin with only his glasses showing, for before he has said who he is.

    python3 tools/dustin_probe/portraits.py
"""
from PIL import Image, ImageDraw

OUT = "assets/portraits/"
S = 3
INK = (38, 26, 24, 255)
LIGHT, MID, DARK, HOLE = (150, 170, 176, 255), (112, 131, 138, 255), (78, 93, 101, 255), (30, 24, 28, 255)


def shape(d, points, fill, line=9):
    pts = [(x * S, y * S) for x, y in points]
    d.polygon(pts, fill=fill)
    if line:
        d.line(pts + pts[:2], fill=INK, width=line * S // 2 * 2 // 2, joint="curve")


def lid(tilt, up):
    im = Image.new("RGBA", (400 * S, 400 * S))
    d = ImageDraw.Draw(im)
    shape(d, [(172, 34), (228, 34), (228, 58), (172, 58)], DARK)
    shape(d, [(104, 74), (140, 52), (260, 52), (296, 74), (318, 112), (82, 112)], LIGHT)
    shape(d, [(228, 55), (260, 55), (292, 76), (312, 108), (250, 108)], MID, 0)
    shape(d, [(62, 110), (338, 110), (344, 138), (56, 138)], MID)
    return im.rotate(tilt, center=(200 * S, 110 * S), translate=(0, up * S), resample=Image.BICUBIC)


def can(top):
    im = Image.new("RGBA", (400 * S, 400 * S))
    d = ImageDraw.Draw(im)
    shape(d, [(66, top), (334, top), (318, 420), (82, 420)], LIGHT)
    shape(d, [(236, top + 5), (329, top + 5), (314, 420), (232, 420)], MID, 0)
    for x in (124, 180, 236, 290):
        d.line([(x * S, (top + 34) * S), ((200 + (x - 200) * 0.93) * S, 410 * S)], fill=DARK, width=5 * S)
    shape(d, [(56, top - 12), (344, top - 12), (340, top + 14), (60, top + 14)], MID)
    return im


def done(im, name):
    im.resize((400, 400), Image.LANCZOS).save(OUT + name)


him = Image.open(OUT + "hedgehog.png").convert("RGBA")
face = him.resize((330 * S, 330 * S), Image.LANCZOS)
im = Image.new("RGBA", (400 * S, 400 * S))
im.alpha_composite(face, (35 * S, 62 * S))
im.paste((0, 0, 0, 0), (0, 318 * S, 400 * S, 400 * S))   # his coat goes inside
im.alpha_composite(can(330))
im.alpha_composite(lid(7, -14))
done(im, "dustin.png")

im = Image.new("RGBA", (400 * S, 400 * S))
d = ImageDraw.Draw(im)
shape(d, [(84, 152), (316, 152), (322, 250), (78, 250)], HOLE)
slot = Image.new("RGBA", im.size)
slot.alpha_composite(face, (35 * S, 44 * S))
shade = Image.new("RGBA", im.size, (22, 14, 26, 120))
slot = Image.composite(Image.blend(slot, shade, 0.35), Image.new("RGBA", im.size), slot.getchannel("A"))
band = Image.new("L", im.size, 0)
ImageDraw.Draw(band).rectangle([82 * S, 150 * S, 318 * S, 232 * S], fill=255)
im.paste(slot, (0, 0), Image.composite(slot.getchannel("A"), Image.new("L", im.size, 0), band))
im.alpha_composite(can(236))
im.alpha_composite(lid(4, 28))
done(im, "voice_from_the_bin.png")
