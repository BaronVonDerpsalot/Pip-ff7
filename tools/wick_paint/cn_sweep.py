#!/usr/bin/env python3
"""ControlNet strength/end sweep on one scene (THE-161, 2026-12-18), each painting also given the hires pass (stretch to 1920x1088, repaint at denoise 0.3, no ControlNet).
usage: POD_URL=https://<pod>-8188.proxy.runpod.net python3 cn_sweep.py <meta.json> <renders_dir> <out_dir> <scene> <seed>
Writes <out>/<scene>_s<seed>_<strength>_<end>.png and ..._hires.png. Same prompt, LoRAs and seed as paint_all.py; only the depth guide changes."""
import os, sys, io, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "segment", "bench"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
_a = sys.argv; sys.argv = [_a[0], "/tmp", "/tmp"]
import sweep_paint as sp
sys.argv = _a
import prompts
meta, rd, out, scene, seed = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], int(sys.argv[5]); os.makedirs(out, exist_ok=True)
text = prompts.build(json.load(open(meta))[scene])
LORAS = [("Ghibli-Art.safetensors", 0.6), ("ghibsky_v2.safetensors", 0.6)]
d = sp.upload(f"{rd}/{scene}/depth.png", f"cs_{scene}_depth.png")
CONFIGS = [(0.5, 0.6), (0.7, 0.4), (0.5, 0.4), (0.35, 0.5), (1.0, 0.3), (1.0, 0.2)]
for st, en in CONFIGS:
    tag = f"{st}_{en}"; p = f"{out}/{scene}_s{seed}_{tag}.png"
    if not os.path.exists(p):
        w = sp.wf(text, d, d, 0.0, LORAS, f"pip/cs/{tag}", seed); w["8"]["inputs"].update(strength=st, end_percent=en)
        Image.open(io.BytesIO(sp.run(w))).save(p)
    big = f"{out}/_{tag}_1920.png"; Image.open(p).convert("RGB").resize((1920, 1088), Image.LANCZOS).save(big); ua = sp.upload(big, f"cs_{tag}_1920.png")
    w = sp.wf(text, d, d, 0.0, LORAS, f"pip/cs/{tag}_h", seed)
    for k in ("6", "7", "8"): w.pop(k)
    w["10"]["inputs"].update(positive=["4", 0], negative=["5", 0], denoise=0.3)
    w["9"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["20", 0], "vae": ["1", 2]}}; w["20"] = {"class_type": "LoadImage", "inputs": {"image": ua}}
    Image.open(io.BytesIO(sp.run(w))).save(f"{out}/{scene}_s{seed}_{tag}_hires.png"); print(tag, "done", flush=True)
