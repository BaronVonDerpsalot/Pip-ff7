#!/usr/bin/env python3
"""Contact sheet of depth + edges for each test scene. usage: sheet_guides.py render_dir out.jpg"""
import sys,glob,os
from PIL import Image,ImageDraw
d,out=sys.argv[1:3]; ids=sorted(glob.glob(d+'/sc_t_*')); W,H=256,146; cols=3
rows=(len(ids)+cols-1)//cols; sh=Image.new('RGB',(cols*2*W,rows*(H+14)),'#222'); dr=ImageDraw.Draw(sh)
for i,p in enumerate(ids):
    x,y=(i%cols)*2*W,(i//cols)*(H+14)
    for k,n in enumerate(['depth','edges']): sh.paste(Image.open(f'{p}/{n}.png').convert('RGB').resize((W,H)),(x+k*W,y+14))
    dr.text((x+3,y+1),os.path.basename(p)[3:],fill='white')
sh.save(out,quality=85)
