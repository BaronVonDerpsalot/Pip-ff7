"""Every picture inside every GLB in assets/: sizes, and what the big ones are. python3 -I scratch/animal_audit/textures.py"""
import json, struct, glob, io, collections
from PIL import Image
c = collections.Counter(); big = []; multi = []
for f in glob.glob("assets/**/*.glb", recursive=True):
    b = open(f, "rb").read()
    if b[:4] != b"glTF": print("not glb", f); continue
    n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20+n]); bn = b[28+n:]; k = 0
    for i in j.get("images", []):
        if "bufferView" not in i: continue
        v = j["bufferViews"][i["bufferView"]]; o = v.get("byteOffset", 0)
        s = Image.open(io.BytesIO(bn[o:o+v["byteLength"]])).size; c[s] += 1; k += 1
        if max(s) > 1024: big.append((f, s))
    if k > 1: multi.append((f, k))
print(c.most_common(12)); print("over 1024:", big); print("more than one picture:", multi[:20], len(multi))
