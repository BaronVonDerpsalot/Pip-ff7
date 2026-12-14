#!/usr/bin/env python3
"""Count things in paintings with SAM 3 (TBG nodes on the pod) and compare with where the blockout put them.
usage: sam_count.py pod_url specs.json cams.json paint_dir "<text prompt>" role [view ...]
  e.g. sam_count.py $U /tmp/sv3/specs.json /tmp/sv3/cams.json /tmp/sv3/p "market stall" stall
For each view: runs SAM 3 (confidence 0.3, min_size 1, as pod_occlusion.py) on paint_dir/<view>.png, labels the mask's pieces,
projects every blockout <role> through the view's camera (count_stalls.proj) and reports pieces, expected, hits, misses.
Also importable: count(url, png_path, prompt) -> (mask ndarray bool)."""
import json, sys, os, time, urllib.request, urllib.parse, uuid, io
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
H = {"User-Agent": "pip-sam"}
def call(url, path, data=None, ctype="application/json", timeout=120):
    r = urllib.request.Request(url + path, data=data, headers={**H, "Content-Type": ctype}); return json.load(urllib.request.urlopen(r, timeout=timeout))
def upload(url, local, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(local, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    return call(url, "/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
def mask(url, png, prompt, tag="x"):
    img = upload(url, png, f"samc_{tag}.png")
    w = {"1": {"class_type": "LoadImage", "inputs": {"image": img}},
         "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
         "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "confidence_threshold": 0.3, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0, "text_prompt": prompt}},
         "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
         "5": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": f"pip/samcount/{tag}"}}}
    pid = call(url, "/prompt", json.dumps({"prompt": w}).encode())["prompt_id"]
    for _ in range(200):
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{url}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(2)
    st = h[pid]["status"]
    if st.get("status_str") == "error":
        raise SystemExit("SAM error: " + json.dumps([m for m in st["messages"] if m[0] == "execution_error"])[:600])
    im = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
    q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
    raw = urllib.request.urlopen(urllib.request.Request(f"{url}/view?{q}", headers=H), timeout=120).read()
    return np.asarray(Image.open(io.BytesIO(raw)).convert("L")) > 127
if __name__ == "__main__":
    from scipy.ndimage import label
    from count_stalls import proj
    url, specs, cams, pd, prompt, role, *views = sys.argv[1:]
    specs = {s["id"]: s for s in json.load(open(specs))["specs"]}; cams = json.load(open(cams))
    for v in views or sorted(specs):
        m = mask(url, f"{pd}/{v}.png", prompt, v); lab, n = label(m)
        sizes = [int((lab == i).sum()) for i in range(1, n + 1)]; keep = [i + 1 for i, s in enumerate(sizes) if s > 400]
        pts = []
        for b in [b for b in specs[v]["boxes"] if b["role"] == role]:
            x, y, z = proj(cams[v], [b["x"], 1.2, b["z"]]); pts.append((x, y, z))
        hits = 0
        for x, y, z in pts:
            r = int(max(30, 2400 / z)); x0, x1, y0, y1 = int(max(0, x - r)), int(min(1344, x + r)), int(max(0, y - r)), int(min(768, y + r))
            hits += bool(m[y0:y1, x0:x1].sum() > 150)
        print(f"{v}: SAM pieces (>400 px) {len(keep)} (all {n}) | blockout {role}s {len(pts)} | projected spots with SAM mask {hits}/{len(pts)}", flush=True)
        Image.fromarray((m * 255).astype(np.uint8)).save(f"{pd}/{v}_sam_mask.png")
