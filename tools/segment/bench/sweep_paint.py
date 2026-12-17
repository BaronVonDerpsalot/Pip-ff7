"""Seed and LoRA-strength sweep on the three extended 25 cm blockouts (job 3 of the segmentation hand-over, 2026-12-17).
usage: POD_URL=https://<id>-8188.proxy.runpod.net python3 sweep_paint.py <renders_dir> <out_dir>
renders_dir holds <scene>_r25/<scene>_r25/{depth,edges}.png (render.gd + edges.py; willow from mk_willow.py, the others mk_ext3.py).
Depth-only 0.7 ending at 0.6. Configs: art = Ghibli-Art 1.0; sNN = Ghibli-Art NN/100 plus Ghibsky NN/100. Skips finished PNGs."""
import json, os, sys, time, uuid, urllib.request, urllib.parse
URL = os.environ["POD_URL"]; RD, OUT = sys.argv[1:3]
os.makedirs(OUT, exist_ok=True)
H = {"User-Agent": "pip-willow"}
def call(path, data=None, ctype="application/json", timeout=120):
    return json.load(urllib.request.urlopen(urllib.request.Request(URL + path, data=data, headers={**H, "Content-Type": ctype}), timeout=timeout))
def upload(local, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(local, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    return call("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
WILLOW = ("High-angle wide shot looking down from above, three-quarter overhead view: a huge old weeping willow tree with a thick gnarled trunk, "
          "an uneven lumpy crown and long hanging fronds that sweep down to the grass, standing at the edge of a wide open lawn, wooden benches in its shade, "
          "round green bushes and grey rocks on the lawn, a paved stone path across the lawn that runs out of the picture, open meadow all around. ")
SCENE = {"market_square": "High-angle wide shot looking down from above, three-quarter overhead view: a busy square ringed by curtained market stalls round a small fountain, paved roads leading off between the stalls like spokes of a wheel, timber houses with red tiled roofs, wooden barrels and crates, lamp posts, the roads run out of the picture. ",
         "old_willow": WILLOW,
         "toads_gate": "Close shot at slightly raised eye level, looking straight ahead: a firmly shut garden gate fills the frame between two tall timber cottages with red tiled roofs and a low hedge, a hand-painted wooden sign hung crooked on it, wooden fences, bushes, a paved stone path leading to the gate that runs out of the picture. "}
TAIL = "modern Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours, bright daylight, midday sun high overhead, clear blue sky, soft short shadows"
def lora(cfg):
    if cfg == "art": return "Ghibli Art, ", [("Ghibli-Art.safetensors", 1.0)]
    k = int(cfg[1:]) / 100
    return "Ghibli Art, GHIBSKY style painting, ", [("Ghibli-Art.safetensors", k), ("ghibsky_v2.safetensors", k)]
def wf(text, depth, edges, es, loras, prefix, seed):
    w = {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}}}
    m, c = ["1", 0], ["1", 1]
    for i, (f, st) in enumerate(loras):
        nid = f"2_{i}"
        w[nid] = {"class_type": "LoraLoader", "inputs": {"model": m, "clip": c, "lora_name": f, "strength_model": st, "strength_clip": st}}
        m, c = [nid, 0], [nid, 1]
    w.update({"3": {"class_type": "CLIPTextEncode", "inputs": {"clip": c, "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": c, "text": ""}},
     "6": {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "flux-union-pro-2.safetensors"}},
     "7": {"class_type": "LoadImage", "inputs": {"image": depth}},
     "8": {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["4", 0], "negative": ["5", 0], "control_net": ["6", 0], "image": ["7", 0], "strength": 0.7, "start_percent": 0.0, "end_percent": 0.6, "vae": ["1", 2]}}})
    last = "8"
    if es > 0:
        w["13"] = {"class_type": "LoadImage", "inputs": {"image": edges}}
        w["14"] = {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["8", 0], "negative": ["8", 1], "control_net": ["6", 0], "image": ["13", 0], "strength": es, "start_percent": 0.0, "end_percent": 0.6, "vae": ["1", 2]}}
        last = "14"
    w.update({"9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1344, "height": 768, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": m, "positive": [last, 0], "negative": [last, 1], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}}})
    return w
def run(w, wait=400):
    pid = call("/prompt", json.dumps({"prompt": w}).encode())["prompt_id"]; t0 = time.time()
    while time.time() - t0 < wait:
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{URL}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(2)
    st = h[pid]["status"]
    if st.get("status_str") == "error": raise SystemExit("ERR " + json.dumps([m for m in st["messages"] if m[0] == "execution_error"])[:900])
    im = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
    q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
    return urllib.request.urlopen(urllib.request.Request(f"{URL}/view?{q}", headers=H), timeout=120).read()
if __name__ == "__main__":
    up = {}
    # core first (art and stack 0.6 on three seeds), then the strength sweep on two seeds
    JOBS = [(sd, c) for sd in (101, 202, 303) for c in ("s60", "art")] + [(sd, c) for sd in (101, 202) for c in ("s45", "s80")]
    DONE = {("old_willow", 101, "s60"), ("old_willow", 101, "art")}   # painted by willow_paint.py (d25_stack / d25_art)
    for seed, cfg in JOBS:
        for sc, prompt in SCENE.items():
            if (sc, seed, cfg) in DONE: continue
            tag = f"{sc}_r25"; d = f"{RD}/{tag}/{tag}" if sc != "old_willow" else f"{RD}/old_willow_r25/willow_r25"
            name = f"{sc}_{cfg}_s{seed}"; dst = f"{OUT}/{name}.png"
            if os.path.exists(dst): continue
            if tag not in up: up[tag] = (upload(f"{d}/depth.png", f"sw_{tag}_depth.png"), upload(f"{d}/edges.png", f"sw_{tag}_edges.png"))
            trig, loras = lora(cfg); t0 = time.time()
            open(dst, "wb").write(run(wf(trig + prompt + TAIL, up[tag][0], up[tag][1], 0.0, loras, f"pip/sweep/{name}", seed)))
            print(name, "%.0fs" % (time.time() - t0), flush=True)
