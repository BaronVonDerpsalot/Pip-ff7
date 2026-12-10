"""Step 1 of "Depth occlusion" (recipes/screens-layering.md) for many paintings at once, from a cloud thread.

Same ComfyUI nodes and settings as pod_occlusion.py (Depth Anything V2 Large on the whole painting, one TBG SAM 3
run per thing), but driven over the pod's proxy URL like tools/screens/bulk_paint.py, so it needs no terminal on
the pod. Each screen's things are its "`/occlusion` SAM 3 terms" line in docs/story/screen-prompts.md (or
branching-specs.md). Writes <out>/<id>_occ.zip with the file names comfy_import.py reads.

    python tools/depth/remote_occlusion.py --url https://<pod>-8188.proxy.runpod.net --out <dir> <painting.png> ...

Only playable and layout screens have terms; stills are skipped. Skips ids whose zip already exists.
"""
import argparse, io, json, os, re, sys, time, urllib.parse, zipfile

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "screens"))
from bulk_paint import Comfy, MD, BRANCHING  # noqa: E402
from PIL import Image  # noqa: E402


def terms():
    out = {}
    for path in (MD, BRANCHING):
        if not os.path.exists(path):
            continue
        md = open(path, encoding="utf-8").read()
        for block in re.split(r"\n(?=### )", md):
            ids = re.findall(r"`([a-z0-9_]+)`", block.split("\n", 1)[0])
            m = re.search(r"`/occlusion` SAM 3 terms[^:]*: ([^\n]+?)\.?\n", block + "\n")
            if m:
                for sid in ids:
                    out[sid] = [t.strip() for t in m.group(1).split(",") if t.strip()]
    return out


# Walkable surfaces, asked for by the wiring thread (2026-12-09): run on every screen, an empty mask is harmless.
WALKABLE = ["dirt path", "wooden boardwalk", "footbridge", "stepping stones", "wooden deck"]


def slug(p):
    return re.sub(r"[^a-z0-9]+", "_", p.lower()).strip("_")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--suffix", default="", help="e.g. _wide: zip is <id>_wide_occ.zip when --normal has a painting with the same id")
    ap.add_argument("--normal", help="folder of normal paintings, for --suffix")
    ap.add_argument("--walk", help="extra walkable SAM words, comma-separated (e.g. stone path,flagstones,ground)")
    ap.add_argument("--force", action="store_true", help="redo zips that exist (rerolls)")
    ap.add_argument("paintings", nargs="+")
    a = ap.parse_args()
    c = Comfy(a.url)
    things = terms()
    os.makedirs(a.out, exist_ok=True)
    for path in a.paintings:
        sid = os.path.splitext(os.path.basename(path))[0]
        tag = a.suffix if a.suffix and a.normal and os.path.exists(os.path.join(a.normal, sid + ".png")) else ""
        zpath = os.path.join(a.out, sid + tag + "_occ.zip")
        if sid not in things or (os.path.exists(zpath) and not a.force):
            continue
        t0 = time.time()
        img = c.upload(Image.open(path).convert("RGB"), f"pip_{sid}.png")
        prefix = f"pip/comfy_{sid}/{sid}"
        load = {"class_type": "LoadImage", "inputs": {"image": img}}
        depth = {"1": load,
                 "2": {"class_type": "DownloadAndLoadDepthAnythingV2Model", "inputs": {"model": "depth_anything_v2_vitl_fp16.safetensors"}},
                 "3": {"class_type": "DepthAnything_V2", "inputs": {"da_model": ["2", 0], "images": ["1", 0]}},
                 "4": {"class_type": "SaveImage", "inputs": {"images": ["3", 0], "filename_prefix": f"{prefix}_depth_dav2l"}}}

        def sam(p):
            return {"1": load,
                    "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
                    "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "confidence_threshold": 0.3,
                          "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5,
                          "min_size": 1, "fill_holes": False, "edge_feather": 0, "text_prompt": p}},
                    "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
                    "5": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": f"{prefix}_sam3_{slug(p)}_mask"}}}
        jobs = [("depth", c.req("/prompt", json.dumps({"prompt": depth}).encode())["prompt_id"])]
        walk = WALKABLE + (a.walk.split(",") if a.walk else [])
        words = things[sid] + [w for w in walk if w not in things[sid]]
        jobs += [(p, c.req("/prompt", json.dumps({"prompt": sam(p)}).encode())["prompt_id"]) for p in words]
        with zipfile.ZipFile(zpath + ".part", "w") as z:
            for name, pid in jobs:
                while True:
                    h = c.req(f"/history/{pid}")
                    if pid in h:
                        break
                    time.sleep(3)
                st = h[pid]["status"]
                if st.get("status_str") == "error":
                    print(sid, name, "ERROR", json.dumps(st)[:300], flush=True)
                    continue
                for o in h[pid]["outputs"].values():
                    for i in o.get("images", []):
                        q = urllib.parse.urlencode({"filename": i["filename"], "subfolder": i["subfolder"], "type": "output"})
                        z.writestr(i["filename"], c.req("/view?" + q, raw=True))
        os.replace(zpath + ".part", zpath)
        print(sid, "done", len(jobs), "jobs", round(time.time() - t0), "s", flush=True)


if __name__ == "__main__":
    main()
