"""Pip cinematic stills: Blender render of Pip (rig .glb) composited into a FLUX + Ghibli Art painting.
usage: python -I tools/stills/stills.py https://<pod>-8188.proxy.runpod.net tools/stills/shots/shots.json <outdir> [id,id]
Expects each shot's render in <shots dir>/<id>/ (render_pip.py). Writes <id>_a (scene), _comp (Pip pasted),
_b40 (repainted at 0.4) and _c (props repainted) PNGs; skips any that exist. Recipe: docs/recipes/pip-blender.md.
Pass A paints the scene with Pip's silhouette held in the depth guide; Pip's render is pasted over it,
then pass B repaints the whole frame at low denoise so he's painted in the same style but keeps his shape."""
import io, json, os, sys, time, urllib.parse, urllib.request, uuid
from PIL import Image, ImageDraw, ImageFilter, ImageChops
URL, SHOTS, OUT = sys.argv[1].rstrip("/"), sys.argv[2], sys.argv[3]
ONLY = sys.argv[4].split(",") if len(sys.argv) > 4 else None
H = {"User-Agent": "pip-ff7-stills/1.0"}
SUFFIX = ("Ghibli Art, modern Studio Ghibli animated-film still, crisp and high definition, no grain, clean outlines, "
          "vibrant rich colours, cinematic composition")
PIP = ("Pip, a small peach-orange cartoon mouse with very large round ears with pink insides, huge glossy dark navy eyes, "
       "a cream-white belly and a little round tail, standing upright on two legs")
def req(path, data=None, ctype="application/json", raw=False):
    r = urllib.request.Request(URL + path, data=data, headers={**H, **({"Content-Type": ctype} if data else {})})
    for a in range(5):
        try:
            with urllib.request.urlopen(r, timeout=120) as f:
                b = f.read(); return b if raw else json.loads(b)
        except Exception as e:
            if hasattr(e, "read"): print("HTTP", getattr(e, "code", "?"), e.read()[:300], flush=True)
            if a == 4: raise
            time.sleep(5 * (a + 1))
def upload(im, name):
    buf = io.BytesIO(); im.save(buf, "PNG"); b = uuid.uuid4().hex
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\nContent-Type: image/png\r\n\r\n").encode() \
        + buf.getvalue() + f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    return req("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]
def wf(text, seed, prefix, depth, strength, end, init=None, denoise=1.0, w=1920, h=1088):
    g = {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
        "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
        "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
        "6": {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "flux-union-pro-2.safetensors"}},
        "7": {"class_type": "LoadImage", "inputs": {"image": depth}},
        "8": {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["4", 0], "negative": ["5", 0], "control_net": ["6", 0], "image": ["7", 0], "strength": strength, "start_percent": 0.0, "end_percent": end, "vae": ["1", 2]}},
        "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
        "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["8", 0], "negative": ["8", 1], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": denoise}},
        "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
        "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}},
    }
    if init:
        g["13"] = {"class_type": "LoadImage", "inputs": {"image": init}}
        g["14"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["13", 0], "vae": ["1", 2]}}
        g["10"]["inputs"]["latent_image"] = ["14", 0]
    return g
def masked(g, mask, denoise):
    """Turn an img2img graph into one that only repaints where mask is white."""
    g["15"] = {"class_type": "LoadImage", "inputs": {"image": mask}}
    g["16"] = {"class_type": "ImageToMask", "inputs": {"image": ["15", 0], "channel": "red"}}
    g["17"] = {"class_type": "SetLatentNoiseMask", "inputs": {"samples": ["14", 0], "mask": ["16", 0]}}
    g["10"]["inputs"]["latent_image"] = ["17", 0]; g["10"]["inputs"]["denoise"] = denoise
    return g
def run(g):
    pid = req("/prompt", json.dumps({"prompt": g}).encode())["prompt_id"]
    while True:
        h = req(f"/history/{pid}")
        if pid in h: break
        time.sleep(5)
    st = h[pid]["status"]
    if st.get("status_str") == "error": raise RuntimeError(json.dumps(st)[:600])
    i = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
    q = urllib.parse.urlencode({"filename": i["filename"], "subfolder": i["subfolder"], "type": "output"})
    return Image.open(io.BytesIO(req("/view?" + q, raw=True))).convert("RGB")
def ramp(w, h, horizon, far=30, near=255):
    im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im); hz = int(h * horizon)
    for y in range(hz, h):
        t = (y - hz) / (h - hz); d.line([(0, y), (w, y)], fill=int(far + (near - far) * t ** 0.8))
    return im
def place(s, rdir, W=1920, Hh=1088):
    col = Image.open(os.path.join(rdir, "pip_color.png")).convert("RGBA")
    dep = Image.open(os.path.join(rdir, "pip_depth.png")).convert("L")
    if s["place"] == "full":  # rendered at the frame's size and camera: no crop, no move
        pm = None; pp = os.path.join(rdir, "props_color.png")
        if os.path.exists(pp): pm = Image.open(pp).getchannel("A")
        if s.get("mirror"):
            col, dep = col.transpose(Image.FLIP_LEFT_RIGHT), dep.transpose(Image.FLIP_LEFT_RIGHT)
            if pm: pm = pm.transpose(Image.FLIP_LEFT_RIGHT)
        return col, dep, (0, 0), pm
    bbox = col.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    col, dep = col.crop(bbox), dep.crop(bbox)
    if s.get("mirror"):
        col, dep = col.transpose(Image.FLIP_LEFT_RIGHT), dep.transpose(Image.FLIP_LEFT_RIGHT)
    cx, feet, frac = s["place"]  # centre x (0-1), feet y (0-1), height as a fraction of the frame
    ph = int(Hh * frac); pw = int(col.width * ph / col.height)
    col = col.resize((pw, ph), Image.LANCZOS); dep = dep.resize((pw, ph), Image.LANCZOS)
    x, y = int(cx * W - pw / 2), int(feet * Hh - ph)
    pm = None
    pp = os.path.join(rdir, "props_color.png")
    if os.path.exists(pp):
        pm = Image.open(pp).getchannel("A").crop(bbox)
        if s.get("mirror"): pm = pm.transpose(Image.FLIP_LEFT_RIGHT)
        pm = pm.resize((pw, ph), Image.LANCZOS)
    return col, dep, (x, y), pm
