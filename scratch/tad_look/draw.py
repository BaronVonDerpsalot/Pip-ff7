import base64,io,sys
from PIL import Image
OUT='#4a2c1e'
def P(d,f,w=4,extra=''): return f'<path d="{d}" fill="{f}" stroke="{OUT}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
def Ln(d,c=OUT,w=4,extra=''): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'
def E(x,y,rx,ry,f,w=4,s=OUT,extra=''): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{f}" stroke="{s}" stroke-width="{w}" {extra}/>'
LEA,LEAD,LEAL='#8a5533','#6d4027','#a66d44'
CREAM='#f6ead0'; YEL='#e6a63c'; RED='#c8452f'
def foot(x,L,feathered,F):
    s=''
    s+=P(f'M{x-6},{-L} L{x-5},-12 L{x+7},-12 L{x+8},{-L} Z',YEL)
    s+=P(f'M{x-6},-16 q-18,6 -24,12 q2,6 12,4 l12,-5 q2,8 14,8 q10,0 9,-6 q12,6 24,4 q8,-3 2,-9 q-16,-12 -36,-10 z',YEL)
    if feathered:
        s+=P(f'M{x-13},{-L} q-16,{L*.55} -20,{L-8} q10,2 14,-5 q6,8 15,3 q8,6 14,-2 q8,3 12,-2 q-6,{-L*.5} -8,{-L+6} z',F)
    return s
def tail(x,y,k,cols,droop=0):
    s=''
    for i,(dx,dy,w) in enumerate([(-150,-20+droop,26),(-140,-85+droop,28),(-105,-135+droop,28),(-60,-150+droop,26)]):
        dx*=k;dy*=k;w*=k
        s+=P(f'M{x},{y} C{x+dx*.4},{y+dy*1.25-w} {x+dx},{y+dy-w} {x+dx},{y+dy+w*2.2} C{x+dx*.72},{y+dy+w} {x+dx*.5},{y+dy*.6+w} {x},{y+22*k} Z',cols[i%len(cols)])
    return s
