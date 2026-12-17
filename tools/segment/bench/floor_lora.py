"""SAM 3 floor compatibility for the LoRA bake-off (CPU, resumable). For every lora/<scene>__std__<config>.png:
SAM 3 text "ground" + "path" (conf 0.3) -> floor mask; IoU / precision / recall against the blockout floor (outer, ground, path roles).
-> lora_floor.json"""
import os, sys, json, glob, numpy as np, torch
from PIL import Image
from transformers import Sam3Model, Sam3Processor
R = "/home/user/rt/renders"; SID = {"market_square": "sd56f9v", "old_willow": "sr1epnq", "toads_gate": "s15wp4k"}
BO = {"market_square": "xraised", "old_willow": "z3r", "toads_gate": "xraised"}
M = "jetjodh/sam3"; proc = Sam3Processor.from_pretrained(M); model = Sam3Model.from_pretrained(M).eval(); torch.set_num_threads(os.cpu_count())
def gt(sc):
    d = f"{R}/{sc}_{BO[sc]}/{SID[sc]}"; idx = json.load(open(d + "/index.json")); im = np.array(Image.open(d + "/index.png").convert("RGB")).astype(int)
    fl = np.zeros(im.shape[:2], bool)
    for e in idx:
        if e["role"] in ("outer", "ground", "path"): fl |= np.abs(im - np.array(e["color"])).sum(2) <= 2
    return fl
out = json.load(open("lora_floor.json")) if os.path.exists("lora_floor.json") else {}
for f in sorted(glob.glob("lora/*__std__*.png")):
    k = os.path.basename(f)[:-4]
    if k in out: continue
    sc = k.split("__")[0]; img = Image.open(f).convert("RGB"); W, H = img.size; p = np.zeros((H, W), bool)
    for n in ("ground", "path"):
        inp = proc(images=img, text=n, return_tensors="pt")
        with torch.no_grad(): o = model(**inp)
        r = proc.post_process_instance_segmentation(o, threshold=0.3, mask_threshold=0.5, target_sizes=inp["original_sizes"].tolist())[0]
        for m in r["masks"]: p |= m.numpy().astype(bool)
    g = gt(sc); i = (p & g).sum()
    out[k] = dict(iou=round(float(i / (p | g).sum()), 3), prec=round(float(i / max(p.sum(), 1)), 3), rec=round(float(i / g.sum()), 3), share=round(float(p.mean()), 3))
    print(k, out[k], flush=True); json.dump(out, open("lora_floor.json", "w"))
