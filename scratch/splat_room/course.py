#!/usr/bin/env python3
"""Lays the toy kart's lap through the sample room (README.md, "The race"):  course.py apartment.sog

LAP is drawn by hand, in room metres. The width comes from the splats: at every step the lap is as wide as the nearest chair
leg, table leg or plant pot between 3 and 20 cm above the floor lets it be. Writes room/course.json, in the kart's own
metres (the room's divided by TOY), and course.png to look at.
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree

import prep

TOY = 0.08                    # how much the kart is shrunk: about 8 cm wide and 13 long
WIDEST = 0.32                 # half the lap's width, in room metres
SPARE = 0.025                 # between the edge blocks and the nearest leg
LOW, HIGH = 0.03, 0.20        # what a kart and its driver could hit, above the floor
LOUNGE, YARD, EDGE = 0.004, -0.139, -5.0    # the two floors, and the x where the step between them is
START = 1                     # the point the start line is at
LAP = [
    (-7.0, 4.33), (-8.2, 4.27), (-9.3, 4.22), (-10.25, 4.05), (-10.75, 3.45), (-10.65, 2.75), (-10.05, 2.36), (-9.2, 2.31),
    (-8.0, 2.31), (-7.1, 2.33), (-6.45, 2.6), (-5.9, 3.05), (-5.35, 3.33), (-4.7, 3.55), (-4.1, 3.72), (-3.5, 3.6),
    (-3.12, 3.2), (-3.04, 2.75), (-3.0, 2.3), (-2.72, 1.93), (-2.2, 1.82), (-1.72, 1.95), (-1.5, 2.4), (-1.42, 3.0), (-1.5, 3.8),
    (-1.62, 4.6), (-1.64, 5.35), (-1.74, 5.88), (-2.15, 6.08), (-2.8, 6.05), (-3.4, 5.8), (-3.95, 5.42), (-4.6, 5.15),
    (-5.3, 4.98), (-6.1, 4.7),
]


def curve(points, per=24):
    p = np.array(points, float)
    a, b, c, d = np.roll(p, 1, 0), p, np.roll(p, -1, 0), np.roll(p, -2, 0)
    t = np.linspace(0, 1, per, endpoint=False)[None, :, None]
    a, b, c, d = (v[:, None, :] for v in (a, b, c, d))
    fine = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
    return fine.reshape(-1, 2)


def heights(xy):
    """The floor along the lap, with a kicker over the sill on the way out and a ramp up over it on the way back."""
    h = np.where(xy[:, 0] < EDGE, LOUNGE, YARD).astype(float)
    way = np.roll(xy[:, 0], -1) - xy[:, 0]
    for i, (x, dx) in enumerate(zip(xy[:, 0], way)):
        if dx > 0 and -5.95 < x < EDGE:
            h[i] = LOUNGE + 0.075 * ((x + 5.95) / 0.95) ** 1.5
        elif dx < 0 and -6.0 < x < -3.9:
            h[i] = np.interp(x, [-6.0, -5.45, EDGE + 0.05, -3.9], [LOUNGE, 0.05, 0.05, YARD])
    return h


def main():
    pos, quat, scale, col, op = prep.read_sog(sys.argv[1])
    m = prep.axes(quat, scale)
    turn = np.diag([1, -1, -1]).astype("f4")
    pos, m = pos @ turn, turn @ m
    solid = (op > 0.3) & (np.linalg.norm(m, axis=1).max(1) < 0.4)
    steps = [np.zeros(3)] + [np.eye(3)[j] * a for j in range(3) for a in (-1.2, -0.6, 0.6, 1.2)]
    p = np.concatenate([pos[solid] + m[solid] @ s.astype("f4") for s in steps])
    weight = np.tile(op[solid], len(steps))
    up = p[:, 1] - np.where(p[:, 0] < EDGE, LOUNGE, YARD)
    sill = (p[:, 0] > -5.5) & (p[:, 0] < EDGE + 0.06) & (p[:, 2] > 2.5) & (p[:, 2] < 6.1) & (up < 0.17)   # the boards go over it
    k = (up > LOW) & (up < HIGH) & ~sill
    cell = 0.02
    at, n = np.unique(np.round(p[k][:, [0, 2]] / cell).astype(int), axis=0, return_inverse=True)
    legs = at[np.bincount(n.ravel(), weights=weight[k]) > 2.0] * cell

    xy = curve(LAP)
    seg = np.linalg.norm(np.roll(xy, -1, 0) - xy, axis=1)
    length = seg.sum()
    along = np.concatenate([[0], np.cumsum(seg)])
    count = round(length / 0.06)
    want = np.arange(count) * length / count
    even = np.stack([np.interp(want, along, np.append(xy[:, i], xy[0, i])) for i in (0, 1)], 1)
    gap = cKDTree(legs).query(even)[0] - SPARE
    half = np.minimum(gap, WIDEST)
    # no wider than its neighbours can be, so the edges run smoothly in towards a tight place
    for _ in range(40):
        half = np.minimum(half, np.minimum(np.roll(half, 1), np.roll(half, -1)) + 0.018)
    h = heights(even)
    start = int(np.argmin(np.linalg.norm(even - np.array(LAP[START]), axis=1)))
    rows = [[round(float(v) / TOY, 3) for v in (x, z, y, w)] for (x, z), y, w in zip(even, h, half)]
    (pathlib.Path(__file__).parent / "room" / "course.json").write_text(json.dumps(
        {"title": "Round the furniture", "toy": TOY, "laps": 3, "start": start, "points": rows}))
    tight = np.argsort(half)[:3]
    print(f"lap {length:.1f} m of room, {length / TOY:.0f} of the kart's own; narrowest {half.min() * 200:.0f} cm across, at "
          + ", ".join(f"({even[i, 0]:.2f}, {even[i, 1]:.2f})" for i in tight))

    S = 110
    x0, z0 = -11.7, 0.2
    img = Image.new("RGB", (int(11.7 * S), int(8 * S)), (24, 24, 28))
    d = ImageDraw.Draw(img)
    for i in range(count):
        x, z = (even[i] - (x0, z0)) * S
        r = max(half[i], 0.01) * S
        d.ellipse((x - r, z - r, x + r, z + r), fill=(70, 96, 70) if half[i] > 0.12 else (150, 70, 60))
    for a, b in legs:
        x, z = (a - x0) * S, (b - z0) * S
        d.rectangle((x - 1, z - 1, x + 1, z + 1), fill=(240, 200, 90))
    d.line([tuple((v - (x0, z0)) * S) for v in even], fill=(230, 230, 230))
    for i, v in enumerate(LAP):
        d.text(tuple((np.array(v) - (x0, z0)) * S), str(i), fill=(120, 220, 255))
    img.save(pathlib.Path(__file__).parent / "course.png")


if __name__ == "__main__":
    main()
