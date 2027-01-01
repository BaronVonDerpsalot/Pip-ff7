#!/usr/bin/env python3
"""Turns a raw Meshy (or TRELLIS) model into a game-ready one, in one command: drops the maps the toon fill ignores,
shrinks the picture, renames the bones, and cuts triangles as far as the shape allows. Recipe: docs/recipes/new-models.md.

  python3 tools/art3d/ready.py house   raw.glb assets/houses/wickwater/mill.glb
  python3 tools/art3d/ready.py walker  raw.glb assets/creatures/otter/otter_live.glb --name otter
  python3 tools/art3d/ready.py --check [files...]        what is over budget (all of assets/ when no files are named)

Kinds and their triangle budgets are in BUDGET. A cut is kept only if 99% of the surface stays within --tol percent of
the model's size and next to none of it moves far, so the result may stay over budget: it then says OVER,
and the fix is a lower face count in Meshy. --target=N cuts to N whatever the measure says, for a picture to judge.
--keep-picture leaves the picture's bytes alone (for a model already in the game). Needs: pip install meshoptimizer
numpy trimesh scipy pillow."""
import argparse, ctypes, io, json, os, struct, subprocess, sys

# triangles, picture size in pixels. A quad is two triangles: Meshy's "4,000 quads" arrives as 8,000 here.
BUDGET = {"prop": (4000, 512), "house": (8000, 1024), "landmark": (12000, 1024), "walker": (8000, 1024)}
LANDMARKS = ("bath", "hall", "bandstand", "tower")
MIXAMO_TO_KIT = {"Spine": "Spine02", "Spine1": "Spine01", "Spine2": "Spine", "Neck": "neck", "HeadTop_End": "head_end"}
TYPES = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        if raw[:4] != b"glTF":
            raise SystemExit(f"{path}: not a .glb (a git-lfs pointer?)")
        n = struct.unpack("<I", raw[12:16])[0]
        self.js = json.loads(raw[20:20 + n])
        self.blobs = []
        rest = raw[28 + n:]
        for v in self.js.get("bufferViews", []):
            o = v.get("byteOffset", 0)
            self.blobs.append(rest[o:o + v["byteLength"]])

    def read(self, i):
        import numpy as np
        a = self.js["accessors"][i]
        if "sparse" in a or "bufferView" not in a:
            raise SystemExit("sparse accessors aren't handled")
        dt, w = np.dtype(TYPES[a["componentType"]]), WIDTH[a["type"]]
        stride = self.js["bufferViews"][a["bufferView"]].get("byteStride", dt.itemsize * w)
        data = np.frombuffer(self.blobs[a["bufferView"]], np.uint8)[a.get("byteOffset", 0):]
        rows = np.lib.stride_tricks.as_strided(data, (a["count"], dt.itemsize * w), (stride, 1))
        return np.ascontiguousarray(rows).view(dt).reshape(a["count"], w)

    def replace(self, i, arr):
        """Gives accessor i new rows, in a view of its own (the old view goes in `write` if nothing else uses it)."""
        a = self.js["accessors"][i]
        a.pop("byteOffset", None)
        a["count"] = len(arr)
        if "min" in a:
            a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
        old = self.js["bufferViews"][a["bufferView"]]
        self.js["bufferViews"].append({"buffer": 0, **({"target": old["target"]} if "target" in old else {})})
        self.blobs.append(arr.tobytes())
        a["bufferView"] = len(self.blobs) - 1

    def write(self, path):
        js = self.js
        used = sorted({x["bufferView"] for x in js["accessors"] + js.get("images", []) if "bufferView" in x})
        out, views = bytearray(), []
        for i in used:
            out += b"\0" * (-len(out) % 4)
            views.append({**js["bufferViews"][i], "byteOffset": len(out), "byteLength": len(self.blobs[i])})
            out += self.blobs[i]
        out += b"\0" * (-len(out) % 4)
        for x in js["accessors"] + js.get("images", []):
            if "bufferView" in x:
                x["bufferView"] = used.index(x["bufferView"])
        js["bufferViews"], js["buffers"] = views, [{"byteLength": len(out)}]
        text = json.dumps(js, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(out)))
            f.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(out), 0x004E4942) + out)

    def prims(self):
        return [p for m in self.js.get("meshes", []) for p in m["primitives"]]

    def triangles(self):
        a = self.js["accessors"]
        return sum(a[p["indices"] if "indices" in p else p["attributes"]["POSITION"]]["count"] // 3 for p in self.prims())


def simplify(pos, nor, uv, idx, target):
    import numpy as np, meshoptimizer as mo
    c, lib = ctypes, mo.simplifier.lib  # the package's wrapper passes a bare float to C unless the signature is declared
    fp, ip = c.POINTER(c.c_float), c.POINTER(c.c_uint)
    lib.meshopt_simplifyWithAttributes.argtypes = [ip, ip, c.c_size_t, fp, c.c_size_t, c.c_size_t, fp, c.c_size_t, fp,
        c.c_size_t, c.POINTER(c.c_ubyte), c.c_size_t, c.c_float, c.c_uint, fp]
    lib.meshopt_simplifyWithAttributes.restype = c.c_size_t
    out = np.zeros(len(idx), np.uint32)
    n = mo.simplify_with_attributes(out, idx, pos, np.ascontiguousarray(np.hstack([nor, uv]), np.float32),
        np.array([.5, .5, .5, 4, 4], np.float32), target_index_count=target * 3, target_error=1.0)
    return out[:n]


def corner_normals(pos, idx):
    """For a file that has none: only steers the cut, and isn't written (Godot makes its own on import)."""
    import numpy as np
    tri = idx.reshape(-1, 3)
    face = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    same = np.unique(np.round(pos * 1e5).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)
    sums = np.zeros((same.max() + 1, 3), np.float32)
    for k in range(3):
        np.add.at(sums, same[tri[:, k]], face)
    return (sums / np.maximum(np.linalg.norm(sums, axis=1, keepdims=True), 1e-12))[same]


def nearest(points, mesh, seed):
    """Distance from each point to the mesh: exact, over the triangles that own the 12 closest of many surface samples."""
    import numpy as np, trimesh
    from scipy.spatial import cKDTree
    spots, face = trimesh.sample.sample_surface(mesh, 80000, seed=seed)
    face = face[cKDTree(spots).query(points, k=12, workers=-1)[1]]
    near = trimesh.triangles.closest_point(mesh.triangles[face.reshape(-1)], np.repeat(points, 12, axis=0))
    return np.linalg.norm(near.reshape(-1, 12, 3) - points[:, None], axis=2).min(1)


def drift(pos, before, after):
    """How far the surface moved, both ways, in percent of the model's diagonal: (99th percentile, percent of the
    surface that moved over 0.7, area ratio). Not the single worst point: Meshy leaves hundreds of loose scraps of 3 to
    40 triangles in a house, and losing one of them would veto every cut."""
    import numpy as np, trimesh
    a, b = (trimesh.Trimesh(pos, i.reshape(-1, 3), process=False) for i in (before, after))
    diag = float(np.linalg.norm(a.bounds[1] - a.bounds[0]))
    d = [nearest(trimesh.sample.sample_surface(x, 40000, seed=s)[0], y, s + 2) / diag * 100 for x, y, s in ((a, b, 1), (b, a, 2))]
    return max(np.percentile(q, 99) for q in d), max((q > 0.7).mean() * 100 for q in d), b.area / a.area


def fits(m, tol):
    return m[0] <= tol and m[1] <= 0.1 and abs(1 - m[2]) <= 0.08


def cut(glb, budget, tol, forced):
    """Cuts one-mesh models to the budget, or to the lowest count that still fits. Every kept corner is one of the
    original's, with its own weights and picture position, so skins and paint still line up."""
    import numpy as np
    prims = glb.prims()
    if len(prims) != 1 or "indices" not in prims[0] or prims[0].get("targets"):
        return "not cut (more than one part, or shape keys)"
    p = prims[0]
    at = p["attributes"]
    pos, uv = (glb.read(at[k]).astype(np.float32) for k in ("POSITION", "TEXCOORD_0"))
    idx = glb.read(p["indices"]).reshape(-1).astype(np.uint32)
    nor = glb.read(at["NORMAL"]).astype(np.float32) if "NORMAL" in at else corner_normals(pos, idx)
    whole = len(idx) // 3
    if whole <= (forced or budget):
        return "already inside the budget"
    best, seen = None, None
    if forced:
        best = simplify(pos, nor, uv, idx, forced)
        seen = drift(pos, idx, best)
    else:
        low, high, t = budget, whole, budget   # low doesn't fit, high does: the budget first, then halve the gap
        while high - low > max(250, whole // 40) or t == budget:
            got = simplify(pos, nor, uv, idx, t)
            m = drift(pos, idx, got)
            if fits(m, tol):
                best, seen, high = got, m, t
                if t == budget:
                    break
            else:
                low = t
            t = (low + high) // 2
        if best is None:
            return "not cut (any cut moves the surface too far)"
    used, renumbered = np.unique(best, return_inverse=True)
    for k in at.values():
        glb.replace(k, glb.read(k)[used])
    glb.js["accessors"][p["indices"]]["componentType"] = 5125
    glb.replace(p["indices"], renumbered.reshape(-1, 1).astype("<u4"))
    return "99%% of the surface moved under %.2f%%, %.3f%% of it moved far, area %.2f" % seen


def holes(im):
    """Where the picture is the pure magenta Meshy leaves on parts it never saw (a whole patch of it under the bathhouse)."""
    import numpy as np
    from scipy import ndimage
    p = np.asarray(im.convert("RGB")).astype(int)
    core = (np.minimum(p[..., 0], p[..., 2]) > 130) & (p[..., 1] < 30) & (abs(p[..., 0] - p[..., 2]) < 40)
    if core.mean() < 0.0005:
        return None
    blush = np.minimum(p[..., 0], p[..., 2]) - p[..., 1] > 12   # the pink the picture's own blur left round the patch
    return ndimage.binary_dilation(core, iterations=3) | (ndimage.binary_dilation(core, iterations=16) & blush)


def fill_holes(im):
    """Paints them with the nearest colour that is really there, darkened a little: they are always in shadowed places."""
    import numpy as np
    from PIL import Image
    from scipy import ndimage
    bad = holes(im)
    if bad is None:
        return im
    p = np.asarray(im).copy()
    row, col = ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True)
    p[bad, :3] = (p[row, col][bad, :3] * 0.8).astype(p.dtype)
    print(f"  painted over {bad.mean() * 100:.1f}% of the picture: Meshy left it magenta")
    return Image.fromarray(p)


def tidy_materials(glb, size, name):
    from PIL import Image
    js = glb.js
    pictures = []
    for m in js.get("materials", []):
        pbr = m.setdefault("pbrMetallicRoughness", {})
        for k in ("normalTexture", "occlusionTexture"):
            m.pop(k, None)
        pbr.pop("metallicRoughnessTexture", None)
        pbr["metallicFactor"], pbr["roughnessFactor"] = 0.0, 1.0
        for slot in (pbr.get("baseColorTexture"), m.get("emissiveTexture")):
            if slot and slot["index"] not in pictures:
                pictures.append(slot["index"])
    textures, images = [], []
    for t in pictures:
        old = js["images"][js["textures"][t]["source"]]
        im = Image.open(io.BytesIO(glb.blobs[old["bufferView"]]))
        clear = im.mode in ("RGBA", "LA") and im.getchannel("A").getextrema()[0] < 255
        im = fill_holes(im.convert("RGBA" if clear else "RGB"))
        if max(im.size) > size:
            im.thumbnail((size, size), Image.LANCZOS)
        buf = io.BytesIO()
        im.save(buf, "PNG") if clear else im.save(buf, "JPEG", quality=90, subsampling=0)
        glb.blobs.append(buf.getvalue())
        js["bufferViews"].append({"buffer": 0})
        textures.append({**js["textures"][t], "source": len(images)})
        images.append({"bufferView": len(glb.blobs) - 1, "mimeType": "image/png" if clear else "image/jpeg",
            **({"name": name + "_base" + (str(len(images)) if images else "")} if name else {})})
    for m in js.get("materials", []):
        for slot in (m["pbrMetallicRoughness"].get("baseColorTexture"), m.get("emissiveTexture")):
            if slot:
                slot["index"] = pictures.index(slot["index"])
    if pictures:
        js["textures"], js["images"] = textures, images


def ready(a):
    glb = Glb(a.src)
    tris, px = BUDGET[a.kind]
    tris = a.budget or tris
    before = glb.triangles()
    for n in glb.js.get("nodes", []):
        if n.get("name", "").startswith("mixamorig:"):
            n["name"] = MIXAMO_TO_KIT.get(n["name"][10:], n["name"][10:])
    if not a.keep_picture:
        tidy_materials(glb, a.px or px, a.name)
    said = cut(glb, tris, a.tol, a.target)
    glb.write(a.dst)
    after = glb.triangles()
    print(f"{'OK  ' if after <= tris * 1.05 else 'OVER'} {a.dst}: {before} -> {after} triangles (budget {tris}), "
        f"{os.path.getsize(a.src) / 1e6:.2f} -> {os.path.getsize(a.dst) / 1e6:.2f} MB; {said}")


def kind_of(path, glb):
    if glb.js.get("skins"):
        return "walker"
    if os.path.basename(path)[:-4] in LANDMARKS:
        return "landmark"
    return "house" if "/houses/" in path or "/town3d" in path else "prop"


def check(files):
    files = files or subprocess.check_output(["git", "ls-files", "assets/*.glb"], text=True).splitlines()
    over = []
    for f in files:
        glb = Glb(f)
        kind = kind_of(f, glb)
        if glb.triangles() > BUDGET[kind][0] * 1.05:
            over.append((glb.triangles() / BUDGET[kind][0], f, kind, glb.triangles()))
    for r, f, kind, n in sorted(over, reverse=True):
        print(f"OVER {f}: {n} triangles, {r:.1f} times the {kind} budget")
    pink = []
    for f in files:
        glb = Glb(f)
        from PIL import Image
        for x in glb.js.get("images", []):
            if "bufferView" in x and holes(Image.open(io.BytesIO(glb.blobs[x["bufferView"]]))) is not None:
                pink.append(f)
    for f in pink:
        print(f"PINK {f}: Meshy's magenta filler is in its picture")
    print(f"{len(files)} models, {len(over)} over budget, {len(pink)} with magenta filler")


def main():
    if "--check" in sys.argv:
        return check([x for x in sys.argv[1:] if x != "--check"])
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("kind", choices=BUDGET)
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--name", default="", help="names the picture inside the file; without it Godot calls the texture <file>_0")
    ap.add_argument("--px", type=int, default=0)
    ap.add_argument("--tol", type=float, default=0.35)
    ap.add_argument("--budget", type=int, default=0, help="aim lower than the kind's own budget, still inside --tol")
    ap.add_argument("--target", type=int, default=0)
    ap.add_argument("--keep-picture", action="store_true")
    ready(ap.parse_args())


if __name__ == "__main__":
    main()
