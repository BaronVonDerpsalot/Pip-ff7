"""Runs ON the Colab machine: queues /content/workflow.json (ComfyUI API format) and waits.
    colab upload -s pip my_workflow.json content/workflow.json
    colab exec -s pip --timeout 900 -f tools/colab/comfy_run.py
Prints the files it made, under /content/ComfyUI/output."""
import json
import time
import urllib.request

API = "http://127.0.0.1:8188"
graph = json.load(open("/content/workflow.json"))
body = json.dumps({"prompt": graph}).encode()
job = json.load(urllib.request.urlopen(urllib.request.Request(API + "/prompt", body, {"Content-Type": "application/json"})))["prompt_id"]
while True:
    done = json.load(urllib.request.urlopen(f"{API}/history/{job}")).get(job)
    if done:
        break
    time.sleep(2)
print(done["status"]["status_str"])
for node in done["outputs"].values():
    for item in node.get("images", []):
        print("output/" + "/".join(p for p in (item["subfolder"], item["filename"]) if p))
