#!/usr/bin/env python3
"""How far does a painting's depth drift from the blockout's? Depth Anything V2 Large on the pod, compared with the blockout depth.png.
usage: depth_drift.py pod_url out.json  <scene>=<render_dir>/<scene> ... -- painting.png ...   (scene id is found in the painting's file name)
Prints per painting: Pearson r and mean abs difference of the two depth maps after each is scaled to 0..1 (sky = blockout depth 0 is left out). Numbers only."""
import json, sys, os, re, time, urllib.request, urllib.parse, uuid
import numpy as np
from PIL import Image
url, outj = sys.argv[1:3]; rest = sys.argv[3:]; i = rest.index("--"); dirs = dict(a.split("=") for a in rest[:i]); files = rest[i + 1:]
H = {"User-Agent": "pip-drift"}
def call(path, data=None, ctype="application/json"):
    return json.load(urllib.request.urlopen(urllib.request.Request(url + path, data=data, headers={**H, "Content-Type": ctype}), timeout=120))
def upload(local, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(local, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    return call("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
res = {}
for f in files:
    key = os.path.basename(f)[:-4]
    sc = next((s for s in sorted(dirs, key=len, reverse=True) if re.search(r"(^|_)" + re.escape(s) + r"(_|$)", key)), None)
    if not sc: continue
    nm = upload(f, "dd_" + key + ".png")
    w = {"1": {"class_type": "DownloadAndLoadDepthAnythingV2Model", "inputs": {"model": "depth_anything_v2_vitl_fp16.safetensors"}},
         "2": {"class_type": "LoadImage", "inputs": {"image": nm}}, "3": {"class_type": "DepthAnything_V2", "inputs": {"da_model": ["1", 0], "images": ["2", 0]}},
         "4": {"class_type": "SaveImage", "inputs": {"images": ["3", 0], "filename_prefix": "pip/drift/" + key}}}
    pid = call("/prompt", json.dumps({"prompt": w}).encode())["prompt_id"]
    while True:
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{url}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(2)
    im = [x for o in h[pid]["outputs"].values() for x in o.get("images", [])][0]
    q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
    open("/tmp/_dd.png", "wb").write(urllib.request.urlopen(urllib.request.Request(f"{url}/view?{q}", headers=H), timeout=120).read())
    a = np.asarray(Image.open("/tmp/_dd.png").convert("L").resize((336, 192)), float)
    b = np.asarray(Image.open(f"{dirs[sc]}/depth.png").convert("L").resize((336, 192)), float)
    m = b > 3
    n = lambda x: (x - x[m].min()) / max(x[m].max() - x[m].min(), 1)
    r = float(np.corrcoef(a[m], b[m])[0, 1]); mad = float(np.abs(n(a) - n(b))[m].mean())
    res[key] = dict(scene=sc, r=round(r, 3), mad=round(mad, 3)); print(key, res[key], flush=True)
json.dump(res, open(outj, "w"), indent=1)
