#!/usr/bin/env python3
"""Paints the Milky Way that Tidesend's night sky wears (THE-429): assets/sky/milky_way.png, a strip right round the sky, its ends meeting.
R is the glow, G the dust in front of it, B how thick the small stars lie. Read by scripts/towns/tidesend_stars.gdshaderinc."""
import numpy as np
from PIL import Image

W, H = 1024, 256
rng = np.random.default_rng(429)


def noise(nx, ny):
    """Smooth noise, nx by ny cells, meeting itself at the left and right ends."""
    g = rng.random((ny + 2, nx))
    x, y = np.arange(W) / W * nx, np.arange(H) / H * ny
    xi, yi = x.astype(int), y.astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    at = lambda j, i: g[np.ix_(j, i % nx)]
    top = at(yi, xi) * (1 - fx) + at(yi, xi + 1) * fx
    low = at(yi + 1, xi) * (1 - fx) + at(yi + 1, xi + 1) * fx
    return top * (1 - fy)[:, None] + low * fy[:, None]


def cloud(nx, ny, octaves):
    out, amp, whole = 0, 1.0, 0.0
    for k in range(octaves):
        out = out + noise(nx * 2 ** k, ny * 2 ** k) * amp
        whole += amp
        amp *= 0.55
    return out / whole


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


lat = (np.arange(H) / (H - 1) * 2 - 1)[:, None]
lon = np.arange(W)[None, :] / W * 2 * np.pi
bend = (cloud(6, 2, 4) - 0.5) * 0.45
heart = 0.5 + 0.5 * np.cos(lon)                       # one side of the sky holds the bright middle
wide = 0.24 + 0.16 * heart ** 2
glow = np.exp(-((lat + bend) / wide) ** 2) * (0.45 + 0.55 * heart)
glow *= 0.25 + 1.3 * step(0.30, 0.70, cloud(26, 7, 5))
rift = np.exp(-((lat + bend * 1.25 + 0.05) / 0.11) ** 2) * step(0.40, 0.60, cloud(20, 7, 5))
dust = np.clip(rift + 0.55 * step(0.55, 0.75, cloud(22, 7, 5)) * np.exp(-((lat + bend) / 0.4) ** 2), 0, 1)
thick = np.clip(np.exp(-((lat + bend) / (wide * 1.5)) ** 2) * (1 - 0.8 * dust), 0, 1)
edge = 1 - step(0.75, 1.0, np.abs(lat))
Image.fromarray((np.clip(np.stack([glow * edge, dust * edge, thick * edge], -1), 0, 1) * 255).astype(np.uint8)).save("assets/sky/milky_way.png", optimize=True)
