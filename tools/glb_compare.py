"""Compares two .glb files: their structure (nodes, meshes, skins, materials, images) and each animation's channels.
Run it before copying a new export of Pip over assets/pip/live3d/pip_live.glb, to check that only the action you meant
to add or change differs ("Live 3D Pip" in docs/recipes/pip-blender.md). Plain Python, no packages needed:
    python -I tools/glb_compare.py <repo .glb> <new .glb>
"""
import hashlib
import json
import struct
import sys

COMP = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    _, _, length = struct.unpack_from("<III", data, 0)
    off, js, binc = 12, None, b""
    while off < length:
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A:
            js = json.loads(chunk)
        else:
            binc = chunk
        off += 8 + clen
    return js, binc


def accessor(js, binc, i):
    a = js["accessors"][i]
    bv = js["bufferViews"][a["bufferView"]]
    fmt, size = COMP[a["componentType"]]
    n = a["count"] * NCOMP[a["type"]]
    start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride")
    if stride and stride != size * NCOMP[a["type"]]:
        vals = []
        for k in range(a["count"]):
            vals += struct.unpack_from("<" + fmt * NCOMP[a["type"]], binc, start + k * stride)
        return vals
    return list(struct.unpack_from("<" + fmt * n, binc, start))


def anims(js, binc):
    nodes = js["nodes"]
    out = {}
    for a in js.get("animations", []):
        chans = {}
        for c in a["channels"]:
            s = a["samplers"][c["sampler"]]
            key = (nodes[c["target"]["node"]].get("name"), c["target"]["path"])
            t = accessor(js, binc, s["input"])
            v = accessor(js, binc, s["output"])
            chans[key] = (s.get("interpolation", "LINEAR"), [round(x, 5) for x in t], [round(x, 4) for x in v])
        out[a["name"]] = chans
    return out


def structure(js):
    return {
        "nodes": [(n.get("name"), n.get("mesh"), n.get("skin"), tuple(n.get("children", []))) for n in js["nodes"]],
        "meshes": [(m.get("name"), len(m["primitives"])) for m in js["meshes"]],
        "materials": [m.get("name") for m in js.get("materials", [])],
        "images": [(i.get("name"), i.get("mimeType")) for i in js.get("images", [])],
        "skins": [(s.get("name"), len(s["joints"])) for s in js.get("skins", [])],
    }


def mesh_hash(js, binc):
    """A fingerprint of the first 2000 values of every mesh attribute: enough to catch a changed mesh."""
    h = hashlib.sha256()
    for m in js["meshes"]:
        for p in m["primitives"]:
            for k in sorted(p["attributes"]):
                h.update(str(accessor(js, binc, p["attributes"][k])[:2000]).encode())
    return h.hexdigest()[:16]


old_js, old_bin = read_glb(sys.argv[1])
new_js, new_bin = read_glb(sys.argv[2])
so, sn = structure(old_js), structure(new_js)
for k in so:
    print(f"{k}: {'same' if so[k] == sn[k] else 'DIFFERENT'}")
    if so[k] != sn[k]:
        print("  old:", so[k][:12])
        print("  new:", sn[k][:12])
print("mesh data:", "same" if mesh_hash(old_js, old_bin) == mesh_hash(new_js, new_bin) else "DIFFERENT")
ao, an = anims(old_js, old_bin), anims(new_js, new_bin)
print("old animations:", list(ao), " new animations:", list(an))
for name in ao:
    if name not in an:
        print(f"{name}: MISSING in new")
        continue
    diff = [k for k in ao[name] if ao[name][k] != an[name].get(k)]
    maxd = 0.0
    for k in diff:
        o, n = ao[name][k], an[name].get(k)
        if n and len(o[2]) == len(n[2]) and o[1] == n[1]:
            maxd = max(maxd, max(abs(a - b) for a, b in zip(o[2], n[2])))
        else:
            maxd = float("inf")
    print(f"{name}: {len(ao[name])} channels, {len(diff)} differ, max value difference {maxd}")
for name in an:
    if name not in ao:
        ch = an[name]
        t = sorted({x for v in ch.values() for x in v[1]})
        interp = sorted({v[0] for v in ch.values()})
        print(f"{name}: NEW, {len(ch)} channels, t {t[0]}..{t[-1]} ({len(t)} times), interp {interp}")
