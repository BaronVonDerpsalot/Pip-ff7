import base64,json,urllib.request
P=open("pod_id").read(); H={"User-Agent":"pip-pod","Content-Type":"application/json"}
def put(p,m): return urllib.request.urlopen(urllib.request.Request(f"https://{P}-8888.proxy.runpod.net/api/contents/{p}",data=json.dumps(m).encode(),method="PUT",headers=H),timeout=90).read()
b="runpod-slim/ComfyUI/models/frame_interpolation"
put(b,{"type":"directory"}); put(b+"/rife_walk.safetensors",{"type":"file","format":"base64","content":base64.b64encode(open("rife.safetensors","rb").read()).decode()}); print("put")
