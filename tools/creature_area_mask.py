"""Makes a first area mask for a kit creature, to paint over (tint by area, VillagerLook.tint_areas).

The mask is the creature's base texture's layout (its UVs) in flat colours: red fur, green belly, blue
markings. It starts from the same keying the game does (texels near the fur's colour are fur, pale
low-saturation ones are belly), so painting only fixes what the keying gets wrong. Meshy's UV layout is in hundreds of small pieces,
so paint the mask on the model, not flat: in Blender, import the creature's .glb, add the mask as an image
texture and use Texture Paint (pure red, green or blue). The base texture is also written to
../preprocessing/creature_masks/ (outside git) for reference.

    python tools/creature_area_mask.py frog                 # assets/creatures/frog/frog_areas.png
    python tools/creature_area_mask.py frog --skin toad_grump
    python tools/creature_area_mask.py frog --markings dark  # the fur's darker patches start as markings

Then set the creature's area_mask to the PNG (Villager or KitCreature, Tint by area). Import it with
filter on and no mipmaps, as any texture.
"""
import argparse
import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
CREATURES = ROOT / "assets" / "creatures"


def base_texture(glb: Path) -> Image.Image:
    """The first image packed in a .glb (a Meshy model's base colour)."""
    data = glb.read_bytes()
    json_len = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20:20 + json_len])
    bin_start = 20 + json_len + 8
    mats = gltf.get("materials", [])
    index = 0
    if mats and "baseColorTexture" in mats[0].get("pbrMetallicRoughness", {}):
        index = gltf["textures"][mats[0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    view = gltf["bufferViews"][gltf["images"][index]["bufferView"]]
    start = bin_start + view.get("byteOffset", 0)
    return Image.open(io.BytesIO(data[start:start + view["byteLength"]])).convert("RGB")


def chroma(rgb: np.ndarray) -> np.ndarray:
    return rgb[..., :2] / np.maximum(rgb.sum(-1, keepdims=True), 1e-3)


def fur_key(rgb: np.ndarray) -> tuple[np.ndarray, float]:
    """The commonest mid-bright coloured texel's colour, and a reach, as VillagerLook.fur_key_of finds them."""
    small = rgb[::8, ::8].reshape(-1, 3)
    l = small @ [0.299, 0.587, 0.114]
    sat = small.max(-1) - small.min(-1)
    pick = small[(l > 0.12) & (l < 0.8) & (sat > 0.05)]
    ch = chroma(pick)
    bins = np.floor(ch / 0.025).astype(int)
    keys, counts = np.unique(bins, axis=0, return_counts=True)
    centre = (keys[counts.argmax()] + 0.5) * 0.025
    d = np.linalg.norm(ch - centre, axis=-1)
    near = d < 0.05
    return pick[near].mean(0), float(np.clip(d[near].mean() * 12.0, 0.28, 0.45))


def smoothstep(a: float, b: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("creature")
    ap.add_argument("--skin", help="a skin from the creature's skins/ folder, instead of its own texture")
    ap.add_argument("--markings", choices=["none", "dark"], default="none",
                    help="dark: the fur's darker patches start as markings")
    ap.add_argument("--reach", type=float, default=0.0, help="fur reach (0: found from the texture)")
    args = ap.parse_args()

    folder = CREATURES / args.creature
    if args.skin:
        tex = Image.open(folder / "skins" / f"{args.skin}.png").convert("RGB")
        name = args.skin
    else:
        tex = base_texture(folder / f"{args.creature}_live.glb")
        name = args.creature
        under = ROOT.parent / "preprocessing" / "creature_masks"
        under.mkdir(parents=True, exist_ok=True)
        tex.save(under / f"{name}_base.png")
    rgb = np.asarray(tex, dtype=np.float32) / 255.0
    key, reach = fur_key(rgb)
    reach = args.reach or reach
    l = rgb @ [0.299, 0.587, 0.114]
    sat = rgb.max(-1) - rgb.min(-1)
    belly = smoothstep(0.66, 0.76, l) * (1 - smoothstep(0.12, 0.25, sat))
    fur = (1 - smoothstep(reach * 0.5, reach, np.linalg.norm(chroma(rgb) - chroma(key[None])[0], axis=-1) * 4)) * (1 - belly)
    keep = l < 0.14
    fur[keep] = 0
    belly[keep] = 0
    marks = np.zeros_like(fur)
    if args.markings == "dark":
        fur_l = l[fur > 0.5]
        cut = np.percentile(fur_l, 30) if fur_l.size else 0.0
        marks = fur * smoothstep(cut + 0.03, cut - 0.03, l)
        fur = fur * (1 - marks)
    mask = np.stack([fur, belly, marks], -1)
    out = folder / f"{name}_areas.png"
    Image.fromarray((mask * 255).round().astype(np.uint8)).save(out)
    print(f"fur key {np.round(key * 255).astype(int)}, reach {reach:.2f}: wrote {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
