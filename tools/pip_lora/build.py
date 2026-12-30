"""Turns render.gd's transparent shots into the LoRA training set: square pictures on mixed backgrounds, one
caption .txt each (same name). Captions say what changes (pose, view, mood, light,
background, shading style), never what Pip looks like, so the trigger word takes that on and style LoRAs can sit on top.
    python3 tools/pip_lora/build.py <renders> <outdir>
Backgrounds are plain colours only: no painted art, which would pull the style LoRAs stacked on top."""
import json
import os
import sys
import zipfile
from PIL import Image, ImageDraw, ImageFilter

TRIGGER = "p1pchar"
SIZE = 1024
BACKGROUNDS = [((255, 255, 255), "white"), ((150, 190, 214), "soft blue"), ((226, 208, 178), "warm beige"), ((168, 188, 142), "sage green"),
               ((92, 98, 122), "dark slate"), ((188, 188, 188), "light grey"), ((214, 160, 160), "dusty pink"), ((66, 92, 84), "deep teal"),
               ((236, 214, 130), "pale yellow"), ((160, 148, 196), "lavender")]


def shadow(canvas, x, y, width):
    layer = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(layer).ellipse([x - width / 2, y - width / 9, x + width / 2, y + width / 9], fill=110)
    canvas.paste((30, 25, 30), (0, 0), layer.filter(ImageFilter.GaussianBlur(width / 14)))


def main(renders, out):
    os.makedirs(out, exist_ok=True)
    shots = json.load(open(os.path.join(renders, "shots.json")))
    for i, shot in enumerate(shots):
        pip = Image.open(os.path.join(renders, shot["id"] + ".png")).convert("RGBA")
        colour, name = BACKGROUNDS[(i + i // len(BACKGROUNDS)) % len(BACKGROUNDS)]
        # A gentle top-to-bottom shade, so the background isn't always dead flat.
        fade = Image.linear_gradient("L").resize((SIZE, SIZE)).point(lambda v: v * (i % 3) // 8)
        bg = Image.composite(Image.new("RGB", (SIZE, SIZE), tuple(c * 2 // 3 for c in colour)), Image.new("RGB", (SIZE, SIZE), colour), fade)
        place = "a plain %s background" % name
        if not shot["close"]:
            box = pip.getchannel("A").point(lambda a: 255 if a > 128 else 0).getbbox()
            # Not always the same size or in the middle.
            scale = [0.8, 0.92, 1.0][i % 3]
            cut = pip.crop(box)
            cut = cut.resize((int(cut.width * scale), int(cut.height * scale)), Image.LANCZOS)
            x = SIZE // 2 + [-110, 0, 110][(i // 2) % 3] - cut.width // 2
            x = max(10, min(SIZE - cut.width - 10, x))
            y = min(SIZE - 40, int(SIZE * 0.88)) - cut.height
            shadow(bg, x + cut.width / 2, y + cut.height - 8, cut.width * 0.75)
            bg.paste(cut, (x, y), cut)
        else:
            bg.paste(pip, (0, 0), pip)
        bg.save(os.path.join(out, shot["id"] + ".png"))
        words = [TRIGGER, "close-up of head and shoulders" if shot["close"] else "full body, " + shot["pose"],
                 shot["turn"], shot["height"], shot["mood"], shot["light"], place, "plain 3D render"]
        with open(os.path.join(out, shot["id"] + ".txt"), "w") as f:
            f.write(", ".join(w for w in words if w) + "\n")
    with zipfile.ZipFile(out.rstrip("/") + ".zip", "w") as z:
        for f in sorted(os.listdir(out)):
            z.write(os.path.join(out, f), f)
    print(len(shots), "pictures")


main(sys.argv[1], sys.argv[2])
