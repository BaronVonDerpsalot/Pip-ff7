#!/usr/bin/env python3
"""Pick Pip spots where a blockout occluder should hide him: per standing object, the walk-area point whose Pip body rect overlaps its silhouette most, feet above its base.
usage: pick_spots.py spec.json render_dir pilot.json out.json   (all in render space 1344x768; writes game coordinates)"""
import sys, json, numpy as np, cv2
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from groups import load
spec, rd, pj, out = sys.argv[1:5]
G, k = load(rd, spec); P = json.load(open(pj))
W, H, sx, sy = 1344, 768, 1920 / 1344, 1080 / 768
walk = np.zeros((H, W), np.uint8); cv2.fillPoly(walk, [np.array([(x / sx, y / sy) for x, y in P["walk_area"]], np.int32)], 1)
s = P["scale"]
def hpx(y): return (s["far_height"] + (s["near_height"] - s["far_height"]) * (y * sy - s["far_y"]) / (s["near_y"] - s["far_y"])) / sy
spots = []
kinds_done = {}
for g in sorted(G, key=lambda g: -g["area"]):
    if g["kind"] in ("barrel", "crate") or g["area"] < 4000: continue
    if kinds_done.get(g["kind"], 0) >= 2: continue
    x0, y0, x1, y1 = g["bbox"]; best = None
    for y in range(max(0, y0 - 5), min(H, y1 - 6), 6):
        for x in range(max(0, x0 - 40), min(W, x1 + 40), 6):
            if not walk[y, x]: continue
            h = hpx(y); rx0, rx1 = int(x - 0.22 * h), int(x + 0.22 * h); ry0 = int(y - h)
            if rx0 < 0 or rx1 >= W or ry0 < 0: continue
            ov = g["mask"][ry0:y, rx0:rx1].mean()
            if best is None or ov > best[0]: best = (ov, x, y)
    if best and best[0] > 0.25:
        spots.append({"kind": g["kind"], "overlap": round(float(best[0]), 2), "pos": [round(best[1] * sx), round(best[2] * sy)]}); kinds_done[g["kind"]] = kinds_done.get(g["kind"], 0) + 1
json.dump(spots, open(out, "w"), indent=1); print(spots)
