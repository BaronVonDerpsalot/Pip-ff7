#!/usr/bin/env python3
"""THE-177: FLUX + Ghibli-Art LoRA concepts for the ice cream / lolly test, run ON the pod (same recipe as concepts.py).
Makes one contact sheet of 12 items (for one Meshy model that is then split) and the same 12 as single-subject concepts
(for TRELLIS). Usage: python3 icecream.py [seed]. Saves ice_sheet_00001_.png and ice_<name>_00001_.png in ComfyUI output."""
import json, sys, time, urllib.request
URL = "http://127.0.0.1:18188"
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 7
STYLE = ("Ghibli Art, flat soft Ghibli-style hand-painted concept, soft cartoon shading, few flat areas, smooth soft colours, "
         "sparse hand-drawn dark red-brown ink stroke lines only along edges, no photo texture, no CGI, plain white background, ")
ITEMS = {
 "cone_strawberry": "a waffle cone with one scoop of pink strawberry ice cream",
 "cone_mint": "a waffle cone with a scoop of mint green ice cream and a wafer",
 "cone_double": "a waffle cone with two scoops, chocolate and vanilla",
 "cone_sprinkles": "a cone with vanilla ice cream, rainbow sprinkles and a cherry",
 "lolly_rocket": "a three-colour rocket ice lolly on a wooden stick, red white and blue",
 "lolly_orange": "an orange ice lolly on a wooden stick with a bite taken out",
 "lolly_fruit": "a rainbow fruit ice lolly on a stick",
 "lolly_choc": "a chocolate-dipped vanilla ice lolly on a stick",
 "tub": "a small cardboard ice cream tub with a wooden spoon, pink lid",
 "sandwich": "an ice cream sandwich, two chocolate biscuits and cream between",
 "sundae": "a sundae in a tall glass with cream, sauce and a cherry",
 "popsicle_star": "a star-shaped yellow ice lolly on a stick",
}
SHEET = ("a tidy sheet of twelve separate ice creams and ice lollies, laid out in a neat grid of four columns and three rows, "
         "each item standing alone with wide white space between items, nothing touching: " + "; ".join(ITEMS.values()))
def call(path, data=None):
    req = urllib.request.Request(URL + path, data=json.dumps(data).encode() if data else None, headers={"Content-Type": "application/json", "User-Agent": "pip"})
    return json.load(urllib.request.urlopen(req, timeout=120))
def wf(text, name, w, h):
    return {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
     "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": f"ice_{name}"}}}
jobs = {"sheet": call("/prompt", {"prompt": wf(STYLE + SHEET, "sheet", 1536, 1152)})["prompt_id"]}
for n, d in ITEMS.items():
    jobs[n] = call("/prompt", {"prompt": wf(STYLE + "one subject, whole subject visible, " + d, n, 1024, 1024)})["prompt_id"]
print("queued", len(jobs), flush=True)
for n, pid in jobs.items():
    while True:
        h = call(f"/history/{pid}")
        if pid in h: print("done", n, h[pid]["status"]["status_str"], flush=True); break
        time.sleep(3)
