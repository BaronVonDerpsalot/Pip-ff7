#!/usr/bin/env python3
"""On the pod: SAM 3 text masks for generic props the blockout may not have (bench, signboard, statue, pillar, planter, stump, crate, wooden box),
confidence 0.3, as the segmentation survey (docs/plans/segmentation-survey-2026-12-17.md) recommends. THE-161.
usage: POD_URL=https://<pod>-8188.proxy.runpod.net sam_extra.py paintings_dir out_dir name [name ...]   (name = <slug>_s<seed>, no .png)
writes <out_dir>/<name>.extra.npz (noun -> mask 1344x768)."""
import sys, os, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "blockout", "paint_test"))
from podlib import upload, run
pd, od = sys.argv[1], sys.argv[2]; os.makedirs(od, exist_ok=True)
# nouns come from tools/wick_paint/sam_nouns.json (the safety net, grows as paintings show misses); a noun joins only after its mask has been seen to work
import json
NOUNS = [n["noun"] for n in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sam_nouns.json")))["nouns"]]
for nm in sys.argv[3:]:
    if os.path.exists(f"{od}/{nm}.extra.npz"): continue
    n = upload(os.path.join(pd, nm + ".png"), "ex_" + nm + ".png"); out = {}
    for text in NOUNS:
        w = {"1": {"class_type": "LoadImage", "inputs": {"image": n}},
             "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
             "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "text_prompt": text, "confidence_threshold": 0.3, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0}},
             "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
             "8": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": "pip/wick/ex_" + nm + "_" + text.replace(" ", "_")}}}
        try: m = np.asarray(run(w, wait=400)[0].convert("L")) > 127
        except SystemExit as e: print(nm, text, str(e)[:200]); m = np.zeros((768, 1344), bool)
        out[text.replace(" ", "_")] = m; print(nm, text, int(m.sum()), flush=True)
    np.savez_compressed(f"{od}/{nm}.extra.npz", **out)
