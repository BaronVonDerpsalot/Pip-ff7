#!/usr/bin/env python3
"""THE-181/182: ground tiles and foliage concepts, painted with FLUX dev + Ghibli-Art LoRA on the RunPod ComfyUI pod.
Runs from anywhere that can reach the pod (the proxy carries the password): python3 flux_batch.py <pod_url> <out_dir> tiles|tiles2|foliage [seeds...]
The recipe is the one in tools/the177/concepts.py (Ghibli-Art 1.0, FluxGuidance 3.5, euler/simple 28 steps, 1024x1024)."""
import json, sys, time, urllib.request, os
url, out, which = sys.argv[1].rstrip("/"), sys.argv[2], sys.argv[3]
seeds = [int(s) for s in sys.argv[4:]] or [11, 22, 33, 44]
os.makedirs(out, exist_ok=True)
TILE = ("Ghibli Art, flat soft Ghibli-style hand-painted texture swatch, seen straight down from above, filling the whole frame edge to edge, "
        "even soft lighting, no horizon, no shadows from objects, no people, no text, soft cartoon shading, sparse hand-drawn dark red-brown ink stroke lines, ")
TILES = {
 "grass": TILE + "lush meadow grass, layered brush strokes of fresh greens and yellow-greens, a few tiny white clover flowers and short blade marks",
 "dirt": TILE + "packed earth path, warm tan and ochre dirt with a few small pebbles, worn patches and gentle brush strokes",
 "cobble": TILE + "old rounded cobblestones in grey and warm beige, mortar lines, a little moss in the cracks",
}
# second try: the first prompts made landscapes and streets, so these ask for a flat pattern and keep the subject to one surface
T2 = ("Ghibli Art, seamless tileable game texture, a flat pattern seen from directly above, extreme close-up, the whole frame is one uniform surface, "
      "no horizon, no sky, no buildings, no trees, no path edges, no people, evenly scattered small details, soft cartoon shading, ")
TILES2 = {
 "grass": T2 + "short lawn grass made of many small overlapping curved blade strokes in light and mid greens, tiny darker green flecks, nothing else",
 "dirt": T2 + "dry packed earth made of soft overlapping patches of warm tan and light brown, a few tiny pebbles, nothing else",
 "cobble": T2 + "rounded cobblestones of grey and warm beige fitted together with dark mortar lines, small and even, nothing else",
}
FOL = ("Ghibli Art, flat soft Ghibli-style hand-painted concept, soft cartoon shading, few flat areas, smooth soft colours, "
       "sparse hand-drawn dark red-brown ink stroke lines only along edges and leaf clumps, no photo texture, no CGI, "
       "one subject, plain white background, whole subject visible, ")
FOLIAGE = {
 "tree_round": FOL + "a big round-crowned leafy tree, three-quarter view, thick brown trunk, one rounded canopy of layered green leaf clumps, a few roots",
 "tree_tall": FOL + "a tall slender village tree, three-quarter view, grey-brown trunk, an oval canopy of light yellow-green leaf clumps",
 "tree_crooked": FOL + "an old crooked marsh tree, three-quarter view, twisted brown trunk, uneven drooping canopy of dark green leaf clumps",
 "bush_round": FOL + "a small round green shrub, three-quarter view, dense layered leaf clumps, a couple of tiny pink flowers",
 "hedge": FOL + "a short clipped garden hedge, three-quarter view, a long low rounded block of dense green leaves",
 "tuft": FOL + "a tuft of tall meadow grass, three-quarter view, a clump of curved blades in several greens, two small yellow flowers",
 "reeds": FOL + "a clump of marsh reeds with brown bulrush cattail heads, three-quarter view, tall straight green stalks and long leaves",
}
def call(path, data=None):
    req = urllib.request.Request(url + path, data=json.dumps(data).encode() if data else None, headers={"Content-Type": "application/json", "User-Agent": "pip"})
    return json.load(urllib.request.urlopen(req, timeout=120))
def wf(text, name, seed):
    return {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
     "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1024, "height": 1024, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": f"pip/look3d/{name}_{seed}"}}}
items = {"tiles": TILES, "tiles2": TILES2}.get(which, FOLIAGE)
jobs = []
for n, d in items.items():
    for s in seeds:
        jobs.append((f"{n}_{s}", call("/prompt", {"prompt": wf(d, n, s)})["prompt_id"]))
print("queued", len(jobs), flush=True)
for name, pid in jobs:
    while True:
        h = call(f"/history/{pid}")
        if pid in h:
            outs = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])]
            for im in outs:
                q = f"/view?filename={im['filename']}&subfolder={im['subfolder']}&type={im['type']}"
                req = urllib.request.Request(url + q, headers={"User-Agent": "pip"})
                open(os.path.join(out, name + ".png"), "wb").write(urllib.request.urlopen(req, timeout=120).read())
            print("done", name, h[pid]["status"]["status_str"], flush=True)
            break
        time.sleep(4)
