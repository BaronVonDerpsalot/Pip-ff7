#!/usr/bin/env python3
"""Precision / recall of SAM 3 text masks from dump_sam3.py output, against gt.json.
  python3 precision.py <dump_dir> <gt.json> [img_dir out.png scene thr]   (last args draw the extras in red)"""
import sys, json, os, numpy as np
D, GT = sys.argv[1], json.load(open(sys.argv[2]))
OK = {"house": ["house", "building"], "stall": ["market stall"], "wall": ["wall", "fence"], "crate": ["crate", "wooden box", "barrel"],
      "lamp": ["lamp post"], "statue": ["statue"], "fountain": ["fountain", "statue"], "tree": ["tree"], "mill": ["pillar", "building"],
      "planter": ["planter", "stump", "bush", "rock", "barrel"], "bench": ["bench"], "sign": ["signboard"], "fence": ["fence", "wall"],
      "stump": ["stump", "planter", "barrel"]}
def iou(a, b):
    ix = max(0, min(a[2], b[2]) - max(a[0], b[0])); iy = max(0, min(a[3], b[3]) - max(a[1], b[1])); i = ix * iy
    return i / ((a[2]-a[0])*(a[3]-a[1]) + (b[2]-b[0])*(b[3]-b[1]) - i)
def nms(recs, t=0.7):
    keep = []
    for r in sorted(recs, key=lambda r: -r["score"]):
        if all(not (k["noun"] == r["noun"] and iou(k["box"], r["box"]) > t) for k in keep): keep.append(r)
    return keep
scenes = ["market_square", "old_willow", "toads_gate"]
R = {s: json.load(open(os.path.join(D, s + ".json"))) for s in scenes}
print("thr  distinct  matched(any label)  extras  recall(any)  recall(label)  | extras by noun")
for thr in (0.25, 0.3, 0.35, 0.4, 0.5):
    n = m = fa = fl = tot = 0; extras = {}
    for s in scenes:
        rs = nms([r for r in R[s] if r["score"] >= thr]); n += len(rs)
        for r in rs:
            if any(iou(r["box"], g[2]) >= 0.5 for g in GT[s]): m += 1
            else: extras[r["noun"]] = extras.get(r["noun"], 0) + 1
        for kind, _, box in GT[s]:
            tot += 1
            fa += any(iou(r["box"], box) >= 0.5 for r in rs)
            fl += any(iou(r["box"], box) >= 0.5 and r["noun"] in OK[kind] for r in rs)
    print(f"{thr:<4} {n:<9} {m:<19} {n-m:<7} {fa}/{tot:<10} {fl}/{tot:<12} | {dict(sorted(extras.items(), key=lambda x:-x[1]))}")
if len(sys.argv) > 5:
    from PIL import Image
    img_dir, out, scene, thr = sys.argv[3], sys.argv[4], sys.argv[5], float(sys.argv[6])
    npz = np.load(os.path.join(D, scene + "_masks.npz")); im = Image.open(os.path.join(img_dir, scene + ".webp")).convert("RGB")
    W, H = im.size; ov = np.asarray(im).astype(float)
    idx = [i for i, r in enumerate(R[scene]) if r["score"] >= thr]
    keep = nms([dict(R[scene][i], i=i) for i in idx])
    for r in keep:
        m = np.unpackbits(npz[f"arr_{r['i']}"])[:W*H].reshape(H, W).astype(bool)
        good = any(iou(r["box"], g[2]) >= 0.5 for g in GT[scene])
        ov[m] = ov[m]*0.5 + (np.array([60, 200, 60]) if good else np.array([230, 40, 40]))*0.5
    Image.fromarray(ov.astype("uint8")).resize((1024, int(1024*H/W))).save(out)
