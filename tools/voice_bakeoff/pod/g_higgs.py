from common import *
import requests
from concurrent.futures import ThreadPoolExecutor
for _ in range(200):
  try:
    if requests.get('http://127.0.0.1:8002/health',timeout=3).ok: break
  except Exception: time.sleep(3)
def f(a):
  x,s,p=a;w,t=ref(x['ch'])
  r=requests.post('http://127.0.0.1:8002/v1/audio/speech',json=dict(input=x['higgs'],references=[dict(audio_path=w,text=t)],temperature=.9,top_k=50,seed=s,max_new_tokens=1024,response_format='wav'),timeout=400)
  if r.ok: open(p,'wb').write(r.content)
  else: print('FAIL',p,r.status_code,r.text[:300],flush=True)
t=time.time()
with ThreadPoolExecutor(3) as e: k=len(list(e.map(f,jobs('lines','higgs3',int(sys.argv[1])))))
print('MADE',k,round(time.time()-t),'s')
