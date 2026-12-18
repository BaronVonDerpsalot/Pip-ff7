#!/usr/bin/env python3
"""Two-pass paint trial (THE-161, the user's idea): pass 1 paints the floor from a depth render with the standing objects left out; pass 2 inpaints
only the objects, inside a mask made from the difference between the full blockout depth and the floor depth, guided by the full depth.
usage: POD_URL=... inpaint_trial.py meta.json renders_dir floor_renders_dir out_dir seed slug [slug ...] [--denoise 1.0] [--guide 0.6]
writes <out>/<slug>_floor.png, _mask.png, _objects.png (raw pass 2) and _final.png (pass 2 pasted over the floor through the soft mask)."""
import sys, os, json, copy, io
import numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "segment", "bench"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_a = sys.argv; sys.argv = [_a[0], "/tmp", "/tmp"]
import sweep_paint as sp
sys.argv = _a
import prompts
def arg(f, d): return type(d)(sys.argv[sys.argv.index(f) + 1]) if f in sys.argv else d
meta_f, rd, fd, od, seed = sys.argv[1:6]; seed = int(seed)
slugs = [s for s in sys.argv[6:] if not s.startswith("--") and not s.replace(".", "").isdigit()]
DEN, GUIDE = arg("--denoise", 1.0), arg("--guide", 0.6)
M = json.load(open(meta_f)); os.makedirs(od, exist_ok=True)
LORAS = [("Ghibli-Art.safetensors", 0.6), ("ghibsky_v2.safetensors", 0.6)]
def png(b): return Image.open(io.BytesIO(b)).convert("RGB")
for s in slugs:
    full = np.asarray(Image.open(f"{rd}/{s}/depth.png").convert("L")).astype(int); flo = np.asarray(Image.open(f"{fd}/{s}/depth.png").convert("L")).astype(int)
    obj = (np.abs(full - flo) > 4).astype(np.uint8)
    obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    grown = cv2.dilate(obj, np.ones((15, 15), np.uint8)); alpha = cv2.GaussianBlur(grown.astype(np.float32), (0, 0), 6)
    Image.fromarray((grown * 255).astype(np.uint8)).save(f"{od}/{s}_mask.png")
    m2 = copy.deepcopy(M[s]); m2["roles"] = {k: v for k, v in m2["roles"].items() if k in ("path",)}; m2["artPrompt"] = ""
    floor_prompt = prompts.build(m2).replace("; ;", ";") + ", empty open ground, no buildings, no objects"
    d_floor = sp.upload(f"{fd}/{s}/depth.png", f"it_{s}_floor_depth.png")
    floor = png(sp.run(sp.wf(floor_prompt, d_floor, d_floor, 0.0, LORAS, f"pip/wickit/{s}_floor", seed))); floor.save(f"{od}/{s}_floor.png")
    d_full = sp.upload(f"{rd}/{s}/depth.png", f"it_{s}_full_depth.png"); fl_up = sp.upload(f"{od}/{s}_floor.png", f"it_{s}_floorimg.png"); mk_up = sp.upload(f"{od}/{s}_mask.png", f"it_{s}_mask.png")
    w = sp.wf(prompts.build(M[s]), d_full, d_full, 0.0, LORAS, f"pip/wickit/{s}_objects", seed)
    w["8"]["inputs"]["strength"] = GUIDE
    w["20"] = {"class_type": "LoadImage", "inputs": {"image": fl_up}}
    w["21"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["20", 0], "vae": ["1", 2]}}
    w["22"] = {"class_type": "LoadImageMask", "inputs": {"image": mk_up, "channel": "red"}}
    w["23"] = {"class_type": "SetLatentNoiseMask", "inputs": {"samples": ["21", 0], "mask": ["22", 0]}}
    w["10"]["inputs"]["latent_image"] = ["23", 0]; w["10"]["inputs"]["denoise"] = DEN
    del w["9"]
    ob = png(sp.run(w)); ob.save(f"{od}/{s}_objects.png")
    a3 = alpha[..., None]; fin = np.asarray(floor).astype(np.float32) * (1 - a3) + np.asarray(ob).astype(np.float32) * a3
    Image.fromarray(np.clip(fin, 0, 255).astype(np.uint8)).save(f"{od}/{s}_final.png"); print(s, "done", flush=True)
