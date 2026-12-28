from draw import *
F,FL='#a9582c','#e2a45f'
# worn=1 is Tad all week; worn=3 is Tad after the Clog (cracked goggles, scar)
def T(worn=1,**k): return fig(66,124,122,14,.86,F,FL,GREEN,'flop',1,1,tk=1.0,droop=4,worn=worn,**k)
W='#7a4c2c'
# sling: his own scarf holding the near wing across his chest
arm=P('M-58,-160 C-72,-128 -66,-100 -50,-90 L22,-92 L24,-122 L-22,-124 L-22,-156 C-32,-170 -50,-170 -58,-160 Z',LEA)
hand=P('M20,-120 C40,-124 50,-114 44,-108 C52,-102 44,-94 38,-96 C34,-88 24,-90 20,-94 Z',F)
cloth=P('M-66,-126 C-40,-134 0,-134 30,-130 C34,-108 22,-84 -8,-80 C-40,-76 -64,-88 -66,-126 Z',CREAM)+P('M-60,-128 L-30,-186 L-14,-186 L-44,-128 Z',CREAM)+P('M20,-130 L26,-186 L40,-182 L34,-128 Z',CREAM)+Ln('M-50,-112 C-30,-100 0,-100 20,-110','#cdb98f',3)
sling=T(worn=3,scarf=0,near=False,over=arm+hand+cloth)
# blanket held in both wings
bl='#b5533c'
blan=P('M-46,-128 C-20,-136 40,-136 66,-128 L68,-74 C40,-66 -20,-66 -48,-74 Z',bl)+Ln('M-46,-110 C-10,-118 40,-118 66,-110','#f0d9a8',6)+Ln('M-47,-92 C-10,-99 40,-99 67,-92','#f0d9a8',6)
def hold(x,flip): return f'<g transform="translate({x},0) scale({flip},1)">'+P('M-22,-162 C-38,-140 -34,-110 -20,-98 L6,-104 L2,-150 C-4,-168 -16,-172 -22,-162 Z',LEA)+P('M-18,-110 C-4,-116 16,-112 18,-104 C24,-98 16,-92 11,-94 C6,-86 -4,-90 -8,-92 C-18,-92 -22,-98 -18,-110 Z',F)+'</g>'
blanket=T(near=False,far=False,over=blan+hold(-44,1)+hold(64,-1))
# rocking chair
chair=P('M-92,-262 C-80,-280 40,-280 52,-262 L46,-80 L-86,-80 Z',W)+''.join(Ln(f'M{x},-262 L{x+2},-90','#5a3520',4) for x in(-62,-34,-6,22))+P('M-96,-92 H64 V-74 H-96 Z','#8f5d38')
rock=P('M-84,-76 l12,0 l-4,66 l-12,0 z',W)+P('M44,-76 l12,0 l8,66 l-12,0 z',W)+Ln('M-128,-22 C-70,8 60,8 118,-22','#8f5d38',11)
s=fig(84,124,122,14,.86,F,FL,GREEN,'flop',1,1,tk=.001,sit=True,worn=1)
sitp=f'<g transform="translate(-6,0)">{rock}{chair}{s}</g>'
wink=f'<g transform="translate(-10,390) scale(2.05)">{T(eye="wink")}</g>'
w,h=1200,1180
o=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}"><rect width="{w}" height="{h}" fill="#e9dcc0"/>'
for i,(g,l) in enumerate([(wink,'The wink'),(sitp,'Lamp lit, waiting up'),(blanket,"Pip's blanket"),(sling,'After the Clog')]):
    x,y=20+(i%2)*590,20+(i//2)*580
    o+=f'<clipPath id="c{i}"><rect x="{x}" y="{y}" width="570" height="500" rx="18"/></clipPath><g clip-path="url(#c{i})"><rect x="{x}" y="{y}" width="570" height="500" fill="#f7f0e0"/><g transform="translate({x+290},{y+(470 if i else 400)}) scale({1.3 if i else 1})">{g}</g></g><text x="{x+285}" y="{y+542}" font-family="DejaVu Serif" font-size="32" font-weight="bold" text-anchor="middle" fill="#4a2c1e">{l}</text>'
open('poses.svg','w').write(o+'</svg>')

# the page's reference: him beside Pip
open('ref.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="640" height="1180"><rect width="640" height="1180" fill="#e9dcc0"/><rect x="20" y="20" width="620" height="1080" rx="18" fill="#f7f0e0"/><g transform="translate(320,860) scale(1.42)">{T()}</g><g transform="translate(530,860) scale(1.42)">{pip(180)}</g><text x="330" y="1142" font-family="DejaVu Serif" font-size="32" font-weight="bold" text-anchor="middle" fill="#4a2c1e">Tad and Pip</text></svg>')
