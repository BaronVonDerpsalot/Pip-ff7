#!/usr/bin/env python3
"""Add `box` ([x0,y0,x1,y1] in painting px) and, for flagged objects, `nearWalk` to a queue entry's objects.
usage: boxes.py chk_dir/<name> sam.npz live_doc.json out_objects.json
Accepted object: its mask's bounding box. Flagged object: the SAM region of its kind that best overlaps the blockout silhouette's box (IoU >= 0.25),
otherwise the blockout silhouette's box (flagged.json). nearWalk: the box touches the carved walk area grown upward by Pip's height at each row
(his body, 0.22 h either side), counting at least 5 percent of the box or 150 px."""
import sys, json, numpy as np
from PIL import Image
from scipy import ndimage as ndi
chk, samf, live, out = sys.argv[1:5]
W, H = 1344, 768
S = json.load(open(f"{chk}/screen.json")); sc = S["scale"]; fl = {f["object"]: f for f in json.load(open(f"{chk}/flagged.json"))}
rep = {r["object"]: r for r in json.load(open(f"{chk}/report.json")) if r.get("object")}
sam = np.load(samf); doc = json.load(open(live))["data"]
import cv2
walk = np.zeros((H, W), np.uint8); cv2.fillPoly(walk, [np.array([(x * W / 1920, y * H / 1080) for x, y in S["walk_area"]], np.int32)], 1)
def hpx(y): return (sc["far_height"] + (sc["near_height"] - sc["far_height"]) * (y * 1080 / H - sc["far_y"]) / (sc["near_y"] - sc["far_y"])) * H / 1080
grown = np.zeros((H, W), bool)
for y in range(H):
    xs = np.where(walk[y])[0]
    if not len(xs): continue
    h = hpx(y); y0 = max(0, int(y - h)); r = int(0.22 * h)
    row = np.zeros(W, bool); row[xs] = True
    if r > 0: row = ndi.binary_dilation(row, structure=np.ones(2 * r + 1))
    grown[y0:y + 1] |= row
def iou(a, b):
    ix = max(0, min(a[2], b[2]) - max(a[0], b[0])); iy = max(0, min(a[3], b[3]) - max(a[1], b[1])); i = ix * iy
    return i / max(1, (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - i)
res = []; src = {}; fr = []
for o in doc["objects"]:
    o = dict(o); oid = o["id"]; r = rep.get(oid)
    if r is None: res.append(o); continue
    if r["status"] == "accepted":
        m = np.asarray(Image.open(f"{chk}/masks/{oid}.png").convert("L")) > 127; ys, xs = np.where(m)
        box = [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]; src[oid] = "mask"
    else:
        box = list(fl[oid]["bbox"]); src[oid] = "blockout"; best = 0.25
        for k in sam.files:
            if not k.startswith(r["kind"] + "__"): continue
            lab, n = ndi.label(sam[k])
            for i, sl in enumerate(ndi.find_objects(lab)):
                if (lab[sl] == i + 1).sum() < 300: continue
                b = [sl[1].start, sl[0].start, sl[1].stop, sl[0].stop]
                if (b[2] - b[0]) * (b[3] - b[1]) > 0.15 * W * H: continue
                v = iou(b, fl[oid]["bbox"])
                if v > best: best, box, src[oid] = v, b, "painting"
    o["box"] = [int(v) for v in box]
    if r["status"] != "accepted":
        x0, y0, x1, y1 = o["box"]; reg = grown[max(0, y0):y1, max(0, x0):x1]
        frac = reg.sum() / max(1, (x1 - x0) * (y1 - y0)); o["nearWalk"] = bool(reg.sum() >= max(150, 0.05 * max(1, (x1 - x0) * (y1 - y0)))); fr.append(round(float(frac), 2))
    res.append(o)
json.dump(res, open(out, "w"), separators=(",", ":"))
print(sorted(fr)); print(chk.split("/")[-1], {k: sum(1 for v in src.values() if v == k) for k in ("mask", "painting", "blockout")}, "flagged near walk", sum(1 for o in res if o.get("nearWalk")), "of", sum(1 for o in res if "nearWalk" in o))
