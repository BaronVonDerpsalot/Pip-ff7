from common import *
import requests,base64
for _ in range(200):
  try: requests.get('http://127.0.0.1:8001/docs',timeout=3);break
  except Exception: time.sleep(3)
def f(x,s,p):
  r=requests.post('http://127.0.0.1:8001/generate',json=dict(prompt=x['scen'],seed=s,validate=True,min_match_ratio=.85),timeout=500).json()
  if r.get('status')!='succeeded': raise RuntimeError(str(r)[:300])
  open(p,'wb').write(base64.b64decode(r['audio']))
for a in sys.argv[1:]:
  st,n=a.split(':');run(jobs(st,'scenema',int(n)),f)