def main():
    shots = json.load(open(SHOTS)); os.makedirs(OUT, exist_ok=True)
    for sid, s in shots.items():
        if ONLY and sid not in ONLY: continue
        rdir = os.path.join(os.path.dirname(SHOTS), sid)
        col, dep, (x, y), pm = place(s, rdir)
        if s.get("cut"):  # fade out the bottom of Pip (wading, sitting in mud): pass B paints what's there
            c0, c1 = s["cut"]; al = col.getchannel("A"); g = Image.new("L", col.size, 255); d = ImageDraw.Draw(g)
            for yy in range(int(c0 * col.height), col.height):
                d.line([(0, yy), (col.width, yy)], fill=int(255 * max(0, 1 - (yy - c0 * col.height) / max(1, (c1 - c0) * col.height))))
            col.putalpha(ImageChops.multiply(al, g))
        a = col.getchannel("A")
        depth = ramp(1920, 1088, s.get("horizon", 0.3))
        # Pip's depth: lifted to sit nearer than the ground where he stands
        lo = s.get("pip_depth", [170, 255])
        dmap = dep.point(lambda v: int(lo[0] + (lo[1] - lo[0]) * v / 255))
        for extra in s.get("depth_shapes", []):  # soft blocks for big things the scene needs (e.g. a creature)
            blob = Image.new("L", depth.size, 0); ImageDraw.Draw(blob).ellipse(extra["box"], fill=255)
            blob = blob.filter(ImageFilter.GaussianBlur(60))
            depth = Image.composite(Image.new("L", depth.size, extra["v"]), depth, blob)
        depthA = depth.convert("RGB")  # pass A: the scene alone, so nothing gets painted where Pip goes
        depth.paste(dmap, (x, y), a)
        depth = depth.convert("RGB"); depth.save(os.path.join(OUT, f"{sid}_depth.png"))
        dname = upload(depth, f"pip_still_{sid}_depth.png"); daname = upload(depthA, f"pip_still_{sid}_depthA.png")
        seed = s.get("seed", 4102)
        text = s["prompt"].replace("{PIP}", PIP) + " " + SUFFIX
        pa = os.path.join(OUT, f"{sid}_a.png")
        if not os.path.exists(pa):
            ta = s.get("prompt_a", s["prompt"]).replace("{PIP}", "") + " " + SUFFIX
            t = time.time(); A = run(wf(ta, seed, f"pip/stills/{sid}_a", daname, s.get("a_strength", 0.6), s.get("a_end", 0.6)))
            A.save(pa); print(sid, "pass A", round(time.time() - t), "s", flush=True)
        A = Image.open(pa).convert("RGB")
        comp = A.copy().convert("RGBA")
        sh = Image.new("L", comp.size, 0)
        if s["place"] != "full": ImageDraw.Draw(sh).ellipse([x + col.width * 0.15, y + col.height - 18, x + col.width * 0.85, y + col.height + 14], fill=110)
        comp.paste((30, 40, 20, 255), (0, 0), sh.filter(ImageFilter.GaussianBlur(10)))
        if s.get("pip_tint"):  # night: multiply Pip toward the scene's light, gently
            r, g, b, al = col.split(); tc = s["pip_tint"]
            col = Image.merge("RGBA", (r.point(lambda v: int(v * tc[0])), g.point(lambda v: int(v * tc[1])), b.point(lambda v: int(v * tc[2])), al))
        comp.alpha_composite(col, (x, y)); comp = comp.convert("RGB"); comp.save(os.path.join(OUT, f"{sid}_comp.png"))
        cname = upload(comp, f"pip_still_{sid}_comp.png")
        for dn in s.get("denoise", [0.4, 0.55]):
            pb = os.path.join(OUT, f"{sid}_b{int(dn*100)}.png")
            if os.path.exists(pb): continue
            t = time.time(); B = run(wf(text, seed + 1, f"pip/stills/{sid}_b{int(dn*100)}", dname, 0.7, 0.8, init=cname, denoise=dn))
            B.save(pb + ".full.png"); B.crop((0, 4, 1920, 1084)).save(pb); print(sid, "pass B", dn, round(time.time() - t), "s", flush=True)
        if pm is not None and s.get("props_denoise"):
            dn = s.get("denoise", [0.4])[0]; pc = os.path.join(OUT, f"{sid}_c.png")
            if not os.path.exists(pc):
                m = Image.new("L", (1920, 1088), 0); m.paste(pm.point(lambda v: 255 if v > 20 else 0), (x, y))
                m = m.filter(ImageFilter.MaxFilter(25)).filter(ImageFilter.GaussianBlur(6))
                mname = upload(m.convert("RGB"), f"pip_still_{sid}_propmask.png")
                bname = upload(Image.open(os.path.join(OUT, f"{sid}_b{int(dn*100)}.png.full.png")), f"pip_still_{sid}_b.png")
                t = time.time(); C = run(masked(wf(text, seed + 2, f"pip/stills/{sid}_c", dname, 0.5, 0.6, init=bname), mname, s["props_denoise"]))
                C.crop((0, 4, 1920, 1084)).save(pc); print(sid, "pass C", round(time.time() - t), "s", flush=True)
main()

