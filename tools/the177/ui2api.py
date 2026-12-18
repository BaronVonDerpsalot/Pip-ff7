#!/usr/bin/env python3
"""THE-177: turn a ComfyUI UI-format workflow (the TRELLIS.2 template) into an API prompt and run it on the pod.
Run ON the pod: python3 ui2api.py <template.json> <image_in_comfy_input> <save_prefix> [seed]
Reads node definitions from the running ComfyUI (/object_info) so widget values map to the right inputs.
Env: FACES (decimate target, 20000), TEX (texture size, 2048), REMESH (remesh resolution, template 768), PIXAL=1 (Pixal3D instead of TRELLIS.2)."""
import json, os, sys, time, urllib.request, urllib.error
URL = os.environ.get("COMFY_URL", "http://127.0.0.1:18188")  # COMFY_URL: run it from outside the pod through the proxy (THE-182)
tpl, img, prefix = sys.argv[1], sys.argv[2], sys.argv[3]
seed = int(sys.argv[4]) if len(sys.argv) > 4 else None

def get(path, data=None, tries=6):
    for k in range(tries):
        try:
            return _get(path, data)
        except urllib.error.HTTPError as e:
            if e.code not in (502, 503, 504) or k == tries - 1:
                raise
            time.sleep(5 * (k + 1))  # the proxy drops a request now and then (THE-182)

def _get(path, data=None):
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
SKIP = {"Note", "MarkdownNote", "PrimitiveNode", "Reroute"}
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
    named = n.get("widgets_values_named")
    ins = {}
    if named:
        ins = {k: v for k, v in named.items() if k != "control_after_generate"}
    else:
        vals = list(n.get("widgets_values") or []); vi = 0
        for name, spec in widget_names(t):
            if vi >= len(vals):
                break
            ins[name] = vals[vi]; vi += 1
            if name in ("seed", "noise_seed") and vi < len(vals) and vals[vi] in ("fixed", "randomize", "increment", "decrement"):
                vi += 1
    for i in n.get("inputs", []):
        if i.get("link") is not None:
            l = links[i["link"]]
            ins[i["name"]] = [str(l[1]), l[2]]
    prompt[str(nid)] = {"class_type": t, "inputs": ins}

# keep only what the Save3DAdvanced output needs
keep, todo = set(), [k for k, v in prompt.items() if v["class_type"] == "Save3DAdvanced"]
while todo:
    k = todo.pop()
    if k in keep or k not in prompt:
        continue
    keep.add(k)
    for v in prompt[k]["inputs"].values():
        if isinstance(v, list) and len(v) == 2 and isinstance(v[0], str):
            todo.append(v[0])
prompt = {k: v for k, v in prompt.items() if k in keep}
for nid, node in prompt.items():
    for k, v in list(node["inputs"].items()):
        if isinstance(v, list) and len(v) == 2 and isinstance(v[0], str) and v[0] not in prompt:
            del node["inputs"][k]

# Trellis path: force the switch boolean true, set the image, swap 3D preview for a saved GLB
for nid, node in prompt.items():
    if node["class_type"] == "PrimitiveBoolean":
        node["inputs"]["value"] = os.environ.get("PIXAL") != "1"   # True = TRELLIS.2, False = Pixal3D
    if node["class_type"] == "RemeshMesh" and os.environ.get("REMESH"):
        node["inputs"]["resolution"] = int(os.environ["REMESH"])
    if node["class_type"] == "LoadImage":
        node["inputs"]["image"] = img
    if node["class_type"] == "Save3DAdvanced":
        node["inputs"]["filename_prefix"] = "3d/" + prefix
    if node["class_type"] == "DecimateMesh":
        node["inputs"]["target_face_count"] = int(os.environ.get("FACES", "20000"))
    if node["class_type"] == "PrimitiveInt":
        node["inputs"]["value"] = int(os.environ.get("TEX", "2048"))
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
