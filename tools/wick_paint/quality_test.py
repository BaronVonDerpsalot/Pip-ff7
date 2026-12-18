#!/usr/bin/env python3
"""Four-way quality test on one scene (THE-161, 2026-12-18): why do the Wickwater paintings look soft or crosshatched on a big screen?
usage: POD_URL=https://<pod>-8188.proxy.runpod.net python3 quality_test.py <meta.json> <renders_dir> <out_dir> <scene> <seed>
Writes <out>/<scene>_s<seed>_{A,B,C,D}.png, same prompt and seed throughout:
  A current recipe, 1344x768, depth ControlNet 0.7 ending 0.6;   B no ControlNet at all;   C native 1920x1088 with the depth resized;
  D hires pass: A stretched to 1920x1088 and repainted at denoise 0.3, no ControlNet."""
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
d = sp.upload(f"{rd}/{scene}/depth.png", f"qt_{scene}_depth.png")
dbig = f"{out}/_depth_1920.png"; Image.open(f"{rd}/{scene}/depth.png").convert("RGB").resize((1920, 1088), Image.BICUBIC).save(dbig); d2 = sp.upload(dbig, f"qt_{scene}_depth1920.png")
def save(tag, data):
    Image.open(io.BytesIO(data)).save(f"{out}/{scene}_s{seed}_{tag}.png"); print(tag, "done", flush=True)
base = lambda prefix, dep: sp.wf(text, dep, dep, 0.0, LORAS, prefix, seed)
def nocn(prefix):
    w = base(prefix, d)
    for k in ("6", "7", "8"): w.pop(k)
    w["10"]["inputs"].update(positive=["4", 0], negative=["5", 0]); return w
a = base("pip/qt/A", d); save("A", sp.run(a))
save("B", sp.run(nocn("pip/qt/B")))
c = base("pip/qt/C", d2); c["9"]["inputs"].update(width=1920, height=1088); save("C", sp.run(c))
bigA = f"{out}/_A_1920.png"; Image.open(f"{out}/{scene}_s{seed}_A.png").convert("RGB").resize((1920, 1088), Image.LANCZOS).save(bigA); ua = sp.upload(bigA, f"qt_{scene}_A1920.png")
w = nocn("pip/qt/D"); w["9"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["20", 0], "vae": ["1", 2]}}; w["20"] = {"class_type": "LoadImage", "inputs": {"image": ua}}
w["10"]["inputs"]["denoise"] = 0.3; save("D", sp.run(w))
