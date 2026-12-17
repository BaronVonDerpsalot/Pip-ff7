import json, time, os, io, urllib.request, urllib.parse, uuid
import numpy as np
from PIL import Image
URL = os.environ['POD_URL']  # https://<podId>-8188.proxy.runpod.net
H = {"User-Agent": "pip-pilot"}
def call(path, data=None, ctype="application/json", timeout=120):
    r = urllib.request.Request(URL + path, data=data, headers={**H, "Content-Type": ctype}); return json.load(urllib.request.urlopen(r, timeout=timeout))
def upload(local, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(local, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    return call("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
def run(w, wait=300):
    pid = call("/prompt", json.dumps({"prompt": w}).encode())["prompt_id"]
    t0 = time.time()
    while time.time() - t0 < wait:
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{URL}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(2)
    st = h[pid]["status"]
    if st.get("status_str") == "error":
        raise SystemExit("ERR " + json.dumps([m for m in st["messages"] if m[0] == "execution_error"])[:900])
    out = []
    for o in h[pid]["outputs"].values():
        for im in o.get("images", []):
            q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
            out.append(Image.open(io.BytesIO(urllib.request.urlopen(urllib.request.Request(f"{URL}/view?{q}", headers=H), timeout=120).read())).convert("RGB"))
    return out
def depth_anything(local, tag):
    n = upload(local, tag + ".png")
    w = {"1": {"class_type": "LoadImage", "inputs": {"image": n}},
         "2": {"class_type": "DownloadAndLoadDepthAnythingV2Model", "inputs": {"model": "depth_anything_v2_vitl_fp16.safetensors", "precision": "auto"}},
         "3": {"class_type": "DepthAnything_V2", "inputs": {"da_model": ["2", 0], "images": ["1", 0]}},
         "4": {"class_type": "SaveImage", "inputs": {"images": ["3", 0], "filename_prefix": "pip/pilot/da_" + tag}}}
    return run(w)[0].convert("L")
