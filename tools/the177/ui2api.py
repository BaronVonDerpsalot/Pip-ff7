#!/usr/bin/env python3
"""THE-177: turn a ComfyUI UI-format workflow (the TRELLIS.2 template) into an API prompt and run it on the pod.
Run ON the pod: python3 ui2api.py <template.json> <image_in_comfy_input> <save_prefix> [seed]
Reads node definitions from the running ComfyUI (/object_info) so widget values map to the right inputs.
TRELLIS.2 path only: the Trellis switch boolean is forced True."""
import json, sys, time, urllib.request, urllib.error
URL = "http://127.0.0.1:18188"
tpl, img, prefix = sys.argv[1], sys.argv[2], sys.argv[3]
seed = int(sys.argv[4]) if len(sys.argv) > 4 else None

def get(path, data=None):
    req = urllib.request.Request(URL + path, data=json.dumps(data).encode() if data is not None else None,
                                 headers={"Content-Type": "application/json", "User-Agent": "pip"})
    try:
        return json.load(urllib.request.urlopen(req, timeout=300))
    except urllib.error.HTTPError as e:
        print("HTTP", e.code, e.read().decode()[:3000], flush=True); raise

info = get("/object_info")
wf = json.load(open(tpl))
nodes = {n["id"]: n for n in wf["nodes"]}
links = {l[0]: l for l in wf["links"]}  # id, from_node, from_slot, to_node, to_slot, type
SKIP = {"Note", "MarkdownNote", "PreviewImage", "MaskPreview", "Preview3DAdvanced", "Preview3D", "PrimitiveNode", "Reroute"}
WIDGET_TYPES = {"INT", "FLOAT", "STRING", "BOOLEAN"}

def widget_names(ntype):
    d = info[ntype]["input"]; out = []
    for sect in ("required", "optional"):
        for name, spec in d.get(sect, {}).items():
            t = spec[0]
            if isinstance(t, list) or t in WIDGET_TYPES or (isinstance(t, str) and t.startswith("COMBO")):
                out.append((name, spec))
    return out

prompt = {}
for nid, n in nodes.items():
    t = n["type"]
    if t in SKIP or t not in info or n.get("mode") in (2, 4):
        continue
    ins = {}
    linked = {i["name"]: i["link"] for i in n.get("inputs", []) if i.get("link") is not None}
    vals = list(n.get("widgets_values") or [])
    vi = 0
    for name, spec in widget_names(t):
        if vi >= len(vals):
            break
        ins[name] = vals[vi]; vi += 1
        if name in ("seed", "noise_seed") and vi < len(vals) and vals[vi] in ("fixed", "randomize", "increment", "decrement"):
            vi += 1
    for name, lid in linked.items():
        _, src, slot = links[lid][0], links[lid][1], links[lid][2]
        ins[name] = [str(src), slot]
    prompt[str(nid)] = {"class_type": t, "inputs": ins}

# drop links to skipped/missing nodes
for nid, node in prompt.items():
    for k, v in list(node["inputs"].items()):
        if isinstance(v, list) and len(v) == 2 and isinstance(v[0], str) and v[0] not in prompt:
            del node["inputs"][k]

# Trellis path: force the switch boolean true, set the image, swap 3D preview for a saved GLB
for nid, node in prompt.items():
    if node["class_type"] == "PrimitiveBoolean":
        node["inputs"]["value"] = True
    if node["class_type"] == "LoadImage":
        node["inputs"]["image"] = img
    if node["class_type"] == "Save3DAdvanced":
        node["inputs"]["filename_prefix"] = "3d/" + prefix
    if seed is not None and node["class_type"] == "KSampler":
        node["inputs"]["seed"] = seed

res = get("/prompt", {"prompt": prompt})
print("queued", res.get("prompt_id"), "errors:", res.get("node_errors"), flush=True)
pid = res["prompt_id"]
while True:
    h = get(f"/history/{pid}")
    if pid in h:
        print("done", h[pid]["status"]["status_str"], flush=True)
        print(json.dumps(h[pid]["outputs"])[:1500], flush=True)
        break
    time.sleep(3)
