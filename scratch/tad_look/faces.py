"""Tad's other faces, painted on his own picture by place: python3 scratch/tad_look/faces.py (from the repo).
wink: his left eye shut. after: after the Clog, so a scar, a cracked lens and no scarf. after_wink: both."""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from posmap import load

at, pic = load()
base = np.array(pic).astype(float)
x, y, z = np.nan_to_num(np.moveaxis(at, 2, 0), nan=-9)
face = z > 0.17


def line(a, points, wide, colour):
    d = np.full(x.shape, 9.0)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        t = (((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)).clip(0, 1)
        d = np.minimum(d, np.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)))
    k = ((wide - d) / 0.0012 + 0.5).clip(0, 1)[..., None] * face[..., None]
    a[:] = a * (1 - k) + np.array(colour) * k


def wink(a):
    r, g, b = np.moveaxis(base, 2, 0)
    eye = face & (x > 0.008) & (x < 0.108) & (y > 0.638) & (y < 0.728) & ((np.minimum(np.minimum(r, g), b) > 150) | ((r < 75) & (g < 60)))
    for _ in range(3):   # its soft edge too
        for ax in (0, 1):
            eye |= np.roll(eye, 1, ax) | np.roll(eye, -1, ax)
    eye &= face & (x > 0.004) & (y < 0.73) & ~((r > 190) & (g > 110) & (b < 90) & (x < 0.05))   # not his beak
    a[eye] = np.array([158, 78, 34]) + (y[eye][:, None] - 0.66) * 260
    arc = [(0.022 + t * 0.076, 0.664 + 0.020 * (1 - (2 * t - 1) ** 2)) for t in np.linspace(0, 1, 12)]
    line(a, arc, 0.0042, (48, 24, 16))


def after(a):
    line(a, [(-0.082, 0.757), (-0.070, 0.735), (-0.063, 0.712)], 0.0034, (240, 196, 160))
    hit = (0.054, 0.799)
    for end in [(0.030, 0.812), (0.044, 0.775), (0.072, 0.786), (0.066, 0.816)]:
        mid = ((hit[0] + end[0]) / 2 + 0.003, (hit[1] + end[1]) / 2 - 0.002)
        line(a, [hit, mid, end], 0.0013, (52, 74, 84))
    r, g, b = np.moveaxis(base, 2, 0)
    scarf = (y > 0.556) & (y < 0.63) & (np.hypot(x, z - 0.09) < 0.19) & (r > 200) & (g > 180) & (b > 130)
    a[scarf] = np.array([168, 84, 41]) * (base[scarf].mean(1) / 225)[:, None]


os.makedirs('assets/creatures/tad/skins', exist_ok=True)
for name, jobs in {'wink': [wink], 'after': [after], 'after_wink': [after, wink]}.items():
    a = base.copy()
    for j in jobs: j(a)
    Image.fromarray(a.clip(0, 255).astype('uint8')).save(f'assets/creatures/tad/skins/{name}.png')
