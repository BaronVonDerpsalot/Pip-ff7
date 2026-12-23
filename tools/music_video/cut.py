#!/usr/bin/env python3
"""Puts the frames film.gd saved to the song: python3 cut.py FRAMES SONG OUT.mp4 [WIDTH] [PRESET]

The order and length of every shot come from the SHOTS table in film_shots.gd. Two or three shots that start
together (split_a1, split_a2) are shown side by side, like the clock-watching TV series. A last frame is held where a
shot is a frame short. The song is private: it and what this makes stay out of the repo (docs/recipes/extras.md).
"""
import pathlib
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

FPS = 24
BAR = 4 * 60 / 140
DROP = 40.54
END = 221.0
FADE_IN, FADE_OUT = 2.5, 7.0
HERE = pathlib.Path(__file__).parent
FONTS = [*sorted((HERE.parents[1] / "assets").rglob("*.ttf")), *sorted((HERE.parents[1] / "assets").rglob("*.otf"))]


def table():
    text = (HERE / "film_shots.gd").read_text()
    text = text[text.index("const SHOTS"):]
    text = text[:text.index("\n}")]
    out = []
    for name, start, bars in re.findall(r'"(\w+)": \[([^,\]]+), ([^\]]+)\]', text):
        at, long = (eval(v, {"__builtins__": {}}, {"DROP": DROP, "BAR": BAR}) for v in (start, bars))
        out.append((name, DROP + at * BAR, long * BAR))
    return out


def font(size, like=""):
    for f in FONTS:
        if like and like.lower() in f.name.lower():
            return ImageFont.truetype(str(f), size)
    return ImageFont.truetype(str(FONTS[0]), size) if FONTS else ImageFont.load_default(size)


def frame(frames, name, i):
    while i >= 0:
        p = frames / name / f"{i:05d}.jpg"
        if p.exists():
            return Image.open(p).convert("RGB")
        i -= 1
    raise SystemExit(f"no frames for {name}")


def ease(x):
    x = max(0.0, min(1.0, x))
    return 1 - (1 - x) ** 3


def digits(draw, text, x, y, high):
    """An alarm clock's figures, in the middle of (x, y)."""
    wide, thick, colour = high * 0.52, high * 0.13, (255, 190, 30)
    lit = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
    step = [high * 0.34 if c == ":" else wide + high * 0.2 for c in text]
    x -= sum(step) / 2
    top, mid, low = y - high / 2, y, y + high / 2
    for c, s in zip(text, step):
        if c == ":":
            for dot in (y - high * 0.2, y + high * 0.2):
                draw.rectangle((x, dot - thick / 2, x + thick, dot + thick / 2), fill=colour)
        for bar in lit.get(c, ""):
            a, b = {"a": ((0, top), (wide, top)), "g": ((0, mid), (wide, mid)), "d": ((0, low), (wide, low)), "f": ((0, top), (0, mid)),
                    "b": ((wide, top), (wide, mid)), "e": ((0, mid), (0, low)), "c": ((wide, mid), (wide, low))}[bar]
            k = thick * 0.7
            dx, dy = (k, 0) if a[1] == b[1] else (0, k)
            draw.line((x + a[0] + dx, a[1] + dy, x + b[0] - dx, b[1] - dy), fill=colour, width=round(thick))
        x += s


def panels(shots, size, t, clock):
    """The pictures side by side on black, each sliding in a beat after the last, with the time of day between them."""
    w, h = size
    page = Image.new("RGB", size)
    gap = max(4, w // 160)
    n = len(shots)
    beat = BAR / 4
    if n == 2:
        boxes = [(gap, h // 10, int(w * 0.56), int(h * 0.62)), (int(w * 0.56) + gap, int(h * 0.30), w - gap, int(h * 0.90))]
        come = [(-1, 0), (1, 0)]
    else:
        third = int(w * 0.40)
        boxes = [(gap, gap * 2, w - third - gap, h - gap * 2), (w - third, gap * 2, w - gap, h // 2 - gap // 2), (w - third, h // 2 + gap // 2, w - gap, h - gap * 2)]
        come = [(-1, 0), (0, -1), (0, 1)]
    for k, (im, (x0, y0, x1, y1), (dx, dy)) in enumerate(zip(shots, boxes, come)):
        away = 1 - ease((t - k * beat) / (beat * 0.9))
        if away >= 1:
            continue
        bw, bh = x1 - x0, y1 - y0
        s = max(bw / im.width, bh / im.height)
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        left, top = (im.width - bw) // 2, (im.height - bh) // 2
        page.paste(im.crop((left, top, left + bw, top + bh)), (int(x0 + dx * away * w), int(y0 + dy * away * h)))
    if n == 2 and t > beat * 2:
        digits(ImageDraw.Draw(page), f"17:{clock // 60 % 60:02d}:{clock % 60:02d}", w * 0.785, h * 0.185, h * 0.10)
    return page


def title(im, t):
    """The song's name, in the sky over the sunrise, there and gone."""
    a = min(ease((t - 4.0) / 1.2), 1 - ease((t - 9.6) / 1.2))
    if a <= 0:
        return im
    w, h = im.size
    over = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(over)
    for y, size, text in [(0.11, 9, "I Was the Sun"), (0.215, 18, "(Before It Was Cool)")]:
        d.text((w / 2, h * y), text, font=font(h // size), fill=(92, 38, 58, int(255 * a)), anchor="mm")
    return Image.alpha_composite(im.convert("RGBA"), over).convert("RGB")


def main():
    frames, song, out = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
    width = int(sys.argv[4]) if len(sys.argv) > 4 else 960
    size = (width, width * 9 // 16)
    shots = table()
    pipe = subprocess.Popen(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{size[0]}x{size[1]}", "-r", str(FPS), "-i", "-",
         "-i", song, "-t", str(END), "-af", f"afade=t=out:st={END - FADE_OUT}:d={FADE_OUT}", "-c:v", "libx264", "-crf", "18", "-preset",
         sys.argv[5] if len(sys.argv) > 5 else "medium", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
    for f in range(round(END * FPS)):
        now = f / FPS
        on = [s for s in shots if s[1] - 0.5 / FPS <= now < s[1] + s[2] - 0.5 / FPS] or [max((s for s in shots if s[1] <= now + 0.05), key=lambda s: s[1])]
        t = now - on[0][1]
        i = max(0, round(t * FPS))
        ims = [frame(frames, s[0], i) for s in on]
        if len(ims) > 1:
            im = panels(ims, size, t, 41 * 60 + int(now * 1.0))
        else:
            im = ims[0] if ims[0].size == size else ims[0].resize(size, Image.LANCZOS)
        if now < 12:
            im = title(im, now)
        light = min(1.0, now / FADE_IN, (END - now) / FADE_OUT)
        if light < 1.0:
            im = im.point([int(v * light) for v in range(256)] * 3)
        pipe.stdin.write(im.tobytes())
    pipe.stdin.close()
    sys.exit(pipe.wait())


if __name__ == "__main__":
    main()
