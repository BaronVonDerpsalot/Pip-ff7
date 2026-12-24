"""j.py put <local> <remote> | get <remote> <local> | run <local.sh> | log <name> | ls <dir>"""
import sys,json,base64,urllib.request,urllib.parse
P=open('/tmp/vw/podid').read();B=f"https://{P}-8888.proxy.runpod.net"
def call(path,body=None,method='GET',t=300):
  r=urllib.request.Request(B+path,data=None if body is None else json.dumps(body).encode(),method=method,headers={'User-Agent':'pip-voices','Content-Type':'application/json'})
  return urllib.request.urlopen(r,timeout=t)
def put(l,r): 
  d=open(l,'rb').read();call('/api/contents/'+urllib.parse.quote(r.strip('/')),{'type':'file','format':'base64','content':base64.b64encode(d).decode()},'PUT').read()
def get(r,l): open(l,'wb').write(call('/files/'+urllib.parse.quote(r.strip('/'))).read())
a=sys.argv
if a[1]=='put': put(a[2],a[3])
elif a[1]=='get': get(a[2],a[3])
elif a[1]=='run': put(a[2],'/workspace/jobs/'+a[2].split('/')[-1])
elif a[1]=='log':
  s=call('/files/workspace/jobs/'+a[2]+'.sh.log').read().decode(errors='replace').replace('\r','\n').split('\n'); print('\n'.join(x[:300] for x in s[-int(a[3] if len(a)>3 else 15):]))
elif a[1]=='ls': print([(c['name'],c['size']) for c in json.load(call('/api/contents/'+a[2].strip('/')))['content']])
