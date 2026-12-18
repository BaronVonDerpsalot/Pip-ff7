#!/usr/bin/env python3
"""Repaint scenes with the 2026-12-18 recipe (THE-161): Ghibli-Art 0.6 + Ghibsky 0.6, depth ControlNet 0.7 ending 0.4 at 1344x768, then the hires pass
(stretch to 1920x1088, repaint at denoise 0.3, no ControlNet). See painting-from-blockout.md, quality test and sweep.
usage: POD_URL=https://<pod>-8188.proxy.runpod.net python3 repaint_hires.py <meta.json> <renders_dir> <out_dir> <seed> <slug> [slug ...] [--end 0.4] [--strength 0.7]
Writes <out>/<slug>_s<seed>.png  (1344x768, the hires result shrunk: what check.py, SAM and depth read) and <out>/hires/<slug>_s<seed>.png (1920x1088: the game background)."""
import os, sys, io, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "segment", "bench"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
_a = sys.argv; sys.argv = [_a[0], "/tmp", "/tmp"]
import sweep_paint as sp
sys.argv = _a
import prompts
def arg(f, d): return float(sys.argv[sys.argv.index(f) + 1]) if f in sys.argv else d
END, ST = arg("--end", 0.4), arg("--strength", 0.7)
args = [x for i, x in enumerate(sys.argv[1:], 1) if not x.startswith("--") and sys.argv[i - 1] not in ("--end", "--strength")]
meta, rd, out, seed, slugs = args[0], args[1], args[2], int(args[3]), args[4:]
os.makedirs(out + "/hires", exist_ok=True); M = json.load(open(meta))
LORAS = [("Ghibli-Art.safetensors", 0.6), ("ghibsky_v2.safetensors", 0.6)]
for s in slugs:
    dst = f"{out}/{s}_s{seed}.png"
    if os.path.exists(dst) and os.path.exists(f"{out}/hires/{s}_s{seed}.png"): continue
    text = prompts.build(M[s]); d = sp.upload(f"{rd}/{s}/depth.png", f"rh_{s}_depth.png")
    w = sp.wf(text, d, d, 0.0, LORAS, f"pip/rh/{s}", seed); w["8"]["inputs"].update(strength=ST, end_percent=END)
    base = Image.open(io.BytesIO(sp.run(w))).convert("RGB")
    big = f"{out}/_{s}_1920.png"; base.resize((1920, 1088), Image.LANCZOS).save(big); ua = sp.upload(big, f"rh_{s}_1920.png"); os.remove(big)
    w = sp.wf(text, d, d, 0.0, LORAS, f"pip/rh/{s}_h", seed)
    for k in ("6", "7", "8"): w.pop(k)
    w["10"]["inputs"].update(positive=["4", 0], negative=["5", 0], denoise=0.3)
    w["9"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["20", 0], "vae": ["1", 2]}}; w["20"] = {"class_type": "LoadImage", "inputs": {"image": ua}}
    hi = Image.open(io.BytesIO(sp.run(w))).convert("RGB"); hi.save(f"{out}/hires/{s}_s{seed}.png"); hi.resize((1344, 768), Image.LANCZOS).save(dst); print(s, "done", flush=True)
