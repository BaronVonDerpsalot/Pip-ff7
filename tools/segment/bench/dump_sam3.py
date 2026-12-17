#!/usr/bin/env python3
"""Save every SAM 3 text mask (score >= 0.2) per noun and scene, for precision analysis. CPU is fine (slow).
  python3 dump_sam3.py <img_dir> <out.npz-dir> [noun,noun,...]"""
import sys, os, json, numpy as np, torch
from PIL import Image
from transformers import Sam3Model, Sam3Processor
IMG, OUT = sys.argv[1], sys.argv[2]
NOUNS = (sys.argv[3].split(",") if len(sys.argv) > 3 else ["house", "building", "market stall", "crate", "wooden box", "barrel",
         "lamp post", "fence", "wall", "fountain", "statue", "tree", "bench", "planter", "stump", "signboard", "pillar", "rock", "bush"])
os.makedirs(OUT, exist_ok=True)
M = os.environ.get("SAM3", "jetjodh/sam3")
proc = Sam3Processor.from_pretrained(M); model = Sam3Model.from_pretrained(M).eval()
torch.set_num_threads(os.cpu_count())
for scene in ["market_square", "old_willow", "toads_gate"]:
    img = Image.open(os.path.join(IMG, scene + ".webp")).convert("RGB"); recs = []; packs = []
    for n in NOUNS:
        inp = proc(images=img, text=n, return_tensors="pt")
        with torch.no_grad(): out = model(**inp)
        r = proc.post_process_instance_segmentation(out, threshold=0.2, mask_threshold=0.5, target_sizes=inp["original_sizes"].tolist())[0]
        for m, s in zip(r["masks"].numpy(), r["scores"].numpy()):
            m = m.astype(bool)
            if m.sum() < 30: continue
            ys, xs = np.where(m); recs.append(dict(noun=n, score=float(s), box=[int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1], area=int(m.sum())))
            packs.append(np.packbits(m))
        print(scene, n, len(recs), flush=True)
    json.dump(recs, open(os.path.join(OUT, scene + ".json"), "w")); np.savez_compressed(os.path.join(OUT, scene + "_masks.npz"), *packs)
