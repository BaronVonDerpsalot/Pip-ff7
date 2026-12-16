#!/usr/bin/env python3
"""Confidence-gated occluder masks: accept an object's automatic mask only when independent methods agree, flag the rest for a hand mask.
Per tagged blockout object (a connected group of the same case's pieces in index.png):
  silhouette  = where the blockout says it is
  SAM mask    = the SAM 3 text mask component(s) of the matching kind that overlap the silhouette
  depth mask  = painting depth (fitted to the blockout ground, windowed) nearer than the ground plane, near the silhouette
Accept when two independent signals support the SAM mask (SAM/depth IoU >= --agree and SAM/silhouette IoU >= --keep, or SAM/silhouette >= 0.55 and SAM/depth >= 0.35; the thresholds were set on ONE painting, the Pond/stress scenes, so re-check them on new scenes) and its area is within 0.4..2.5x the silhouette's. Otherwise FLAG: nothing is guessed.
A hand mask in <hand_dir>/<object>.png (any size, white = object, e.g. a Photoshop wand selection) replaces the automatic one.
Outputs in out_dir: report.json, masks/<object>.png (1920x1080, accepted + hand; feed to tools/depth/mask_shapes.py), flagged/<object>_cutout.png + flagged.json,
overlay.png (green accepted, orange hand, red outline = flagged), footprints.png (the bases of accepted objects: subtract from the walk area so Pip never stands on the line that decides behind or in front).
usage: objects_pipeline.py spec.json render_dir painting.png da.png sam_kinds.npz out_dir [--hand hand_dir] [--agree 0.6] [--keep 0.35]"""
import sys, json, os, argparse, math, numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from index_decode import load_index
ap = argparse.ArgumentParser()
for n in ("spec", "render_dir", "painting", "da", "sam", "out"): ap.add_argument(n)
ap.add_argument("--hand", default=""); ap.add_argument("--agree", type=float, default=0.6); ap.add_argument("--keep", type=float, default=0.35)
ap.add_argument("--window", default="8,46"); ap.add_argument("--kinds", default="")
a = ap.parse_args(); os.makedirs(a.out + "/masks", exist_ok=True); os.makedirs(a.out + "/flagged", exist_ok=True)
spec = json.load(open(a.spec))["specs"][0]; cam = spec["camera"]; near, far = cam["near"], cam["far"]
R = a.render_dir.rstrip("/") + "/"
K, ij = load_index(R); H, W = K.shape
oid_of = {e["k"]: e["oid"] for e in ij}
boxes = {b["oid"]: b for b in spec["boxes"]}
bd = np.asarray(Image.open(R + "depth.png").convert("L")).astype(np.float32) / 255; s_b = (1 - bd) * (far - near) + near
img = cv2.imread(a.painting); img = cv2.resize(img, (W, H))
da = np.asarray(Image.open(a.da).convert("L")).astype(np.float32) / 255; da = cv2.resize(da, (W, H))
SAM = np.load(a.sam)
# kind per case (which SAM kinds to look for); override with --kinds '{"C":["stall"]}'
KIND = {"A": ["tree"], "B": ["fountain"], "C": ["stall"], "D": ["arch"], "E": ["fence"], "F": ["pergola"], "G": ["wall"], "H": ["platform"], "I": ["crate", "barrel"], "J": ["house"], "K": ["barrel"], "L": ["lamp"]}
if a.kinds: KIND.update(json.loads(a.kinds))
# ground: the ground and outer pieces' pixels; fit 1/s plane and DA = a/s + b on them
gm = np.isin(K, [e["k"] for e in ij if e["role"] in ("ground", "outer")]) & (bd > 0.02); n, lab, st, _ = cv2.connectedComponentsWithStats(gm.astype(np.uint8)); gm = lab == (1 + np.argmax(st[1:, 4]))
ys, xs = np.mgrid[0:H, 0:W]; X = np.stack([xs[gm] / W, ys[gm] / H, np.ones(gm.sum())], 1); y = 1 / s_b[gm]
p, *_ = np.linalg.lstsq(X, y, rcond=None); inv = p[0] * xs / W + p[1] * ys / H + p[2]; s_g = np.where(inv > 1e-4, 1 / np.maximum(inv, 1e-4), 1e4)
x = 1 / s_b[gm]; yy = da[gm]; keep = np.ones(len(x), bool)
for _ in range(6):
    A = np.stack([x[keep], np.ones(keep.sum())], 1); (ca, cb), *_ = np.linalg.lstsq(A, yy[keep], rcond=None); res = np.abs(yy - (ca * x + cb)); keep = res < np.percentile(res, 80)
