#!/usr/bin/env python3
"""Packs a repaint of one NPC for Google Colab: the FLUX graphs, the models they need and the guide pictures, for tools/colab/bake3d/run_jobs.py.
usage: colab_jobs.py <npc> <views_dir> <out_dir> [--views 0,1,3] [--denoise 0.65,0.8] [--free-seeds 101,202]
<views_dir> comes from render_views.gd and then guides.py. Writes jobs.json, models.json and in_*.png to <out_dir>; upload them all to content/.
Each view is painted over its own render at each --denoise (stays on the model, for bake.py). The --free-seeds pictures are the front
painted from the guides alone: never bake those, they show how far the style wants to leave the model's shape."""
import json, os, shutil, sys
npc, vd, out = sys.argv[1:4]
opt = lambda k, d: (sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d).split(",")
HF = "https://huggingface.co/"
MODELS = [["checkpoints", "flux1-dev-fp8.safetensors", HF + "Comfy-Org/flux1-dev/resolve/main/flux1-dev-fp8.safetensors"],
          ["loras", "Ghibli-Art.safetensors", HF + "strangerzonehf/Flux-Ghibli-Art-LoRA/resolve/main/Ghibli-Art.safetensors"],
          ["loras", "ghibsky_v2.safetensors", HF + "aleksa-codes/flux-ghibsky-illustration/resolve/main/lora_v2.safetensors"],
          ["controlnet", "flux-union-pro-2.safetensors", HF + "Shakker-Labs/FLUX.1-dev-ControlNet-Union-Pro-2.0/resolve/main/diffusion_pytorch_model.safetensors"]]
# (guide strength, what the model really shows from any side, what only shows from the front)
NPCS = {"tad": (0.6, "a small middle-aged rooster aviator from the 1920s standing with his feathered arms held out, scuffed brown leather flying helmet with a "
                "floppy red comb poking through the top, worn brown leather flying jacket with a cream collar and cream cuffs, tan trousers rolled up "
                "above long thin yellow legs, big bare bird feet, dark green tail feathers",
                "large kind slightly tired dark eyes with heavy eyelids, short yellow beak, thick drooping brown walrus moustache under the beak, "
                "small red wattles, round brass goggles pushed up on the helmet, one stitched patch on the jacket, a gentle knowing half smile")}
BACK = "seen from behind, showing the back of the head and the back of the clothes, the face is hidden, no face, no eyes"
VIEWS = ["front view", "front three-quarter view", "back three-quarter view, " + BACK, "back view, " + BACK,
         "back three-quarter view, " + BACK, "front three-quarter view", "front view seen from above"]
LOOK = "hand-painted Studio Ghibli animated-film character, muted natural colours, flat soft cel shading, thin clean outlines, full body, plain pale green background"
strength, body, face = NPCS[npc]


def graph(v, seed, den, end, name):
    text = f"Ghibli Art, GHIBSKY style painting, {body}, {'' if 'behind' in VIEWS[v] else face + ', '}{VIEWS[v]}. {LOOK}"
    n = lambda kind, **inputs: {"class_type": kind, "inputs": inputs}
    g = {"1": n("CheckpointLoaderSimple", ckpt_name="flux1-dev-fp8.safetensors"),
         "2": n("LoraLoader", model=["1", 0], clip=["1", 1], lora_name="Ghibli-Art.safetensors", strength_model=0.6, strength_clip=0.6),
         "3": n("LoraLoader", model=["2", 0], clip=["2", 1], lora_name="ghibsky_v2.safetensors", strength_model=0.6, strength_clip=0.6),
         "4": n("CLIPTextEncode", clip=["3", 1], text=text),
         "5": n("FluxGuidance", conditioning=["4", 0], guidance=3.5),
         "6": n("CLIPTextEncode", clip=["3", 1], text=""),
         "7": n("ControlNetLoader", control_net_name="flux-union-pro-2.safetensors"),
         "8": n("LoadImage", image=f"in_{npc}_v{v}_g_depth.png"),
         "9": n("LoadImage", image=f"in_{npc}_v{v}_g_edges.png"),
         "14": n("VAEDecode", samples=["13", 0], vae=["1", 2]),
         "15": n("SaveImage", images=["14", 0], filename_prefix=name)}
    guide = dict(control_net=["7", 0], strength=strength, start_percent=0.0, end_percent=end, vae=["1", 2])
    g["10"] = n("ControlNetApplyAdvanced", positive=["5", 0], negative=["6", 0], image=["8", 0], **guide)
    g["11"] = n("ControlNetApplyAdvanced", positive=["10", 0], negative=["10", 1], image=["9", 0], **guide)
    if den < 1.0:
        g["16"] = n("LoadImage", image=f"in_{npc}_v{v}_color.png")
        g["12"] = n("VAEEncode", pixels=["16", 0], vae=["1", 2])
    else:
        g["12"] = n("EmptySD3LatentImage", width=1024, height=1024, batch_size=1)
    g["13"] = n("KSampler", model=["3", 0], positive=["11", 0], negative=["11", 1], latent_image=["12", 0], seed=seed, steps=28, cfg=1.0,
                sampler_name="euler", scheduler="simple", denoise=den)
    return g


os.makedirs(out, exist_ok=True)
views = [int(v) for v in opt("--views", "0,1,3")]
jobs = []
for d in opt("--denoise", "0.65,0.8"):
    for v in views:
        name = f"{npc}_v{v}_d{round(float(d) * 100)}"
        jobs.append([name, graph(v, 101, float(d), 1.0, name)])
for s in opt("--free-seeds", "101,202"):
    jobs.append([f"{npc}_free_s{s}", graph(0, int(s), 1.0, 0.8, f"{npc}_free_s{s}")])
for v in sorted({0, *views}):
    for part in ("color", "g_depth", "g_edges"):
        shutil.copy(f"{vd}/v{v}_{part}.png", f"{out}/in_{npc}_v{v}_{part}.png")
json.dump(jobs, open(f"{out}/jobs.json", "w"))
json.dump(MODELS, open(f"{out}/models.json", "w"))
print(len(jobs), "pictures:", ", ".join(j[0] for j in jobs))
