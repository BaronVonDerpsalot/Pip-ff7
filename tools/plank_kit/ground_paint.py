"""Paints the seamless picture the ground, water and sky shaders of a Tidesend town mix their colours by (THE-354): red is broad soft
blots, green is brush strokes, blue is specks. No generator.   python3 tools/plank_kit/ground_paint.py out.png"""
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 512


def wrapped_blur(img, r):
    big = Image.new("L", (N * 2, N * 2))
    for x in (-N // 2, N // 2, N * 3 // 2):
        for y in (-N // 2, N // 2, N * 3 // 2):
            big.paste(img, (x, y))
    return big.filter(ImageFilter.GaussianBlur(r)).crop((N // 2, N // 2, N // 2 + N, N // 2 + N))


def level(img, lo=2, hi=98):
    a = np.asarray(img, np.float32)
    p, q = np.percentile(a, [lo, hi])
    return Image.fromarray((np.clip((a - p) / (q - p), 0, 1) * 255).astype(np.uint8))


def stamp(d, shape, box, fill):
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            shape(d, [(x + ox, y + oy) for x, y in box], fill)


def blots(r):
    out = np.zeros((N, N), np.float32)
    for size, n, weight in ((70, 46, 1.0), (32, 150, 0.55), (13, 500, 0.25)):
        im = Image.new("L", (N, N), 128)
        d = ImageDraw.Draw(im)
        for _ in range(n):
            x, y, a, b = r.uniform(0, N), r.uniform(0, N), size * r.uniform(0.6, 1.4), size * r.uniform(0.4, 1.0)
            stamp(d, lambda d, q, f: d.ellipse([q[0], q[1]], fill=f), [(x - a, y - b), (x + a, y + b)], r.choice((40, 90, 170, 220)))
        out += np.asarray(wrapped_blur(im, size * 0.28), np.float32) * weight
    return level(Image.fromarray((out / out.max() * 255).astype(np.uint8)))


def strokes(r):
    im = Image.new("L", (N, N), 128)
    d = ImageDraw.Draw(im)
    for _ in range(2600):                                            # short dabs, most of them lying the same way
        x, y, a = r.uniform(0, N), r.uniform(0, N), r.gauss(0.35, 0.5)
        ln, w = r.uniform(10, 34), r.uniform(3, 8)
        c, s = math.cos(a), math.sin(a)
        p = [(-ln, 0), (-ln * 0.4, -w), (ln * 0.5, -w * 0.8), (ln, 0), (ln * 0.4, w * 0.7), (-ln * 0.5, w)]
        stamp(d, lambda d, q, f: d.polygon(q, fill=f), [(x + u * c - v * s, y + u * s + v * c) for u, v in p], r.randint(40, 215))
    return level(wrapped_blur(im, 1.6))


def specks(r):
    im = Image.new("L", (N, N), 60)
    d = ImageDraw.Draw(im)
    for _ in range(1300):
        x, y, s = r.uniform(0, N), r.uniform(0, N), r.uniform(1.5, 5)
        stamp(d, lambda d, q, f: d.ellipse([q[0], q[1]], fill=f), [(x - s, y - s * 0.7), (x + s, y + s * 0.7)], r.choice((0, 120, 190, 255)))
    return wrapped_blur(im, 0.7)


Image.merge("RGB", [blots(random.Random(1)), strokes(random.Random(2)), specks(random.Random(3))]).save(sys.argv[1])
