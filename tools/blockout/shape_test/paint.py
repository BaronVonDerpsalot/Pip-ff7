#!/usr/bin/env python3
"""Paint blockout guides on the RunPod ComfyUI pod from a cloud thread (FLUX + Ghibli LoRA + Union Pro 2.0).
usage: paint.py <pod_url> <render_dir> <out_dir> <jobs.json>
jobs: [{"name":"a1_base","scene":"sc_t_a1","strength":0.6,"end":0.6,"edges":0.4,"seed":1,"suffix":true,"prompt":"override optional"}]
edges 0 = depth only. Skips jobs whose PNG exists. Prints the elapsed seconds per job. Writes <out_dir>/<name>.png (1344x768)."""
import json, sys, time, os, urllib.request, urllib.parse, uuid
url, rd, out, jobs_f = sys.argv[1:5]; os.makedirs(out, exist_ok=True)
H = {"User-Agent": "pip-paint"}
PR = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "prompts.json")))
SUFFIX = "Ghibli Art, modern Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours, bright daylight"
def call(path, data=None, ctype="application/json", timeout=60):
    r = urllib.request.Request(url + path, data=data, headers={**H, "Content-Type": ctype})
    return json.load(urllib.request.urlopen(r, timeout=timeout))
def upload(local, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + open(local, "rb").read() + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    return call("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
def wf(text, depth, edges, j, prefix):
    s, e, es = j["strength"], j["end"], j["edges"]
    w = {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": j.get("lora", 1.0), "strength_clip": j.get("lora", 1.0)}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": j.get("neg", "")}},
     "6": {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "flux-union-pro-2.safetensors"}},
     "7": {"class_type": "LoadImage", "inputs": {"image": depth}},
     "8": {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["4", 0], "negative": ["5", 0], "control_net": ["6", 0], "image": ["7", 0], "strength": s, "start_percent": 0.0, "end_percent": e, "vae": ["1", 2]}}}
    last = "8"
    if j.get("ref"):   # FLUX Redux: carry a reference painting's look into this one (models: sigclip_vision_patch14_384, flux1-redux-dev)
        w["20"] = {"class_type": "CLIPVisionLoader", "inputs": {"clip_name": "sigclip_vision_patch14_384.safetensors"}}
        w["21"] = {"class_type": "StyleModelLoader", "inputs": {"style_model_name": "flux1-redux-dev.safetensors"}}
        w["22"] = {"class_type": "LoadImage", "inputs": {"image": j["_ref_name"]}}
        w["23"] = {"class_type": "CLIPVisionEncode", "inputs": {"clip_vision": ["20", 0], "image": ["22", 0], "crop": "center"}}
        w["24"] = {"class_type": "StyleModelApply", "inputs": {"conditioning": ["4", 0], "style_model": ["21", 0], "clip_vision_output": ["23", 0], "strength": j.get("ref_strength", 0.7), "strength_type": "multiply"}}
        w["8"]["inputs"]["positive"] = ["24", 0]
    if es > 0:
        w["13"] = {"class_type": "LoadImage", "inputs": {"image": edges}}
        w["14"] = {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["8", 0], "negative": ["8", 1], "control_net": ["6", 0], "image": ["13", 0], "strength": es, "start_percent": 0.0, "end_percent": e, "vae": ["1", 2]}}
        last = "14"
    for n, x in enumerate(j.get("extra", [])):   # more guides (grey shading, object-id image) chained after depth and edges
        w[f"4{n}"] = {"class_type": "LoadImage", "inputs": {"image": x["_name"]}}
        w[f"5{n}"] = {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": [last, 0], "negative": [last, 1], "control_net": ["6", 0], "image": [f"4{n}", 0], "strength": x["strength"], "start_percent": 0.0, "end_percent": e, "vae": ["1", 2]}}
        last = f"5{n}"
    lat = ["9", 0]
    if j.get("inpaint"):   # repaint only the white part of a mask on an existing painting, guides keep the shapes
        w["60"] = {"class_type": "LoadImage", "inputs": {"image": j["_base_name"]}}
        w["61"] = {"class_type": "LoadImage", "inputs": {"image": j["_mask_name"]}}
        w["62"] = {"class_type": "ImageToMask", "inputs": {"image": ["61", 0], "channel": "red"}}
        w["63"] = {"class_type": "InpaintModelConditioning", "inputs": {"positive": [last, 0], "negative": [last, 1], "vae": ["1", 2], "pixels": ["60", 0], "mask": ["62", 0], "noise_mask": True}}
        w["64"] = {"class_type": "DifferentialDiffusion", "inputs": {"model": ["2", 0]}}
        last = "63"; lat = ["63", 2]
    if j.get("init"):   # start from the blockout's colour render (img2img): every shape keeps its colour and meaning
        w["30"] = {"class_type": "LoadImage", "inputs": {"image": j["_init_name"]}}
        w["31"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["30", 0], "vae": ["1", 2]}}
        lat = ["31", 0]
    w.update({"9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1344, "height": 768, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["64", 0] if j.get("inpaint") else ["2", 0], "positive": [last, 0], "negative": [last, 1], "latent_image": lat, "seed": j["seed"], "steps": j.get("steps", 28), "cfg": j.get("cfg", 1.0), "sampler_name": "euler", "scheduler": "simple", "denoise": j.get("denoise", 1.0)}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}}})
    return w
def wf_kontext(text, j, prefix):
    """FLUX Kontext: edit an existing painting from a written instruction (no guides)."""
    return {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "UNETLoader", "inputs": {"unet_name": "flux1-dev-kontext_fp8_scaled.safetensors", "weight_dtype": "default"}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["1", 1], "text": text}},
     "7": {"class_type": "LoadImage", "inputs": {"image": j["_base_name"]}},
     "8": {"class_type": "FluxKontextImageScale", "inputs": {"image": ["7", 0]}},
     "9": {"class_type": "VAEEncode", "inputs": {"pixels": ["8", 0], "vae": ["1", 2]}},
     "4": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["3", 0], "latent": ["9", 0]}},
     "5": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["4", 0], "guidance": j.get("guidance", 2.5)}},
     "6": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["3", 0]}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["5", 0], "negative": ["6", 0], "latent_image": ["9", 0], "seed": j["seed"], "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}}}
