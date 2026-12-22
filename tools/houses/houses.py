#!/usr/bin/env python3
"""THE-187/188/190: Wickwater house concepts (FLUX + Ghibli Art LoRA) and the 3-seed TRELLIS.2 picker, driven from anywhere over the pod's proxy.

  python3 houses.py concepts --pod <podId> --out <dir> [--types single,row] [--seed 7]
  python3 houses.py pick     --pod <podId> --concept <png> --name <name> --out <dir> [--seeds 11,22,33]

Needs the proxy secret (Authorization: Bearer) injected for *.proxy.runpod.net, as in docs/recipes/comfyui.md.
Concept prompt rule (THE-187, see docs/recipes/house-models.md): one subject, white background, flat colours; the roof is one plain
colour of plain tiles, clearly a different hue from the wood trim, with no awning folds, fabric or banners, so the recolour shader's
roof and trim windows never overlap."""
import argparse, base64, io, json, os, sys, time, urllib.request, urllib.error, urllib.parse

STYLE = ("Ghibli Art, flat soft Ghibli-style hand-painted concept, soft cartoon shading, few flat areas, smooth soft colours, "
         "sparse hand-drawn dark red-brown ink stroke lines only along edges and tile rows, no photo texture, no CGI, "
         "one subject, plain white background, whole subject visible, three-quarter view, ")
# the rule: roof = one flat plain colour of plain tiles; trim = a clearly different colour; no awnings, cloth, banners, signs, lanterns on the roof
RULE = ("the roof is plain flat jade-green tiles in a single colour, the wood trim, beams and shutters are vermilion red, the walls are cream plaster, "
        "no awnings, no cloth, no banners, no signs, no plants on the roof, the house stands alone on a thin flat round stone plinth with nothing else around it, empty white surroundings, a clean flat roofline, ")
TYPES = {
 "single": "a small two-storey timber village house with a flared curved-eave stacked pagoda-style roof, a wooden door, shuttered windows, ",
 "row": "a row of three narrow joined timber townhouses sharing one long flared curved-eave roof, three doors, shuttered windows, ",
 "shop": "a small single-storey shopfront house with a wide open counter window and a wooden shutter, a flared curved-eave roof, ",
 "stilt": "a timber house raised on four stilts over water with a short ladder, a flared curved-eave roof, a small porch, ",
 "inn": "a wide two-storey timber inn with a balcony along the upper floor, a flared stacked two-tier curved-eave roof, a double door, ",

 # 2026-12-22: the seven buildings that had no model (docs/art/wickwater-props.md, "Houses and big structures")
 "hut": "a small round frog house with plaster walls and a domed reed-thatch roof, a round door and two round windows, ",
 "lily": "a grand round frog house with a tall domed reed-thatch roof, a lily-pad terrace round the door and a tiny pond beside it, ",
 "toad": "a squat single-storey cottage with its shutters nailed shut and a low sagging roof, ",
 "hall": "a tall timber hall with three stacked curved-eave roofs, broad steps up to wide doors, round pillars along the front, ",
 "bath": "a tall many-storey bathhouse with red balconies on every floor and stacked curved-eave roofs, steam vents on the ridges, ",
 "bandstand": "a raised round open bandstand with eight thin posts and a curved lacquered roof, a low rail round the boards, ",
 "shed": "an open-fronted timber shed with a single sloping roof, ",
}
# thatch types: the roof is plain flat straw-gold thatch instead of jade tile (its own hue window in the recolour shader)
THATCH = {"hut", "lily"}
RULE_THATCH = RULE.replace("the roof is plain flat jade-green tiles in a single colour", "the roof is plain flat straw-gold reed thatch in a single colour")

def call(base, path, data=None, raw=False, tries=4):
    for i in range(tries):
        try:
            req = urllib.request.Request(base + path, data=json.dumps(data).encode() if data is not None else None,
                                         headers={"Content-Type": "application/json", "User-Agent": "pip"})
            r = urllib.request.urlopen(req, timeout=300).read()
            return r if raw else json.loads(r)
        except urllib.error.HTTPError as e:
            if e.code in (502, 503, 504) and i < tries - 1: time.sleep(5); continue
            print("HTTP", e.code, e.read().decode()[:1500], flush=True); raise

