#!/usr/bin/env python3
"""THE-181/182: FLUX + Ghibli-Art LoRA ground tiles and foliage concepts, run ON the pod (same recipe as concepts.py).
Usage: python3 tiles.py [seed]. Saves tile_<name>_*.png (made seamless afterwards by seamless.py) and fol_<name>_*.png
(single subject on white) in ComfyUI output."""
import json, sys, time, urllib.request
URL = "http://127.0.0.1:18188"
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 7
INK = "sparse hand-drawn dark red-brown ink stroke lines, "
TILE = ("Ghibli Art, flat soft Ghibli-style hand-painted seamless tileable ground texture seen from directly above, soft cartoon shading, "
        "flat even lighting, no shadows, no perspective, filling the whole frame, " + INK + "no photo texture, no CGI, ")
FOL = ("Ghibli Art, flat soft Ghibli-style hand-painted concept, soft cartoon shading, few flat areas, smooth soft colours, " + INK +
       "no photo texture, no CGI, one subject, plain white background, whole subject visible, ")
TILES = {
 "grass": "short green meadow grass with a few darker tufts, tiny white and yellow flowers and clover",
 "grass2": "lush slightly longer green grass in two soft shades with a few tiny flowers",
 "dirt": "worn packed brown earth path with small pebbles and a few cracks",
 "cobble": "old rounded cobblestones in warm grey and tan with moss between the stones",
}
FOLIAGE = {
 "tree_round": "a round leafy deciduous tree with a thick trunk and a full rounded green crown, front three-quarter view",
 "tree_pine": "a tall conifer pine tree with layered dark green branches",
 "tree_crooked": "an old crooked tree with a twisting trunk and a lopsided green crown",
 "bush_round": "a round green bush, dense leaves, a few small pink flowers",
 "bush_berry": "a low green bush with red berries",
 "grass_tuft": "a single tuft of tall green grass blades, spreading fan shape",
 "reeds": "a clump of tall marsh reeds and cattails with brown seed heads",
 "flowers": "a small patch of wildflowers, yellow and white, with green leaves",
}
def call(path, data=None):
    req = urllib.request.Request(URL + path, data=json.dumps(data).encode() if data else None, headers={"Content-Type": "application/json", "User-Agent": "pip"})
    return json.load(urllib.request.urlopen(req, timeout=120))
def wf(text, name, w, h, s):
    return {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
     "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["9", 0], "seed": s, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": name}}}
jobs = {}
for n, d in TILES.items():
    for k in range(2):
        jobs[f"tile_{n}_s{seed + k}"] = call("/prompt", {"prompt": wf(TILE + d, f"tile_{n}_s{seed + k}", 1024, 1024, seed + k)})["prompt_id"]
for n, d in FOLIAGE.items():
    jobs[f"fol_{n}"] = call("/prompt", {"prompt": wf(FOL + d, f"fol_{n}", 1024, 1024, seed)})["prompt_id"]
print("queued", len(jobs), flush=True)
for n, pid in jobs.items():
    while True:
        h = call(f"/history/{pid}")
        if pid in h: print("done", n, h[pid]["status"]["status_str"], flush=True); break
        time.sleep(3)
