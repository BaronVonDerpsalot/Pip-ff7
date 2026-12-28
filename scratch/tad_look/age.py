from draw import *
FL='#e2a45f'
def T(w,F='#b5622f',**k): return fig(66,124,122,14,.86,F,FL,GREEN,'flop',1,1,tk=1.0,droop=[-10,4,14][w],worn=w,**k)
L=[('1. The Colonel','what we had'),('2. Worn in','forties, capable, a bit tired'),('3. Been through it','same age, harder years')]
w,h=1440,1120
o=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}"><rect width="{w}" height="{h}" fill="#e9dcc0"/>'
for i,(l,sb) in enumerate(L):
    x=20+i*470; F=['#b5622f','#a9582c','#9a5130'][i]
    o+=f'<clipPath id="k{i}"><rect x="{x}" y="20" width="450" height="480"/></clipPath><rect x="{x}" y="20" width="450" height="980" rx="18" fill="#f7f0e0"/><g clip-path="url(#k{i})"><rect x="{x}" y="20" width="450" height="480" fill="#f7f0e0"/><g transform="translate({x+205},940) scale(2.7)">{T(i,F)}</g></g>'
    o+=f'<g transform="translate({x+235},985) scale(1.15)">{T(i,F)}</g><g transform="translate({x+400},985) scale(1.15)">{pip(180) if 0 else ""}</g>'
    o+=f'<text x="{x+225}" y="1045" font-family="DejaVu Serif" font-size="34" font-weight="bold" text-anchor="middle" fill="#4a2c1e">{l}</text><text x="{x+225}" y="1082" font-family="DejaVu Serif" font-size="22" text-anchor="middle" fill="#7a5a44">{sb}</text>'
open('/tmp/tad/age.svg','w').write(o+'</svg>')
