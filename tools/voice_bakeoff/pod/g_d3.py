from common import *
import requests
PORT,NAME=sys.argv[1],sys.argv[2]
from concurrent.futures import ThreadPoolExecutor
for _ in range(200):
  try:
    if requests.get('http://127.0.0.1:'+PORT+'/health',timeout=3).ok: break
  except Exception: time.sleep(3)
def f(a):
  x,s,p=a;w,t=ref(x['ch'])
  r=requests.post('http://127.0.0.1:'+PORT+'/v1/audio/speech',json=dict(input=f"[strong {x['accent']} accent] "+x['fish'],references=[dict(audio_path=w,text=t)],temperature=1.0,top_p=.9,max_new_tokens=1400,response_format='wav'),timeout=400)
  if r.ok: open(p,'wb').write(r.content)
  else: print('FAIL',p,r.status_code,r.text[:300],flush=True)
t=time.time()
with ThreadPoolExecutor(3) as e: k=len(list(e.map(f,jobs('lines',NAME,int(sys.argv[3])))))
print('MADE',k,round(time.time()-t),'s')
