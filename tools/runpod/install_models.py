#!/usr/bin/env python3
"""Queue model downloads on a pod through ComfyUI-Manager (no shell needed; recipes/comfyui.md item 8).
usage: install_models.py <pod_id> <folder>=<url> ...   (folder = the models/ subfolder, e.g. diffusion_models, text_encoders, vae, controlnet, loras, model_patches)
Prints the queue status once; poll it with `install_models.py <pod_id> --status`."""
import json, sys, os, urllib.request, uuid
pod = sys.argv[1]; base = f"https://{pod}-8188.proxy.runpod.net"; H = {"User-Agent": "pip-install", "Content-Type": "application/json"}
def call(path, data=None):
    r = urllib.request.Request(base + path, data=json.dumps(data).encode() if data is not None else None, headers=H)
    return urllib.request.urlopen(r, timeout=60).read().decode()
if sys.argv[2] == "--status":
    print(call("/api/v2/manager/queue/status")[:1500]); raise SystemExit
for a in sys.argv[2:]:
    folder, url = a.split("=", 1); fn = os.path.basename(url.split("?")[0]) if "civitai" not in url else "ghiblioror_qwen.safetensors"
    body = {"name": fn, "type": "unet" if folder == "diffusion_models" else folder, "base": "other", "save_path": folder, "url": url, "filename": fn, "description": "bake-off", "reference": url, "client_id": uuid.uuid4().hex, "ui_id": uuid.uuid4().hex}
    print(fn, call("/v2/manager/queue/install_model", body)[:120])
print(call("/api/v2/manager/queue/start", {})[:120])
