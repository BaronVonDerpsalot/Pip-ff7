"""Finds the glass in the plank kit's models and writes where each pane is, for the rooms behind them (docs/recipes/window-rooms.md):

  python3 tools/plank_kit/panes.py            after any model in assets/houses/tidesend, strand, quay or tenement_test has changed

panes.json: {model: [[middle, across, up, round], ...]} in the game's axes. `across` and `up` are the pane's whole sides; the glass looks the way
of across x up. Reads the .glb files as they are, so no model has to be made again."""
import json, math, os, struct, sys

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDERS = ["tidesend", "strand", "quay", "reach", "cypress", "sluice", "sunken", "market", "wilds", "tenement_test"]
GLASS = (1.5 * 128 / 1024, (1998 + 16) / 2048)          # the glass swatch's middle (atlas.py)
SKIP = {"bell_tower"}                                   # its windows are boards
LEAST = 0.3                                             # metres: bottles and floats are smaller


def read(path):
    data = open(path, "rb").read()
    n = struct.unpack("<I", data[12:16])[0]
    j, raw = json.loads(data[20:20 + n]), data[28 + n:]

    def get(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        t = {5126: "f", 5125: "I", 5123: "H"}[a["componentType"]]
        d = struct.unpack_from(f"<{c * a['count']}{t}", raw, v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return [d[k:k + c] for k in range(0, len(d), c)]

    node = next((x for x in j["nodes"] if x["name"] == "fill"), None)
    if node is None:
        return [], [], []
    p = j["meshes"][node["mesh"]]["primitives"][0]
    return get(p["attributes"]["POSITION"]), get(p["attributes"]["TEXCOORD_0"]), [i[0] for i in get(p["indices"])]


sub = lambda a, b: [x - y for x, y in zip(a, b)]
dot = lambda a, b: sum(x * y for x, y in zip(a, b))
cross = lambda a, b: [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
size = lambda a: math.sqrt(dot(a, a))
unit = lambda a: [x / max(size(a), 1e-9) for x in a]


def panes(path):
    at, uv, idx = read(path)
    glass = {i for i, q in enumerate(uv) if abs(q[0] - GLASS[0]) < 0.002 and abs(q[1] - GLASS[1]) < 0.004}
    top = {i: i for i in glass}

    def root(i):
        while top[i] != i:
            i = top[i]
        return i

    way = {}
    for k in range(0, len(idx), 3):
        t = idx[k:k + 3]
        if t[0] in glass:
            top[root(t[1])] = top[root(t[2])] = root(t[0])
            way.setdefault(t[0], cross(sub(at[t[1]], at[t[0]]), sub(at[t[2]], at[t[0]])))
    flat = {}
    for i in glass:
        flat.setdefault(root(i), []).append(i)
    found = []
    for ids in flat.values():
        n = unit([sum(way[i][q] for i in ids if i in way) for q in range(3)])
        if abs(n[1]) > 0.35 or len(ids) not in (4, 10):
            continue
        pts = [at[i] for i in ids]
        upright = unit(sub([0, 1, 0], [n[1] * x for x in n]))
        level = cross(upright, n)
        mid = [sum(p[q] for p in pts) / len(pts) for q in range(3)]
        if len(ids) == 4:                                # a house leans, and its windows with it: the sides as they are, not square
            turn = lambda p: math.atan2(dot(sub(p, mid), upright), dot(sub(p, mid), level))
            bl, br, tr, tl = sorted(pts, key=turn)
            across = [(br[q] + tr[q] - bl[q] - tl[q]) / 2 for q in range(3)]
            up = [(tl[q] + tr[q] - bl[q] - br[q]) / 2 for q in range(3)]
        else:
            across, up = [[x * 2 * max(abs(dot(sub(p, mid), s)) for p in pts) for x in s] for s in (level, upright)]
        if min(size(across), size(up)) < LEAST:
            continue
        r = lambda v: [round(x, 3) for x in v]
        found.append([r(mid), r(across), r(up), int(len(ids) == 10)])
    return sorted(found)


def main():
    for folder in FOLDERS:
        base = os.path.join(HERE, "../../assets/houses", folder)
        out = {}
        for f in sorted(os.listdir(base)):
            if f.endswith(".glb") and f[:-4] not in SKIP:
                got = panes(os.path.join(base, f))
                if got:
                    out[f[:-4]] = got
        with open(os.path.join(base, "panes.json"), "w") as f:
            f.write("{\n" + ",\n".join(f"\t{json.dumps(k)}: {json.dumps(v)}" for k, v in out.items()) + "\n}\n")
        print(folder, {k: len(v) for k, v in out.items()})


main()
