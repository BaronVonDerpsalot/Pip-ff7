#!/usr/bin/env python3
"""On the pod: depth (Depth Anything V2 Large) and SAM 3 text masks for each painting, by the kinds of object the blockout has.
usage: POD_URL=https://<pod>-8188.proxy.runpod.net sam_da.py summary.json paintings_dir out_dir [name ...]
summary.json: {scene: {objects:[{kind}], ...}}; paintings are <paintings_dir>/<scene>_<variant>.png; writes <out_dir>/<name>.da.png and <name>.sam.npz (kind__prompt -> mask 1344x768)."""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from podlib import upload, run, depth_anything
S = json.load(open(sys.argv[1])); pd, od = sys.argv[2], sys.argv[3]; os.makedirs(od, exist_ok=True)
PROMPTS = {"house": ["timber house"], "stall": ["market stall"], "tree": ["tree"], "fountain": ["stone fountain"], "lamp": ["lamp post"], "barrel": ["wooden barrel"],
           "crate": ["wooden crate"], "fence": ["wooden fence"], "bush": ["bush"], "rock": ["rock"], "stone": ["stone pillar"], "post": ["wooden post"], "block": ["wooden building"]}
OVERRIDE = {"organ_courtyard": {"block": ["organ pipes"]}, "treaty_stone": {"block": ["carved stone"], "stone": ["carved stone"]}, "toads_gate": {"block": ["wooden gate"]},
            "dumpling_stand": {"block": ["wooden counter"]}, "old_willow": {"tree": ["willow tree"]},
            "hall_square": {"block": ["grand timber hall"]}, "bandstand_green": {"block": ["bandstand"]}}
names = sys.argv[4:] or sorted(f[:-4] for f in os.listdir(pd) if f.endswith(".png"))
for nm in names:
    slug = nm.rsplit("_", 1)[0]; path = os.path.join(pd, nm + ".png")
    if os.path.exists(f"{od}/{nm}.sam.npz") and os.path.exists(f"{od}/{nm}.da.png"): continue
    da = depth_anything(path, nm); da.save(f"{od}/{nm}.da.png")
    n = upload(path, "sam_" + nm + ".png"); out = {}
    kinds = sorted({o["kind"] for o in S[slug]["objects"]})
    for kind in kinds:
        for text in OVERRIDE.get(slug, {}).get(kind, PROMPTS.get(kind, [kind])):
            w = {"1": {"class_type": "LoadImage", "inputs": {"image": n}},
                 "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
                 "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "text_prompt": text, "confidence_threshold": 0.25, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0}},
                 "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
                 "8": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": "pip/wick/sam_" + nm + "_" + kind}}}
            try: m = np.asarray(run(w, wait=400)[0].convert("L")) > 127
            except SystemExit as e: print(nm, kind, str(e)[:200]); m = np.zeros((768, 1344), bool)
            out[kind + "__" + text.replace(" ", "_")] = m; print(nm, kind, text, int(m.sum()), flush=True)
    np.savez_compressed(f"{od}/{nm}.sam.npz", **out)
