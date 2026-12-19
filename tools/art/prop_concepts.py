#!/usr/bin/env python3
"""THE-198: paint single-object prop concepts from docs/art/wickwater-props.md on the RunPod ComfyUI pod.

The doc is the only home of the prompts: this script reads its fenced blocks (prompt-prefix, prompt-suffix,
prompt-regions, prompt-loras, trial-set) and every table row whose first cell is a prop id.

  python3 tools/art/prop_concepts.py --set trial --dry-run                 # print the prompts, no pod
  python3 tools/art/prop_concepts.py --set trial --loras stack,art --seeds 101,202 --pod <podId> --out <dir>
  python3 tools/art/prop_concepts.py --ids ww_all_barrel,ww_all_bench --pod <podId> --out <dir>
  python3 tools/art/prop_concepts.py --set tier1 --dry-run

Sets: trial (the doc's trial-set block), tier1, all. Rows with route H (have) or K (kit) are skipped.
Pod access as in docs/recipes/comfyui.md (proxy secret injected for *.proxy.runpod.net). Costs money: get the user's yes first.
Recipe: FLUX.1 dev fp8, 1024x1024, euler/simple, 28 steps, cfg 1, FluxGuidance 3.5, no negative prompt.
LoRA settings: stack = Ghibli-Art 0.6 + ghibsky_v2 0.6 (docs/recipes/runpod-models.md); art = Ghibli-Art 1.0 (tools/houses/houses.py)."""
import argparse, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request

DOC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "docs", "art", "wickwater-props.md")
LORAS = {"stack": [("Ghibli-Art.safetensors", 0.6), ("ghibsky_v2.safetensors", 0.6)], "art": [("Ghibli-Art.safetensors", 1.0)]}
ID = re.compile(r"^[a-z]{2}_[a-z]+_[a-z0-9_]+$")


def read_doc(path):
    text = open(path, encoding="utf-8").read()
    blocks = {m.group(1): m.group(2).strip() for m in re.finditer(r"```([a-z-]+)\n(.*?)```", text, re.S)}
    props = {}
    for line in text.splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")] if line.startswith("|") else []
        if len(cells) == 5 and ID.match(cells[0]):
            props[cells[0]] = {"route": cells[1], "tier": cells[2], "faction": cells[3], "subject": cells[4]}
    pairs = lambda b: dict(l.split(":", 1) for l in blocks[b].splitlines() if ":" in l)
    return {"prefix": blocks["prompt-prefix"], "suffix": blocks["prompt-suffix"],
            "regions": {k.strip(): v.strip() for k, v in pairs("prompt-regions").items()},
            "loras": {k.strip(): v.strip() for k, v in pairs("prompt-loras").items()},
            "trial": blocks["trial-set"].split(), "props": props}


def prompt(doc, pid, lora):
    p = doc["props"][pid]
    region = doc["regions"].get(pid[:2], "")
    return " ".join(x for x in (doc["loras"][lora], doc["prefix"], p["subject"] + ",", region, doc["suffix"]) if x)


def graph(text, name, seed, lora):
    g = {"1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}}}
    model, clip, n = ["1", 0], ["1", 1], 20
    for f, s in LORAS[lora]:
        g[str(n)] = {"class_type": "LoraLoader", "inputs": {"model": model, "clip": clip, "lora_name": f, "strength_model": s, "strength_clip": s}}
        model, clip, n = [str(n), 0], [str(n), 1], n + 1
    g.update({
        "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": clip, "text": text}},
        "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": clip, "text": ""}},
        "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1024, "height": 1024, "batch_size": 1}},
        "10": {"class_type": "KSampler", "inputs": {"model": model, "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["9", 0],
                                                     "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
        "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": f"pip/props/{name}"}}})
    return g


def call(base, path, data=None, raw=False, tries=4):
    for i in range(tries):
        try:
            req = urllib.request.Request(base + path, data=json.dumps(data).encode() if data is not None else None,
                                         headers={"Content-Type": "application/json", "User-Agent": "pip"})
            r = urllib.request.urlopen(req, timeout=300).read()
            return r if raw else json.loads(r)
        except urllib.error.HTTPError as e:
            if e.code in (502, 503, 504) and i < tries - 1:
                time.sleep(5); continue
            raise


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--set", choices=["trial", "tier1", "all"])
    a.add_argument("--ids", default="")
    a.add_argument("--loras", default="stack")
    a.add_argument("--seeds", default="101,202,303")
    a.add_argument("--pod"); a.add_argument("--out", default="prop_concepts")
    a.add_argument("--dry-run", action="store_true"); a.add_argument("--doc", default=DOC)
    a = a.parse_args()
    doc = read_doc(a.doc)
    props = doc["props"]
    ids = a.ids.split(",") if a.ids else doc["trial"] if a.set == "trial" else \
        [k for k, v in props.items() if a.set == "all" or v["tier"] == "1"] if a.set else []
    missing = [i for i in ids if i not in props]
    if missing or not ids:
        sys.exit(f"FAIL: no ids, or ids not in the doc: {missing}")
    ids = [i for i in ids if props[i]["route"] not in ("H", "K")]
    loras, seeds = a.loras.split(","), [int(s) for s in a.seeds.split(",")]
    for l in loras:
        if l not in LORAS or l not in doc["loras"]:
            sys.exit(f"FAIL: unknown lora setting {l}")
    jobs = [(i, l, s) for i in ids for l in loras for s in seeds]
    print(f"{len(ids)} props x {len(loras)} lora x {len(seeds)} seeds = {len(jobs)} images (about {len(jobs) * 30 // 60 + 5} min on a 4090)")
    if a.dry_run or not a.pod:
        for i in ids:
            for l in loras:
                print(f"\n[{i} | {l}] {prompt(doc, i, l)}")
        json.dumps(graph(prompt(doc, ids[0], loras[0]), "check", seeds[0], loras[0]))  # the graph builds
        print("\nOK dry run" if a.dry_run else "\nOK (no --pod given, nothing queued)")
        return
    base = f"https://{a.pod}-8188.proxy.runpod.net"
    os.makedirs(a.out, exist_ok=True)
    queued = []
    for i, l, s in jobs:
        name = f"{i}_{l}_s{s}"
        if os.path.exists(os.path.join(a.out, name + ".png")) and os.path.getsize(os.path.join(a.out, name + ".png")) > 0:
            continue
        queued.append((name, call(base, "/prompt", {"prompt": graph(prompt(doc, i, l), name, s, l)})["prompt_id"]))
    print("queued", len(queued), flush=True)
    for name, pid in queued:
        while True:
            h = call(base, f"/history/{pid}")
            if pid in h:
                break
            time.sleep(3)
        for o in h[pid]["outputs"].values():
            for im in o.get("images", []):
                q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im.get("subfolder", ""), "type": im.get("type", "output")})
                open(os.path.join(a.out, name + ".png"), "wb").write(call(base, "/view?" + q, raw=True))
        print("saved", name, flush=True)


if __name__ == "__main__":
    main()
