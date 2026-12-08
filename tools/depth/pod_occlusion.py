"""Step 1 of "Depth occlusion" (recipes/screens-layering.md) on the RunPod ComfyUI pod, in its web terminal.

    python pod_occlusion.py <screen> <painting.png> "<thing>" ["<thing>" ...]

Uploads the painting to ComfyUI (127.0.0.1:18188), queues Depth Anything V2 Large on the whole painting and one
SAM 3 (TBG, confidence 0.3, min_size 1) run per thing, waits, and zips the results to
ComfyUI/output/pip/<screen>_occ.zip with the names comfy_import.py reads. Download that zip from the 8188 page
(/view?filename=<screen>_occ.zip&subfolder=pip&type=output), then run comfy_import.py on it as usual.
Same nodes as the MimicPC template: kijai ComfyUI-DepthAnythingV2 and Ltamann ComfyUI-TBG-SAM3.
"""
import glob, json, os, re, shutil, sys, time, urllib.request, uuid, zipfile

API = "http://127.0.0.1:18188"
OUT = "/workspace/runpod-slim/ComfyUI/output"

def post(path, data, ctype="application/json"):
    req = urllib.request.Request(API + path, data=data, headers={"Content-Type": ctype})
    return json.load(urllib.request.urlopen(req))

def upload(path, name):
    b = uuid.uuid4().hex
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\nContent-Type: image/png\r\n\r\n").encode() \
        + open(path, "rb").read() + f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    return post("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]

def slug(p):
    return re.sub(r"[^a-z0-9]+", "_", p.lower()).strip("_")

def main():
    screen, painting, *things = sys.argv[1:]
    img = upload(painting, f"pip_{screen}.png")
    prefix = f"pip/comfy_{screen}/{screen}"
    for f in glob.glob(f"{OUT}/pip/comfy_{screen}/*"):
        os.remove(f)
    load = {"class_type": "LoadImage", "inputs": {"image": img}}
    depth = {"1": load,
             "2": {"class_type": "DownloadAndLoadDepthAnythingV2Model", "inputs": {"model": "depth_anything_v2_vitl_fp16.safetensors"}},
             "3": {"class_type": "DepthAnything_V2", "inputs": {"da_model": ["2", 0], "images": ["1", 0]}},
             "4": {"class_type": "SaveImage", "inputs": {"images": ["3", 0], "filename_prefix": f"{prefix}_depth_dav2l"}}}
    def sam(p):
        return {"1": load,
                "2": {"class_type": "TBGSAM3ModelLoaderAdvanced", "inputs": {"model_source": "local (auto-download)", "device": "cuda"}},
                "3": {"class_type": "TBGSam3Segmentation", "inputs": {"sam3_model": ["2", 0], "image": ["1", 0], "confidence_threshold": 0.3,
                      "pipeline_mode": "all", "detect_all": True, "max_detections": 50, "instances": False, "crop_factor": 1.5,
                      "min_size": 1, "fill_holes": False, "edge_feather": 0, "text_prompt": p}},
                "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 5]}},
                "5": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": f"{prefix}_sam3_{slug(p)}_mask"}}}
    jobs = [("depth", post("/prompt", json.dumps({"prompt": depth}).encode())["prompt_id"])]
    jobs += [(p, post("/prompt", json.dumps({"prompt": sam(p)}).encode())["prompt_id"]) for p in things]
    t0 = time.time()
    while True:
        h = json.load(urllib.request.urlopen(API + "/history?max_items=200"))
        if all(i in h for _, i in jobs) or time.time() - t0 > 900:
            break
        time.sleep(3)
    for n, i in jobs:
        st = h.get(i, {}).get("status", {})
        err = [m[1].get("exception_message", "")[:300] for m in st.get("messages", []) if m[0] == "execution_error"]
        print(n, st.get("status_str", "missing"), err or "")
    zpath = f"{OUT}/pip/{screen}_occ.zip"
    with zipfile.ZipFile(zpath, "w") as z:
        for f in sorted(glob.glob(f"{OUT}/pip/comfy_{screen}/*.png")):
            z.write(f, os.path.basename(f))
    print("zip:", zpath, len(zipfile.ZipFile(zpath).namelist()), "files")

if __name__ == "__main__":
    main()
