"""stills.py <seed> <name>...: Kontext paints Pip's first frame into each world."""
import json,sys,uuid
import gen
from worlds import K
def graph(name,seed):
    g={}
    def N(i,c,**k): g[i]={"class_type":c,"inputs":k}
    N("ck","CheckpointLoaderSimple",ckpt_name="flux1-dev-fp8.safetensors")
    N("u","UNETLoader",unet_name="flux1-dev-kontext_fp8_scaled.safetensors",weight_dtype="default")
    N("im","LoadImage",image="walk_first.png"); N("e","VAEEncode",pixels=["im",0],vae=["ck",2])
    N("p","CLIPTextEncode",clip=["ck",1],text=K[name]); N("r","ReferenceLatent",conditioning=["p",0],latent=["e",0]); N("fg","FluxGuidance",conditioning=["r",0],guidance=2.8)
    N("z","ConditioningZeroOut",conditioning=["p",0]); N("l","EmptySD3LatentImage",width=1360,height=768,batch_size=1)
    N("k","KSampler",model=["u",0],positive=["fg",0],negative=["z",0],latent_image=["l",0],seed=seed,steps=20,cfg=1.0,sampler_name="euler",scheduler="simple",denoise=1.0)
    N("d","VAEDecode",samples=["k",0],vae=["ck",2]); N("s","SaveImage",images=["d",0],filename_prefix=f"walk/still_{name}_{seed}")
    return g
if __name__=="__main__":
    try: J=json.load(open("jobs.json"))
    except FileNotFoundError: J={}
    for nm in sys.argv[2:]:
        r=gen.post("/prompt",{"prompt":graph(nm,int(sys.argv[1])),"client_id":uuid.uuid4().hex}); J[r["prompt_id"]]=f"still_{nm}_{sys.argv[1]}"; print(nm,r.get("node_errors"))
    json.dump(J,open("jobs.json","w"))
