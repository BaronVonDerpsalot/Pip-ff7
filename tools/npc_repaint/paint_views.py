#!/usr/bin/env python3
"""Paint every side of an NPC on the RunPod ComfyUI pod (FLUX dev + Ghibli Art LoRA + Union Pro 2.0 depth and edges), for bake.py.
usage: paint_views.py <pod_url> <npc> <views_dir> <out_dir> [--seed N] [--denoise D] [--end E] [--strength S]
--denoise D (0.5 to 0.8) paints img2img from each side's own render instead of from nothing: pixel-aligned and true to the Meshy colours, so no Redux is used.
--end E is where the guides stop (default 0.8); --strength S overrides the character's guide strength.
The front (v0) is painted first; the other sides take its look through FLUX Redux so colours agree when baked together.
Skips PNGs that exist. NPC settings (guide strength from the user's picks, role caption) are in NPCS below."""
import json, sys, time, os, urllib.request, urllib.parse, uuid
url, npc, vd, out = sys.argv[1:5]; os.makedirs(out, exist_ok=True)
seed = int(sys.argv[sys.argv.index("--seed") + 1]) if "--seed" in sys.argv else 11
DEN = float(sys.argv[sys.argv.index("--denoise") + 1]) if "--denoise" in sys.argv else 1.0
END = float(sys.argv[sys.argv.index("--end") + 1]) if "--end" in sys.argv else 0.8
H = {"User-Agent": "pip-npc"}
SUFFIX = ("Ghibli Art, Studio Ghibli animated-film character painting, crisp and high definition, clean outlines, "
          "rich colours, soft daylight, full body, plain pale green background")
# The face caption comes from the character's role: animals friendly, mushrooms the villains (painting-from-blockout.md).
NPCS = {
 "fitchwell": (0.5, "a white ferret standing upright in a T-pose, wearing a black open jacket, black-tipped bushy tail, "
                    "scholarly and kind, gentle warm eyes, soft friendly smile"),
 "general": (0.5, "a stout armoured mushroom warrior general standing in a T-pose, broad brown-orange mushroom cap, "
                  "riveted steel plate armour with leather straps, gauntlets and greaves, grim face, heavy furrowed brows, "
                  "tight closed mouth, no teeth showing"),
 "foreman": (0.8, "a stout mushroom man foreman standing in a T-pose, pink mushroom cap with purple spots, "
                  "olive work waistcoat over a bare pot belly, scowling, cruel downturned mouth, heavy furrowed brows"),
}
BACK = "seen from behind, showing the back of the head and the back of the clothes, the face is hidden, no face, no eyes"
VIEWS = ["front view", "front three-quarter view from his left", "back three-quarter view from his left, " + BACK, "back view, " + BACK,
         "back three-quarter view from his right, " + BACK, "front three-quarter view from his right", "front view seen from above"]
def call(path, data=None, ctype="application/json"):
    return json.load(urllib.request.urlopen(urllib.request.Request(url + path, data=data, headers={**H, "Content-Type": ctype}), timeout=120))
def upload(local, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(local, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    return call("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
def wf(text, depth, edges, s, ref, prefix, src=None):
    w = {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
     "6": {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "flux-union-pro-2.safetensors"}},
     "7": {"class_type": "LoadImage", "inputs": {"image": depth}},
     "8": {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["4", 0], "negative": ["5", 0], "control_net": ["6", 0], "image": ["7", 0], "strength": s, "start_percent": 0.0, "end_percent": END, "vae": ["1", 2]}},
     "13": {"class_type": "LoadImage", "inputs": {"image": edges}},
     "14": {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["8", 0], "negative": ["8", 1], "control_net": ["6", 0], "image": ["13", 0], "strength": s, "start_percent": 0.0, "end_percent": END, "vae": ["1", 2]}},
     "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1024, "height": 1024, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["14", 0], "negative": ["14", 1], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}}}
    if src:
        w["30"] = {"class_type": "LoadImage", "inputs": {"image": src}}
        w["31"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["30", 0], "vae": ["1", 2]}}
        w["10"]["inputs"]["latent_image"] = ["31", 0]; w["10"]["inputs"]["denoise"] = DEN
    if ref:
        w["20"] = {"class_type": "CLIPVisionLoader", "inputs": {"clip_name": "sigclip_vision_patch14_384.safetensors"}}
        w["21"] = {"class_type": "StyleModelLoader", "inputs": {"style_model_name": "flux1-redux-dev.safetensors"}}
        w["22"] = {"class_type": "LoadImage", "inputs": {"image": ref}}
        w["23"] = {"class_type": "CLIPVisionEncode", "inputs": {"clip_vision": ["20", 0], "image": ["22", 0], "crop": "center"}}
        w["24"] = {"class_type": "StyleModelApply", "inputs": {"conditioning": ["4", 0], "style_model": ["21", 0], "clip_vision_output": ["23", 0], "strength": 0.6, "strength_type": "multiply"}}
        w["8"]["inputs"]["positive"] = ["24", 0]
    return w
s, desc = NPCS[npc]
if "--strength" in sys.argv: s = float(sys.argv[sys.argv.index("--strength") + 1])
n_views = len([f for f in os.listdir(vd) if f.endswith("_g_depth.png")])
ref = None
for i in range(n_views):
    dst = f"{out}/v{i}_paint.png"
    if DEN >= 1.0 and i > 0 and ref is None: ref = upload(f"{out}/v0_paint.png", f"{npc}_ref.png")
    if os.path.exists(dst): continue
    src = upload(f"{vd}/v{i}_color.png", f"{npc}_v{i}_src.png") if DEN < 1.0 else None
    d = upload(f"{vd}/v{i}_g_depth.png", f"{npc}_v{i}_depth.png"); e = upload(f"{vd}/v{i}_g_edges.png", f"{npc}_v{i}_edges.png")
    text = f"{desc}, {VIEWS[i]}. {SUFFIX}"
    t0 = time.time()
    pid = call("/prompt", json.dumps({"prompt": wf(text, d, e, s, ref if (i > 0 and DEN >= 1.0) else None, f"pip/npc/{npc}_v{i}", src)}).encode())["prompt_id"]
    while True:
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{url}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(3)
    st = h[pid]["status"]
    if st.get("status_str") == "error": print(npc, i, "ERROR", json.dumps(st)[:700], flush=True); sys.exit(1)
    im = [x for o in h[pid]["outputs"].values() for x in o.get("images", [])][0]
    q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
    open(dst, "wb").write(urllib.request.urlopen(urllib.request.Request(f"{url}/view?{q}", headers=H), timeout=120).read())
    print(npc, f"v{i}", "done %.0fs" % (time.time() - t0), flush=True)
