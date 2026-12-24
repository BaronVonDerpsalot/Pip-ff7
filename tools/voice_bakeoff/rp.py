"""rp.py vol <dc> <gb> | cpu | gpu <id> | x <cmd> | put <local> <remote> | get <remote> <local> | ls pods | del | delvol"""
import json,sys,urllib.request,base64,os,time
A='https://api.runpod.io';S='/tmp/vw/'
def call(p,b=None,m=None,t=120):
  r=urllib.request.Request(A+p,data=None if b is None else json.dumps(b).encode(),method=m or('POST' if b is not None else 'GET'),headers={'User-Agent':'pip-killswitch','Content-Type':'application/json'})
  try:
    x=urllib.request.urlopen(r,timeout=t).read();return json.loads(x) if x else {}
  except urllib.error.HTTPError as e: return {'ERR':e.code,'body':e.read().decode()[:900]}
rd=lambda f:open(S+f).read().strip()
IMG='runpod/pytorch:2.8.0-py3.11-cuda12.8.1-cudnn-devel-ubuntu22.04'
def boot(secs): return "bash -c '(sleep %d; while true; do curl -s -X POST https://api.runpod.io/graphql -H \"Content-Type: application/json\" -H \"Authorization: Bearer $RUNPOD_API_KEY\" -d \"{\\\"query\\\":\\\"mutation { podTerminate(input: {podId: \\\\\\\"$RUNPOD_POD_ID\\\\\\\"}) }\\\"}\"; sleep 30; done) & mkdir -p /workspace/out; cd /workspace/out; python3 -m http.server 8000 >/dev/null 2>&1 & sleep infinity'"%secs
def pod(name,extra,secs,disk):
  b=dict(name=name,image=IMG,disk=disk,ports=['8000/http'],mounts={'network':[{'volumeId':rd('vol'),'path':'/workspace'}]},dataCenterIds=[rd('dc')],args=boot(secs),**extra)
  d=call('/v2/pods',b);d.pop('env',None)
  if 'id' in d: open(S+'pod','w').write(d['id'])
  print({k:d.get(k) for k in('id','costPerHr','cost','status','ERR','body') if d.get(k)})
def x(cmd,t=20):
  return call(f"/v2/pods/{rd('pod')}/exec",{'command':['bash','-c',cmd],'timeoutSeconds':t})
def main(a):
  c=a[0]
  if c=='vol':
    d=call('/v2/network-volumes',dict(name='pip-voice-bakeoff',size=int(a[2]),dataCenter=a[1]));print(d)
    if 'id' in d: open(S+'vol','w').write(d['id']);open(S+'dc','w').write(a[1])
  elif c=='cpu': pod('pip-voice-load',{'cpu':{'id':a[1],'vcpuCount':int(a[2])}},9000,110)
  elif c=='gpu': pod('pip-voice-bake',{'gpu':{'id':a[1],'count':1}},int(a[2]),110)
  elif c=='x':
    d=x(a[1],int(a[2]) if len(a)>2 else 20);print((d.get('stdout') or '')[-7000:],(d.get('stderr') or '')[-3000:],{k:v for k,v in d.items() if k not in('stdout','stderr')})
  elif c=='put':
    s=base64.b64encode(open(a[1],'rb').read()).decode();n=3900
    parts=[s[i:i+n] for i in range(0,len(s),n)];r=a[2]
    for i in range(0,len(parts),200):
      d=call(f"/v2/pods/{rd('pod')}/exec",{'command':['bash','-c',f'mkdir -p $(dirname {r}); printf %s "$@" {">" if i==0 else ">>"} {r}.b64','_']+parts[i:i+200],'timeoutSeconds':20})
      if d.get('exitCode')!=0: print(d);return
    d=x(f'base64 -d {r}.b64 > {r} && rm {r}.b64 && wc -c {r}');print(d.get('stdout') or d)
  elif c=='get':
    r=urllib.request.Request(f"https://{rd('pod')}-8000.proxy.runpod.net/{a[1]}",headers={'User-Agent':'pip'});open(a[2],'wb').write(urllib.request.urlopen(r,timeout=300).read())
  elif c=='ls':
    d=call('/v2/pods');[print({k:p.get(k) for k in('id','name','status','costPerHr','cost')}) for p in d.get('pods',d.get('items',[]))] if isinstance(d,dict) else print(d);v=call('/v2/network-volumes');print(json.dumps(v)[:600])
  elif c=='del': print(call('/v2/pods/'+rd('pod'),m='DELETE'))
  elif c=='delvol': print(call('/v2/network-volumes/'+rd('vol'),m='DELETE'))
main(sys.argv[1:])
