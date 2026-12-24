"""gen.py <jobs.json> <outdir>: each job {id, ref, text, seed?, temperature?, top_p?} -> outdir/id.wav (skips what's there)"""
import sys,json,os,ormsgpack,requests,time
from concurrent.futures import ThreadPoolExecutor
J=json.load(open(sys.argv[1]));O=sys.argv[2];os.makedirs(O,exist_ok=True)
R={r['f']:r for r in json.load(open('/workspace/out/refs.json')) if 'text' in r}
def go(j):
  p=f"{O}/{j['id']}.wav"
  if os.path.exists(p) and os.path.getsize(p)>1000: return
  refs=[j['ref']] if isinstance(j['ref'],str) else j['ref']
  b=dict(text=j['text'],references=[dict(audio=open('/workspace/voices/'+f,'rb').read(),text=R[f]['text']) for f in refs],format='wav',streaming=False,seed=j.get('seed',1),max_new_tokens=1024,use_memory_cache='on')
  for k in('temperature','top_p'):
    if k in j:b[k]=j[k]
  for t in range(3):
    try:
      r=requests.post('http://127.0.0.1:8080/v1/tts',params={'format':'msgpack'},data=ormsgpack.packb(b),headers={'content-type':'application/msgpack'},timeout=300)
      if r.ok and len(r.content)>1000: open(p,'wb').write(r.content);return
      print(j['id'],r.status_code,r.text[:300],flush=True)
    except Exception as e: print(j['id'],repr(e)[:200],flush=True)
    time.sleep(2)
t=time.time()
with ThreadPoolExecutor(int(os.environ.get('N','2'))) as ex:list(ex.map(go,J))
print('done',len(J),round(time.time()-t),'s')
