"""Tad's other faces, painted on his own picture by place: python3 scratch/tad_look/faces.py (from the repo).
wink: his left eye shut. shut: both, lids down, for a blink or a quiet moment. after: after the Clog, so a scar over his right eye and a cracked lens. after_wink: both.
Places are in the model's own units, +x his left. His scarf is a mesh of its own (scarf.py), so nothing is painted out."""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from posmap import load

at, pic = load()
base = np.array(pic).astype(float)
x, y, z = np.nan_to_num(np.moveaxis(at, 2, 0), nan=-9)
face = z > 0.05


def line(a, points, wide, colour):
    d = np.full(x.shape, 9.0)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        t = (((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)).clip(0, 1)
        d = np.minimum(d, np.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)))
    k = ((wide - d) / 0.0006 + 0.5).clip(0, 1)[..., None] * face[..., None]
    a[:] = a * (1 - k) + np.array(colour) * k


def wink(a):
    r, g, b = np.moveaxis(base, 2, 0)
    d = np.hypot((x - 0.0325) / 0.0185, (y - 0.7895) / 0.0135)      # his eye and its white
    beak = (r > 220) & (b < 125)
    k = ((1.0 - d) / 0.12 + 0.5).clip(0, 1) * face * ~beak
    a[:] = a * (1 - k[..., None]) + np.array([236, 192, 148]) * k[..., None]
    t = np.linspace(0, 1, 14)
    line(a, list(zip(0.0205 + t * 0.026, 0.7862 + 0.0062 * (1 - (2 * t - 1) ** 2))), 0.0013, (48, 24, 16))
    line(a, [(0.0440, 0.7880), (0.0492, 0.7868)], 0.0008, (48, 24, 16))
    line(a, [(0.0450, 0.7868), (0.0490, 0.7838)], 0.0008, (48, 24, 16))


def shut(a):
    r, g, b = np.moveaxis(base, 2, 0)
    for side in (1, -1):
        d = np.hypot((x - side * 0.0325) / 0.0185, (y - 0.7895) / 0.0135)
        k = ((1.0 - d) / 0.12 + 0.5).clip(0, 1) * face * ~((r > 220) & (b < 125))
        a[:] = a * (1 - k[..., None]) + np.array([236, 192, 148]) * k[..., None]
        t = np.linspace(0, 1, 14)
        line(a, list(zip(side * (0.0200 + t * 0.026), 0.7885 - 0.0050 * (1 - (2 * t - 1) ** 2))), 0.0013, (48, 24, 16))


def after(a):
    red = (168, 74, 56)
    line(a, [(-0.0460, 0.8200), (-0.0425, 0.8130), (-0.0405, 0.8045)], 0.0011, red)
    line(a, [(-0.0385, 0.7795), (-0.0365, 0.7690)], 0.0011, red)
    for cx, cy in [(-0.0412, 0.8080), (-0.0375, 0.7745)]:
        line(a, [(cx - 0.0030, cy - 0.0010), (cx + 0.0030, cy + 0.0012)], 0.0007, red)
    hit = (0.0420, 0.8530)
    for end in [(0.0240, 0.8600), (0.0330, 0.8430), (0.0560, 0.8445), (0.0540, 0.8615), (0.0385, 0.8660)]:
        mid = ((hit[0] + end[0]) / 2 + 0.0015, (hit[1] + end[1]) / 2 - 0.0012)
        line(a, [hit, mid, end], 0.0007, (232, 236, 236))


os.makedirs('assets/creatures/tad/skins', exist_ok=True)
for name, jobs in {'wink': [wink], 'shut': [shut], 'after': [after], 'after_wink': [after, wink]}.items():
    a = base.copy()
    for j in jobs: j(a)
    Image.fromarray(a.clip(0, 255).astype('uint8')).save(f'assets/creatures/tad/skins/{name}.png')
