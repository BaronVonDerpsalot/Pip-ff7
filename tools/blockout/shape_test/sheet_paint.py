#!/usr/bin/env python3
"""Contact sheet: per scene, blockout depth | edges | painting(s), labelled.
usage: sheet_paint.py render_dir out.jpg title_cell_w  name=dir/file.png ...   (each arg: label=path-pattern with {sc} for the short scene id like a1)"""
import sys,os
from PIL import Image,ImageDraw
rd,out,W=sys.argv[1],sys.argv[2],int(sys.argv[3]); cells=[a.split('=',1) for a in sys.argv[4:]]
H=W*9//16; ids="a1 a2 a3 b1 b2 b3 b4 c1 c2 c3 c4 c5 c6".split()
sel=os.environ.get("ONLY"); ids=sel.split() if sel else ids
cols=2+len(cells); sh=Image.new('RGB',(cols*W,len(ids)*(H+16)),'#222'); d=ImageDraw.Draw(sh)
for r,i in enumerate(ids):
    y=r*(H+16); heads=["depth","edges"]+[c[0] for c in cells]
    paths=[f"{rd}/sc_t_{i}/depth.png",f"{rd}/sc_t_{i}/edges.png"]+[c[1].format(sc=i) for c in cells]
    for k,(h,p) in enumerate(zip(heads,paths)):
        d.text((k*W+3,y+2),f"{i}  {h}",fill='white')
        if os.path.exists(p): sh.paste(Image.open(p).convert('RGB').resize((W,H)),(k*W,y+16))
sh.save(out,quality=88)
