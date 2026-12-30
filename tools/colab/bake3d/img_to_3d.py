import json, sys
# Turns ComfyUI's own "image to model" template (Pixal3D / TRELLIS 2) into API graphs, one saved GLB per triangle budget.
#   TEMPLATE: 3d_pixal3d_trellis2_image_to_model.json from ComfyUI's workflow templates
#   INFO: the server's /object_info, saved as json
#   from img_to_3d import load; graph = load(TEMPLATE, INFO)
#   graph("in_hat.png", name="hat", trellis=False, faces=(4000, 1500, 500))

def load(template: str, info_json: str):
    info = json.load(open(info_json))
    w = json.load(open(template))
    links={l[0]:(l[1],l[2]) for l in w["links"]}
    nodes={n["id"]:n for n in w["nodes"]}
    WID={"INT","FLOAT","STRING","BOOLEAN","COMBO","COLOR"}
    def is_widget(spec): return isinstance(spec[0],list) or spec[0] in WID or spec[0]=="COMFY_DYNAMICCOMBO_V3"
    def fill(out, req, vals, prefix=""):
        for name,spec in req.items():
            if not is_widget(spec): continue
            if not vals: return
            v=vals.pop(0); out[prefix+name]=v
            opts=spec[1] if len(spec)>1 else {}
            if spec[0]=="INT" and (opts.get("control_after_generate") or name in ("seed","noise_seed") or (vals and vals[0] in ("fixed","randomize","increment","decrement"))):
                if vals and vals[0] in ("fixed","randomize","increment","decrement"): vals.pop(0)
            if spec[0]=="COMFY_DYNAMICCOMBO_V3":
                sub=next(o for o in opts["options"] if o["key"]==v)["inputs"]
                fill(out, {**sub.get("required",{}), **sub.get("optional",{})}, vals, prefix+name+".")
    api={}
    for i,n in nodes.items():
        t=n["type"]
        if t not in info: continue
        spec={**info[t]["input"].get("required",{}), **info[t]["input"].get("optional",{})}
        inp={}; fill(inp, spec, list(n.get("widgets_values") or []))
        for p in n.get("inputs",[]):
            if p.get("link") is not None: inp[p["name"]]=list(links[p["link"]]); inp[p["name"]][0]=str(inp[p["name"]][0])
        api[str(i)]={"class_type":t,"inputs":inp}
    def graph(image, trellis=False, faces=(4000,1500,500), tex=1024, upres=1024, name="x"):
        g=json.loads(json.dumps(api))
        g["122"]["inputs"]={"image":image}
        g["316"]["inputs"]["value"]=trellis
        g["94"]["inputs"]["target_resolution"]=upres
        g["288"]["inputs"]["value"]=tex
        # one decimate -> unwrap -> bake -> save chain per triangle budget, sharing the generation
        chain=["186","238","196","224","226","233","235","147","164","207","208","210","260","252"]
        members={k for k in g if k in chain}
        out={}
        for f in faces:
            for k in members:
                c=json.loads(json.dumps(g[k]))
                for v in c["inputs"].values():
                    if isinstance(v,list) and len(v)==2 and v[0] in members: v[0]=f"{v[0]}_{f}"
                out[f"{k}_{f}"]=c
            out[f"{k if False else '186'}_{f}"]["inputs"]["target_face_count"]=f
            out[f"save_{f}"]={"class_type":"SaveGLB","inputs":{"mesh":[f"260_{f}",0],"filename_prefix":f"bake/{name}_{'trellis' if trellis else 'pixal'}_{f}"}}
        all_={**{k:v for k,v in g.items() if k not in members}, **out}
        keep=set()
        def walk(k):
            if k in keep: return
            keep.add(k)
            for v in all_[k]["inputs"].values():
                if isinstance(v,list) and len(v)==2 and isinstance(v[0],str): walk(v[0])
        for f in faces: walk(f"save_{f}")
        return {k:all_[k] for k in keep}
    return graph
