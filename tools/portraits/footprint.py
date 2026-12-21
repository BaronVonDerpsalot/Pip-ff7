"""Draws Pip's footprint for the Prologue's puddle scene: a wet dark print with toes and a glint. Needs Pillow.

Run: python3 tools/portraits/footprint.py assets/props/story/footprint.png
"""
import sys

from PIL import Image, ImageDraw, ImageFilter

W, H = 960, 640
SHAPES = [(300, 250, 660, 590), (250, 130, 370, 260), (420, 80, 540, 220), (590, 130, 710, 260)]


def layer(colour, dx=0, dy=0, grow=0, blur=6):
    mask = Image.new("L", (W, H), 0)
    draw = ImageDraw.Draw(mask)
    for x0, y0, x1, y1 in SHAPES:
        draw.ellipse((x0 + dx - grow, y0 + dy - grow, x1 + dx + grow, y1 + dy + grow), fill=colour[3])
    out = Image.new("RGBA", (W, H), colour[:3] + (0,))
    out.putalpha(mask.filter(ImageFilter.GaussianBlur(blur)))
    return out


art = layer((214, 190, 150, 190), 0, 12, 16, 8)  # the lifted rim, catching the light
art.alpha_composite(layer((66, 44, 30, 235)))
art.alpha_composite(layer((96, 92, 90, 170), 0, 10, -26, 10))  # water coming in
glint = Image.new("L", (W, H), 0)
ImageDraw.Draw(glint).arc((345, 300, 600, 540), 190, 275, fill=230, width=16)
shine = Image.new("RGBA", (W, H), (240, 248, 255, 0))
shine.putalpha(glint.filter(ImageFilter.GaussianBlur(4)))
art.alpha_composite(shine)
art = art.resize((W // 4, H // 7), Image.LANCZOS)  # flat on the ground, seen from the camera
art.crop(art.getbbox()).save(sys.argv[1])
