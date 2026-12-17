from PIL import Image, ImageDraw
import json, os
S=json.load(open('summary.json')); names=list(S)
def sheet(group, out, cw=320):
    ch=cw*9//16; W=Image.new('RGB',(cw*4, (ch+14)*len(group)),'white'); d=ImageDraw.Draw(W)
    for r,n in enumerate(group):
        sub=os.listdir(f'renders/{n}_on')[0]
        cols=[Image.open(f'renders/{n}_on/{sub}/color.png'),Image.open(f'paint/{n}_depth.png'),Image.open(f'paint/{n}_on.png'),Image.open(f'paint/{n}_off.png')]
        for c,im in enumerate(cols): W.paste(im.convert('RGB').resize((cw,ch)),(c*cw,r*(ch+14)+14))
        d.text((4,r*(ch+14)+1),f'{n}: blockout | depth-only 0.7 | colour start, cobbles ON | colour start, cobbles OFF',fill='black')
    W.save(out)
sheet(names[:5],'sheet_a.png'); sheet(names[5:],'sheet_b.png')
