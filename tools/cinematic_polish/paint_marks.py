#!/usr/bin/env python3
"""Paint the camera-mark screenshots of one cinematic on the RunPod ComfyUI pod (docs/recipes/cinematic-polish.md).

  POD_URL=https://<podId>-8188.proxy.runpod.net python3 paint_marks.py <shots_dir> <cutscene> <out_dir> [--seeds 101]

For each <cutscene>_<mark>.png from `wickwater_3d.tscn -- --shot=<dir> --cutscene=<id>`:
  1. Depth Anything V2 on the screenshot, FLUX.1 dev fp8 + Ghibli-Art 0.6 + Ghibsky 0.6, Union Pro 2.0 depth (0.7, end 0.8),
     started from the screenshot at denoise 0.9 so the real character shapes and colours hold  -> <mark>_paint_s<seed>.png
  2. FLUX Kontext edits the painting ("lanterns off, daylight")  -> <mark>_paint_s<seed>_unlit.png
Prompts live in PROMPTS below (scene words only: no real-world names, no lettering).
"""
import json, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import podlib as P

PROMPTS = {
 "band_close": "a kingfisher bird conductor standing on a tree stump at the edge of a village green, a small bandstand and red lacquered timber houses with jade roofs behind, strings of round lanterns and triangular bunting, dusk, warm glow",
 "village_pan": "a wide village square with a round wooden bandstand in the distance, small animal villagers on the cobbles, half-timbered houses with red trim and jade roofs, strings of round lanterns and bunting between the rooftops, dusk, warm glow",
 "pip_reaction": "a small round-eared mouse hero standing on a brick-paved village square, frogs and small animals behind him, a wooden bandstand platform in front, strings of round lanterns and bunting, dusk, warm glow",
}
PREFIX = "Ghibli Art, GHIBSKY style painting, "
SUFFIX = ", Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours"
KONTEXT = "Turn every lantern and string light off and change the lighting to bright early afternoon daylight with a blue sky. Keep the same composition, characters, buildings, art style and painting look exactly the same."

def pad(path, tag):
    im = Image.open(path).convert("RGB").resize((1920, 1080), Image.LANCZOS)
    out = Image.new("RGB", (1920, 1088)); out.paste(im, (0, 4)); out.paste(im.crop((0, 0, 1920, 4)), (0, 0)); out.paste(im.crop((0, 1076, 1920, 1080)), (0, 1084))
    p = f"/tmp/{tag}_in.png"; out.save(p); return p

def paint(text, img, depth, seed, prefix):
    g = {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
         "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 0.6, "strength_clip": 0.6}},
         "3": {"class_type": "LoraLoader", "inputs": {"model": ["2", 0], "clip": ["2", 1], "lora_name": "ghibsky_v2.safetensors", "strength_model": 0.6, "strength_clip": 0.6}},
         "4": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": text}},
         "5": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["4", 0], "guidance": 3.5}},
         "6": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": ""}},
         "7": {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "flux-union-pro-2.safetensors"}},
         "8": {"class_type": "LoadImage", "inputs": {"image": depth}},
         "9": {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["5", 0], "negative": ["6", 0], "control_net": ["7", 0], "image": ["8", 0], "strength": 0.7, "start_percent": 0.0, "end_percent": 0.8, "vae": ["1", 2]}},
         "10": {"class_type": "LoadImage", "inputs": {"image": img}},
         "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["1", 2]}},
         "12": {"class_type": "KSampler", "inputs": {"model": ["3", 0], "positive": ["9", 0], "negative": ["9", 1], "latent_image": ["11", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 0.9}},
         "13": {"class_type": "VAEDecode", "inputs": {"samples": ["12", 0], "vae": ["1", 2]}},
         "14": {"class_type": "SaveImage", "inputs": {"images": ["13", 0], "filename_prefix": prefix}}}
    return P.run(g, 600)[0].crop((0, 4, 1920, 1084))

def kontext(img, seed, prefix):
    g = {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
         "2": {"class_type": "UNETLoader", "inputs": {"unet_name": "flux1-dev-kontext_fp8_scaled.safetensors", "weight_dtype": "default"}},
         "3": {"class_type": "LoadImage", "inputs": {"image": img}},
         "4": {"class_type": "FluxKontextImageScale", "inputs": {"image": ["3", 0]}},
         "5": {"class_type": "VAEEncode", "inputs": {"pixels": ["4", 0], "vae": ["1", 2]}},
         "6": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["1", 1], "text": KONTEXT}},
         "7": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["6", 0], "latent": ["5", 0]}},
         "8": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["7", 0], "guidance": 2.5}},
         "9": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["6", 0]}},
         "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["8", 0], "negative": ["9", 0], "latent_image": ["5", 0], "seed": seed, "steps": 20, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
         "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
         "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}}}
    return P.run(g, 600)[0]

def main():
    shots, cs, out = sys.argv[1:4]
    seeds = [int(x) for x in (sys.argv[sys.argv.index("--seeds") + 1].split(",") if "--seeds" in sys.argv else ["101"])]
    os.makedirs(out, exist_ok=True)
    for mark, scene in PROMPTS.items():
        src = os.path.join(shots, f"{cs}_{mark}.png")
        if not os.path.exists(src): continue
        padded = pad(src, mark)
        img = P.upload(padded, f"{cs}_{mark}.png")
        d = P.depth_anything(padded, mark)
        d.save(f"{out}/{mark}_depth.png"); depth = P.upload(f"{out}/{mark}_depth.png", f"{cs}_{mark}_depth.png")
        for s in seeds:
            im = paint(PREFIX + scene + SUFFIX, img, depth, s, f"pip/cine/{cs}_{mark}_s{s}")
            im.save(f"{out}/{mark}_paint_s{s}.png"); print("painted", mark, s, flush=True)
            up = P.upload(f"{out}/{mark}_paint_s{s}.png", f"{cs}_{mark}_p{s}.png")
            kontext(up, s, f"pip/cine/{cs}_{mark}_s{s}_unlit").save(f"{out}/{mark}_paint_s{s}_unlit.png"); print("kontext", mark, s, flush=True)
main()