def head(x,y,S,F,FL,comb,brow,tache,eye='open',worn=0):
    a=[]
    lid=[1.12,.8,.5,.62][worn]
    TC=[CREAM,'#8a4a2a','#6b3a24','#8a4a2a'][worn]; BC=[CREAM,'#7a3f24','#5e3220','#7a3f24'][worn]
    if comb=='tall':
        a.append(P('M-34,-50 C-52,-84 -40,-104 -26,-88 C-28,-122 -4,-128 0,-98 C8,-128 32,-118 24,-90 C40,-100 46,-78 30,-52 Z',RED))
    elif comb=='flop':
        a.append(P('M-26,-54 C-30,-90 -8,-108 4,-90 C16,-112 40,-98 38,-80 C58,-84 66,-62 52,-46 C44,-34 36,-46 38,-58 C30,-62 26,-58 22,-52 Z',RED))
    else:
        a.append(P('M-26,-54 C-36,-72 -22,-84 -13,-74 C-10,-90 10,-90 12,-75 C22,-84 34,-70 24,-54 Z',RED))
    # face
    a.append(P('M-54,0 C-58,-44 -30,-62 2,-62 C38,-62 58,-36 56,-4 C55,32 34,54 2,55 C-32,55 -52,34 -54,0 Z',F))
    a.append(f'<path d="M-6,46 C-24,22 -14,-26 14,-30 C44,-34 56,-10 53,8 C48,38 22,54 -6,46 Z" fill="{FL}"/>')
    # wattles
    a.append(P('M16,34 C6,52 10,72 22,70 C32,68 32,50 28,36 Z',RED)); a.append(P('M30,34 C26,52 34,66 43,62 C52,56 46,42 40,32 Z',RED))
    # eyes
    for ex,ey,r in [(-1,-6,18),(37,-7,14)]:
        if eye=='wink' and ex==-1:
            a.append(Ln(f'M{ex-18},{ey+4} q18,-20 36,1',OUT,5)); a.append(Ln(f'M{ex-13},{ey+15} q12,6 24,0',OUT,2.5,'opacity=".5"'))
        else:
            a.append(E(ex,ey,r,r*1.16,'#fffaf0',3.4)); a.append(E(ex+2,ey+1,r*.7,r*.86,'#2c2430',0)); a.append(E(ex+6,ey-5,r*.27,r*.27,'#fff',0))
            a.append(P(f'M{ex-r-1},{ey-3} C{ex-r},{ey-r*1.5} {ex+r},{ey-r*1.5} {ex+r+1},{ey-3} C{ex+r*.4},{ey-r*lid} {ex-r*.4},{ey-r*lid} {ex-r-1},{ey-3} Z',F,2.6))
    # beak
    a.append(P('M12,12 C20,-6 38,-6 48,4 C62,10 74,20 76,32 C62,28 44,32 30,30 C18,28 10,22 12,12 Z',YEL)); a.append(P('M26,29 C38,33 52,31 62,29 C56,42 34,44 26,29 Z','#c98529',3.4))
    a.append(Ln('M40,8 l5,3',OUT,3)); a.append(Ln('M27,31 C16,30 6,26 1,16',OUT,3.6)); a.append(E(-9,20,8,5,'#e8714a',0,OUT,'opacity=".45"'))
    if tache and not worn:
        a.append(P('M36,22 C20,12 -6,18 -22,34 C-30,42 -40,38 -42,30 C-46,48 -24,58 -6,50 C12,48 28,40 38,30 C48,40 62,44 76,40 C88,36 92,24 86,18 C84,28 74,28 66,24 C56,18 44,16 36,22 Z',CREAM,3.6))
    elif tache:
        a.append(P('M38,20 C22,12 0,18 -10,34 C-18,46 -20,56 -24,64 C-16,62 -12,66 -8,62 C-4,66 2,62 6,58 C16,56 30,48 40,34 C48,46 58,52 66,52 C70,58 76,56 78,60 C82,56 86,58 90,58 C86,42 78,24 62,18 C52,15 44,16 38,20 Z',TC,3.6))
        a.append(Ln('M22,26 C10,32 2,42 -4,54 M34,28 C26,38 18,46 8,52 M54,26 C62,32 70,40 76,52',['','#c99a70','#d8c7ae','#c99a70'][worn],2.6))
    # helmet
    a.append(P('M-58,12 C-64,-46 -32,-68 4,-67 C36,-66 56,-48 58,-26 C36,-40 8,-40 -14,-30 C-22,-22 -24,0 -22,22 C-24,40 -40,44 -50,34 C-56,28 -57,20 -58,12 Z',LEA))
    a.append(Ln('M-16,-64 C-34,-44 -40,-10 -38,28',LEAD,2.6,'stroke-dasharray="6 6"'))
    a.append(Ln('M-34,38 C-22,54 -8,58 6,56',LEAD,6))
    a.append(E(-34,33,4.5,4.5,'#e8c070',2.4))
    # goggles up
    a.append(Ln('M-55,-28 C-30,-52 -10,-56 0,-54',LEAD,10))
    for gx,gy,rx in [(4,-56,17),(38,-52,14)]:
        a.append(E(gx,gy,rx,14,'#d9a441',3.6)); a.append(E(gx,gy,rx-5,9,'#bfe0df',2.4)); a.append(Ln(f'M{gx-6},{gy+3} l7,-7','#fff',3))
    if brow: 
        a.append(P('M-22,-27 C-14,-43 8,-43 17,-32 C6,-36 -8,-34 -22,-27 Z',BC,3)); a.append(P('M27,-32 C35,-43 48,-40 53,-28 C46,-34 36,-36 27,-32 Z',BC,3))
    if worn:
        a.append(Ln('M10,-98 l5,9 l5,-8','#f7f0e0',5)); a.append(Ln('M-50,-8 l14,-5 m-13,13 l13,-4',LEAL,3))
        a.append(Ln('M-26,4 q-4,4 -8,4 M-25,-2 q-5,0 -9,-3','#7a3f24',2.4)); a.append(Ln('M54,8 l-4,9',OUT,2.6))
    if worn>=2:
        a.append(Ln('M33,-56 l5,5 l-2,5 l7,3',OUT,2)); a.append(Ln('M-16,-32 l7,12','#f0c9a0',3.4))
    return f'<g transform="translate({x},{y}) scale({S})">'+''.join(a)+'</g>'
