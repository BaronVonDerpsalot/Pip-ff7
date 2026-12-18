#!/usr/bin/env python3
"""THE-177: flat Ghibli-style concepts for Meshy, made on the RunPod ComfyUI pod (FLUX dev + Ghibli-Art LoRA, text to image).
Run ON the pod (exec-pod or web terminal): python3 concepts.py <out_prefix> [seed]. Saves to ComfyUI output as <out_prefix>_<name>_00001_.png.
Style recipe (recipes/pip-blender.md, 'Flat painted concepts make the good models'): one subject, plain white background, soft cartoon
shading, few flat areas, no photo texture, no CGI, plus sparse dark red-brown hand-drawn strokes (the goose's look)."""
import json, sys, time, urllib.request
URL = "http://127.0.0.1:8188"
pre = sys.argv[1]; seed = int(sys.argv[2]) if len(sys.argv) > 2 else 7
STYLE = ("Ghibli Art, flat soft Ghibli-style hand-painted concept, soft cartoon shading, few flat areas, smooth soft colours, "
         "sparse hand-drawn dark red-brown ink stroke lines only along edges and tile rows, no photo texture, no CGI, "
         "one subject, plain white background, whole subject visible, ")
ITEMS = {
 "house": "a small medieval market-town cottage, three-quarter view, cream plaster walls with dark timber beams, hip roof of green-grey tiles, a chimney, wooden door, shuttered windows",
 "townhouse": "a tall narrow two-storey medieval townhouse, three-quarter view, upper floor jettied out, cream plaster and timber, steep red-brown tiled roof, a dormer window, a flower box",
 "bakery": "a small bakery shopfront house, three-quarter view, red and cream striped awning, hanging bread sign, cream plaster and timber, green-grey tiled roof, a chimney",
 "stall": "a wooden market stall, three-quarter view, four posts, sloped red and cream striped canopy, counter with baskets of apples and bread",
 "cart": "a wooden hand cart with two big wheels, three-quarter view, loaded with two barrels and a sack",
 "well": "a round stone village well with a small tiled wooden roof, a rope and a bucket, three-quarter view",
 "baker": "a friendly badger baker standing upright in a T-pose, empty-handed, flour-dusted cream apron, rolled sleeves, kind face, full body",
 "guard": "a stout hedgehog town guard standing upright in a T-pose, empty-handed, dented bucket helmet, leather jerkin, sleepy face, full body",
}
def call(path, data=None):
    req = urllib.request.Request(URL + path, data=json.dumps(data).encode() if data else None, headers={"Content-Type": "application/json", "User-Agent": "pip"})
    return json.load(urllib.request.urlopen(req, timeout=120))
def wf(text, name):
    return {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
     "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1024, "height": 1024, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": f"{pre}_{name}"}}}
ids = {n: call("/prompt", {"prompt": wf(STYLE + d, n)})["prompt_id"] for n, d in ITEMS.items()}
print("queued", ids, flush=True)
for n, pid in ids.items():
    while True:
        h = call(f"/history/{pid}")
        if pid in h: print("done", n, h[pid]["status"]["status_str"], flush=True); break
        time.sleep(3)