ups = {}
for j in json.load(open(jobs_f)):
    dst = f"{out}/{j['name']}.png"
    if os.path.exists(dst): continue
    sc = j.get("scene", "")
    if j.get("kontext"):
        j["_base_name"] = upload(j["base"], "k_" + os.path.basename(j["base"]))
        t0 = time.time(); wfl = wf_kontext(j["prompt"], j, "pip/shapetest/" + j["name"])
    else:
        wfl = None
    if wfl is None and sc not in ups:
        ups[sc] = (upload(f"{rd}/{sc}/depth.png", f"{sc}_depth.png"), upload(f"{rd}/{sc}/edges.png", f"{sc}_edges.png"))
    if j.get("inpaint"):
        j["_base_name"] = upload(j["base"], "i_" + os.path.basename(j["base"])); j["_mask_name"] = upload(j["mask"], "m_" + os.path.basename(j["mask"]))
    for x in j.get("extra", []): x["_name"] = upload(x["img"], os.path.basename(x["img"]) + "_" + sc + ".png")
    if j.get("init"): j["_init_name"] = upload(j["init"], os.path.basename(j["init"]).replace(".png", "") + "_" + sc + ".png")
    if j.get("ref"): j["_ref_name"] = upload(j["ref"], os.path.basename(j["ref"]))
    text = j.get("prompt") or PR[sc]
    if j.get("suffix", True): text += ". " + SUFFIX
    t0 = time.time()
    pid = call("/prompt", json.dumps({"prompt": wfl or wf(text, ups[sc][0], ups[sc][1], j, "pip/shapetest/" + j["name"])}).encode())["prompt_id"]
    while True:
        h = json.load(urllib.request.urlopen(urllib.request.Request(f"{url}/history/{pid}", headers=H), timeout=60))
        if pid in h: break
        time.sleep(3)
    st = h[pid]["status"]
    if st.get("status_str") == "error": print(j["name"], "ERROR", json.dumps(st)[:800]); continue
    im = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
    q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
    open(dst, "wb").write(urllib.request.urlopen(urllib.request.Request(f"{url}/view?{q}", headers=H), timeout=120).read())
    print(j["name"], "done %.0fs" % (time.time() - t0), flush=True)
