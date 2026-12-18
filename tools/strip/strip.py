#!/usr/bin/env python3
"""Strip hallucinated signatures, sign lettering, and people/creatures from painted screens (THE-161 follow-up).
usage: strip.py paintings_dir sam_dir out_dir [name ...]     (sam_dir from pod_detect.py; run with a venv that has torch, opencv, rapidocr)
For each <name>.png writes <out_dir>/<name>.png (cleaned) and adds an entry to <out_dir>/manifest.json:
  signature boxes removed, sign faces blanked (with the quad for a Godot label), people removed, and anything flagged for a look.
Steps: 1 corner OCR finds signatures (a text line in a bottom corner), 2 SAM 'signs' components get their faces filled flat with the colour of
their own rim (a blank sign for Godot to letter, quad = min-area rectangle), 3 SAM 'people' components (people, animals, creatures) are removed,
4 one LaMa fill over the union of 1 and 3 (the flat sign fill is done before LaMa so it can borrow it). Then OCR runs again as a check."""
import os, sys, json, numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lama
pd, sd, od = sys.argv[1:4]; os.makedirs(od, exist_ok=True)
names = sys.argv[4:] or sorted(f[:-4] for f in os.listdir(pd) if f.endswith(".png"))
_ocr = None
def ocr(rgb):
    global _ocr
    if _ocr is None:
        from rapidocr_onnxruntime import RapidOCR; _ocr = RapidOCR()
    r, _ = _ocr(cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)); return r or []
def corner_boxes(rgb):
    """OCR boxes (x0,y0,x1,y1,text,score) of a text line sitting in the bottom 20% and the outer 45% of either side. Also scans the corner crops
    at 2x, because a faint signature can be missed at 1x."""
    h, w = rgb.shape[:2]; out = []
    for x0, x1 in ((0, int(w * .45)), (int(w * .55), w)):
        y0 = int(h * .80); crop = cv2.resize(rgb[y0:, x0:x1], None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
        for b, t, s in ocr(crop):
            xs = [p[0] / 2 + x0 for p in b]; ys = [p[1] / 2 + y0 for p in b]
            if float(s) >= 0.5 and len(t.strip()) >= 3: out.append((min(xs), min(ys), max(xs), max(ys), t, float(s)))
    return out
def dil(m, r): return cv2.dilate(m.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))) > 0
man_path = f"{od}/manifest.json"; man = json.load(open(man_path)) if os.path.exists(man_path) else {}
for nm in names:
    if nm in man and os.path.exists(f"{od}/{nm}.png"): continue
    rgb = np.asarray(Image.open(f"{pd}/{nm}.png").convert("RGB")).copy(); h, w = rgb.shape[:2]; z = np.load(f"{sd}/{nm}.sam.npz")
    info = {"signatures": [], "signs": [], "people": 0, "flags": []}
    # 1 signatures
    sig = np.zeros((h, w), bool)
    for x0, y0, x1, y1, t, s in corner_boxes(rgb):
        sig[max(0, int(y0) - 6):int(y1) + 7, max(0, int(x0) - 8):int(x1) + 9] = True; info["signatures"].append({"box": [int(x0), int(y0), int(x1), int(y1)], "ocr": t, "score": round(s, 2)})
    # 2 sign faces: flat fill with the colour of the sign's own face, and a quad for the Godot label.
    # SAM's 'sign' and 'banner' prompts both hit people and laundry, so: a component that is mostly people is dropped, and a banner (found
    # by 'banner' but not 'sign') only counts when it is pale and unsaturated (a scroll or white hanging), not red cloth or bunting.
    people_d = dil(z["people"], 8); sign_only = np.load(f"{sd}/{nm}.sign.npz")["sign"] if os.path.exists(f"{sd}/{nm}.sign.npz") else z["signs"]
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV)
    n, lab, st, _ = cv2.connectedComponentsWithStats(dil(z["signs"], 2).astype(np.uint8), 8)
    for i in range(1, n):
        a = int(st[i, cv2.CC_STAT_AREA])
        if a < 900: continue  # smaller 'signs' were windows, doors and shop goods
        m = lab == i
        if (m & people_d).sum() > 0.25 * a: continue
        if a > 0.03 * h * w: info["flags"].append(f"sign component {a}px too big, left alone"); continue
        inner = cv2.erode(m.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0
        if inner.sum() < 60: continue
        is_sign = (m & sign_only).sum() > 0.4 * a
        if not is_sign and not (hsv[..., 1][inner].mean() < 55 and hsv[..., 2][inner].mean() > 150): continue
        col = np.median(rgb[inner], axis=0).astype(np.uint8)
        cs, _ = cv2.findContours(m.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE); c = max(cs, key=cv2.contourArea)
        quad = cv2.boxPoints(cv2.minAreaRect(c)).round().astype(int).tolist()
        rgb[inner] = col; info["signs"].append({"quad": quad, "area": a, "face_rgb": [int(v) for v in col], "kind": "sign" if is_sign else "banner", "text": None})
    # 3 people and creatures
    n, lab, st, _ = cv2.connectedComponentsWithStats(z["people"].astype(np.uint8), 8); ppl = np.zeros((h, w), bool)
    for i in range(1, n):
        a = int(st[i, cv2.CC_STAT_AREA])
        if a < 25: continue
        if a > 0.012 * h * w: info["flags"].append(f"people component {a}px too big, left alone (probably a prop)"); continue
        ppl |= lab == i; info["people"] += 1
    m = dil(ppl, 6) | sig
    out = lama.fill(rgb, m) if m.any() else rgb
    # verify: any text left in the corners?
    left = corner_boxes(out)
    if left: info["flags"].append(f"corner text still found after fill: {[t for *_, t, _ in left]}")
    Image.fromarray(out).save(f"{od}/{nm}.png"); man[nm] = info
    if info["signs"]: json.dump({"source": nm, "size": [w, h], "signs": info["signs"]}, open(f"{od}/{nm}.signs.json", "w"), indent=1)
    json.dump(man, open(man_path, "w"), indent=1)
    print(nm, "sig", len(info["signatures"]), "signs", len(info["signs"]), "people", info["people"], info["flags"], flush=True)
