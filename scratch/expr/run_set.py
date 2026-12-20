#!/usr/bin/env python3
"""Expression test: neutral portrait -> 4 expressions via FLUX img2img (0.5, 0.6) and Kontext.
usage: run.py <podId> <outdir>   Output PNGs skip if present. Result: no analysis, contact sheet via sheet.py"""
import json, sys, time, urllib.request, urllib.parse, uuid, os
POD, OUT = sys.argv[1], sys.argv[2]
B = f"https://{POD}-8188.proxy.runpod.net"
H = {"User-Agent": "pip-expr"}
os.makedirs(OUT, exist_ok=True)

def req(path, data=None, ct="application/json", method=None):
    r = urllib.request.Request(B + path, data=data, headers={**H, "Content-Type": ct}, method=method)
    for i in range(5):
        try:
            return urllib.request.urlopen(r, timeout=60).read()
        except Exception as e:
            err = e; time.sleep(3)
    raise err

def run(graph, tag):
    fn = f"{OUT}/{tag}.png"
    if os.path.exists(fn) and os.path.getsize(fn) > 1000: return fn
    pid = json.loads(req("/prompt", json.dumps({"prompt": graph, "client_id": str(uuid.uuid4())}).encode()))["prompt_id"]
    while True:
        time.sleep(4)
        h = json.loads(req(f"/history/{pid}"))
        if pid in h and h[pid].get("outputs"): break
        if pid in h and h[pid]["status"].get("status_str") == "error": raise SystemExit(f"fail {tag}")
    for o in h[pid]["outputs"].values():
        for im in o.get("images", []):
            q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
            open(fn, "wb").write(req("/view?" + q))
            print("saved", fn, flush=True); return fn

def upload(fn, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(fn, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    req("/upload/image", body, f"multipart/form-data; boundary={b}")
    return name

import os as _o
CHAR = _o.environ.get("EXPR_CHAR") or ("a small fairy girl, translucent amber dragonfly wings, short messy honey-blonde hair, a soft amber glow at her chest, simple green leaf tunic, "
        "head and shoulders portrait, facing the camera, plain pure white background")
STYLE = "Ghibli Art, GHIBSKY style painting, modern Studio Ghibli animated-film character portrait, clean outlines, vibrant colours"
NEG_ZERO = None

def base(seed, text, w=832, h=1216, denoise=1.0, image=None):
    g = {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
         "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 0.6, "strength_clip": 0.6}},
         "3": {"class_type": "LoraLoader", "inputs": {"model": ["2", 0], "clip": ["2", 1], "lora_name": "ghibsky_v2.safetensors", "strength_model": 0.6, "strength_clip": 0.6}},
         "4": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": text}},
         "5": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["4", 0], "guidance": 3.5}},
         "6": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["4", 0]}},
         "8": {"class_type": "KSampler", "inputs": {"model": ["3", 0], "positive": ["5", 0], "negative": ["6", 0], "latent_image": ["7", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": denoise}},
         "9": {"class_type": "VAEDecode", "inputs": {"samples": ["8", 0], "vae": ["1", 2]}},
         "10": {"class_type": "SaveImage", "inputs": {"images": ["9", 0], "filename_prefix": "pip/expr/x"}}}
    if image:
        g["11"] = {"class_type": "LoadImage", "inputs": {"image": image}}
        g["7"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["11", 0], "vae": ["1", 2]}}
    else:
        g["7"] = {"class_type": "EmptySD3LatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}}
    return g

def kontext(seed, instr, image):
    return {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
            "2": {"class_type": "UNETLoader", "inputs": {"unet_name": "flux1-dev-kontext_fp8_scaled.safetensors", "weight_dtype": "default"}},
            "3": {"class_type": "LoadImage", "inputs": {"image": image}},
            "4": {"class_type": "FluxKontextImageScale", "inputs": {"image": ["3", 0]}},
            "5": {"class_type": "VAEEncode", "inputs": {"pixels": ["4", 0], "vae": ["1", 2]}},
            "6": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["1", 1], "text": instr}},
            "7": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["6", 0], "latent": ["5", 0]}},
            "8": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["7", 0], "guidance": 2.5}},
            "9": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["6", 0]}},
            "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["8", 0], "negative": ["9", 0], "latent_image": ["5", 0], "seed": seed, "steps": 20, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
            "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
            "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": "pip/expr/k"}}}

EXPR = {
 "happy": "a big joyful laughing smile with eyes crinkled shut",
 "sad": "a sad tearful look, downturned mouth, eyebrows raised in the middle",
 "angry": "an angry glare, furrowed brows, frowning mouth",
 "surprised": "a shocked surprised look, wide eyes, mouth open",
 "laughing": "laughing out loud, mouth wide open, eyes squeezed shut with joy",
 "excited": "thrilled and excited, sparkling wide eyes, big open grin",
 "soft_smile": "a gentle warm loving smile, relaxed eyes",
 "smug": "a smug smirk, one eyebrow raised, half-lidded eyes",
 "wink": "a playful wink with a cheeky grin",
 "determined": "fierce determination, set jaw, focused eyes, eyebrows lowered",
 "worried": "worried and anxious, eyebrows raised and pinched, small trembling frown",
 "scared": "terrified, huge wide eyes, mouth open in a scream",
 "crying": "crying hard, tears streaming, mouth wobbling open",
 "pained": "hurt and in pain, eyes squeezed shut, wincing, teeth gritted",
 "shouting": "shouting loudly, mouth wide open, furious eyebrows",
 "embarrassed": "embarrassed and blushing, shy look, small awkward smile, eyes looking away",
 "confused": "confused, one eyebrow raised, head tilted, mouth slightly open",
 "disgusted": "disgusted, nose wrinkled, mouth turned down, tongue slightly out",
 "sleepy": "very sleepy, drooping heavy eyelids, yawning",
 "deadpan": "deadpan unimpressed flat stare, mouth a flat line"}
nm = upload(sys.argv[3], "expr_neutral_set.png")
for k, ex in EXPR.items():
    run(kontext(7, f"Change the facial expression to {ex}. Keep the same character, colours, shape, pose, art style and plain white background exactly the same.", nm), f"set_{k}")
print("done")
