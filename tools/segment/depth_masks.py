"""Make a screen's shader-motion masks from its depth map and colours, with no models to download.
How it fits in: docs/recipes/screens-shader-motion.md ("Masks from the depth map").

  python tools/segment/depth_masks.py tools/segment/specs/<screen>_depth.json <out_dir>

Writes <group>.png (white = in the group) for each group in the spec, and preview.jpg. A segment.py spec
then reads them with "mask": "<out_dir>/<group>.png".

Why it works: on a raised three-quarter view the ground's depth changes smoothly down the screen, so anything
standing up off it (grass blades, cattails, willow fronds) is nearer than the ground around it. The depth map
minus a heavy blur of itself ("near") picks those out cleanly; colour then separates fronds from branches.

Each group in the spec:
  "near": 7            keep pixels at least this much nearer than their surroundings (depth map units, 0-255)
  "blur": 60           how far "surroundings" reaches, in pixels (default 60)
  "hue": [50, 170]     keep only these hues (degrees); "min_sat" (default 0.2) and "min_val" go with it
  "boxes": [[x0, y0, x1, y1], ...]   keep only inside these boxes (default: the whole screen)
  "minus_boxes": [[...]]             drop inside these
  "minus_masks": ["path.png", ...]   drop where these masks are white (e.g. SAM 3's trunk), grown by "grow"
  "minus": ["group", ...]            drop where earlier groups are, grown by "grow"
  "grow": 6            pixels the minus masks and groups are grown by
  "open": 2, "close": 3, "fill": false   tidy-up radii in pixels; "fill" fills enclosed holes
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image


def _disc(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def _boxes(shape, boxes):
    m = np.zeros(shape, dtype=bool)
    for x0, y0, x1, y1 in boxes:
        m[y0:y1, x0:x1] = True
    return m


def main():
    spec_path, out_dir = sys.argv[1], sys.argv[2]
    spec = json.load(open(spec_path))
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    os.makedirs(out_dir, exist_ok=True)
    rgb = np.asarray(Image.open(os.path.join(root, spec["painting"])).convert("RGB"))
    depth = np.asarray(Image.open(os.path.join(root, spec["depth"])).convert("L")).astype(np.float32)
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV).astype(np.float32)
    hue, sat, val = hsv[..., 0] * 2, hsv[..., 1] / 255, hsv[..., 2] / 255
    shape = depth.shape
    groups = {}
    preview = rgb.astype(np.float32)
    tints = [(255, 200, 0), (0, 255, 80), (60, 140, 255), (255, 60, 60), (200, 80, 255)]
    for k, (name, g) in enumerate(spec["groups"].items()):
        m = np.ones(shape, dtype=bool)
        if "near" in g:
            blur = g.get("blur", 60)
            m &= depth - cv2.GaussianBlur(depth, (0, 0), blur) > g["near"]
        if "hue" in g:
            lo, hi = g["hue"]
            m &= (hue >= lo) & (hue <= hi) & (sat >= g.get("min_sat", 0.2)) & (val >= g.get("min_val", 0.0))
        if "boxes" in g:
            m &= _boxes(shape, g["boxes"])
        if "minus_boxes" in g:
            m &= ~_boxes(shape, g["minus_boxes"])
        grow = g.get("grow", 6)
        minus = np.zeros(shape, dtype=bool)
        for p in g.get("minus_masks", []):
            minus |= np.asarray(Image.open(os.path.join(root, p)).convert("L")) > 127
        for other in g.get("minus", []):
            minus |= groups[other]
        if minus.any():
            m &= ~cv2.dilate(minus.astype(np.uint8), _disc(grow)).astype(bool)
        m = m.astype(np.uint8)
        if g.get("open", 2):
            m = cv2.morphologyEx(m, cv2.MORPH_OPEN, _disc(g.get("open", 2)))
        if g.get("close", 3):
            m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, _disc(g.get("close", 3)))
        if g.get("fill"):
            inv = (1 - m).astype(np.uint8)
            n, labels, stats, _ = cv2.connectedComponentsWithStats(inv, connectivity=4)
            for i in range(1, n):
                x, y, w, h, area = stats[i]
                if x > 0 and y > 0 and x + w < shape[1] and y + h < shape[0] and area < g.get("fill_max", 4000):
                    m[labels == i] = 1
        m = m.astype(bool)
        groups[name] = m
        Image.fromarray(m.astype(np.uint8) * 255).save(os.path.join(out_dir, f"{name}.png"))
        preview[m] = preview[m] * 0.4 + np.array(tints[k % len(tints)], dtype=np.float32) * 0.6
        print(f"{name}: {m.mean() * 100:.1f}% of the screen")
    Image.fromarray(preview.astype(np.uint8)).save(os.path.join(out_dir, "preview.jpg"), quality=88)


if __name__ == "__main__":
    main()
