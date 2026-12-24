"""Audition pipeline: invent voices, keep the liveliest, perform each line with a run-up and a tail, cut both off."""
import json,os,re,difflib,threading,time,numpy as np,requests,ormsgpack,librosa,parselmouth,soundfile as sf
from faster_whisper import WhisperModel
from concurrent.futures import ThreadPoolExecutor as TP
C=json.load(open('/workspace/cast2.json'));REFS={r['f']:r for r in json.load(open('/workspace/refs.json'))}
O='/workspace/out/r2';os.makedirs(O,exist_ok=True)
W=WhisperModel('large-v3',device='cuda',compute_type='float16',num_workers=3)
def tts(text,ref,seed,p,temp=1.0):
  if not os.path.exists(p):
    b=dict(text=text,references=[dict(audio=open(ref[0],'rb').read(),text=ref[1])] if ref else [],format='wav',streaming=False,seed=seed,max_new_tokens=1400,temperature=temp,top_p=.9,use_memory_cache='on')
    r=requests.post('http://127.0.0.1:8080/v1/tts',params={'format':'msgpack'},data=ormsgpack.packb(b),headers={'content-type':'application/msgpack'},timeout=300)
    if not r.ok: print(p,r.status_code,r.text[:200],flush=True);return None
    open(p,'wb').write(r.content)
  return p
plain=lambda s:re.sub(r'\s+',' ',re.sub(r'\[[^\]]*\]|<[^>]*>',' ',s)).strip()
norm=lambda s:re.sub(r"[^a-z ]","",s.lower().replace('-',' ')).split()
def hear(p):
  s,_=W.transcribe(p,beam_size=3,language='en',word_timestamps=True,condition_on_previous_text=False)
  return [(n,w.start,w.end) for x in s for w in (x.words or []) for n in norm(w.word)]
def stats(y,sr):
  v=parselmouth.Sound(y.astype('float64'),sr).to_pitch(time_step=.01,pitch_floor=50,pitch_ceiling=600).selected_array['frequency'];v=v[v>0]
  if len(v)<20: return dict(f0=0,iqr=0,dyn=0)
  e=20*np.log10(librosa.feature.rms(y=y)[0]+1e-6);e=e[e>e.max()-35]
  return dict(f0=int(np.median(v)),iqr=round(float(12*np.log2(np.percentile(v,92)/np.percentile(v,8))),1),dyn=round(float(np.std(e)),1))
def wer(a,b): return round(1-difflib.SequenceMatcher(None,a,b,autojunk=False).ratio(),2)
def cut(p,parts,q):
  y,sr=librosa.load(p,sr=None,mono=True);H=hear(p);h=[x[0] for x in H];n=[norm(plain(t)) for t in parts];want=sum(n,[])
  m={}
  for a,b,k in difflib.SequenceMatcher(None,want,h,autojunk=False).get_matching_blocks():
    for i in range(k): m[a+i]=b+i
  i0,i1=len(n[0]),len(n[0])+len(n[1])
  def edge(i):
    l=[j for j in range(i-3,i) if j in m];r=[j for j in range(i,i+3) if j in m]
    if not l or not r: return None
    a,b=H[m[l[-1]]][2]-.12,H[m[r[0]]][1]+.12
    if b<=a: b=a+.05
    s=y[int(max(0,a)*sr):int(b*sr)];w=int(.03*sr);e=np.convolve(s**2,np.ones(w)/w,'same')
    if len(s)<w: return None
    quiet=e<max(1e-7,float(np.mean(y**2))*.004);k=int(np.argmin(e));return a+k/sr,float(quiet.mean()*(b-a))
  A,B=edge(i0),edge(i1)
  if not A or not B or B[0]<=A[0]: return None
  c=y[int(A[0]*sr):int(B[0]*sr)];c,_=librosa.effects.trim(c,top_db=42,frame_length=1024,hop_length=256)
  f=int(.012*sr);c[:f]*=np.linspace(0,1,f);c[-f:]*=np.linspace(1,0,f);sf.write(q,c,sr)
  return dict(wer=wer(n[1],[x[0] for x in hear(q)]),gap=round(min(A[1],B[1]),2),dur=round(len(c)/sr,1),**stats(c,sr))
out=[]
def one(c):
  d=C[c];lo,hi=d['f0'];refs=[]
  for di,desc in enumerate(d['desc']):
    best=[]
    for s in range(6):
      p=tts(f"[{desc}] "+d['demo'],None,s*37+11,f'{O}/{c}-d{di}-{s}.wav')
      if not p: continue
      y,sr=librosa.load(p,sr=None,mono=True);x=stats(y,sr);x['wer']=wer(norm(plain(d['demo'])),[a[0] for a in hear(p)])
      off=max(0,12*np.log2(lo/max(x['f0'],1)),12*np.log2(max(x['f0'],1)/hi));x['score']=min(x['iqr'],18)+x['dyn']-40*max(0,x['wer']-.06)-2*off
      best.append((x['score'],p,x))
    best.sort(key=lambda t:-t[0])
    if best: refs.append((f'd{di}',(best[0][1],plain(d['demo'])),desc,best[0][2]))
  if d['pack']: refs.append(('pack',('/workspace/voices/'+d['pack'],REFS[d['pack']]['text']),d['pack'],{}))
  for rid,ref,desc,rx in refs:
    for li,parts in enumerate(d['perf']):
      T=[]
      for s in range(5):
        i=f'{c}-{rid}-{li}-{s}';p=tts(' [pause] '.join(parts),ref,s*53+7,f'{O}/{i}.wav')
        try: x=cut(p,parts,f'{O}/{i}.cut.wav') if p else None
        except Exception as e: print(i,repr(e)[:150],flush=True);x=None
        if x: x.update(id=i,score=min(x['iqr'],18)+x['dyn']-60*max(0,x['wer']-.04)+(0 if x['gap']>.08 else -5));T.append(x)
      T.sort(key=lambda x:-x['score']);print(c,rid,li,T[:1],flush=True)
      if T: out.append(dict(char=c,ref=rid,desc=desc,refstat=rx,line=li,text=parts[1],best=T[0]['id'],takes=T))
t=time.time()
with TP(4) as ex: list(ex.map(one,C))
json.dump(out,open('/workspace/out/r2.json','w'),ensure_ascii=False);print('ALL',len(out),round(time.time()-t),'s')
