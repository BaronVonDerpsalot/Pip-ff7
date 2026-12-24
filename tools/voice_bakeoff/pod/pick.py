"""Pick each voice's reference from the design round: right words, right accent (Voxlect), lively. Copies it to /workspace/refs."""
import json,subprocess
R=json.load(open('/workspace/out/judge_design.json'));A=json.load(open('/workspace/out/acc_design.json'));C=json.load(open('/workspace/cases.json'))['voices'];B={}
for c,v in C.items():
  T=[]
  for k,x in R.items():
    if k.split('/')[1].rsplit('-',1)[0]!=c or k not in A: continue
    a=A[k];f=x['f0'];lo,hi=(140,330) if v['sex']=='female' else (60,215)
    s=2*a['p']+a['foreign']+2*(1-a['nat'])+.8*x['mood']+x['human']+min(x['swing'],16)/16+x['dyn']/14-6*max(0,.97-x['match'])-(1 if not lo<=f<=hi else 0)-(2 if not 5<x['dur']<26 else 0)-.3*max(0,x['extra']-1)
    T.append((round(s,2),k,x,a))
  T.sort(key=lambda t:-t[0]);B[c]=T[0][1]
  for t in T[:3]: print(c,t[0],t[1],{a:t[2][a] for a in('match','dur','f0','swing','mood','human')},t[3]['p'],t[3]['nat'],t[3]['top'])
  subprocess.run(['ffmpeg','-v','error','-y','-i',f'/workspace/out/design/{T[0][1]}.wav','-af','silenceremove=start_periods=1:start_threshold=-45dB,loudnorm=I=-20:TP=-2','-ac','1','-ar','48000',f'/workspace/refs/{c}.wav'],check=True)
json.dump(B,open('/workspace/refs/picked.json','w'))
