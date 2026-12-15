import sys, json; sys.path.insert(0,'/home/user/pilot/tools')
from podlib import *
from groups import *
import cv2, numpy as np
PAINT = sys.argv[1] if len(sys.argv) > 1 else 'paint/d70_s101.png'
G, k = load('out_pond_fit/sgecbsi', 'pond_fit.spec.json')
img = cv2.imread(PAINT)
PR = {"house":"timber house","stall":"market stall","tree":"tree","fountain":"stone fountain","lamp":"lamp post","barrel":"barrel","crate":"wooden crate"}
# SAM text instances per kind
n = upload(PAINT, "snap_in.png")
sam = {}
for kind, text in PR.items():
    w = {"1": {"class_type": "LoadImage", "inputs": {"image": n}},
     "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
     "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "confidence_threshold": 0.25, "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5, "min_size": 1, "fill_holes": False, "edge_feather": 0, "text_prompt": text}},
     "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
     "8": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": "pip/pilot/snap_" + kind}}}
    try: o = run(w)
    except SystemExit as e: print(kind, str(e)[:200]); o = []
    sam[kind] = [np.asarray(i.convert('L')) > 127 for i in o]
    from scipy.ndimage import label
    lab,nn = label(sam[kind][0]) if o else (None,0)
    sam[kind] = [lab==i for i in range(1,nn+1) if (lab==i).sum()>300]
    print(kind, 'SAM instances', len(sam[kind]), [int(m.sum()) for m in sam[kind]][:12], flush=True)
import pickle; pickle.dump(sam, open('sam_inst.pkl', 'wb'))