def wait(base, pid):
    while True:
        h = call(base, f"/history/{pid}")
        if pid in h: return h[pid]
        time.sleep(3)

def fetch(base, f, out):
    q = urllib.parse.urlencode({"filename": f["filename"], "subfolder": f.get("subfolder", ""), "type": f.get("type", "output")})
    open(out, "wb").write(call(base, "/view?" + q, raw=True))

def flux(text, name, seed):
    return {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
     "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
     "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
     "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
     "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
     "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1024, "height": 1024, "batch_size": 1}},
     "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
     "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
     "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": f"houses/{name}"}}}

def concepts(a):
    base = f"https://{a.pod}-8188.proxy.runpod.net"; os.makedirs(a.out, exist_ok=True)
    ids = {}
    for t in a.types.split(","):
        for s in [int(x) for x in a.seeds.split(",")]:
            n = f"{t}_s{s}"
            ids[n] = call(base, "/prompt", {"prompt": flux(STYLE + (RULE_THATCH if t in THATCH else RULE) + TYPES[t], n, s)})["prompt_id"]
    for n, pid in ids.items():
        h = wait(base, pid)
        for im in h["outputs"]["12"]["images"]: fetch(base, im, os.path.join(a.out, f"{n}.png"))
        print("concept", n, flush=True)

# --- TRELLIS.2 (the ComfyUI template 3d_pixal3d_trellis2_image_to_model, mapped to an API prompt the way tools/the177/ui2api.py does) ---
def trellis_prompt(base, tpl, image, prefix, seed, faces=20000, tex=2048):
    info = call(base, "/object_info")
    wf = json.load(open(tpl))
    nodes = {n["id"]: n for n in wf["nodes"]}; links = {l[0]: l for l in wf["links"]}
    SKIP = {"Note", "MarkdownNote", "PrimitiveNode", "Reroute"}; WT = {"INT", "FLOAT", "STRING", "BOOLEAN"}
    def wnames(t):
        out = []
        for sect in ("required", "optional"):
            for name, spec in info[t]["input"].get(sect, {}).items():
                ty = spec[0]
                if isinstance(ty, list) or ty in WT or (isinstance(ty, str) and ty.startswith("COMBO")): out.append(name)
        return out
    prompt = {}
    for nid, n in nodes.items():
        t = n["type"]
        if t in SKIP or t not in info or n.get("mode") in (2, 4): continue
        named = n.get("widgets_values_named"); ins = {}
        if named: ins = {k: v for k, v in named.items() if k != "control_after_generate"}
        else:
            vals = list(n.get("widgets_values") or []); vi = 0
            for name in wnames(t):
                if vi >= len(vals): break
                ins[name] = vals[vi]; vi += 1
                if name in ("seed", "noise_seed") and vi < len(vals) and vals[vi] in ("fixed", "randomize", "increment", "decrement"): vi += 1
        for i in n.get("inputs", []):
            if i.get("link") is not None: ins[i["name"]] = [str(links[i["link"]][1]), links[i["link"]][2]]
        prompt[str(nid)] = {"class_type": t, "inputs": ins}
    keep, todo = set(), [k for k, v in prompt.items() if v["class_type"] == "Save3DAdvanced"]
    while todo:
        k = todo.pop()
        if k in keep or k not in prompt: continue
        keep.add(k)
        for v in prompt[k]["inputs"].values():
            if isinstance(v, list) and len(v) == 2 and isinstance(v[0], str): todo.append(v[0])
    prompt = {k: v for k, v in prompt.items() if k in keep}
    for node in prompt.values():
        for k, v in list(node["inputs"].items()):
            if isinstance(v, list) and len(v) == 2 and isinstance(v[0], str) and v[0] not in prompt: del node["inputs"][k]
    for node in prompt.values():
        c = node["class_type"]
        if c == "PrimitiveBoolean": node["inputs"]["value"] = True      # True = TRELLIS.2
        elif c == "LoadImage": node["inputs"]["image"] = image
        elif c == "Save3DAdvanced": node["inputs"]["filename_prefix"] = "3d/" + prefix
        elif c == "DecimateMesh": node["inputs"]["target_face_count"] = faces
        elif c == "PrimitiveInt": node["inputs"]["value"] = tex
        elif c == "KSampler": node["inputs"]["seed"] = seed
    return prompt

