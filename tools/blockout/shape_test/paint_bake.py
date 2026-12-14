#!/usr/bin/env python3
"""Base-model bake-off painter (2026-12-14): Qwen-Image 20B fp8 + Lightning + Ghiblioror, or Z-Image Turbo + Fun Union 2.1 + Ghibli LoRA, with the same blockout guides as paint.py.
usage: paint_bake.py <pod_url> <render_dir> <out_dir> <jobs.json>
jobs: {"name","model":"qwen"|"zimage","scene","strength","end","seed","prompt","w","h","steps"}; edges use the same strength as depth. Skips existing PNGs."""
import json, sys, time, os, urllib.request, urllib.parse, uuid
url, rd, out, jobs_f = sys.argv[1:5]; os.makedirs(out, exist_ok=True); H = {"User-Agent": "pip-bake"}
SUFFIX = "Ghibli Art, modern Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours, bright daylight"
def call(path, data=None, ctype="application/json"):
    return json.load(urllib.request.urlopen(urllib.request.Request(url + path, data=data, headers={**H, "Content-Type": ctype}), timeout=120))
def upload(local, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(local, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    return call("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
def wf(j, text, depth, edges, prefix):
    s, e, W, Hh = j["strength"], j["end"], j.get("w", 1344), j.get("h", 768)
    q = j["model"] == "qwen"
    w = {"1": {"class_type": "UNETLoader", "inputs": {"unet_name": "qwen_image_fp8_e4m3fn.safetensors" if q else "z_image_turbo_bf16.safetensors", "weight_dtype": "default"}},
         "5": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_2.5_vl_7b_fp8_scaled.safetensors" if q else "qwen_3_4b.safetensors", "type": "qwen_image" if q else "lumina2"}},
         "6": {"class_type": "VAELoader", "inputs": {"vae_name": "qwen_image_vae.safetensors" if q else "ae.safetensors"}},
         "7": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["5", 0], "text": text}},
         "20": {"class_type": "LoadImage", "inputs": {"image": depth}}, "21": {"class_type": "LoadImage", "inputs": {"image": edges}}}
    if q:
        w["2"] = {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["1", 0], "lora_name": "Qwen-Image-Lightning-8steps-V1.0.safetensors", "strength_model": 1.0}}
        if j.get("lora", 0.8) > 0:   # Ghiblioror (civitai, needs a login the pod does not have); "lora": 0 paints without a style LoRA
            w["3"] = {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["2", 0], "lora_name": "ghiblioror_qwen.safetensors", "strength_model": j.get("lora", 0.8)}}
        w["4"] = {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["3", 0] if j.get("lora", 0.8) > 0 else ["2", 0], "shift": 3.1}}
        w["8"] = {"class_type": "CLIPTextEncode", "inputs": {"clip": ["5", 0], "text": ""}}
        w["9"] = {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "Qwen-Image-InstantX-ControlNet-Union.safetensors"}}
        w["10"] = {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["7", 0], "negative": ["8", 0], "control_net": ["9", 0], "image": ["20", 0], "strength": s, "start_percent": 0.0, "end_percent": e, "vae": ["6", 0]}}
        w["11"] = {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["10", 0], "negative": ["10", 1], "control_net": ["9", 0], "image": ["21", 0], "strength": s, "start_percent": 0.0, "end_percent": e, "vae": ["6", 0]}}
        pos, neg, model, steps, sampler = ["11", 0], ["11", 1], ["4", 0], j.get("steps", 8), "euler"
    else:
        w["2"] = {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["1", 0], "lora_name": "ghibli_zimage_finetune.safetensors", "strength_model": j.get("lora", 1.0)}}
        w["3"] = {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["2", 0], "shift": 3.0}}
        w["9"] = {"class_type": "ModelPatchLoader", "inputs": {"name": "Z-Image-Turbo-Fun-Controlnet-Union-2.1-2602-8steps.safetensors"}}
        w["10"] = {"class_type": "ZImageFunControlnet", "inputs": {"model": ["3", 0], "model_patch": ["9", 0], "vae": ["6", 0], "image": ["20", 0], "strength": s, "start_percent": 0.0, "end_percent": e}}
        w["11"] = {"class_type": "ZImageFunControlnet", "inputs": {"model": ["10", 0], "model_patch": ["9", 0], "vae": ["6", 0], "image": ["21", 0], "strength": s, "start_percent": 0.0, "end_percent": e}}
        w["8"] = {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["7", 0]}}
        pos, neg, model, steps, sampler = ["7", 0], ["8", 0], ["11", 0], j.get("steps", 8), "res_multistep"
    w["12"] = {"class_type": "EmptySD3LatentImage", "inputs": {"width": W, "height": Hh, "batch_size": 1}}
    w["13"] = {"class_type": "KSampler", "inputs": {"model": model, "positive": pos, "negative": neg, "latent_image": ["12", 0], "seed": j["seed"], "steps": steps, "cfg": 1.0, "sampler_name": sampler, "scheduler": "simple", "denoise": 1.0}}
    w["14"] = {"class_type": "VAEDecode", "inputs": {"samples": ["13", 0], "vae": ["6", 0]}}
    w["15"] = {"class_type": "SaveImage", "inputs": {"images": ["14", 0], "filename_prefix": prefix}}
    return w
ups = {}
for j in json.load(open(jobs_f)):
    dst = f"{out}/{j['name']}.png"
    if os.path.exists(dst): continue
    sc = j["scene"]
    if sc not in ups: ups[sc] = (upload(f"{rd}/{sc}/depth.png", f"{sc}_depth.png"), upload(f"{rd}/{sc}/edges.png", f"{sc}_edges.png"))
    text = j["prompt"] + ". " + SUFFIX
    t0 = time.time()
    pid = call("/prompt", json.dumps({"prompt": wf(j, text, ups[sc][0], ups[sc][1], "pip/bake/" + j["name"])}).encode())["prompt_id"]
    while True:
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{url}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(3)
    st = h[pid]["status"]
    if st.get("status_str") == "error": print(j["name"], "ERROR", json.dumps(st)[:900], flush=True); continue
    im = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
    qs = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
    open(dst, "wb").write(urllib.request.urlopen(urllib.request.Request(f"{url}/view?{qs}", headers=H), timeout=120).read())
    print(j["name"], "done %.0fs" % (time.time() - t0), flush=True)
