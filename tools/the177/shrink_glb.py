#!/usr/bin/env python3
"""THE-177: shrink a GLB by re-encoding its embedded PNG textures as JPEG (and optionally downscaling).
Run on the pod (Pillow is there): python3 shrink_glb.py in.glb out.glb [max_px=1024] [quality=88]"""
import io, json, struct, sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
mx = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
q = int(sys.argv[4]) if len(sys.argv) > 4 else 88
b = open(src, "rb").read()
_, _, _ = struct.unpack("<III", b[:12])
jl, = struct.unpack("<I", b[12:16]); js = json.loads(b[20:20 + jl])
off = 20 + jl
bl, = struct.unpack("<I", b[off:off + 4]); bin_ = b[off + 8:off + 8 + bl]
bvs = js["bufferViews"]
img_bv = {im["bufferView"]: i for i, im in enumerate(js.get("images", [])) if "bufferView" in im}
out = bytearray()
for i, bv in enumerate(bvs):
    data = bin_[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
    if i in img_bv:
        im = Image.open(io.BytesIO(data)).convert("RGB")
        if max(im.size) > mx:
            r = mx / max(im.size); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
        buf = io.BytesIO(); im.save(buf, "JPEG", quality=q); data = buf.getvalue()
        js["images"][img_bv[i]]["mimeType"] = "image/jpeg"
    while len(out) % 4: out.append(0)
    bv["byteOffset"] = len(out); bv["byteLength"] = len(data); out += data
while len(out) % 4: out.append(0)
js["buffers"][0]["byteLength"] = len(out)
j = json.dumps(js, separators=(",", ":")).encode()
while len(j) % 4: j += b" "
total = 12 + 8 + len(j) + 8 + len(out)
open(dst, "wb").write(struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(out), 0x004E4942) + out)
print(dst, total)
