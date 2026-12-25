import json,urllib.request,sys
H={"User-Agent":"pip-pod","Content-Type":"application/json"}
body={"name":"pip-walk-test","image":"runpod/comfyui:3.0.0-comfyuiv0.45.0-cuda13.2","gpu":{"id":"NVIDIA RTX PRO 4500 Blackwell","count":1},"disk":80,
"ports":["8188/http","8888/http"],"env":{"COMFYUI_PASSWORD":"{{ RUNPOD_SECRET_comfyui_password }}","JUPYTER_PASSWORD":"{{ RUNPOD_SECRET_comfyui_password }}"},
"mounts":{"network":[{"volumeId":"y6wxmb1fil","path":"/workspace"}]},"dataCenterIds":["EU-RO-1"]}
r=urllib.request.Request("https://api.runpod.io/v2/pods",data=json.dumps(body).encode(),headers=H)
try: d=json.loads(urllib.request.urlopen(r,timeout=60).read())
except urllib.error.HTTPError as e: print(e.code,e.read()[:600]); sys.exit(1)
d.pop("env",None); open("pod_id","w").write(d["id"]); print({k:d[k] for k in d if k in("id","costPerHr","status","desiredStatus")})
