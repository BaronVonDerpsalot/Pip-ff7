"""Dialogue portraits of the cast in the screens' Ghibli style, from each creature's concept image (no LoRA training).

FLUX.1 Kontext dev (fp8, Comfy-Org repack, on the pod's volume) takes the concept as a reference and repaints it as a
head-and-shoulders portrait with one expression; the Ghibli Art LoRA pulls it to the screens' look. Never Pip: he
comes from the Blender rig (CLAUDE.md), so his portraits are renders.

    python tools/portraits/kontext_portraits.py --url https://<pod>-8188.proxy.runpod.net --out <dir> \
        --concepts <dir of concept pngs> [--only frog,squirrel] [--expr happy,worried] [--seed 4102]

Writes <out>/<name>_<expression>.png at 1024x1024.
"""
import argparse, io, json, os, sys, time, urllib.parse

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "screens"))
from bulk_paint import Comfy  # noqa: E402
from PIL import Image  # noqa: E402

EXPRESSIONS = {
    "neutral": "calm and neutral, mouth closed",
    "happy": "a big warm happy smile, eyes crinkled",
    "worried": "worried and anxious: mouth closed and turned down, brows raised and tilted, eyes looking aside",
    "angry": "cross and angry: mouth shut tight, heavy frowning brows, glaring",
    "surprised": "startled: eyes very wide, mouth a small round O",
}
# Kontext follows "change X to Y" better than a description: the first wording copied the frogs' open-mouth grin.
# Props rendered on the 3D model came out mangled (Mike, 2026-12-09), so references are rendered without them
# and each prop is described in words instead. Keys are KitProp.prop names (scripts/kit_prop.gd).
PROP_WORDS = {
    "reed_crown": "wears a small crown woven from dry reeds (not metal) on its head",
    "reed_crown_lily": "wears a small crown woven from dry reeds (not metal) with a white water lily on its head",
    "acorn_chain": "wears a chain of acorns round its neck",
    "ledger_pencil": "holds a small ledger book and a pencil",
    "quill_paper": "holds a feather quill and a sheet of paper",
    "log_drum": "rests one hand on a hollow log drum",
    "letter_satchel": "carries a leather letter satchel",
}
PROMPT = ("Change the character's facial expression to {expr}, and repaint it as a head-and-shoulders dialogue portrait facing the viewer. "
          "Keep the character's design, colours, markings and proportions exactly the same. "
          "Ghibli Art, modern Studio Ghibli animated-film character painting, crisp and high definition, clean outlines, "
          "vibrant rich colours, a soft blurred green marsh background in bright daylight. No text, no frame.")


def workflow(ref, text, seed, prefix):
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-dev-fp8.safetensors"}},
        "2": {"class_type": "UNETLoader", "inputs": {"unet_name": "flux1-dev-kontext_fp8_scaled.safetensors", "weight_dtype": "default"}},
        "3": {"class_type": "LoraLoader", "inputs": {"model": ["2", 0], "clip": ["1", 1], "lora_name": "Ghibli-Art.safetensors", "strength_model": 0.8, "strength_clip": 0.8}},
        "4": {"class_type": "LoadImage", "inputs": {"image": ref}},
        "5": {"class_type": "FluxKontextImageScale", "inputs": {"image": ["4", 0]}},
        "6": {"class_type": "VAEEncode", "inputs": {"pixels": ["5", 0], "vae": ["1", 2]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": text}},
        "8": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["7", 0], "latent": ["6", 0]}},
        "9": {"class_type": "FluxGuidance", "inputs": {"conditioning": ["8", 0], "guidance": 2.5}},
        "10": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["7", 0]}},
        "11": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1024, "height": 1024, "batch_size": 1}},
        "12": {"class_type": "KSampler", "inputs": {"model": ["3", 0], "positive": ["9", 0], "negative": ["10", 0], "latent_image": ["11", 0], "seed": seed, "steps": 24, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "13": {"class_type": "VAEDecode", "inputs": {"samples": ["12", 0], "vae": ["1", 2]}},
        "14": {"class_type": "SaveImage", "inputs": {"images": ["13", 0], "filename_prefix": prefix}},
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", required=True); ap.add_argument("--out", required=True); ap.add_argument("--concepts", required=True)
    ap.add_argument("--props", help="props.json from the reference render: {name: [prop, ...]}")
    ap.add_argument("--only"); ap.add_argument("--expr", default=",".join(EXPRESSIONS)); ap.add_argument("--seed", type=int, default=4102)
    a = ap.parse_args()
    c = Comfy(a.url)
    os.makedirs(a.out, exist_ok=True)
    props = json.load(open(a.props)) if a.props else {}
    props = {k.lower().replace(", ", "_").replace(" ", "_").replace("'", ""): v for k, v in props.items()}
    names = sorted(os.path.splitext(f)[0] for f in os.listdir(a.concepts) if f.endswith(".png") and not f.startswith("props"))
    if a.only:
        names = [n for n in names if n in a.only.split(",")]
    jobs = []
    for n in names:
        ref = c.upload(Image.open(os.path.join(a.concepts, n + ".png")).convert("RGB"), f"pip_concept_{n}.png")
        for e in a.expr.split(","):
            if os.path.exists(os.path.join(a.out, f"{n}_{e}.png")):
                continue
            text = PROMPT.format(expr=EXPRESSIONS[e])
            if props.get(n):
                text += " The character " + " and ".join(PROP_WORDS.get(p, p.replace("_", " ")) for p in props[n]) + "."
            wf = workflow(ref, text, a.seed, f"pip/portraits/{n}_{e}")
            jobs.append((n, e, c.req("/prompt", json.dumps({"prompt": wf}).encode())["prompt_id"]))
    for n, e, pid in jobs:
        while True:
            h = c.req(f"/history/{pid}")
            if pid in h:
                break
            time.sleep(4)
        st = h[pid]["status"]
        if st.get("status_str") == "error":
            print(n, e, "ERROR", json.dumps(st)[:500], flush=True); continue
        i = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])][0]
        q = urllib.parse.urlencode({"filename": i["filename"], "subfolder": i["subfolder"], "type": "output"})
        Image.open(io.BytesIO(c.req("/view?" + q, raw=True))).save(os.path.join(a.out, f"{n}_{e}.png"))
        print(n, e, "done", flush=True)


if __name__ == "__main__":
    main()
