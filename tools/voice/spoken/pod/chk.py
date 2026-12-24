import sys,glob,json,os,re,numpy as np,librosa,parselmouth
from faster_whisper import WhisperModel
from concurrent.futures import ThreadPoolExecutor
J={j['id']:j for j in json.load(open(sys.argv[1]))};D=sys.argv[2]
m=WhisperModel('large-v3',device='cuda',compute_type='int8_float16',num_workers=3)
w=lambda s:re.sub(r"[^a-z' ]"," ",re.sub(r"\[[^\]]*\]|<[^>]*>"," ",s).lower().replace("’","'")).split()
def ed(a,b):
  p=list(range(len(b)+1))
  for i,x in enumerate(a):
    q=[i+1]
    for k,y in enumerate(b): q.append(min(p[k+1]+1,q[k]+1,p[k]+(x!=y)))
    p=q
  return p[-1]
def go(i):
  f=f'{D}/{i}.wav'
  if not os.path.exists(f): return
  y,sr=librosa.load(f,sr=None,mono=True)
  v=parselmouth.Sound(y.astype('float64'),sr).to_pitch(time_step=.01,pitch_floor=60,pitch_ceiling=600).selected_array['frequency'];v=v[v>0]
  s,_=m.transcribe(f,beam_size=3,language='en',condition_on_previous_text=False);t=' '.join(x.text.strip() for x in s)
  a=w(J[i]['text']);return dict(id=i,dur=round(len(y)/sr,1),wer=round(ed(a,w(t))/max(1,len(a)),2),f0=int(np.median(v)) if len(v) else 0,iqr=round(float(12*np.log2(np.percentile(v,90)/np.percentile(v,10))),1) if len(v) else 0,heard=t)
with ThreadPoolExecutor(4) as ex: R=[r for r in ex.map(go,J) if r]
json.dump(R,open(D+'.json','w'),ensure_ascii=False);print('checked',len(R))
