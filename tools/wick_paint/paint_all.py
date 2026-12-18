"""Paint board scenes on the RunPod ComfyUI pod, then measure them for the automatic check (THE-161).
  POD_URL=https://<pod>-8188.proxy.runpod.net python3 paint_all.py paint <meta.json> <renders_dir> <out_dir> <seed> [--only a,b] [--max-min 30]
  POD_URL=... python3 paint_all.py analyse <out_dir> [--only a,b]
paint: the settled stack (Ghibli-Art 0.6 + Ghibsky 0.6, Union Pro depth 0.7 ending 0.6, depth only, 1344x768, 28 steps), prompt from
prompts.py; writes <out>/<slug>_s<seed>.png. A painting is written to a .part file and renamed only once it decodes, so a cut-off run
never leaves an empty PNG that later runs would skip (the 0-byte trap of 2026-12-17). Stops starting new work after --max-min.
analyse: Depth Anything V2 Large (<name>.da.png) and SAM 3 road|path masks (<name>.road.npz) for every painting not yet done.
Paint all first, then analyse: mixing FLUX and SAM on one 4090 thrashes memory (comfyui.md, gotcha 6)."""
import io, json, os, sys, time, urllib.parse, urllib.request
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "segment", "bench"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
_argv = sys.argv; sys.argv = [_argv[0], os.environ.get('TMPDIR', '/tmp'), os.environ.get('TMPDIR', '/tmp')]
import sweep_paint as sp  # reads sys.argv at import, so it gets two harmless dirs
sys.argv = _argv
import prompts
def arg(flag, default=None):
    return sys.argv[sys.argv.index(flag) + 1] if flag in sys.argv else default
ONLY = [s for s in (arg("--only") or "").split(",") if s]; MAXM = float(arg("--max-min", "30")); T0 = time.time()
def timeup(): return (time.time() - T0) / 60 > MAXM
def good(p):
    try: return os.path.getsize(p) > 1000 and Image.open(p).size == (1344, 768)
    except Exception: return False
def save_atomic(dst, data):
    tmp = dst + ".part"; open(tmp, "wb").write(data)
    Image.open(io.BytesIO(data)).verify(); os.replace(tmp, dst)
def free():  # /free answers with an empty body
    urllib.request.urlopen(urllib.request.Request(sp.URL + "/free", data=json.dumps({"unload_models": True, "free_memory": True}).encode(), headers={**sp.H, "Content-Type": "application/json"}), timeout=60).read()
def sam(name_up, text, tag):
    w = {"1": {"class_type": "LoadImage", "inputs": {"image": name_up}},
         "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
         "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "text_prompt": text, "confidence_threshold": 0.25, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0}},
         "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
         "8": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": "pip/wickall/sam_" + tag}}}
    return np.asarray(Image.open(io.BytesIO(sp.run(w))).convert("L")) > 127
def depth(name_up, tag):
    w = {"1": {"class_type": "LoadImage", "inputs": {"image": name_up}},
         "2": {"class_type": "DownloadAndLoadDepthAnythingV2Model", "inputs": {"model": "depth_anything_v2_vitl_fp16.safetensors", "precision": "auto"}},
         "3": {"class_type": "DepthAnything_V2", "inputs": {"da_model": ["2", 0], "images": ["1", 0]}},
         "4": {"class_type": "SaveImage", "inputs": {"images": ["3", 0], "filename_prefix": "pip/wickall/da_" + tag}}}
    return Image.open(io.BytesIO(sp.run(w))).convert("L")
if sys.argv[1] == "paint":
    meta_f, rd, out, seed = sys.argv[2], sys.argv[3], sys.argv[4], int(sys.argv[5]); os.makedirs(out, exist_ok=True)
    M = json.load(open(meta_f))
    for s in (ONLY or [k for k, v in M.items() if v.get("env") != "int"]):
        dst = f"{out}/{s}_s{seed}.png"
        if good(dst): continue
        if timeup(): print("time cap reached", flush=True); break
        t = time.time(); d = sp.upload(f"{rd}/{s}/depth.png", f"wa_{s}_depth.png")
        save_atomic(dst, sp.run(sp.wf(prompts.build(M[s]), d, d, 0.0, [("Ghibli-Art.safetensors", 0.6), ("ghibsky_v2.safetensors", 0.6)], f"pip/wickall/{s}_s{seed}", seed)))
        print(s, seed, "%.0fs" % (time.time() - t), flush=True)
elif sys.argv[1] == "analyse":
    # queued in bulk, one model at a time (all depth, then all road, then all path), so nothing reloads between calls
    from concurrent.futures import ThreadPoolExecutor
    out = sys.argv[2]; free()
    names = sorted(f[:-4] for f in os.listdir(out) if f.endswith(".png") and not f.endswith(".da.png") and good(f"{out}/{f}"))
    if ONLY: names = [n for n in names if n.rsplit("_s", 1)[0] in ONLY or n in ONLY]
    names = [n for n in names if not (os.path.exists(f"{out}/{n}.road.npz") and os.path.exists(f"{out}/{n}.da.png"))]
    with ThreadPoolExecutor(6) as ex: ups = dict(zip(names, ex.map(lambda n: sp.upload(f"{out}/{n}.png", f"wa_an_{n}.png"), names)))
    def submit(w): return sp.call("/prompt", json.dumps({"prompt": w}).encode())["prompt_id"]
    def fetch(pid):
        while True:
            h = json.load(urllib.request.urlopen(urllib.request.Request(f"{sp.URL}/history/{pid}", headers=sp.H), timeout=60))
            if pid in h: break
            time.sleep(1.5)
        im = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
        q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"], "type": im["type"]})
        return Image.open(io.BytesIO(urllib.request.urlopen(urllib.request.Request(f"{sp.URL}/view?{q}", headers=sp.H), timeout=120).read()))
    sp.run_orig = sp.run; got = {}
    for job in ("da", "road", "path"):
        if timeup(): print("time cap reached", flush=True); break
        t = time.time(); pids = {}
        for n in names:
            capture = {}
            sp.run = lambda w, capture=capture: capture.setdefault("w", w) and b""
            try: (depth if job == "da" else (lambda u, tag: sam(u, job, tag)))(ups[n], f"{n}_{job}")
            except Exception: pass
            pids[n] = submit(capture["w"])
        sp.run = sp.run_orig
        with ThreadPoolExecutor(6) as ex: res = dict(zip(pids, ex.map(fetch, pids.values())))
        for n, im in res.items(): got.setdefault(n, {})[job] = im
        print(job, len(names), "%.0fs" % (time.time() - t), flush=True)
    for n, g in got.items():
        if len(g) < 3: continue
        g["da"].convert("L").save(f"{out}/{n}.da.png")
        np.savez_compressed(f"{out}/{n}.road.npz", **{k: np.asarray(g[k].convert("L")) > 127 for k in ("road", "path")})
    print("analysed", len([g for g in got.values() if len(g) == 3]), flush=True)
