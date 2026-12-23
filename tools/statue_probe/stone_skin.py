"""Makes the stone skin of the Hall Square statue (scripts/shy_statue.gd) from the slim frog's own picture: the painting stays, in
one worn grey, with nothing darker than a wet flagstone.

    python3 tools/statue_probe/stone_skin.py
"""
import io
import json
import struct

import numpy as np
from PIL import Image

HOME = "assets/creatures/frog_slim/"
raw = open(HOME + "frog_slim_live.glb", "rb").read()
size = struct.unpack("<I", raw[12:16])[0]
info = json.loads(raw[20:20 + size])
view = info["bufferViews"][info["images"][0]["bufferView"]]
start = 28 + size + view.get("byteOffset", 0)
skin = Image.open(io.BytesIO(raw[start:start + view["byteLength"]])).convert("L").resize((1024, 1024), Image.LANCZOS)
grey = (np.asarray(skin, dtype=np.float32) / 255.0) ** 0.75
rng = np.random.default_rng(3)
speck = np.asarray(Image.fromarray(rng.integers(0, 255, (256, 256), dtype=np.uint8)).resize((1024, 1024), Image.BICUBIC), dtype=np.float32) / 255.0
stone = 0.42 + 0.42 * grey + 0.07 * (speck - 0.5)
out = np.stack([stone * 0.98, stone, stone * 0.95], axis=-1)
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(HOME + "skins/stone.png")
