import sys, json, numpy as np, torch
from PIL import Image
from transformers import Sam3Model, Sam3Processor
M="jetjodh/sam3"; proc=Sam3Processor.from_pretrained(M); model=Sam3Model.from_pretrained(M).eval()
torch.set_num_threads(__import__("os").cpu_count())
NOUNS=["ground","grass","path","paving"]
for sc in ["market_square","old_willow","toads_gate"]:
  for v in ["A_raised_d70","E_raised_d70_end60"]:
    img=Image.open(f"/home/user/rt/paint/{sc}__{v}.png").convert("RGB"); out={}
    for n in NOUNS:
        inp=proc(images=img,text=n,return_tensors="pt")
        with torch.no_grad(): o=model(**inp)
        r=proc.post_process_instance_segmentation(o,threshold=0.2,mask_threshold=0.5,target_sizes=inp["original_sizes"].tolist())[0]
        out[n]=[(float(s),np.packbits(m.numpy().astype(bool))) for m,s in zip(r["masks"],r["scores"])]
        print(sc,v,n,len(out[n]),[round(s,2) for s,_ in out[n]],flush=True)
    np.savez_compressed(f"/home/user/rt/floor/{sc}__{v}.npz",**{f"{n}_s":np.array([s for s,_ in out[n]]) for n in NOUNS},**{f"{n}_m":np.array([m for _,m in out[n]]) for n in NOUNS if out[n]})
