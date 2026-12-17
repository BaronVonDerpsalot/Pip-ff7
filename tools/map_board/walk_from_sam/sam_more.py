import sys,os,numpy as np
sys.path.insert(0,'/tmp/pt')
from podlib import upload,run
from PIL import Image
os.makedirs('/tmp/roads2',exist_ok=True)
jobs={'market_square':["paving","plaza","dirt road","stone road","paved road"],'treaty_stone':["dirt trail","dirt road"]}
for nm,texts in jobs.items():
    n=upload(f'/tmp/paint/{nm}.png','walk_'+nm+'.png')
    for text in texts:
        w={"1":{"class_type":"LoadImage","inputs":{"image":n}},
         "2":{"class_type":"TBGSAM3ModelLoaderAdvanced","inputs":{"model_source":"local (auto-download)","device":"cuda"}},
         "3":{"class_type":"TBGSam3Segmentation","inputs":{"sam3_model":["2",0],"image":["1",0],"text_prompt":text,"confidence_threshold":0.25,"pipeline_mode":"all","detect_all":True,"max_detections":50,"instances":False,"crop_factor":1.5,"min_size":1,"fill_holes":False,"edge_feather":0}},
         "4":{"class_type":"MaskToImage","inputs":{"mask":["3",5]}},
         "8":{"class_type":"SaveImage","inputs":{"images":["4",0],"filename_prefix":"pip/wick/walkx_"+nm}}}
        try:
            m=np.asarray(run(w,wait=300)[0].convert("L"))>127
        except SystemExit as e:
            print(nm,text,str(e)[:200]);m=np.zeros((768,1344),bool)
        Image.fromarray((m*255).astype('uint8')).save(f'/tmp/roads2/{nm}__{text.replace(" ","_")}.png');print(nm,text,int(m.sum()),flush=True)
