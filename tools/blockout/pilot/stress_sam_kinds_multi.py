import sys, numpy as np
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from podlib import *
PAINT='stress/paint_g/g6_s303.png'
PR={"fountain":["stone fountain"],"stall":["market stall","white canopy stall","wooden stall"],"house":["timber house"],"tree":["tree"],"arch":["stone archway"],"fence":["wooden fence"],"pergola":["wooden pergola"],"wall":["stone wall"],"platform":["stone step"],"crate":["wooden crate"],"barrel":["barrel"],"lamp":["lamp post"]}
n=upload(PAINT,"sam_g_in.png"); out={}
for kind,texts in PR.items():
  for ti,text in enumerate(texts):
    w={"1":{"class_type":"LoadImage","inputs":{"image":n}},
     "2":{"class_type":"TBGSAM3ModelLoaderAdvanced","inputs":{"model_source":"local (auto-download)","device":"cuda"}},
     "3":{"class_type":"TBGSam3Segmentation","inputs":{"sam3_model":["2",0],"image":["1",0],"confidence_threshold":0.25,"pipeline_mode":"all","detect_all":True,"max_detections":50,"instances":False,"crop_factor":1.5,"min_size":1,"fill_holes":False,"edge_feather":0,"text_prompt":text}},
     "4":{"class_type":"MaskToImage","inputs":{"mask":["3",5]}},
     "8":{"class_type":"SaveImage","inputs":{"images":["4",0],"filename_prefix":"pip/pilot/g_"+kind}}}
    try: o=run(w,wait=400); m=np.asarray(o[0].convert('L'))>127
    except SystemExit as e: print(kind,text,str(e)[:100]); m=np.zeros((768,1344),bool)
    out["%s__%d"%(kind,ti)]=m; print(kind,text,int(m.sum()),flush=True)
np.savez_compressed('stress/sam_kinds_g.npz',**out)
