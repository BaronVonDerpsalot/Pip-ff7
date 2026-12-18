import json, os, sys, time, uuid, urllib.request
base = os.environ["POD_URL"]; H = {"User-Agent": "pip-install", "Content-Type": "application/json"}
def call(p, d=None):
    r = urllib.request.Request(base + p, data=json.dumps(d).encode() if d is not None else None, headers=H); return urllib.request.urlopen(r, timeout=60).read().decode()
FILES = [("aleksa-codes/flux-ghibsky-illustration", "lora_v2.safetensors", "ghibsky_v2.safetensors"),
         ("InstantX/FLUX.1-dev-LoRA-Ghibli", "ghibli_style.safetensors", "ghibli_style_instantx.safetensors"),
         ("ikmalsaid/studio-ghibli-flux-dev-lora", "gh1bli-style.safetensors", "gh1bli-style.safetensors")]
for repo, f, fn in FILES:
    url = f"https://huggingface.co/{repo}/resolve/main/{f}"
    body = {"name": fn, "type": "loras", "base": "other", "save_path": "loras", "url": url, "filename": fn, "description": "bake-off", "reference": url, "client_id": uuid.uuid4().hex, "ui_id": uuid.uuid4().hex}
    print(fn, call("/v2/manager/queue/install_model", body)[:100])
print(call("/api/v2/manager/queue/start", {})[:100])
for i in range(40):
    time.sleep(6); st = call("/api/v2/manager/queue/status")
    print(st[:200]); 
    if '"is_processing": false' in st or '"is_processing":false' in st: break
names = json.loads(call("/object_info/LoraLoader"))["LoraLoader"]["input"]["required"]["lora_name"][0]
print(names)
