r"""Paint Story Room screens in the settled style, from any machine that can reach ComfyUI.

Reads every entry of docs/story/screen-prompts.md (the parked queue, `### N. \`<id>\``), turns it
into a daylight prompt with the style suffix, and paints it on the RunPod ComfyUI pod over HTTP.
From a cloud thread the pod's password is added by a Claude network secret on *.proxy.runpod.net,
so nothing here holds it (recipe: docs/recipes/comfyui.md, "Driving RunPod from the cloud").

    python tools/screens/bulk_paint.py --url https://<pod>-8188.proxy.runpod.net --out <dir> \
        [--only id,id,...] [--from <id>] [--seed 4102] [--list]

What it changes from the queue's wording (Mike, 2026-12-09):
- Daylight only. Godot's time-of-day slider (scripts/screen_fx.gd `time_of_day`) makes dusk and
  night from the daylight painting, so evening, night, dawn and lamp lighting become daylight.
- Signs carry their real words: "... is left blank" becomes "... reading "<text>"" from the
  entry's "Text on screen (exact)" line, and the "signs and banners left blank" avoid clause goes.
- Playable and layout screens are held to a generic ground-plane depth ramp (no screen has its own
  depth map yet); reveal, insert and establishing stills paint free, with no ControlNet.
State variants (edit passes) are not painted here.

Writes <out>/<id>.png (1920x1080) and <out>/log.jsonl (id, seed, prompt, seconds). Skips ids that
already have a PNG, so it can be stopped and re-run.
"""
import argparse, io, json, os, re, sys, time, urllib.parse, urllib.request, uuid

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
MD = os.path.join(HERE, "..", "..", "docs", "story", "screen-prompts.md")

DAY = "Lighting: bright daylight, blue sky with white clouds."
INDOOR_DAY = "Lighting: bright soft daylight through the windows, warm light on the floor."
# The slice held 0.7/0.8 to real depth maps; a generic ramp at that strength looked flat and
# photographic in the 2026-12-09 test, so it only nudges the camera.
RAMP_STRENGTH, RAMP_END = 0.55, 0.7
NIGHT_WORDS = re.compile(r"\b(at night|at dusk|at dawn|in the evening|by night|tonight|night-time|nighttime|night|dusk|dawn|evening|twilight|moonlit|moonlight)\b", re.I)


def parse(md: str):
    suffix = re.search(r"\| Suffix \| `([^`]+)` \|", md).group(1)
    queue = md[md.index("## Parked queue"):]
    entries = []
    for block in re.split(r"\n(?=### \d+\. `)", queue)[1:]:
        sid = re.match(r"### \d+\. `([^`]+)`", block).group(1)
        kind = re.search(r"\n`(\w+)` · time: (\w+)", block)
        text = re.search(r"Text on screen \(exact\): \"(.+?)\"\. ", block)
        entries.append({
            "id": sid, "kind": kind.group(1), "time": kind.group(2),
            "scene": block.split("```", 2)[1].strip(),
            "sign": text.group(1) if text else None,
        })
    return suffix, entries


def daylight(scene: str) -> str:
    def light(m):
        s = m.group(0)
        if "window" in s or "lamp" in s or "candle" in s:
            return INDOOR_DAY
        return DAY  # morning/afternoon wording ("pale", "mist") washed the ramp screens out
    scene = re.sub(r"Lighting: [^.]*\.", light, scene)
    head, sep, tail = scene.partition("Lighting:")
    head = NIGHT_WORDS.sub(lambda m: "by day" if " " in m.group(0) else "daytime", head)
    head = re.sub(r"\b[Pp]ale sky\b", "Blue sky", head)
    head = re.sub(r"\b(reflect|reflecting|full of) stars\b", r"\1 the sky", head)
    return head + sep + tail


def with_sign(scene: str, sign) -> str:
    if not sign:
        return scene
    if len(sign) > 32:  # FLUX garbles long lettering: paint the headline, the rest goes on in-engine
        sign = re.split(r"(?<=[.!?])\s", sign)[0].rstrip(".")
    words = f'carries the words "{sign}" in clear hand-painted letters'
    scene, n = re.subn(r"\b(is |are )?left blank", words, scene, count=1)
    if not n:
        scene = scene.replace("Avoid:", f'The sign reads "{sign}". Avoid:', 1)
    scene = re.sub(r",? ?signs and banners left blank \(text goes on in the engine or Affinity\)", ", no other lettering", scene)
    return scene


def ramp(kind: str, w: int = 1920, h: int = 1088) -> Image.Image:
    """Generic gameplay-camera depth: near and white at the bottom, far and dark toward the top.
    It only changes top to bottom, so a wide screen just stretches it sideways."""
    im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(im)
    horizon = int(h * (0.06 if kind == "layout" else 0.14))
    near, far = 255, (90 if kind == "layout" else 30)
    for y in range(horizon, h):
        t = (y - horizon) / (h - horizon)
        d.line([(0, y), (w, y)], fill=int(far + (near - far) * t ** 0.8))
    return im.convert("RGB")


