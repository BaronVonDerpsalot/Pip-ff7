from common import *
import requests,ormsgpack
from concurrent.futures import ThreadPoolExecutor
st,n=sys.argv[1],int(sys.argv[2])
for _ in range(200):
  try:
    if requests.get('http://127.0.0.1:8080/v1/health',timeout=3).ok: break
  except Exception: time.sleep(3)
def f(a):
  x,s,p=a;R=[]
  if st!='design': w,t=ref(x['ch']);R=[dict(audio=open(w,'rb').read(),text=t)]
  b=dict(text=x['fish'],references=R,format='wav',streaming=False,seed=s,max_new_tokens=1400,temperature=1.0,top_p=.9,use_memory_cache='on')
  r=requests.post('http://127.0.0.1:8080/v1/tts',params={'format':'msgpack'},data=ormsgpack.packb(b),headers={'content-type':'application/msgpack'},timeout=400)
  if r.ok: open(p,'wb').write(r.content)
  else: print('FAIL',p,r.status_code,r.text[:300],flush=True)
t=time.time()
with ThreadPoolExecutor(3) as e: k=len(list(e.map(f,jobs(st,'drama3',n))))
print('MADE',k,round(time.time()-t),'s')
