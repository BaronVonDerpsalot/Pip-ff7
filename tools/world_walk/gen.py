"""gen.py <variant restyle|keep> <seed> <name> ... : queue walk clips; fetch.py collects them."""
import json,sys,urllib.request,uuid
from worlds import W,NEG,T
P=open("pod_id").read(); U=f"https://{P}-8188.proxy.runpod.net"; H={"User-Agent":"pip-pod","Content-Type":"application/json"}
def graph(name,variant,seed,n=33,w=1024,h=576,s=1.0):
    layout,text=W[name]; opened=variant=="sopen"; layout="open" if opened else layout; label=variant; variant="sref" if opened else variant; text=T.get(name,text) if variant.startswith(('ff','sref')) else text; g={}
    def N(i,c,**k): g[i]={"class_type":c,"inputs":k}
    ctl=f"walk_{layout}_{'keep' if variant=='keep' else 'depth'}.mp4"
    N("ch","UNETLoader",unet_name="wan2.2_fun_vace_high_noise_14B_fp8_scaled.safetensors",weight_dtype="default")
    N("cl","UNETLoader",unet_name="wan2.2_fun_vace_low_noise_14B_fp8_scaled.safetensors",weight_dtype="default")
    N("lh","LoraLoaderModelOnly",model=["ch",0],lora_name="wan2.2_t2v_lightx2v_4steps_lora_v1.1_high_noise.safetensors",strength_model=1.0)
    N("ll","LoraLoaderModelOnly",model=["cl",0],lora_name="wan2.2_t2v_lightx2v_4steps_lora_v1.1_low_noise.safetensors",strength_model=1.0)
    N("sh","ModelSamplingSD3",model=["lh",0],shift=5.0); N("sl","ModelSamplingSD3",model=["ll",0],shift=5.0)
    N("te","CLIPLoader",clip_name="umt5_xxl_fp8_e4m3fn_scaled.safetensors",type="wan")
    N("vae","VAELoader",vae_name="wan_2.1_vae.safetensors")
    N("p","CLIPTextEncode",clip=["te",0],text=text); N("n","CLIPTextEncode",clip=["te",0],text=NEG)
    N("lv","LoadVideo",file=ctl); N("vc","GetVideoComponents",video=["lv",0])
    N("ref","LoadImage",image="walk_ref.png")
    if variant.startswith("ff"):
        g["lv"]["inputs"]["file"]=f"walk_{variant}_{name}.mp4"; g["ref"]["inputs"]["image"]=f"walk_still_{name}.png"
    if variant=="sref": g["ref"]["inputs"]["image"]=f"walk_still_{name}.png"
    k=dict(positive=["p",0],negative=["n",0],vae=["vae",0],width=w,height=h,length=n,batch_size=1,strength=s,control_video=["vc",0],reference_image=["ref",0])
    if variant not in ("restyle","sref"):
        N("mv","LoadVideo",file="walk_mask.mp4" if variant=="keep" else "walk_mask0.mp4"); N("mc","GetVideoComponents",video=["mv",0]); N("mm","ImageToMask",image=["mc",0],channel="red"); k["control_masks"]=["mm",0]
    N("v","WanVaceToVideo",**k)
    c=dict(cfg=1.0,sampler_name="euler",scheduler="simple",steps=4,noise_seed=seed)
    N("k1","KSamplerAdvanced",model=["sh",0],positive=["v",0],negative=["v",1],latent_image=["v",2],add_noise="enable",start_at_step=0,end_at_step=2,return_with_leftover_noise="enable",**c)
    N("k2","KSamplerAdvanced",model=["sl",0],positive=["v",0],negative=["v",1],latent_image=["k1",0],add_noise="disable",start_at_step=2,end_at_step=10000,return_with_leftover_noise="disable",**c)
    N("t","TrimVideoLatent",samples=["k2",0],trim_amount=["v",3]); N("d","VAEDecode",samples=["t",0],vae=["vae",0])
    N("cv","CreateVideo",images=["d",0],fps=16.0); N("sv","SaveVideo",video=["cv",0],filename_prefix=f"walk/{name}_{label}_{seed}",format="mp4",codec="h264")
    return g
def post(path,b):
    try: return json.loads(urllib.request.urlopen(urllib.request.Request(U+path,data=json.dumps(b).encode(),headers=H),timeout=60).read())
    except urllib.error.HTTPError as e: print(e.read().decode()[:1500]); raise SystemExit(1)
if __name__=="__main__":
    try: J=json.load(open("jobs.json"))
    except FileNotFoundError: J={}
    for nm in sys.argv[3:]:
        r=post("/prompt",{"prompt":graph(nm,sys.argv[1],int(sys.argv[2])),"client_id":uuid.uuid4().hex}); J[r["prompt_id"]]=f"{nm}_{sys.argv[1]}_{sys.argv[2]}"; print(nm,r.get("node_errors"))
    json.dump(J,open("jobs.json","w"))
