import json,urllib.request
P=open("pod_id").read(); H={"User-Agent":"pip-pod","Content-Type":"application/json"}
def put(path,m): urllib.request.urlopen(urllib.request.Request(f"https://{P}-8888.proxy.runpod.net/api/contents/{path}",data=json.dumps(m).encode(),method="PUT",headers=H),timeout=30).read()
b="runpod-slim/ComfyUI/custom_nodes/walk_wan_dl"
put(b,{"type":"directory"}); put(b+"/__init__.py",{"type":"file","format":"text","content":open("wan_dl_node.py").read()}); print("ok")
