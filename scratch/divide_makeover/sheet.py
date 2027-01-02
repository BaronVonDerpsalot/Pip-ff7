import sys,glob,os
from PIL import Image
out=sys.argv[1];f=sys.argv[2:];W,H=500,281
s=Image.new('RGB',(W*2,H*((len(f)+1)//2)))
for i,n in enumerate(f): s.paste(Image.open(n).resize((W,H)),(W*(i%2),H*(i//2)))
s.save(out,quality=85)
