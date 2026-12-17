#!/usr/bin/env python3
"""Pick which SAM 3 text masks to keep for hiding Pip, from a dump_sam3.py folder.

Rules (each one is a flag, all measured against gt.json):
  1. score >= --thr (default 0.3)
  2. noun vocabulary: --vocab all | blockout (only the nouns the blockout's object kinds give) | blockout+ (adds generic props)
  3. drop masks lying in the walk area (path pavers, kerbs, road): overlap > --road-max of the mask, or > --road-max-generic for
     the generic nouns wall / rock / bush / stump (which also match paving and kerbs)
  4. keep only masks that touch the walk area grown upward by Pip's height (--pip-px; default 10% of frame height)
  5. merge duplicates: same box (IoU > 0.7) under any noun, keep the highest score

  python3 filter_masks.py <dump_dir> <gt.json> <queue3.json> <img_dir> <out_dir> [--thr .3 --pip-px 77 ...]
queue3.json = {scene: {walk: <queue walk record>, objects: [...]}} read from the review queue (see README of the survey doc).
"""
import argparse, json, os
import cv2, numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
for a in ("dump", "gt", "queue", "img", "out"): ap.add_argument(a)
ap.add_argument("--thr", type=float, default=0.3)
ap.add_argument("--vocab", default="all", choices=["all", "blockout", "blockout+"])
ap.add_argument("--road-max", type=float, default=0.8)
ap.add_argument("--road-max-generic", type=float, default=0.35)
ap.add_argument("--pip-px", type=int, default=77)
ap.add_argument("--no-zone", action="store_true")
ap.add_argument("--quiet", action="store_true")
A = ap.parse_args()
os.makedirs(A.out, exist_ok=True)
GT = json.load(open(A.gt)); Q = json.load(open(A.queue))
OK = {"house": ["house", "building"], "stall": ["market stall"], "wall": ["wall", "fence"], "crate": ["crate", "wooden box", "barrel"],
      "lamp": ["lamp post"], "statue": ["statue"], "fountain": ["fountain", "statue"], "tree": ["tree"], "mill": ["pillar", "building"],
      "planter": ["planter", "stump", "bush", "rock", "barrel"], "bench": ["bench"], "sign": ["signboard"], "fence": ["fence", "wall"],
      "stump": ["stump", "planter", "barrel"]}
KIND2NOUN = {"house": ["house", "building"], "lamp": ["lamp post"], "fence": ["fence"], "stall": ["market stall"], "crate": ["crate", "wooden box"],
             "barrel": ["barrel"], "fountain": ["fountain"], "bush": ["bush"], "rock": ["rock"], "tree": ["tree"], "block": ["pillar", "wall"],
             "stone": ["rock", "wall"], "wall": ["wall"], "stump": ["stump"], "bench": ["bench"], "statue": ["statue"], "sign": ["signboard"]}
GENERIC_PROPS = ["bench", "planter", "stump", "signboard", "statue", "pillar", "wooden box", "crate"]
GENERIC = {"wall", "rock", "bush", "stump"}
W, H = 1344, 768

def iou(a, b):
    ix = max(0, min(a[2], b[2]) - max(a[0], b[0])); iy = max(0, min(a[3], b[3]) - max(a[1], b[1])); i = ix * iy
    return i / ((a[2]-a[0])*(a[3]-a[1]) + (b[2]-b[0])*(b[3]-b[1]) - i)

def walk_raster(w):
    m = np.zeros((H, W), np.uint8)
    for ring in w["areas"]: cv2.fillPoly(m, [np.array(ring, np.int32)], 1)
    for ring in w["holes"]: cv2.fillPoly(m, [np.array(ring, np.int32)], 0)
    return m.astype(bool)

def grow_up(m, px):
    g = m.copy()
    for s in range(2, px + 1, 2): g[:-s] |= m[s:]
    return g

tot = dict(n=0, any=0, label=0, kept=0, match=0, bad=0)
rows = []
for scene in ["market_square", "old_willow", "toads_gate"]:
    recs = json.load(open(os.path.join(A.dump, scene + ".json"))); npz = np.load(os.path.join(A.dump, scene + "_masks.npz"))
    walk = walk_raster(Q[scene]["walk"]); zone = grow_up(walk, A.pip_px)
    kinds = {o["id"].rsplit("_", 1)[0] for o in Q[scene]["objects"]}
    vocab = None
    if A.vocab != "all":
        vocab = {n for k in kinds for n in KIND2NOUN.get(k, [])}
        if A.vocab == "blockout+": vocab |= set(GENERIC_PROPS)
    cand = []
    for i, r in enumerate(recs):
        if r["score"] < A.thr or (vocab is not None and r["noun"] not in vocab): continue
        m = np.unpackbits(npz[f"arr_{i}"])[:W * H].reshape(H, W).astype(bool)
        a = m.sum(); road = (m & walk).sum() / a
        if road > (A.road_max_generic if r["noun"] in GENERIC else A.road_max): continue
        if not A.no_zone and (m & zone).sum() < max(30, 0.01 * a): continue
        cand.append(dict(r, i=i, m=m, road=float(road)))
    kept = []
    for r in sorted(cand, key=lambda r: -r["score"]):
        if all(iou(k["box"], r["box"]) <= 0.7 for k in kept): kept.append(r)
    fa = fl = 0
    for kind, name, box in GT[scene]:
        fa += any(iou(k["box"], box) >= 0.5 for k in kept)
        fl += any(iou(k["box"], box) >= 0.5 and k["noun"] in OK[kind] for k in kept)
    match = sum(any(iou(k["box"], g[2]) >= 0.5 for g in GT[scene]) for k in kept)
    bad = sum(k["road"] > 0.5 for k in kept)
    rows.append((scene, len(GT[scene]), fa, fl, len(kept), match))
    for key, v in zip(("n", "any", "label", "kept", "match", "bad"), (len(GT[scene]), fa, fl, len(kept), match, bad)): tot[key] += v
    ov = np.asarray(Image.open(os.path.join(A.img, scene + ".webp")).convert("RGB")).astype(float)
    for k in kept:
        good = any(iou(k["box"], g[2]) >= 0.5 for g in GT[scene])
        ov[k["m"]] = ov[k["m"]] * 0.5 + (np.array([60, 200, 60]) if good else np.array([230, 40, 40])) * 0.5
    Image.fromarray(ov.astype("uint8")).resize((1024, 576)).save(os.path.join(A.out, f"kept_{scene}.png"))
    json.dump([{k: v for k, v in r.items() if k not in ("m",)} for r in kept], open(os.path.join(A.out, f"kept_{scene}.json"), "w"))
if not A.quiet:
    for r in rows: print("%-14s gt %2d  found %2d  right-label %2d  kept %3d  matched %3d" % r)
print(f"vocab={A.vocab} thr={A.thr} pip_px={A.pip_px} road={A.road_max}/{A.road_max_generic} zone={'off' if A.no_zone else 'on'} | "
      f"found {tot['any']}/{tot['n']}  label {tot['label']}/{tot['n']}  kept {tot['kept']}  matched-a-marked-object {tot['match']}  road-heavy-kept {tot['bad']}")
