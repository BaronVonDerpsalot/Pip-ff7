"""Repaint a screen in the settled style, held to its own depth map (DECISIONS, 2026-12-08).

Runs on the RunPod ComfyUI pod (web terminal), talking to ComfyUI at 127.0.0.1:18188.
Needs in ComfyUI/models: checkpoints/flux1-dev-fp8.safetensors (Comfy-Org/flux1-dev),
loras/Ghibli-Art.safetensors (strangerzonehf/Flux-Ghibli-Art-LoRA),
controlnet/flux-union-pro-2.safetensors (Shakker-Labs/FLUX.1-dev-ControlNet-Union-Pro-2.0).

    python flux_repaint.py <screen> <depth.png> <prompts.md> <seed> [<seed> ...]

The scene prompt is the code block under "`slice_<screen>`" in docs/story/screen-prompts.md and
the style suffix is that file's "Suffix" row, so the wording lives in one place. The depth map is
the game's (nearer is whiter, red channel). FLUX wants sizes in 16s, so it paints 1920x1088 with
the depth padded by 4 px top and bottom, and the result is cropped back to 1920x1080.
Outputs: /workspace/out/<screen>/<screen>_s<seed>.png
"""
import json, re, sys, time, urllib.request, uuid, os
from PIL import Image, ImageOps

API = "http://127.0.0.1:18188"

def prompt_from_md(md: str, screen: str) -> str:
    i = md.index("`slice_%s`" % screen)
    scene = md[i:].split("```", 2)[1].strip()
    suffix = re.search(r"\| Suffix \| `([^`]+)` \|", md).group(1)
    return scene + " " + suffix

def post(path, data, ctype="application/json"):
    req = urllib.request.Request(API + path, data=data, headers={"Content-Type": ctype})
    return json.load(urllib.request.urlopen(req))

def upload(path):
    boundary = uuid.uuid4().hex
    body = (f"--{boundary}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{os.path.basename(path)}\"\r\n"
            "Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + \
           f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{boundary}--\r\n".encode()
    return post("/upload/image", body, "multipart/form-data; boundary=" + boundary)["name"]

def workflow(text, guide, seed, prefix):
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
        "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
        "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
        "6": {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "flux-union-pro-2.safetensors"}},
        "7": {"class_type": "LoadImage", "inputs": {"image": guide}},
        "8": {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["4", 0], "negative": ["5", 0], "control_net": ["6", 0], "image": ["7", 0], "strength": 0.7, "start_percent": 0.0, "end_percent": 0.8, "vae": ["1", 2]}},
        "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1920, "height": 1088, "batch_size": 1}},
        "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["8", 0], "negative": ["8", 1], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
        "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}},
    }

def main():
    screen, depth, md, *seeds = sys.argv[1:]
    text = prompt_from_md(open(md, encoding="utf-8").read(), screen)
    print(text)
    grey = Image.open(depth).convert("RGB").getchannel("R").resize((1920, 1080))
    guide = ImageOps.expand(grey, border=(0, 4, 0, 4)).convert("RGB")
    gpath = f"/tmp/{screen}_guide.png"
    guide.save(gpath)
    gname = upload(gpath)
    jobs = []
    for s in seeds:
        r = post("/prompt", json.dumps({"prompt": workflow(text, gname, int(s), f"pip/{screen}/{screen}_s{s}")}).encode())
        jobs.append((s, r["prompt_id"]))
    out = f"/workspace/out/{screen}"
    os.makedirs(out, exist_ok=True)
    root = "/workspace/runpod-slim/ComfyUI/output"
    for s, pid in jobs:
        while True:
            h = json.load(urllib.request.urlopen(f"{API}/history/{pid}"))
            if pid in h:
                break
            time.sleep(3)
        st = h[pid]["status"]
        if st.get("status_str") == "error":
            print(s, "ERROR", json.dumps(st)[:1500]); continue
        img = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
        im = Image.open(os.path.join(root, img["subfolder"], img["filename"])).crop((0, 4, 1920, 1084))
        im.save(f"{out}/{screen}_s{s}.png")
        print(s, "done", f"{out}/{screen}_s{s}.png")

if __name__ == "__main__":
    main()
