"""Metrics for the LoRA bake-off (CPU). For every lora/<scene>__<cond>__<config>.png:
  sharp  = variance of the Laplacian (grey, native size)
  sat    = mean HSV saturation
  ghibli = CLIP softmax share of "a Studio Ghibli animated film background painting" against "a flat grey 3D blockout render"
           and "a photograph"
  depthr = |Pearson r| between Depth Anything V2 small on the painting and the blockout's depth render (camera/layout match)
usage: python3 lora_metrics.py  -> lora_metrics.json"""
import os, sys, json, glob, numpy as np, torch, cv2
from PIL import Image
from transformers import CLIPModel, CLIPProcessor, pipeline
R = "/home/user/rt/renders"; SID = {"market_square": "sd56f9v", "old_willow": "sr1epnq", "toads_gate": "s15wp4k"}
BO = {"std": {"market_square": "xraised", "old_willow": "z3r", "toads_gate": "xraised"}, "stress": {k: "flat" for k in SID}}
torch.set_num_threads(os.cpu_count())
clip = CLIPModel.from_pretrained("openai/clip-vit-base-patch32").eval(); cp = CLIPProcessor.from_pretrained("openai/clip-vit-base-patch32")
dpt = pipeline("depth-estimation", model="depth-anything/Depth-Anything-V2-Small-hf", device=-1)
TXT = ["a Studio Ghibli animated film background painting", "a flat grey 3D blockout render", "a photograph"]
out = json.load(open("lora_metrics.json")) if os.path.exists("lora_metrics.json") else {}
for f in sorted(glob.glob("lora/*.png")):
    k = os.path.basename(f)[:-4]
    if k in out: continue
    sc, cond, cfg = k.split("__"); img = Image.open(f).convert("RGB"); a = np.array(img)
    g = cv2.cvtColor(a, cv2.COLOR_RGB2GRAY); sharp = float(cv2.Laplacian(g, cv2.CV_64F).var())
    sat = float(cv2.cvtColor(a, cv2.COLOR_RGB2HSV)[..., 1].mean() / 255)
    with torch.no_grad():
        o = clip(**cp(text=TXT, images=img, return_tensors="pt", padding=True)); p = o.logits_per_image.softmax(-1)[0].tolist()
    d = np.array(dpt(img)["depth"]).astype(float); d = cv2.resize(d, (1344, 768))
    gt = np.array(Image.open(f"{R}/{sc}_{BO[cond][sc]}/{SID[sc]}/depth.png").convert("L")).astype(float)
    r = float(abs(np.corrcoef(d.ravel(), gt.ravel())[0, 1]))
    out[k] = dict(sharp=round(sharp, 1), sat=round(sat, 3), ghibli=round(p[0], 3), grey3d=round(p[1], 3), photo=round(p[2], 3), depthr=round(r, 3))
    print(k, out[k], flush=True); json.dump(out, open("lora_metrics.json", "w"))