def wing(x,y,k,F,rot,flip=1):
    s=P('M-26,0 C-34,40 -30,86 -20,112 L22,112 C32,80 32,34 24,0 C12,-16 -14,-16 -26,0 Z',LEA)
    s=P('M-20,104 C-26,132 -18,152 -10,144 C-8,162 6,164 8,148 C16,160 28,146 22,104 Z',F)+s+P('M-24,100 h48 v15 h-48 z',CREAM)
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({k*flip},{k})">{s}</g>'
def fig(L,W,H,N,S,F,FL,T,comb,brow,tache,feathered=False,scarf=1,eye='open',droop=0,tk=1,trk=.38,far=True,near=True,over='',sit=False,worn=0):
    s=''; bt=-L; tp=-(L+H); a=W/2
    s+=E(0,2,a*1.15,13,'#00000022',0)
    s+=tail(-a*.62,bt-H*.32,tk,T,droop)
    if far: s+=wing(a*.62,tp+H*.27,H/235,F,-28)
    for x in(() if sit else (-a*.42,a*.34)): s+=f'<g transform="translate({x},0) scale({.72 if feathered else 1},1)">'+foot(0,L+18,feathered,F)+'</g>'
    # trousers
    h=H*trk
    if sit:
        for x in(a*.62,-a*.1): s+=f'<g transform="translate({x+26},0)">'+foot(0,-bt-14,False,F)+'</g>'
    s+=P(f'M{-a*.86},{bt-h} C{-a*1.06},{bt-h*.3} {-a*.8},{bt-6} {-a*.68},{bt+10} L{-a*.14},{bt+10} L0,{bt-h*.25} L{a*.1},{bt+10} L{a*.64},{bt+10} C{a*.8},{bt-6} {a*1.02},{bt-h*.3} {a*.86},{bt-h} Z','#b98d5c')
    for x in(() if sit else (-a*.41,a*.37)): s+=P(f'M{x-a*.3},{bt+2} h{a*.6} v15 h{-a*.6} z','#d2ab78')
    if sit:
        for x in(a*.62,-a*.1): s+=P(f'M{x-a*.75},{bt-28} C{x},{bt-36} {x+40},{bt-32} {x+44},{bt-8} L{x+44},{bt+22} L{x+8},{bt+22} L{x+6},{bt+10} L{x-a*.75},{bt+12} Z','#b98d5c')+P(f'M{x+5},{bt+16} h42 v13 h-42 z','#d2ab78')
    # neck behind the jacket
    ny=tp-N
    s+=P(f'M{-a*.52},{tp+26} C{-a*.4},{tp-N*.4} {-26*S},{ny+10} {-32*S},{ny-20*S} L{40*S},{ny-20*S} C{34*S},{ny+12} {a*.42},{tp-N*.3} {a*.52},{tp+26} Z',F)
    # jacket
    by=bt-h*.72
    s+=P(f'M{-a*.52},{tp+8} C{-a*.98},{tp+H*.12} {-a*1.06},{by-H*.2} {-a*.94},{by} L{a*.96},{by} C{a*1.16},{by-H*.22} {a*1.02},{tp+H*.1} {a*.5},{tp+8} Z',LEA)
    s+=P(f'M{-a*.95},{by-7} H{a*.97} V{by+13} H{-a*.95} Z',LEAD)
    s+=Ln(f'M{a*.26},{tp+22} C{a*.42},{tp+H*.3} {a*.4},{by-30} {a*.34},{by-8}',LEAD,4)
    for i in range(3): s+=E(a*.52,tp+H*(.24+.13*i),4.6,4.6,'#e8c070',2.4)
    if worn:
        s+=P(f'M{-a*.16},{tp+H*.42} l{a*.36},-4 l3,26 l{-a*.36},4 Z',LEAL,3,'stroke-dasharray="6 5"')
        s+=Ln(f'M{-a*.6},{by-22} q12,6 24,2 M{a*.62},{by-34} l10,12',LEAL,3)
    if worn>=2: s+=Ln(f'M{-a*.3},{tp+H*.3} l14,-8 m-10,14 l14,-8',LEAL,3)
    # collar and scarf
    s+=P(f'M{-a*.66},{tp+20} C{-a*.6},{tp-14} {a*.5},{tp-16} {a*.66},{tp+18} C{a*.72},{tp+44} {a*.36},{tp+50} {a*.24},{tp+38} C{0},{tp+48} {-a*.62},{tp+52} {-a*.66},{tp+20} Z','#ead3a6')
    if scarf:
        s+=P(f'M{-a*.42},{tp+6} C{-a*.95},{tp-8} {-a*1.4},{tp+30} {-a*1.95},{tp-4} C{-a*1.9},{tp+22} {-a*2.0},{tp+34} {-a*2.08},{tp+40} C{-a*1.4},{tp+70} {-a*.95},{tp+38} {-a*.36},{tp+30} Z',CREAM)
        s+=P(f'M{-a*.5},{tp-6} C{-a*.2},{tp-26} {a*.3},{tp-26} {a*.5},{tp-8} C{a*.58},{tp+8} {a*.46},{tp+22} {a*.3},{tp+20} C0,{tp+30} {-a*.3},{tp+28} {-a*.46},{tp+20} C{-a*.58},{tp+10} {-a*.56},{tp+2} {-a*.5},{tp-6} Z',CREAM)
        s+=Ln(f'M{-a*.3},{tp+6} C0,{tp+12} {a*.2},{tp+8} {a*.36},{tp}','#cdb98f',3)
    if near: s+=wing(-a*.72,tp+H*.27,H/215,F,14)
    s+=over
    s+=head(4,ny-34*S,S,F,FL,comb,brow,tache,eye,worn)
    return s
