import json,urllib.request,sys
# job runner: anything dropped in /workspace/jobs/*.sh through Jupyter runs once; the pod deletes itself after 4 h
boot=r"""bash -c 'mkdir -p /workspace/jobs /workspace/out; (while true; do for j in /workspace/jobs/*.sh; do [ -f $j ] || continue; mv $j $j.running; bash $j.running > $j.log 2>&1; echo EXIT $? >> $j.log; mv $j.running $j.done; done; sleep 2; done) & (sleep 14400; curl -s -X POST https://api.runpod.io/graphql -H "Content-Type: application/json" -H "Authorization: Bearer $RUNPOD_API_KEY" -d "{\"query\":\"mutation { podTerminate(input: {podId: \\\"$RUNPOD_POD_ID\\\"}) }\"}") & /start.sh'"""
body={"name":"pip-voices","image":"runpod/pytorch:2.8.0-py3.11-cuda12.8.1-cudnn-devel-ubuntu22.04","gpu":{"id":sys.argv[1],"count":1},"disk":80,"ports":["8888/http"],"env":{"JUPYTER_PASSWORD":"{{ RUNPOD_SECRET_comfyui_password }}"},"args":boot}
r=urllib.request.Request('https://api.runpod.io/v2/pods',data=json.dumps(body).encode(),headers={'User-Agent':'pip-killswitch','Content-Type':'application/json'})
try:
  d=json.loads(urllib.request.urlopen(r).read())
  d.pop('env',None); print({k:d.get(k) for k in('id','costPerHr','status','desiredStatus','machineId')}); open('/tmp/vw/podid','w').write(d['id'])
except urllib.error.HTTPError as e: print(e.code,e.read().decode()[:600])
