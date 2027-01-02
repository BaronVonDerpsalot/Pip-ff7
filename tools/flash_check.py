#!/usr/bin/env python3
"""Counts flashes in folders of film frames, against WCAG 2.3.1's limit of three in any second (docs/recipes/nebula-pools.md, "Flashing").

  python3 tools/flash_check.py <folder> [<folder> ...] [--fps 30]

A change is a tenth or more of full brightness with the darker side under 0.80, and a flash is one change and the opposite one after it. Windows
are a third of the picture each way, about 10 degrees of view, and a quarter of one is what starts to count. Two ways of looking, either can fail:
  spots  the most of any window whose own spots each flash more than three times in the same second
  whole  how often, in the worst second, a quarter of a window more went brighter than darker (or the reverse) within a tenth of a second, in pairs
Ground going past makes as many spots brighter as darker, so it hardly shows in "whole" but does in "spots": film a control without the effect.
"""
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

STEP, DARK, SHARE, MOST = 0.10, 0.80, 0.25, 3


def light(path):
    im = Image.open(path).convert("RGB")
    im = im.resize((240, round(240 * im.height / im.width)), Image.BOX)
    c = np.asarray(im, dtype=np.float32) / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return c @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)


def shares(mask):
    """The part of each third-by-third window that is set, windows a sixteenth of the picture apart."""
    h, w = mask.shape
    t = np.pad(mask.astype(np.float32).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    wh, ww = h // 3, w // 3
    ys, xs = np.arange(0, h - wh + 1, max(1, h // 16)), np.arange(0, w - ww + 1, max(1, w // 16))
    return (t[np.ix_(ys + wh, xs + ww)] - t[np.ix_(ys, xs + ww)] - t[np.ix_(ys + wh, xs)] + t[np.ix_(ys, xs)]) / (wh * ww)


def changes(frames):
    """+1 where a spot has just gone a step brighter than its last dark, -1 the other way, 0 elsewhere: frames x height x width."""
    far = frames[0].copy()                       # the brightest or darkest since its last change
    low, high = far.copy(), far.copy()
    way = np.zeros(far.shape, np.int8)
    out = []
    for now in frames:
        low, high = np.minimum(low, now), np.maximum(high, now)
        up = (now - low >= STEP) & (low < DARK) & (way <= 0)
        down = (high - now >= STEP) & (now < DARK) & (way >= 0) & ~up
        way[up], way[down] = 1, -1
        high[up], low[down] = now[up], now[down]
        out.append(up.astype(np.int8) - down.astype(np.int8))
    return np.array(out)


def check(folder, fps=30):
    files = sorted([*Path(folder).glob("*.png"), *Path(folder).glob("*.jpg")])
    c = changes([light(p) for p in files])
    n = len(c)
    near = max(1, round(fps * 0.1))
    spots = 0.0
    for i in range(0, max(1, n - fps + 1), 3):
        spots = max(spots, shares(np.abs(c[i:i + fps]).sum(0) > MOST * 2).max())
    last, turns, tilt = None, [], 0.0
    for i in range(n):
        net = shares(c[max(0, i - near + 1):i + 1].sum(0))
        tilt = max(tilt, np.abs(net).max())
        last = np.zeros(net.shape, np.int8) if last is None else last
        hit = np.where((net >= SHARE) & (last != 1), 1, np.where((net <= -SHARE) & (last != -1), -1, 0)).astype(np.int8)
        last = np.where(hit != 0, hit, last)
        turns.append(hit != 0)
    t = np.array(turns, np.int32)
    whole = max(t[i:i + fps].sum(0).max() for i in range(max(1, n - fps + 1))) / 2
    bad = spots >= SHARE or whole > MOST
    return f"{'OVER' if bad else 'ok  '} spots {spots:4.0%}   whole {whole:.1f} a second (most one way at once {tilt:4.0%})   {n} frames  {folder}"


def self_test():
    """Six flashes a second over a fifth and over all of it, two a second, and a pattern that only slides past."""
    def film(f):
        return np.array([f(i) for i in range(60)], np.float32)
    y, x = np.mgrid[0:135, 0:240]
    assert (np.abs(changes(film(lambda i: np.where(x >= 0, (i // 3 % 2) * 0.5, 0)))).sum(0) > MOST * 2).all()
    assert (np.abs(changes(film(lambda i: np.where(x >= 0, (i // 8 % 2) * 0.5, 0))))[:30].sum(0) <= MOST * 2).all()
    slid = changes(film(lambda i: 0.3 + 0.3 * np.sin((x + i * 2) * 0.3)))
    assert max(np.abs(shares(slid[i:i + 3].sum(0))).max() for i in range(3, 57)) < SHARE
    print("self-test ok")


if __name__ == "__main__":
    args = sys.argv[1:]
    fps = 30
    if "--fps" in args:
        i = args.index("--fps")
        fps = int(args[i + 1])
        del args[i:i + 2]
    self_test()
    with Pool() as pool:
        for line in pool.starmap(check, [(f, fps) for f in args]):
            print(line)
