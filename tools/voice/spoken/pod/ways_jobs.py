"""Which way of casting sounds right: one line per character, each voiced from different references. Writes test.json for ways.py."""
import json
J=json.load(open('jobs.json'));P=json.load(open('/home/user/pip-ff7/tools/voice_bakeoff/picks.json'))['voices'];K={r['f']:r for r in json.load(open('refs.json'))}
D={l['key']:l for b in J['blocks'] for l in b['lines']}
def find(s): return next(l for l in D.values() if s in l['say'])
T=[]
def t(who,how,ref,accent,key,lo,hi):
    l=find(key)
    if ref.startswith('pk/'): r=dict(wav='/workspace/refs/pk-'+ref[3:]+'.wav',words=P[ref[3:]]['words'])
    else: assert ref in K,ref; r=dict(wav='/workspace/voices/'+ref,words=K[ref]['text'])
    T.append(dict(who=who,how=how,accent=accent,key=l['key'],speaker=l['speaker'],say=l['say'],directed=l['directed'],lo=lo,hi=hi,**r))
v='voice-donations/';c='vctk/';F='Eleven hours, on the Third'
import glob
t('Fennick','Your earlier pick, invented','pk/fennick','Austrian German',F,80,190)
t('Fennick','Real person, English','voice-zero/stuart_bell.wav','British English',F,80,190)
t('Fennick','Real person, German','voice-donations/english_with_german_accent.wav','German',F,80,190)
f='It was a long way, and'
t('Firefly','Your earlier pick, invented','pk/firefly','French',f,140,260)
t('Firefly','Real person, Northern Irish','vctk/p238_023.wav','Northern Irish',f,140,260)
t('Firefly','Real person, Spanish','voice-donations/Andrea_(Spanish).wav','Spanish',f,140,260)
g='It wants nine snails'
t('Badger','Real person, Irish','vctk/p245_023.wav','Irish',g,70,170)
t('Badger','Real person, Northern Irish','vctk/p364_023.wav','Northern Irish',g,70,170)
w='The golden one' if any('The golden one' in l['say'] for l in D.values()) else 'golden one'
t('The well','Your earlier pick, invented','pk/well','Spanish',w,60,160)
t('The well','Real person, Spanish','voice-donations/Rony.wav','Spanish',w,60,160)
m='boiling cabbages'
t('Mole','Real person, Russian','voice-donations/amazon_box.wav','Russian',m,60,160)
t('Mole','Real person, English','voice-zero/peter_yearsley.wav','British English',m,60,160)
t('Toad','Your earlier pick, invented','pk/toad','Polish',next(l['say'] for l in D.values() if l['speaker']=='Toad' and len(l['say'])>60),55,150)
t('Teeterlow','Your earlier pick, invented','pk/teeterlow','Swedish','Nutkeep Tree, and' if any('Nutkeep Tree, and' in l['say'] for l in D.values()) else 'Nutkeep Tree',80,200)
t('Hedgehog','Real person, Welsh','vctk/p253_023.wav','Welsh',next(l['say'] for b in J['blocks'] if b['voice']=='hedgehog' for l in b['lines'] if len(l['say'])>60),140,250)
t('Donkey','Real person, Portuguese','voice-donations/Joaopedrobil1.wav','Portuguese',next(l['say'] for b in J['blocks'] if b['voice']=='donkey' for l in b['lines'] if len(l['say'])>70),70,170)
json.dump(T,open('test.json','w'),ensure_ascii=False)
for x in T: print(x['who'],'|',x['how'],'|',x['directed'][:150])
