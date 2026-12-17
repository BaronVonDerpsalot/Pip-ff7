#!/usr/bin/env python3
"""First cut at "free walking": a walkable-area mask for one painting from SAM 3 masks only.

  walkable = floor  U  ground behind objects  -  object footprints

  floor      = union of SAM 3 text masks "ground", "grass", "path", "paving" (floor_test.py), confidence >= --floor-thr
  footprint  = the bottom band (--foot px) of each kept object mask (the object's own base: Pip can't stand in it)
  behind     = the rest of an object mask, up to --reach px above its base, only for objects whose base rests on floor
               (footprint grown 6 px overlaps floor by >= --rest). That is ground Pip can walk to while the object hides him.

Objects come from filter_masks.py (kept_<scene>.json, 'i' indexes the dump's npz).
  python3 walkable.py <scene> <img> <dump_dir> <kept.json> <floor.npz> <out_dir> [--pip-px 77]
Writes <scene>_walkable.png (white = walkable) and <scene>_walkable_overlay.png. Prints area shares.
Limits: visible floor only; no real ground truth for these paintings; water, ledges and no-go kinds are not known to it.
"""
import argparse, json, os
import cv2, numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
for a in ("scene", "img", "dump", "kept", "floor", "out"): ap.add_argument(a)
ap.add_argument("--pip-px", type=int, default=77)
ap.add_argument("--floor-thr", type=float, default=0.3)
ap.add_argument("--foot", type=int, default=14)
ap.add_argument("--reach", type=float, default=2.0, help="how far behind an object, in Pip heights")
ap.add_argument("--rest", type=float, default=0.3)
A = ap.parse_args()
img = Image.open(A.img).convert("RGB"); W, H = img.size
os.makedirs(A.out, exist_ok=True)

z = np.load(A.floor); floor = np.zeros((H, W), bool)
for n in ("ground", "grass", "path", "paving"):
    if n + "_s" not in z: continue
    for s, m in zip(z[n + "_s"], z[n + "_m"]):
        if s >= A.floor_thr: floor |= np.unpackbits(m)[:H * W].reshape(H, W).astype(bool)

npz = np.load(os.path.join(A.dump, A.scene + "_masks.npz"))
kept = json.load(open(A.kept))
foot_all = np.zeros((H, W), bool); behind_all = np.zeros((H, W), bool); n_rest = 0
ys = np.arange(H)[:, None]
for k in kept:
    m = np.unpackbits(npz[f"arr_{k['i']}"])[:H * W].reshape(H, W).astype(bool)
    # per-column base = lowest mask row in that column
    cols = m.any(0); base = np.where(cols, H - 1 - np.argmax(m[::-1], axis=0), -1)[None, :]
    foot = m & (ys > base - A.foot)
    grown = cv2.dilate(foot.astype(np.uint8), np.ones((13, 13), np.uint8)).astype(bool) & ~m
    if grown.sum() == 0 or (grown & floor).sum() / grown.sum() < A.rest:
        foot_all |= foot; continue     # not resting on floor (e.g. sits on a wall): solid, no ground behind it
    n_rest += 1
    behind_all |= m & ~foot & (ys > base - A.reach * A.pip_px)
    foot_all |= foot
walk = (floor | behind_all) & ~foot_all
Image.fromarray(walk.astype(np.uint8) * 255).save(os.path.join(A.out, A.scene + "_walkable.png"))
a = np.array(img).astype(float); ov = a.copy()
ov[floor & walk] = a[floor & walk] * .55 + np.array([0, 230, 0]) * .45
ov[behind_all & walk & ~floor] = a[behind_all & walk & ~floor] * .55 + np.array([255, 200, 0]) * .45
ov[foot_all] = a[foot_all] * .5 + np.array([230, 0, 0]) * .5
Image.fromarray(ov.astype(np.uint8)).save(os.path.join(A.out, A.scene + "_walkable_overlay.png"))
print("%-14s floor %.0f%%  behind-objects %.0f%%  footprints %.0f%%  walkable %.0f%%  (%d of %d objects rest on floor)" % (
    A.scene, 100 * floor.mean(), 100 * (behind_all & ~floor).mean(), 100 * foot_all.mean(), 100 * walk.mean(), n_rest, len(kept)))
