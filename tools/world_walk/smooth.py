"""smooth.py <name>...: doubles each finished clip to 32 frames a second with RIFE, on the pod."""
import json,sys,uuid,subprocess,gen
J=json.load(open("jobs.json"))
V=sys.argv[1]
for nm in sys.argv[2:]:
    subprocess.run(["curl","-s","-A","pip/1","-F",f"image=@clips/{nm}_{V}.mp4","-F","overwrite=true",gen.U+"/upload/image"],stdout=subprocess.DEVNULL)
    g={"a":{"class_type":"LoadVideo","inputs":{"file":f"{nm}_{V}.mp4"}},"b":{"class_type":"GetVideoComponents","inputs":{"video":["a",0]}},"m":{"class_type":"FrameInterpolationModelLoader","inputs":{"model_name":"rife_walk.safetensors"}},
    "f":{"class_type":"FrameInterpolate","inputs":{"interp_model":["m",0],"images":["b",0],"multiplier":2}},"c":{"class_type":"CreateVideo","inputs":{"images":["f",0],"fps":32.0}},"s":{"class_type":"SaveVideo","inputs":{"video":["c",0],"filename_prefix":f"walk/{nm}_smooth","format":"mp4","codec":"h264"}}}
    r=gen.post("/prompt",{"prompt":g,"client_id":uuid.uuid4().hex}); J[r["prompt_id"]]=f"{nm}_{V}_smooth"
json.dump(J,open("jobs.json","w"))