class Comfy:
    def __init__(self, url):
        self.url = url.rstrip("/")
        self.headers = {"User-Agent": "pip-ff7-bulk-paint/1.0"}  # Cloudflare refuses Python-urllib (error 1010)
        if os.environ.get("COMFY_TOKEN"):  # only off the cloud; there the network secret adds it
            self.headers["Authorization"] = "Bearer " + os.environ["COMFY_TOKEN"]

    def req(self, path, data=None, ctype="application/json", raw=False):
        r = urllib.request.Request(self.url + path, data=data, headers={**self.headers, **({"Content-Type": ctype} if data else {})})
        for attempt in range(5):
            try:
                with urllib.request.urlopen(r, timeout=120) as f:
                    body = f.read()
                return body if raw else json.loads(body)
            except Exception as e:  # proxy hiccups
                if attempt == 4:
                    raise
                time.sleep(5 * (attempt + 1))

    def upload(self, im: Image.Image, name: str) -> str:
        buf = io.BytesIO(); im.save(buf, "PNG")
        b = uuid.uuid4().hex
        body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\nContent-Type: image/png\r\n\r\n").encode() \
            + buf.getvalue() + f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
        return self.req("/upload/image", body, "multipart/form-data; boundary=" + b)["name"]


def workflow(text, seed, prefix, guide=None, w=1920, h=1088):
    wf = {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
        "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": text}},
        "4": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["3", 0], "guidance": 3.5}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": ""}},
        "9": {"class_type": "EmptySD3LatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
        "10": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
        "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": prefix}},
    }
    if guide:
        wf["6"] = {"class_type": "ControlNetLoader", "inputs": {"control_net_name": "flux-union-pro-2.safetensors"}}
        wf["7"] = {"class_type": "LoadImage", "inputs": {"image": guide}}
        wf["8"] = {"class_type": "ControlNetApplyAdvanced", "inputs": {"positive": ["4", 0], "negative": ["5", 0], "control_net": ["6", 0], "image": ["7", 0], "strength": RAMP_STRENGTH, "start_percent": 0.0, "end_percent": RAMP_END, "vae": ["1", 2]}}
        wf["10"]["inputs"]["positive"] = ["8", 0]
        wf["10"]["inputs"]["negative"] = ["8", 1]
    return wf


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--url"); ap.add_argument("--out", default="out")
    ap.add_argument("--only"); ap.add_argument("--from", dest="start")
    ap.add_argument("--skip", help="comma-separated ids to leave out (e.g. held for wide/tall repaints)")
    ap.add_argument("--seed", type=int, default=4102)
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--wide", help="WxH canvas for wide (W1) screens, e.g. 2304x1008; output is scaled to 1080 high")
    ap.add_argument("--queue", type=int, default=3, help="prompts kept queued on the pod at once")
    a = ap.parse_args()

    suffix, entries = parse(open(MD, encoding="utf-8").read())
    if a.start:
        entries = entries[[e["id"] for e in entries].index(a.start):]
    if a.only:
        want = a.only.split(",")
        entries = [e for e in entries if e["id"] in want]
    if a.skip:
        entries = [e for e in entries if e["id"] not in a.skip.split(",")]
    for e in entries:
        e["prompt"] = with_sign(daylight(e["scene"]), e["sign"]) + " " + suffix
    if a.list:
        for e in entries:
            print(e["id"], e["kind"], "\n  ", e["prompt"], "\n")
        return

    os.makedirs(a.out, exist_ok=True)
    c = Comfy(a.url)
    w, h = (int(v) for v in a.wide.split("x")) if a.wide else (1920, 1088)
    guides = {k: c.upload(ramp(k, w, h), f"pip_ramp_{k}_{w}x{h}.png") for k in ("playable", "layout")}
    todo = [e for e in entries if not os.path.exists(os.path.join(a.out, e["id"] + ".png"))]
    print(f"{len(todo)} to paint", flush=True)
    live = []  # (entry, prompt_id, t0)
    while todo or live:
        while todo and len(live) < a.queue:
            e = todo.pop(0)
            text = e["prompt"].replace("Seen from a raised viewpoint", "A wide panoramic view, seen from a raised viewpoint", 1) if a.wide else e["prompt"]
            wf = workflow(text, a.seed, f"pip/bulk/{e['id']}", guides.get(e["kind"]), w, h)
            r = c.req("/prompt", json.dumps({"prompt": wf}).encode())
            live.append((e, r["prompt_id"], time.time()))
        e, pid, t0 = live[0]
        h = c.req(f"/history/{pid}")
        if pid not in h:
            time.sleep(4); continue
        live.pop(0)
        st = h[pid]["status"]
        if st.get("status_str") == "error":
            print(e["id"], "ERROR", json.dumps(st)[:800], flush=True); continue
        img = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
        q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img["subfolder"], "type": "output"})
        im = Image.open(io.BytesIO(c.req("/view?" + q, raw=True))).convert("RGB")
        if a.wide:  # scale to 1080 high (the game's height), keeping the ratio
            im = im.resize((round(im.width * 1080 / im.height), 1080), Image.LANCZOS)
        else:
            im = im.crop((0, 4, 1920, 1084))
        im.save(os.path.join(a.out, e["id"] + ".png"))
        secs = round(time.time() - t0)
        with open(os.path.join(a.out, "log.jsonl"), "a") as f:
            f.write(json.dumps({"id": e["id"], "kind": e["kind"], "seed": a.seed, "secs": secs, "prompt": e["prompt"]}) + "\n")
        print(e["id"], "done", secs, "s", flush=True)


if __name__ == "__main__":
    main()
