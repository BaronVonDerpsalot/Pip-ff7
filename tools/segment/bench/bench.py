#!/usr/bin/env python3
"""Compare ways of masking painted props on three Wickwater noon paintings.

Tools: sam3 text (full frame), sam3 text (tiled), Grounding DINO + SAM 2.1, OWLv2 + SAM 2.1,
SAM 2.1 automatic masks. Same noun list for every text tool, no per-scene tuning.
Scores each tool by how many hand-marked ground-truth objects (gt.json) get a mask whose
bounding box overlaps the object's box with IoU >= 0.5 (and >= 0.7).

  python3 bench.py <img_dir> <gt.json> <out_dir> [tools,comma,separated]
Model ids can be overridden with env vars SAM3, SAM2, GDINO, OWL (used for CPU smoke tests).
"""
import json, os, sys, time
import numpy as np
import torch
from PIL import Image, ImageDraw

IMG, GT, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
TOOLS = (sys.argv[4] if len(sys.argv) > 4 else "sam3,sam3_tiled,gdino_sam2,owl_sam2,sam2_amg").split(",")
SMALL = os.environ.get("SMOKE") == "1"
dev = "cuda" if torch.cuda.is_available() else "cpu"
dt = torch.float16 if dev == "cuda" else torch.float32
M_SAM3 = os.environ.get("SAM3", "jetjodh/sam3")  # ungated HF-format copy of facebook/sam3
M_SAM2 = os.environ.get("SAM2", "facebook/sam2.1-hiera-large")
M_GD = os.environ.get("GDINO", "IDEA-Research/grounding-dino-base")
M_OWL = os.environ.get("OWL", "google/owlv2-base-patch16-ensemble")
os.makedirs(OUT, exist_ok=True)

NOUNS = ["house", "building", "market stall", "crate", "wooden box", "barrel", "lamp post", "fence", "wall",
         "fountain", "statue", "tree", "bench", "planter", "stump", "signboard", "pillar", "rock", "bush"]
OK = {"house": ["house", "building"], "stall": ["market stall"], "wall": ["wall", "fence"],
      "crate": ["crate", "wooden box", "barrel"], "lamp": ["lamp post"], "statue": ["statue"],
      "fountain": ["fountain", "statue"], "tree": ["tree"], "mill": ["pillar", "building"],
      "planter": ["planter", "stump", "bush", "rock", "barrel"], "bench": ["bench"], "sign": ["signboard"],
      "fence": ["fence", "wall"], "stump": ["stump", "planter", "barrel"]}
gt = json.load(open(GT))
scenes = sorted(gt)
imgs = {s: Image.open(os.path.join(IMG, s + ".webp")).convert("RGB") for s in scenes}
if SMALL:
    scenes = scenes[:1]; NOUNS = NOUNS[:4]


def bbox(m):
    ys, xs = np.where(m)
    if len(ys) == 0: return None
    return [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]