def upload(base, path, name):
    b = "----pip"; data = open(path, "rb").read()
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\nContent-Type: image/png\r\n\r\n").encode() + data + \
           (f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n").encode()
    req = urllib.request.Request(base + "/upload/image", data=body, headers={"Content-Type": f"multipart/form-data; boundary={b}", "User-Agent": "pip"})
    return json.load(urllib.request.urlopen(req, timeout=120))["name"]

def score(glb):
    """Ragged roofs show up as open edges and loose shells. Lower is better. Needs trimesh (pip install trimesh numpy)."""
    import trimesh
    m = trimesh.load(glb, force="mesh")
    edges = m.edges_sorted; import numpy as np
    _, cnt = np.unique(edges, axis=0, return_counts=True)
    open_frac = float((cnt == 1).sum()) / max(1, len(cnt))
    parts = m.split(only_watertight=False); big = max(len(p.faces) for p in parts) / max(1, len(m.faces))
    return {"open_edge_frac": round(open_frac, 4), "shells": len(parts), "largest_shell_frac": round(big, 3), "faces": int(len(m.faces)),
            "score": round(open_frac * 100 + (1 - big) * 20, 3)}

def pick(a):
    base = f"https://{a.pod}-8188.proxy.runpod.net"; os.makedirs(a.out, exist_ok=True)
    tpl = os.path.join(a.out, "_template.json")
    if not os.path.exists(tpl): open(tpl, "wb").write(call(base, "/templates/3d_pixal3d_trellis2_image_to_model.json", raw=True))
    img = upload(base, a.concept, f"{a.name}.png")
    res = {}
    for s in [int(x) for x in a.seeds.split(",")]:
        p = trellis_prompt(base, tpl, img, f"{a.name}_s{s}", s)
        r = call(base, "/prompt", {"prompt": p}); print("queued", s, r.get("node_errors"), flush=True)
        h = wait(base, r["prompt_id"])
        if h["status"]["status_str"] != "success": print("failed", s, json.dumps(h["status"])[:800]); continue
        glbs = [f for o in h["outputs"].values() for v in o.values() if isinstance(v, list) for f in v if isinstance(f, dict) and f.get("filename", "").endswith(".glb")]
        if not glbs: print("no glb", json.dumps(h["outputs"])[:600]); continue
        out = os.path.join(a.out, f"{a.name}_s{s}.glb"); fetch(base, glbs[0], out)
        try: res[s] = score(out)
        except Exception as e: res[s] = {"score": 999, "err": str(e)}
        print("seed", s, res[s], flush=True)
    if res:
        best = min(res, key=lambda k: res[k]["score"]); json.dump({"seeds": res, "best": best}, open(os.path.join(a.out, f"{a.name}_pick.json"), "w"), indent=1)
        print("best seed", best)

if __name__ == "__main__":
    ap = argparse.ArgumentParser(); sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("concepts"); c.add_argument("--pod", required=True); c.add_argument("--out", required=True); c.add_argument("--types", default=",".join(TYPES)); c.add_argument("--seeds", default="7")
    p = sp.add_parser("pick"); p.add_argument("--pod", required=True); p.add_argument("--concept", required=True); p.add_argument("--name", required=True); p.add_argument("--out", required=True); p.add_argument("--seeds", default="11,22,33")
    a = ap.parse_args(); {"concepts": concepts, "pick": pick}[a.cmd](a)
