#!/usr/bin/env python3
"""SAM 3 road masks for finished paintings, for the road-count check (roads.py).
usage: POD_URL=https://<pod>-8188.proxy.runpod.net roads_sam.py paintings_dir out_dir [name ...]
Writes <out_dir>/<name>.road.npz with keys road, path, street (1344x768 bool)."""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from podlib import upload, run
pd, od = sys.argv[1], sys.argv[2]; os.makedirs(od, exist_ok=True)
names = sys.argv[3:] or sorted(f[:-4] for f in os.listdir(pd) if f.endswith(".png"))
for nm in names:
    if os.path.exists(f"{od}/{nm}.road.npz"): continue
    n = upload(os.path.join(pd, nm + ".png"), "road_" + nm + ".png"); out = {}
    for text in ["road", "path", "street"]:
        w = {"1": {"class_type": "LoadImage", "inputs": {"image": n}},
             "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
             "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "text_prompt": text, "confidence_threshold": 0.25, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0}},
             "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
             "8": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": "pip/wick/road_" + nm}}}
        try: m = np.asarray(run(w, wait=400)[0].convert("L")) > 127
        except SystemExit as e: print(nm, text, str(e)[:200]); m = np.zeros((768, 1344), bool)
        out[text] = m; print(nm, text, int(m.sum()), flush=True)
    np.savez_compressed(f"{od}/{nm}.road.npz", **out)