s_da = np.clip(ca / np.maximum(da - cb, 1e-3), near, 200)
wn, wf = [float(v) for v in a.window.split(",")]
# objects: the boxes sharing an "obj" key (else one per case), as drawn in index.png
objs = []
for ob in sorted({b.get("obj") or b.get("case") for b in boxes.values() if b.get("case")}):
    ks = [k for k, o in oid_of.items() if (boxes[o].get("obj") or boxes[o].get("case")) == ob and boxes[o].get("occluder", True)]
    S = np.isin(K, ks)
    if S.sum() < 150: continue
    objs.append(dict(case=boxes[next(o for k, o in oid_of.items() if k in ks)]["case"], S=S, name=ob))
def iou(m1, m2):
    u = (m1 | m2).sum(); return float((m1 & m2).sum() / u) if u else 0.0
def hand_mask(name):
    f = os.path.join(a.hand, name + ".png") if a.hand else ""
    if f and os.path.exists(f): return cv2.resize(cv2.imread(f, 0), (W, H), interpolation=cv2.INTER_NEAREST) > 127
    return None
report = []; flagged = []; sheet = img.copy(); foot = np.zeros((H, W), bool)
for o in objs:
    S = o["S"]; ring = cv2.dilate(S.astype(np.uint8), np.ones((41, 41), np.uint8)) > 0
    ssz = int(S.sum()); sam = np.zeros_like(S)
    for kd in KIND.get(o["case"], []):
        km = next((SAM[k] for k in SAM.files if k.split("__")[0] == kd and SAM[k].sum() > 0 and
                   all(c < 0.15 * H * W for c in np.bincount(cv2.connectedComponents(SAM[k].astype(np.uint8))[1].ravel())[1:])), None)   # a component over 15% of the frame is a failed prompt (it grabbed the floor)
        if km is None: continue
        nn, lab = cv2.connectedComponents(km.astype(np.uint8))
        for i in range(1, nn):
            c = lab == i
            if c.sum() > 120 and (c & ring).sum() / min(c.sum(), ring.sum()) > 0.5: sam |= c
    gap = 0.8 + 0.04 * s_g                                   # metres nearer than the ground plane, a little more far away
    dep = (s_da < s_g - gap) & ring
    dep = cv2.morphologyEx(dep.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0
    sam_in = sam & ring
    r = dict(object=o["name"], case=o["case"], silhouette_px=ssz, sam_px=int(sam_in.sum()), depth_px=int(dep.sum()),
             iou_sam_depth=round(iou(sam_in, dep), 2), iou_sam_sil=round(iou(sam_in, S), 2), area_ratio=round(sam_in.sum() / max(ssz, 1), 2))
    hm = hand_mask(o["name"])
    if hm is not None: r["status"], mask = "hand", hm
    elif ((r["iou_sam_depth"] >= a.agree and r["iou_sam_sil"] >= a.keep or r["iou_sam_sil"] >= 0.55 and r["iou_sam_depth"] >= 0.35)
          and 0.4 <= r["area_ratio"] <= 2.5): r["status"], mask = "accepted", sam_in   # two independent signals must support it
    else:
        r["status"] = "flagged"; mask = None
        why = []
        if r["sam_px"] == 0: why.append("SAM found nothing")
        elif r["iou_sam_sil"] < a.keep: why.append("SAM mask is not where the blockout put the object")
        if not 0.4 <= r["area_ratio"] <= 2.5 and r["sam_px"]: why.append("SAM mask size is off")
        if r["iou_sam_depth"] < a.agree: why.append("SAM and depth disagree")
        r["why"] = "; ".join(why)
    if mask is not None:
        ysm, xsm = np.where(mask); band = mask & (np.arange(H)[:, None] >= ysm.max() - 0.25 * (ysm.max() - ysm.min()))
        foot |= cv2.dilate(band.astype(np.uint8), np.ones((15, 15), np.uint8)) > 0      # where Pip must not stand: the object's own base
        Image.fromarray((mask * 255).astype(np.uint8)).resize((1920, 1080), Image.NEAREST).save("%s/masks/%s.png" % (a.out, o["name"]))
        col = (0, 200, 0) if r["status"] == "accepted" else (255, 140, 0)
        sheet[mask] = (sheet[mask] * 0.45 + np.array(col[::-1]) * 0.55).astype(np.uint8)
    else:
        ys_, xs_ = np.where(ring); x0, x1, y0, y1 = xs_.min(), xs_.max() + 1, ys_.min(), ys_.max() + 1
        cut = img[y0:y1, x0:x1].copy(); cv2.drawContours(cut, cv2.findContours(S[y0:y1, x0:x1].astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0], -1, (0, 0, 255), 1)
        cv2.imwrite("%s/flagged/%s_cutout.png" % (a.out, o["name"]), cut)
        flagged.append(dict(object=o["name"], case=o["case"], rough_area_px_1920x1080=int(ssz * (1920 / W) * (1080 / H)), bbox_1920x1080=[int(x0 * 1920 / W), int(y0 * 1080 / H), int(x1 * 1920 / W), int(y1 * 1080 / H)],
                            cutout="flagged/%s_cutout.png (painting crop, red line = where the blockout put the object)" % o["name"], why=r["why"],
                            hand_mask_goes_in="<hand_dir>/%s.png (white = object, any size)" % o["name"]))
        cv2.drawContours(sheet, cv2.findContours(S.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0], -1, (0, 0, 255), 2)
    cx, cy = [int(v.mean()) for v in np.where(S)[::-1]]
    cv2.putText(sheet, o["name"], (cx - 10, cy), cv2.FONT_HERSHEY_SIMPLEX, 0.55, (255, 255, 255), 2); cv2.putText(sheet, o["name"], (cx - 10, cy), cv2.FONT_HERSHEY_SIMPLEX, 0.55, (0, 0, 0), 1)
    report.append(r)
# painted things the blockout does not have: SAM components (of any kind) matching no object's neighbourhood. Listed for a look, never used unseen.
rings = np.zeros((H, W), bool)
for o in objs: rings |= cv2.dilate(o["S"].astype(np.uint8), np.ones((41, 41), np.uint8)) > 0
extras = []
for kname in SAM.files:
    km = SAM[kname]; nn, lab = cv2.connectedComponents(km.astype(np.uint8))
    for i in range(1, nn):
        c = lab == i; ar = int(c.sum())
        if ar < 1200 or ar > 0.15 * H * W or (c & rings).sum() / ar > 0.3: continue
        ys_, xs_ = np.where(c); extras.append(dict(kind=kname.split("__")[0], area_px=ar, bbox=[int(xs_.min()), int(ys_.min()), int(xs_.max()) + 1, int(ys_.max()) + 1]))
        cv2.drawContours(sheet, cv2.findContours(c.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0], -1, (0, 255, 255), 2)
for e in extras: report.append(dict(object="extra_%s_%d" % (e["kind"], e["area_px"]), status="extra (painted, not in the blockout): needs a look", **e))
json.dump(report, open(a.out + "/report.json", "w"), indent=1); json.dump(flagged, open(a.out + "/flagged.json", "w"), indent=1)
cv2.imwrite(a.out + "/overlay.png", sheet)
Image.fromarray((foot * 255).astype(np.uint8)).resize((1920, 1080), Image.NEAREST).save(a.out + "/footprints.png")
acc = [r for r in report if r["status"] == "accepted"]; ext = [r for r in report if r["status"].startswith("extra")]; hand = [r for r in report if r["status"] == "hand"]
print("%d blockout objects: %d accepted, %d hand, %d flagged; %d painted extras not in the blockout" % (len(objs), len(acc), len(hand), len(flagged), len(ext)))
for r in report[:len(objs)]: print("%-5s %-9s sam/depth %.2f sam/sil %.2f area x%.2f  %s" % (r["object"], r["status"], r["iou_sam_depth"], r["iou_sam_sil"], r["area_ratio"], r.get("why", "")))
