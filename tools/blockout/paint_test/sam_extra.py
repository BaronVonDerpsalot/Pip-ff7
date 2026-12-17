#!/usr/bin/env python3
"""Add one more SAM 3 text prompt for a kind to existing <name>.sam.npz files (second chance for kinds SAM found nothing for).
usage: POD_URL=... sam_extra.py summary.json paintings_dir sam_dir kind "text prompt" [name ...]"""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from podlib import upload, run
S = json.load(open(sys.argv[1])); pd, od, kind, text = sys.argv[2:6]
names = sys.argv[6:] or sorted(f[:-4] for f in os.listdir(pd) if f.endswith(".png"))
key = kind + "__" + text.replace(" ", "_")
for nm in names:
    slug = nm.rsplit("_", 1)[0]; f = f"{od}/{nm}.sam.npz"
    if not os.path.exists(f) or kind not in {o["kind"] for o in S[slug]["objects"]}: continue
    cur = dict(np.load(f))
    if key in cur: continue
    n = upload(os.path.join(pd, nm + ".png"), "sam_" + nm + ".png")
    w = {"1": {"class_type": "LoadImage", "inputs": {"image": n}},
         "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
         "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "text_prompt": text, "confidence_threshold": 0.25, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0}},
         "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
         "8": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": "pip/wick/samx_" + nm + "_" + kind}}}
    try: m = np.asarray(run(w, wait=400)[0].convert("L")) > 127
    except SystemExit as e: print(nm, kind, str(e)[:200]); m = np.zeros((768, 1344), bool)
    cur[key] = m; np.savez_compressed(f, **cur); print(nm, kind, text, int(m.sum()), flush=True)
