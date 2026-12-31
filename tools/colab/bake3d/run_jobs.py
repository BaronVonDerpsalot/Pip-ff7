# Runs ON the machine as one long cell: installs ComfyUI, downloads the public 3D models and runs /content/jobs.json
# ([[name, API graph], ...]). Colab reclaims a machine whose kernel is idle, even while a background server works,
# and the CLI sends no keep-alive, so never leave the work running behind a finished cell.
#   upload comfy_up.py, cpu_linalg_fallback.py, jobs.json and the in_*.png pictures to content/, then
#   colab exec -s bake --timeout 6600 -f tools/colab/bake3d/run_jobs.py
import json, os, shutil, subprocess, time, glob, urllib.request, urllib.error
exec(open("/content/comfy_up.py").read())
HF="https://huggingface.co/Comfy-Org/"
MODELS=[("checkpoints","flux1-dev/resolve/main/flux1-dev-fp8.safetensors"),
 ("vae","Pixal3D/resolve/main/vae/trellis_2_texture_vae_bf16.safetensors"),
 ("vae","Pixal3D/resolve/main/vae/trellis_2_shape_vae_bf16.safetensors"),
 ("clip_vision","Pixal3D/resolve/main/clip_vision/dino_v3_L_naf_fp32.safetensors"),
 ("geometry_estimation","MoGe/resolve/main/geometry_estimation/moge_2_vitl_normal_fp16.safetensors"),
 ("background_removal","BiRefNet/resolve/main/background_removal/birefnet.safetensors"),
 ("diffusion_models","TRELLIS.2/resolve/main/diffusion_models/trellis_2_int8_convrot.safetensors"),
 ("diffusion_models","Pixal3D/resolve/main/diffusion_models/pixal3d_int8_convrot.safetensors")]
MODELS=[(d,u.split("/")[-1],HF+u) for d,u in MODELS]
# Another job brings its own list, [[folder, file name, whole link], ...]: tools/npc_repaint/colab_jobs.py
if os.path.exists("/content/models.json"): MODELS=json.load(open("/content/models.json"))
t=time.time()
for d,name,u in MODELS:
    p=f"/content/ComfyUI/models/{d}/{name}"
    if not os.path.exists(p):
        os.makedirs(os.path.dirname(p),exist_ok=True)
        subprocess.run(["wget","-q","-O",p+".part",u],check=True); os.rename(p+".part",p)
    print("have",name,int(time.time()-t),"s",flush=True)
for f in glob.glob("/content/in_*.png"): shutil.copy(f,"/content/ComfyUI/input/")
API="http://127.0.0.1:8188"
get=lambda u: json.load(urllib.request.urlopen(API+u,timeout=60))
for name,g in json.load(open("/content/jobs.json")):
    if os.path.exists(f"/content/done_{name}"): continue
    t=time.time()
    try:
        job=json.load(urllib.request.urlopen(urllib.request.Request(API+"/prompt",json.dumps({"prompt":g}).encode(),{"Content-Type":"application/json"})))["prompt_id"]
    except urllib.error.HTTPError as e:
        print(name,"REFUSED",e.read().decode()[:600],flush=True); continue
    except OSError as e:
        print(name,"server gone",e,open("/content/comfy.log").read()[-1500:]); break
    while True:
        time.sleep(10)
        try: done=get(f"/history/{job}").get(job)
        except OSError:
            if not up(): print(name,"server died",open("/content/comfy.log").read()[-1500:]); raise SystemExit
            continue
        if done: break
    status=done["status"]["status_str"]
    print(name,status,int(time.time()-t),"s",flush=True)
    if status!="success": print(json.dumps(done["status"]["messages"][-1])[:900])
    if name.startswith("concept_"):
        made=sorted(glob.glob(f"/content/ComfyUI/output/{name}_*.png"))
        if made: shutil.copy(made[-1],f"/content/ComfyUI/input/in_{name[8:]}.png")
    open(f"/content/done_{name}","w").write(status)
print("ALL DONE")