GREEN=['#2f5d50','#3f7a63','#24483f','#356b58']
def pip(h):
    im=Image.open(__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/../../assets/pip/pip_idle_downright_sheet.png').convert('RGBA').crop((0,0,320,320)); im=im.crop(im.getbbox())
    b=io.BytesIO(); im.save(b,'PNG'); w=h*im.width/im.height
    return f'<ellipse cx="0" cy="2" rx="{w*.36}" ry="9" fill="#00000022"/><image x="{-w/2}" y="{-h+3}" width="{w}" height="{h}" href="data:image/png;base64,{base64.b64encode(b.getvalue()).decode()}"/>'
def page(items,w,h,name,ground):
    s=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><rect width="{w}" height="{h}" fill="#f4ecd9"/>'
    for x,g,lab,sub in items:
        s+=f'<g transform="translate({x},{ground})">{g}</g>'
        if lab: s+=f'<text x="{x+25}" y="{ground+62}" font-family="DejaVu Serif" font-size="34" font-weight="bold" text-anchor="middle" fill="#4a2c1e">{lab}</text><text x="{x+25}" y="{ground+96}" font-family="DejaVu Serif" font-size="21" text-anchor="middle" fill="#7a5a44">{sub}</text>'
    open(name+'.svg','w').write(s+'</svg>')
if __name__=='__main__':
    A=fig(78,128,190,74,.82,'#b5622f','#dd9a56',GREEN,'flop',1,0,droop=10)
    B=fig(44,222,212,16,1.06,'#8f4a2a','#d58d4f',GREEN,'tall',1,1,tk=1.05)
    C=fig(40,124,132,14,.84,'#d6a04e','#f0cb88',GREEN,'small',0,0,feathered=True,tk=1.05,droop=-10)
    G=[]
    for x,g,l,sb in[(250,A,'A. The long one','tall, thin, gentle'),(690,B,'B. The big hug','broad, cosy, moustache'),(1135,C,'C. The little one','small, dapper, huge tail')]:
        G.append((x,g,l,sb)); G.append((x+{'A':165,'B':205,'C':160}[l[0]],pip(180),'',''))
    page(G,1440,680,'first',555)
