"""Triangles, textures, bones and clips of every creature GLB. python3 -I scratch/animal_audit/stats.py"""
import json, struct, glob, os, io
from PIL import Image
fs = sorted(glob.glob("assets/creatures/**/*.glb", recursive=True)) + ["assets/houses/strand_things/bix.glb", "assets/new_models/tidesend_crab.glb"]
for f in fs:
    b = open(f, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20+n]); bn = b[28+n:]
    tri = 0
    for m in j.get("meshes", []):
        for p in m["primitives"]:
            a = p.get("indices", p["attributes"]["POSITION"]); tri += j["accessors"][a]["count"] // 3
    tx = []
    for i in j.get("images", []):
        if "bufferView" in i:
            v = j["bufferViews"][i["bufferView"]]; o = v.get("byteOffset", 0)
            im = Image.open(io.BytesIO(bn[o:o+v["byteLength"]])); tx.append("%dx%d/%s/%dK" % (*im.size, im.format, v["byteLength"]//1024))
        else: tx.append(i.get("uri"))
    print(f.replace("assets/", ""), "%dK" % (len(b)//1024), "tri", tri, "bones", sum(len(s["joints"]) for s in j.get("skins", [])), "clips", len(j.get("animations", [])), tx)
