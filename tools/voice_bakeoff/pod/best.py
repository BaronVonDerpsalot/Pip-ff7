"""Best take of three for each line and model, as phone-sized mp3s, plus a table of averages."""
import json,subprocess,os,collections,soundfile as sf,pyloudnorm as pl,numpy as np
def gain(p):
  y,r=sf.read(p);y=y if y.ndim==1 else y.mean(1);return min(-19-pl.Meter(r).integrated_loudness(y),-1-20*np.log10(abs(y).max()+1e-9))
R=json.load(open('/workspace/out/judge_lines.json'));C=json.load(open('/workspace/cases.json'));Z=json.load(open('/workspace/out/acc_lines.json'))
for k in R: z=Z.get(k,dict(p=0,nat=1));R[k]['accent']=z['p'];R[k]['native']=z['nat']
A='/workspace/out/audio';os.makedirs(A,exist_ok=True)
def score(l,x):
  q=any(w in l['mood'] for w in('quiet','sad','whisper','tender'))
  return 2*x['mood']+1.5*x['accent']-x['native']+x['human']+(0 if q else min(x['swing'],16)/14+x['dyn']/14)-8*max(0,.95-x['match'])-.25*max(0,x['extra']-1)-(2 if x['dur']>len(l['text'])/6+4 or x['dur']<len(l['text'])/26 else 0)
G=collections.defaultdict(list);L={l['id']:l for l in C['lines']}
for k,x in R.items(): m,b=k.split('/');m='drama3' if m=='drama3acc' else m;i,s=b.rsplit('-',1);G[m,i].append((score(L[i],x),k,x))
P={};T=collections.defaultdict(list);J=[]
for (m,i),v in G.items():
  v.sort(key=lambda t:-t[0]);P[f'{i}/{m}']=v[0][1];T[m].append((v[0],v))
  J.append(subprocess.Popen(['ffmpeg','-v','error','-y','-i',f'/workspace/out/lines/{v[0][1]}.wav','-af',f'volume={gain(chr(47)+"workspace/out/lines/"+v[0][1]+".wav"):.2f}dB','-ac','1','-ar','44100','-b:a','96k',f'{A}/{i}-{m}.mp3']))
  if len(J)>15: J.pop(0).wait()
[j.wait() for j in J]
for c in C['voices']: subprocess.run(['ffmpeg','-v','error','-y','-i',f'/workspace/refs/{c}.wav','-ac','1','-ar','44100','-b:a','96k',f'{A}/ref-{c}.mp3'])
json.dump(dict(best=P,refs=json.load(open('/workspace/refs/picked.json'))),open('/workspace/out/best.json','w'))
av=lambda a:round(sum(a)/len(a),2)
print('model n | best: match accent native mood human swing dyn | all: match mood human accent')
for m,v in sorted(T.items()): print(m,len(v),'|',*[av([b[2][f] for b,_ in v]) for f in('match','accent','native','mood','human','swing','dyn')],'|',*[av([x[2][f] for _,a in v for x in a]) for f in('match','mood','human','accent')])
subprocess.run('cd /workspace/out && tar cf audio.tar audio best.json judge_lines.json judge_design.json',shell=True)
