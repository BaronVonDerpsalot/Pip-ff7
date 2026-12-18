#!/usr/bin/env python3
"""On the pod: SAM 3 text-prompt masks for the things a painting must not carry (people, creatures, signs).
usage: POD_URL=https://<pod>-8188.proxy.runpod.net pod_detect.py paintings_dir out_dir [name ...]
Writes <out_dir>/<name>.sam.npz with one boolean 1344x768 mask per class ('people', 'signs'), the union of that class's prompts.
Skips finished files. Reuses tools/blockout/paint_test/podlib.py (upload, run)."""
import sys, os, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "blockout", "paint_test"))
from podlib import upload, call, H, URL
import io, json, time, urllib.request, urllib.parse
from PIL import Image

def run_named(w, wait=600):
    """Like podlib.run but returns {filename: image}. Mapping masks to prompts by filename matters: when a prompt finds nothing its image can be missing, which shifted a positional list and swapped the people and sign masks (2026-12-18)."""
    pid = call("/prompt", json.dumps({"prompt": w}).encode())["prompt_id"]; t0 = time.time()
    while time.time() - t0 < wait:
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{URL}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(2)
    st = h[pid]["status"]
    if st.get("status_str") == "error": raise SystemExit("ERR " + json.dumps([m for m in st["messages"] if m[0] == "execution_error"])[:900])
    out = {}
    for o in h[pid]["outputs"].values():
        for im in o.get("images", []):
            q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
            out[im["filename"]] = Image.open(io.BytesIO(urllib.request.urlopen(urllib.request.Request(f"{URL}/view?{q}", headers=H), timeout=120).read())).convert("L")
    return out
CLASSES = {
    "people": ["person", "animal"],
    "signs": ["sign"],
}
# CLASSES_JSON='{"sign": ["sign"]}' and SUFFIX=.sign re-run one class into <name>.sign.npz without touching the first pass
import json
CLASSES = json.loads(os.environ["CLASSES_JSON"]) if os.environ.get("CLASSES_JSON") else CLASSES
SUFFIX = os.environ.get("SUFFIX", ".sam")
pd, od = sys.argv[1], sys.argv[2]; os.makedirs(od, exist_ok=True)
names = sys.argv[3:] or sorted(f[:-4] for f in os.listdir(pd) if f.endswith(".png"))
def sam_all(n, prompts, tag):
    stamp = str(int(time.time()))  # fresh SaveImage inputs every run, so ComfyUI never skips a save as cached
    """One graph per painting: one loader, one segmentation node per prompt. Returns {prompt: mask}."""
    w = {"1": {"class_type": "LoadImage", "inputs": {"image": n}},
         "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}}}
    for i, p in enumerate(prompts):
        a, b, c = str(10 + i * 3), str(11 + i * 3), str(12 + i * 3)
        w[a] = {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "text_prompt": p, "confidence_threshold": 0.35, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0}}
        w[b] = {"class_type": "MaskToImage", "inputs": {"mask": [a, 5]}}
        w[c] = {"class_type": "SaveImage", "inputs": {"images": [b, 0], "filename_prefix": f"pip/strip/{tag}_{stamp}_{i}"}}
    ims = run_named(w); res = []
    for i in range(len(prompts)):
        hit = [v for k, v in ims.items() if k.startswith(f"{tag}_{stamp}_{i}_")]
        res.append(np.asarray(hit[0]) > 127 if hit else np.zeros((768, 1344), bool))
    return res
for nm in names:
    dst = f"{od}/{nm}{SUFFIX}.npz"
    if os.path.exists(dst): continue
    n = upload(os.path.join(pd, nm + ".png"), "strip_" + nm + ".png"); out = {}
    allp = [p for ps in CLASSES.values() for p in ps]; ms = sam_all(n, allp, nm); k = 0
    for cls, prompts in CLASSES.items():
        m = np.zeros((768, 1344), bool)
        for p in prompts:
            if k < len(ms) and ms[k].shape == m.shape: m |= ms[k]
            k += 1
        out[cls] = m
    np.savez_compressed(dst, **out); print(nm, {k: int(v.sum()) for k, v in out.items()}, flush=True)