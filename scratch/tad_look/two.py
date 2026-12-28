from draw import *
F,FL='#b5622f','#e2a45f'
p=lambda L,W,H,N,S,comb,**k: fig(L,W,H,N,S,F,FL,GREEN,comb,1,1,**k)
A=p(34,120,104,4,.86,'small',tk=.95,droop=-10)
B=p(66,124,122,14,.86,'flop',tk=1.0,droop=-10)
C=p(40,158,120,4,.98,'tall',tk=1.05,droop=-10)
# wing round Pip: Pip drawn beside, then the near wing over his shoulders
B2=p(66,124,122,14,.86,'flop',tk=1.0,droop=-10,far=False)
arm=P('M34,-150 C56,-138 76,-104 98,-86 L84,-58 C62,-66 46,-84 34,-104 Z',LEA)
hand=P('M88,-80 C98,-84 112,-78 118,-68 C122,-62 116,-57 111,-60 C113,-52 105,-49 101,-54 C98,-47 89,-50 88,-57 L82,-62 Z',F)
hug=f'{arm}{B2}<g transform="translate(112,0)">{pip(180)}</g>{hand}'
G=[(215,A,'1. Pip-sized','eye to eye'),(365,pip(180),'',''),(640,B,'2. Long legs','a head taller, all leg'),(800,pip(180),'',''),(1085,C,'3. Little barrel','small, but solid'),(1255,pip(180),'','')]
page(G,1440,560,'little',435)
page([(290,hug,'','')],640,460,'hug',420)