def iou(a, b):
    ix = max(0, min(a[2], b[2]) - max(a[0], b[0])); iy = max(0, min(a[3], b[3]) - max(a[1], b[1]))
    i = ix * iy
    u = (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - i
    return i / u if u > 0 else 0.0


def mk(noun, score, mask):
    m = np.asarray(mask).astype(bool)
    b = bbox(m)
    return None if b is None or m.sum() < 30 else dict(noun=noun, score=float(score), mask=m, box=b)


def tl(f):
    t = time.time(); r = f(); return r, round(time.time() - t, 1)

# ---------------------------------------------------------------- SAM 3
def run_sam3(models):
    from transformers import Sam3Model, Sam3Processor
    proc = Sam3Processor.from_pretrained(M_SAM3)
    model = Sam3Model.from_pretrained(M_SAM3, torch_dtype=dt).to(dev).eval()
    def one(img, noun, thr=0.25):
        inp = proc(images=img, text=noun, return_tensors="pt").to(dev)
        if dev == "cuda": inp["pixel_values"] = inp["pixel_values"].to(dt)
        with torch.no_grad(): out = model(**inp)
        r = proc.post_process_instance_segmentation(out, threshold=thr, mask_threshold=0.5,
                                                    target_sizes=inp.get("original_sizes").tolist())[0]
        return r["masks"].cpu().numpy(), r["scores"].float().cpu().numpy()
    return one

def sam3_full(one, img):
    res = []
    for n in NOUNS:
        ms, sc = one(img, n)
        res += [x for x in (mk(n, s, m) for m, s in zip(ms, sc)) if x]
    return res

def sam3_tiled(one, img):
    W, H = img.size
    tiles = [(0, 0, W, H)]
    tw, th = int(W * 0.6), int(H * 0.6)
    for x0 in (0, W - tw):
        for y0 in (0, H - th): tiles.append((x0, y0, x0 + tw, y0 + th))
    res = []
    for (x0, y0, x1, y1) in tiles:
        crop = img.crop((x0, y0, x1, y1))
        for n in NOUNS:
            ms, sc = one(crop, n)
            for m, s in zip(ms, sc):
                full = np.zeros((H, W), bool); full[y0:y1, x0:x1] = np.asarray(m).astype(bool)
                x = mk(n, s, full)
                if x: res.append(x)
    return res

# ---------------------------------------------------------------- SAM 2.1 from boxes
_sam2 = {}
def sam2_boxes(img, boxes):
    from transformers import Sam2Model, Sam2Processor
    if not _sam2:
        _sam2["p"] = Sam2Processor.from_pretrained(M_SAM2); _sam2["m"] = Sam2Model.from_pretrained(M_SAM2).to(dev).eval()
    p, m = _sam2["p"], _sam2["m"]
    out = []
    for i in range(0, len(boxes), 16):
        chunk = [list(map(float, b)) for b in boxes[i:i + 16]]
        inp = p(images=img, input_boxes=[chunk], return_tensors="pt").to(dev)
        with torch.no_grad(): o = m(**inp, multimask_output=False)
        ms = p.post_process_masks(o.pred_masks.cpu(), inp["original_sizes"])[0]
        ms = ms.numpy().reshape(len(chunk), -1, *ms.shape[-2:])[:, 0]
        out += list(ms > 0 if ms.dtype != bool else ms)
    return out

def run_gdino():
    from transformers import AutoProcessor, AutoModelForZeroShotObjectDetection
    p = AutoProcessor.from_pretrained(M_GD); m = AutoModelForZeroShotObjectDetection.from_pretrained(M_GD).to(dev).eval()
    def f(img):
        res = []
        for i in range(0, len(NOUNS), 6):  # a few nouns per prompt: the text encoder has a token limit
            names = NOUNS[i:i + 6]
            inp = p(images=img, text=". ".join(names) + ".", return_tensors="pt").to(dev)
            with torch.no_grad(): o = m(**inp)
            r = p.post_process_grounded_object_detection(o, inp.input_ids, threshold=0.25, text_threshold=0.2,
                                                         target_sizes=[img.size[::-1]])[0]
            labs = r.get("text_labels", r.get("labels"))
            for b, s, l in zip(r["boxes"].cpu().numpy(), r["scores"].cpu().numpy(), labs):
                noun = next((n for n in sorted(names, key=len, reverse=True) if n in str(l)), str(l))
                res.append((noun, float(s), b.tolist()))
        return res
    return f

def run_owl():
    from transformers import Owlv2Processor, Owlv2ForObjectDetection
    p = Owlv2Processor.from_pretrained(M_OWL); m = Owlv2ForObjectDetection.from_pretrained(M_OWL).to(dev).eval()
    def f(img):
        inp = p(text=[NOUNS], images=img, return_tensors="pt").to(dev)
        with torch.no_grad(): o = m(**inp)
        W, H = img.size; S = max(W, H)  # OWLv2 pads to a square
        r = p.post_process_grounded_object_detection(o, threshold=0.15, target_sizes=[(S, S)], text_labels=[NOUNS])[0]
        res = [(str(l), float(s), b.tolist()) for b, s, l in zip(r["boxes"].cpu().numpy(), r["scores"].cpu().numpy(), r["text_labels"])]
        # greedy NMS per noun
        res.sort(key=lambda x: -x[1]); keep = []
        for x in res:
            if all(not (k[0] == x[0] and iou(k[2], x[2]) > 0.6) for k in keep): keep.append(x)
        return keep[:60]
    return f

def via_sam2(dets, img):
    dets = [d for d in dets if d[2][2] - d[2][0] > 4 and d[2][3] - d[2][1] > 4]
    if not dets: return []
    ms = sam2_boxes(img, [d[2] for d in dets])
    return [x for x in (mk(d[0], d[1], m) for d, m in zip(dets, ms)) if x]

def run_amg():
    from transformers import pipeline
    gen = pipeline("mask-generation", model=M_SAM2, device=0 if dev == "cuda" else -1)
    def f(img):
        o = gen(img, points_per_batch=64, points_per_crop=8 if SMALL else 32, pred_iou_thresh=0.8,
                stability_score_thresh=0.85, crops_nms_thresh=0.7)
        return [x for x in (mk("any", s, m) for m, s in zip(o["masks"], o.get("scores", [1.0] * len(o["masks"])))) if x]
    return f

# ---------------------------------------------------------------- scoring + sheets
def score(masks, scene):
    rows = []
    for kind, name, box in gt[scene]:
        best = (0.0, None); best_ok = (0.0, None)
        for k in masks:
            v = iou(k["box"], box)
            if v > best[0]: best = (v, k)
            if k["noun"] in OK.get(kind, []) and v > best_ok[0]: best_ok = (v, k)
        rows.append(dict(kind=kind, box=box, iou_any=round(best[0], 2), noun_any=best[1]["noun"] if best[1] else None,
                         score_any=round(best[1]["score"], 2) if best[1] else None,
                         iou_label=round(best_ok[0], 2), noun_label=best_ok[1]["noun"] if best_ok[1] else None,
                         _m=best[1]))
    return rows

COL = [(255, 80, 80), (80, 220, 80), (80, 160, 255), (255, 200, 40), (220, 90, 255), (60, 230, 230)]
def panel(scene, tool, rows, nmasks, w=600):
    img = imgs[scene].copy(); ov = np.asarray(img).astype(float)
    for i, r in enumerate(rows):
        if r["_m"] is not None and r["iou_any"] >= 0.5:
            c = np.array(COL[i % len(COL)]); m = r["_m"]["mask"]; ov[m] = ov[m] * 0.45 + c * 0.55
    im = Image.fromarray(ov.astype("uint8")); d = ImageDraw.Draw(im)
    for r in rows:
        ok = r["_m"] is not None and r["iou_any"] >= 0.5
        d.rectangle(r["box"], outline=(255, 255, 255) if ok else (255, 0, 0), width=2 if ok else 4)
    f = sum(1 for r in rows if r["iou_any"] >= 0.5)
    im = im.resize((w, int(w * im.size[1] / im.size[0])))
    d = ImageDraw.Draw(im); d.rectangle([0, 0, w, 16], fill=(0, 0, 0))
    d.text((4, 2), f"{tool}: {f}/{len(rows)} found, {nmasks} masks", fill=(255, 255, 255))
    return im

results = {}; panels = {s: [] for s in scenes}; timing = {}
def record(tool, per_scene_masks, secs):
    tot = dict(found50=0, found70=0, label50=0, n=0, masks=0)
    results[tool] = {}
    for s in scenes:
        ms = per_scene_masks[s]; rows = score(ms, s)
        for r in rows:
            tot["n"] += 1; tot["found50"] += r["iou_any"] >= 0.5; tot["found70"] += r["iou_any"] >= 0.7
            tot["label50"] += r["iou_label"] >= 0.5
        tot["masks"] += len(ms)
        results[tool][s] = dict(masks=len(ms), rows=[{k: v for k, v in r.items() if k != "_m"} for r in rows])
        panels[s].append(panel(s, tool, rows, len(ms)))
    results[tool]["total"] = dict(tot, seconds=secs)
    print(tool, tot, secs, flush=True)
    json.dump(results, open(os.path.join(OUT, "results.json"), "w"), indent=1)

def thr(ms, t): return [m for m in ms if m["score"] >= t]

if "sam3" in TOOLS or "sam3_tiled" in TOOLS:
    one = run_sam3(None)
    if "sam3" in TOOLS:
        t = time.time(); raw = {s: sam3_full(one, imgs[s]) for s in scenes}; secs = round(time.time() - t, 1)
        record("sam3_text_thr0.5", {s: thr(raw[s], 0.5) for s in scenes}, secs)
        record("sam3_text_thr0.25", raw, secs)
    if "sam3_tiled" in TOOLS:
        t = time.time(); raw = {s: sam3_tiled(one, imgs[s]) for s in scenes}; secs = round(time.time() - t, 1)
        record("sam3_tiled_thr0.5", {s: thr(raw[s], 0.5) for s in scenes}, secs)
        record("sam3_tiled_thr0.25", raw, secs)
    del one; torch.cuda.empty_cache() if dev == "cuda" else None
if "gdino_sam2" in TOOLS:
    f = run_gdino(); t = time.time()
    record("gdino_sam2", {s: via_sam2(f(imgs[s]), imgs[s]) for s in scenes}, round(time.time() - t, 1))
if "owl_sam2" in TOOLS:
    f = run_owl(); t = time.time()
    record("owlv2_sam2", {s: via_sam2(f(imgs[s]), imgs[s]) for s in scenes}, round(time.time() - t, 1))
if "sam2_amg" in TOOLS:
    f = run_amg(); t = time.time()
    record("sam2_amg", {s: f(imgs[s]) for s in scenes}, round(time.time() - t, 1))

for s in scenes:
    ps = panels[s]; cols = 2; rws = (len(ps) + 1) // 2
    pw, ph = ps[0].size; sheet = Image.new("RGB", (pw * cols, ph * rws))
    for i, p in enumerate(ps): sheet.paste(p, ((i % cols) * pw, (i // cols) * ph))
    sheet.save(os.path.join(OUT, f"sheet_{s}.png"))
# masks of the best tool per GT go to disk? (kept small: results.json + sheets only)
print("done")
