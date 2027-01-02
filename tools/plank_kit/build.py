#!/usr/bin/env python3
"""Makes Tidesend's plank-and-post models as Blender scripts: no Meshy, no credits, low poly from the start.
Needs `pip install bpy pillow` (Python 3.13), or run it inside Blender: blender -b -P tools/plank_kit/build.py -- shack --out=/tmp/k

  python3 tools/plank_kit/build.py all --out=/tmp/k
  python3 tools/plank_kit/build.py shop --out=/tmp/k --crook=1.6 --seed=4 --skin=teal --on=land --name=shop_teal
  python3 tools/plank_kit/build.py street --out=/tmp/k       every house in the skins and places street.gd shows
  python3 tools/plank_kit/build.py game                      the ones the game uses, into assets/houses/tidesend/
  python3 tools/plank_kit/build.py strand                    the same houses in Spawnbury's seaside style, into assets/houses/strand/, with a picture and colours of their own
  python3 tools/plank_kit/build.py quay                      Bell Tower Quay's buildings, all its own, into assets/houses/quay/; `quay stern tower` makes only those again
  python3 tools/plank_kit/build.py reach                     Croaksworth's Reach's, the same way; any district in LOOKS below goes by its id
  python3 tools/plank_kit/build.py doors                     only where the game models' front doors are, into kit.json (needs no bpy)
  python3 tools/plank_kit/build.py tad                       Tad Fairweather's plane and home, into assets/houses/tad/ (they wear the town's picture)
  python3 tools/plank_kit/build.py posy                      Posy Pockett's cart and what she sells, into assets/houses/posy/ (they wear the town's picture)
  python3 tools/plank_kit/build.py road                      what stands along a road between two districts, into assets/houses/road/, with a kit.json of their own
  python3 tools/plank_kit/build.py scatter                   what grows wild on a town's bare ground, into assets/houses/scatter/, with a kit.json of their own
  python3 tools/plank_kit/build.py tenements                 the tenement in eight sizes, into assets/houses/tenement_test/
  python3 tools/plank_kit/build.py tenement --out=/tmp/k --floors=5 --doors=10

--crook is how crooked: 0 straight, 1 as designed, 2 about to fall over. --seed deals other planks. For a house, --skin is a set
of colours from parts.SKINS and --on is water (stilts) or land; for the skiff, --paint is a row of the picture. Recipe: docs/recipes/plank-kit.md."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
try:
    import bpy
except ImportError:
    bpy = None                                     # only `doors` can do without it
from mathutils import Vector

import atlas, cypress, houses, market, models, parts, posy, quay as quay_, reach, road, scatter, sluice, sunken, tad, waterside, wilds

# the street's houses: file name -> model and settings
STREET = {
    "s_shack": ("shack", dict(skin="grey", seed=3, water=False)), "s_two": ("two_storey", dict(skin="teal", seed=5, water=False)),
    "s_corner": ("corner", dict(skin="mustard", seed=6, water=False)), "s_shop": ("shop", dict(skin="coral", seed=7, water=False)),
    "s_row": ("row", dict(skin="grey", seed=8, water=False)), "s_lookout": ("lookout", dict(skin="brown", seed=9, water=False)),
    "s_grand": ("grand", dict(skin="cream", seed=10, water=False)), "s_privy": ("privy", dict(skin="grey", seed=11, water=False)),
    "s_hut": ("hut", dict(skin="mustard", seed=12)), "s_boathouse": ("boathouse", dict(skin="brown", seed=13)),
    "s_winch": ("winch_house", dict(skin="grey", seed=14)), "s_boat": ("houseboat", dict(skin="teal", seed=15)),
    "s_boat2": ("houseboat", dict(skin="mustard", seed=16)), "s_shack2": ("shack", dict(skin="coral", seed=17)),
}


# what the game stands in a Tidesend town (scripts/towns/plank_houses.gd reads kit.json): model -> how many deals of the planks.
# The colours are left open, so any house can wear any skin there.
GAME = {"shack": 2, "two_storey": 2, "corner": 1, "shop": 2, "row": 1, "lookout": 1, "grand": 1, "hut": 2, "boathouse": 1, "privy": 1}
TALL = {"tenement": dict(floors=5, doors=5)}      # the Leaning Fifteen (docs/plans/divide-story.md)
GAME_BLOCKS = {"tenement": 1, "longhouse": 1, "warren": 1}
# the tenement test (scenes/grey/tenement_test.tscn), in a folder of its own so no town picks them: (floors, doors)
TEST = [(3, 5), (5, 5), (3, 10), (5, 3), (2, 10), (5, 10), (4, 7), (7, 4)]
GAME_WATER = {"hut": 1, "winch_house": 1, "houseboat": 1}
GAME_PROPS = ["skiff", "ferry", "barrel", "crate", "crab_pot", "lamp_post", "signpost"]
GAME_TREES = {"cypress": 3, "moss_oak": 2}        # and the rest of waterside.py, one of each
HEAD = 2.0                                        # what stands below this is in Pip's way


def mesh_of(name, kit, faces, uvs, mat, smooth):
    used = sorted({i for f in faces for i in f})
    at = {v: i for i, v in enumerate(used)}
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(kit.verts[i]) for i in used], [], [[at[i] for i in f] for f in faces])
    if uvs:
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", [c for face in uvs for uv in face for c in uv])
    mesh.polygons.foreach_set("use_smooth", [smooth] * len(faces))
    if mat:
        mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)


def doors_of(kit):
    """Every front door as [x, y, z, the way it faces in radians], in the game's axes: the middle of its foot. Before take_solid."""
    out = []
    for boards, knob in kit.doors:
        p = [kit.verts[i] for i in boards]
        q = [kit.verts[i] for i in knob]
        way = sum(q[len(q) // 2:], Vector()) / (len(q) - len(q) // 2) - sum(q[:len(q) // 2], Vector()) / (len(q) // 2)
        foot = min(v.z for v in p)
        low = [v for v in p if v.z < foot + 0.3]
        mid = sum(low, Vector()) / len(low)
        out.append([round(mid.x, 2), round(foot, 2), round(-mid.y, 2), round(math.atan2(way.x, -way.y), 2)])
    return out


def take_solid(kit):
    """Takes the unseen faces out of the kit: what is left is only what is drawn. Gives them back as {name: faces of corners}, and the trail."""
    found = {name: [[tuple(kit.verts[v]) for v in kit.faces[i]] for i in sorted(which)] for name, which in (("floors", kit.floors), ("rails", kit.rails)) if which}
    trail = [[round(kit.verts[i].x, 2), round(kit.verts[i].z, 2), round(-kit.verts[i].y, 2)] for i in kit.trail]
    keep, _ = kit.drawn()
    used = sorted({v for i in keep for v in kit.faces[i]})
    at = {v: i for i, v in enumerate(used)}
    kit.bare = {n for n, i in enumerate(keep) if i in kit.bare}
    kit.faces, kit.uvs = [tuple(at[v] for v in kit.faces[i]) for i in keep], [kit.uvs[i] for i in keep]
    kit.verts, kit.floors, kit.rails = [kit.verts[v] for v in used], set(), set()
    return found, trail


def export(kit, name, out, picture):
    take_solid(kit)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in kit.verts], [], kit.faces)
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", [c for face in kit.uvs for uv in face for c in uv])
    mat = bpy.data.materials.new("plank_kit")
    mat.use_nodes = True
    shade = mat.node_tree.nodes["Principled BSDF"]
    shade.inputs["Roughness"].default_value = 1.0
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(picture)
    mat.node_tree.links.new(tex.outputs["Color"], shade.inputs["Base Color"])
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    path = os.path.join(out, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animations=False)
    xs, ys, zs = zip(*kit.verts)
    print(f"KIT {name}: {sum(len(f) - 2 for f in kit.faces)} triangles, {os.path.getsize(path) // 1024} KB, "
          f"{max(xs) - min(xs):.1f} wide, {max(ys) - min(ys):.1f} deep, {max(zs):.1f} tall")


def far_faces(kit):
    """The faces that count from far off: each board's big outer side, without its edges, its back and the odds and ends."""
    top = {}

    def root(v):
        while top.setdefault(v, v) != v:
            v = top[v]
        return v

    for f in kit.faces:
        for v in f[1:]:
            top[root(v)] = root(f[0])
    size, way, biggest = [], [], {}
    for f in kit.faces:
        p = [kit.verts[i] for i in f]
        n = sum(((p[i] - p[0]).cross(p[i + 1] - p[0]) for i in range(1, len(p) - 1)), Vector())
        size.append(n.length / 2)
        way.append(n.normalized())
        biggest[root(f[0])] = max(biggest.get(root(f[0]), 0), size[-1])
    middle = Vector((0, 0, max(v.z for v in kit.verts) * 0.4))
    keep = []
    for i, f in enumerate(kit.faces):
        out = sum((kit.verts[v] for v in f), Vector()) / len(f) - middle
        if size[i] > 0.006 and size[i] > biggest[root(f[0])] * 0.3 and way[i].dot(out.normalized()) > -0.12:
            keep.append(i)
    return keep


def export_game(kit, name, out):
    """Three meshes and no picture: `fill` wears the shared one, `ink` is the outline's twin with its normals smoothed already,
    and `far` is `fill` for a distance and for the shadow."""
    doors = doors_of(kit)
    solid, trail = take_solid(kit)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for part, faces in solid.items():                                # what he stands on and bumps into
        mesh = bpy.data.meshes.new(part)
        mesh.from_pydata([p for f in faces for p in f], [], [range(sum(map(len, faces[:i])), sum(map(len, faces[:i + 1]))) for i in range(len(faces))])
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(part, mesh))
    mesh_of("fill", kit, kit.faces, kit.uvs, None, False)
    far = far_faces(kit)
    mesh_of("far", kit, [kit.faces[i] for i in far], [kit.uvs[i] for i in far], None, False)
    mesh_of("ink", kit, [f for i, f in enumerate(kit.faces) if i not in kit.bare], None, None, True)
    path = os.path.join(out, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animations=False, export_materials="NONE")
    low = [v for v in kit.verts if -0.2 < v.z < HEAD] or kit.verts
    tris = sum(len(f) - 2 for f in kit.faces)
    print(f"KIT {name}: {tris} triangles, {sum(len(kit.faces[i]) - 2 for i in far)} far off, {os.path.getsize(path) // 1024} KB")
    # Blender's y is minus Godot's z: the front is at +z there
    return {"box": [round(n, 2) for n in (min(v.x for v in low), max(v.x for v in low), -max(v.y for v in low), -min(v.y for v in low))],
            "tall": round(max(v.z for v in kit.verts), 2), "triangles": tris, **({"fronts": doors} if doors else {}), **({"trail": trail} if trail else {})}


# Spawnbury's Strand: The Divide's houses in a style of their own (parts.STRAND), stood up straighter, with the round one nobody else has.
# a number is that many deals of the planks; a list is one deal per item, with its settings. The seeds run on down the table, so new rows go at the end
STRAND_HOUSES = {"shack": 2, "two_storey": 2, "corner": 1, "shop": 1, "row": 1, "lookout": 1, "grand": 1, "hut": 1, "lampshade": 1,
                 "villa": 1, "hat_shop": 1, "guesthouse": [dict(), dict(top="arch"), dict(top="barn", floors=2)], "net_loft": 1, "tearoom": 1}


STRAND_ASKED = {"villa", "hat_shop", "guesthouse", "net_loft", "tearoom"}   # stood only where the map names one, never dealt to a plot


def strand(out):
    os.makedirs(out, exist_ok=True)
    atlas.paint(os.path.join(out, "strand_kit_base.png"), palette="strand")
    models_, seed = {}, 320
    for model, deals in STRAND_HOUSES.items():
        for i, how in enumerate(deals if isinstance(deals, list) else [{}] * deals):
            seed += 1
            name = model + ("" if i == 0 else f"_{i + 1}")
            kit = models.MODELS[model](seed=seed, crook=0.55, skin="open", water=False, style="strand", **how)
            models_[name] = {"model": model, "water": False, **({"asked": True} if model in STRAND_ASKED else {}), **export_game(kit, name, out)}
    line = lambda d: ",\n".join(f"\t\t{json.dumps(k)}: {json.dumps(v)}" for k, v in d.items())
    skins = {s: [list(atlas.ROWS[r]) for r in parts.slots(s, parts.STRAND)] for s in parts.STRAND}
    with open(os.path.join(out, "kit.json"), "w") as f:
        f.write('{\n\t"picture": "strand_kit_base.png",\n\t"skins": {\n' + line(skins) + '\n\t},\n\t"models": {\n' + line(models_) + "\n\t}\n}\n")


# Bell Tower Quay: nothing of the other districts' at all. Name -> model and settings; the ones on legs of their own stand in the basin.
QUAY_HOUSES = {"stern": ("stern", {}), "keel": ("keel", {}), "bridge_house": ("bridge_house", {}), "rope_works": ("rope_works", {}), "lamp_house": ("lamp_house", {}),
               "plumbs": ("plumbs", {}), "tower": ("tower", dict(crook=.35)), "stack": ("stack", {}), "twins": ("twins", {}), "wheelhouse": ("wheelhouse", {}),
               "net_hut": ("net_hut", {}), "net_hut_2": ("net_hut", dict(floors=4, twin=True)), "net_hut_3": ("net_hut", dict(floors=2)),
               "net_hut_high": ("net_hut", dict(floors=2, high=3.4)), "wheelhouse_high": ("wheelhouse", dict(high=3.0))}


def quay(out, only=()):
    os.makedirs(out, exist_ok=True)
    atlas.paint(os.path.join(out, "quay_kit_base.png"), palette="quay")
    path, models_ = os.path.join(out, "kit.json"), {}
    if only:
        models_ = json.load(open(path))["models"]
    for i, (name, (model, how)) in enumerate(QUAY_HOUSES.items()):
        if only and name not in only:
            continue
        asked = model in quay_.ASKED or "high" in how
        models_[name] = {"model": model, "water": False, **({"asked": True} if asked else {}), **export_game(quay_.make(model, 500 + i, **how), name, out)}
    if not only or "great_bell" in only:
        models_["great_bell"] = {"model": "great_bell", "prop": True, **export_game(quay_.great_bell(), "great_bell", out)}
    line = lambda d: ",\n".join(f"\t\t{json.dumps(k)}: {json.dumps(v)}" for k, v in d.items())
    skins = {s: [list(atlas.ROWS[r]) for r in parts.slots(s, parts.QUAY)] for s in parts.QUAY}
    with open(path, "w") as f:
        f.write('{\n\t"picture": "quay_kit_base.png",\n\t"skins": {\n' + line(skins) + '\n\t},\n\t"models": {\n' + line(models_) + "\n\t}\n}\n")


# The districts that came after the Quay, each with a module of its own: HOUSES, PROPS, ASKED and make(). id -> (module, its colours)
LOOKS = {"reach": (reach, parts.REACH), "cypress": (cypress, parts.CYPRESS), "sluice": (sluice, parts.SLUICE), "sunken": (sunken, parts.SUNKEN), "market": (market, parts.MARKET),
         "wilds": (wilds, parts.WILDS)}   # the last is the country between them


def spots(kit):
    """The tops of its chimneys, and its lanterns with how big each is, in the game's own axes."""
    out = {}
    if hasattr(kit, "smoke"):
        out["smoke"] = [[round(x, 2), round(z, 2), round(-y, 2)] for x, y, z in kit.smoke]
    if hasattr(kit, "lights"):
        out["lights"] = [[round(x, 2), round(z, 2), round(-y, 2), round(r, 2)] for x, y, z, r in kit.lights]
    return out


def look(id, out, only=()):
    """One of them, into a folder of its own; with names, only those again."""
    os.makedirs(out, exist_ok=True)
    mod, skins_ = LOOKS[id]
    path = os.path.join(out, "kit.json")
    models_ = json.load(open(path))["models"] if only else {}
    atlas.paint(os.path.join(out, id + "_kit_base.png"), palette=id)
    for i, (name, (model, how, wet)) in enumerate(mod.HOUSES.items()):
        if not only or name in only:
            kit = mod.make(model, 700 + i, wet=wet, **how)
            models_[name] = {"model": model, "water": wet, **({"asked": True} if model in mod.ASKED else {}), **export_game(kit, name, out)}
            models_[name].update(spots(kit))
        if name in getattr(mod, "BOX", {}):
            models_[name]["box"] = mod.BOX[name]
    for name, make in mod.PROPS.items():
        if not only or name in only:
            kit = make()
            models_[name] = {"model": name, "prop": True, **export_game(kit, name, out), **({"ends": kit.ends} if hasattr(kit, "ends") else {}), **spots(kit)}
    line = lambda d: ",\n".join(f"\t\t{json.dumps(k)}: {json.dumps(v)}" for k, v in d.items())
    skins = {s: [list(atlas.ROWS[r]) for r in parts.slots(s, skins_)] for s in skins_}
    with open(path, "w") as f:
        f.write('{\n\t"picture": "' + id + '_kit_base.png",\n\t"skins": {\n' + line(skins) + '\n\t},\n\t"models": {\n' + line(models_) + "\n\t}\n}\n")


def game_houses():
    """The town's houses, one after another: name, model, whether it stands in water, and the thing itself."""
    seed = 20
    for table, water in ((GAME, False), (GAME_WATER, True), (GAME_BLOCKS, False)):
        for model, deals in table.items():
            for i in range(deals):
                seed += 1
                name = model + ("_water" if water and model == "hut" else "") + ("" if i == 0 else f"_{i + 1}")
                yield name, model, water, models.MODELS[model](seed=seed, skin="open", water=water, **TALL.get(model, {}))


def doors(out):
    """Writes where the front doors are into a kit.json that is there already, without making any model again."""
    path = os.path.join(out, "kit.json")
    text = open(path).read()
    for name, _, _, kit in game_houses():
        found = doors_of(kit)
        _, trail = take_solid(kit)
        old = json.loads(text)["models"][name]
        if old.get("trail", []) != trail or old["triangles"] != sum(len(f) - 2 for f in kit.faces):
            raise SystemExit(f"{name} has changed since it was exported: run `game` instead")
        if found:
            was = {k: v for k, v in old.items() if k != "trail"}
            line = json.dumps({**{k: v for k, v in was.items() if k != "fronts"}, "fronts": found, **({"trail": trail} if trail else {})})
            text = text.replace(f'{json.dumps(name)}: {json.dumps(old)}', f'{json.dumps(name)}: {line}')
        print(f"DOORS {name}: {len(found)}")
    with open(path, "w") as f:
        f.write(text)


def game(out):
    os.makedirs(out, exist_ok=True)
    atlas.paint(os.path.join(out, "plank_kit_base.png"))     # `_base`: model_textures.py then packs it for the graphics card
    models_ = {}
    for name, model, water, kit in game_houses():
        models_[name] = {"model": model, "water": water, **({"block": True} if model in GAME_BLOCKS else {}), **export_game(kit, name, out)}
    for model in GAME_PROPS:
        models_[model] = {"model": model, "prop": True, **export_game(models.MODELS[model](**({"paint": "@wall0"} if model == "skiff" else {})), model, out)}
    for model in waterside.WATERSIDE:
        for i in range(GAME_TREES.get(model, 1)):
            name = model + ("" if i == 0 else f"_{i + 1}")
            models_[name] = {"model": model, "prop": True, **export_game(models.MODELS[model](seed=i * 7 + 3), name, out)}
    skins = {s: [list(atlas.ROWS[r]) for r in parts.slots(s)] for s in parts.SKINS if s != "open"}
    line = lambda d: ",\n".join(f"\t\t{json.dumps(k)}: {json.dumps(v)}" for k, v in d.items())
    with open(os.path.join(out, "kit.json"), "w") as f:
        f.write('{\n\t"rows": ' + json.dumps({n: list(r) for n, r in atlas.ROWS.items()}) + ',\n\t"skins": {\n' + line(skins) + '\n\t},\n\t"models": {\n' + line(models_) + "\n\t}\n}\n")


def tenements(out):
    os.makedirs(out, exist_ok=True)
    found = {}
    for i, (floors, doors) in enumerate(TEST):
        name = f"tenement_{floors}x{doors}"
        kit = models.MODELS["tenement"](seed=60 + i, skin="open", water=False, floors=floors, doors=doors)
        found[name] = {"model": "tenement", "floors": floors, "doors": doors, **export_game(kit, name, out)}
        xs = [v.x for v in kit.verts]
        found[name]["leans"] = [round(min(xs), 2), round(max(xs), 2)]                  # how far its roofs reach out over its neighbours
    with open(os.path.join(out, "kit.json"), "w") as f:
        f.write('{\n\t"models": {\n' + ",\n".join(f"\t\t{json.dumps(k)}: {json.dumps(v)}" for k, v in found.items()) + "\n\t}\n}\n")


def things(out, made, listed=False):
    os.makedirs(out, exist_ok=True)
    found = {name: {"model": name, "prop": True, **export_game(make(), name, out)} for name, make in made.items()}
    if listed:
        with open(os.path.join(out, "kit.json"), "w") as f:
            f.write('{\n\t"models": {\n' + ",\n".join(f"\t\t{json.dumps(k)}: {json.dumps(v)}" for k, v in found.items()) + "\n\t}\n}\n")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    opt = dict(a[2:].split("=", 1) for a in args if a.startswith("--"))
    names = [a for a in args if not a.startswith("--")]
    if not names:
        raise SystemExit(__doc__ + "\n\nModels: " + ", ".join(models.MODELS))
    if names == ["game"]:
        return game(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/tidesend"))))
    if names == ["strand"]:
        return strand(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/strand"))))
    if names[0] == "quay":                          # and only these of them: quay stern tower
        return quay(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/quay"))), names[1:])
    if names[0] in LOOKS:                           # the same: reach manor gate
        return look(names[0], os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses", names[0]))), names[1:])
    if names == ["doors"]:
        return doors(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/tidesend"))))
    if names == ["tenements"]:
        return tenements(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/tenement_test"))))
    if names == ["tad"]:
        return things(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/tad"))), tad.TAD)
    if names == ["posy"]:
        return things(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/posy"))), posy.POSY)
    if names == ["road"]:
        return things(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/road"))), road.ROAD, True)
    if names == ["scatter"]:
        return things(os.path.abspath(opt.get("out", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/houses/scatter"))), scatter.SCATTER, True)
    out = os.path.abspath(opt.get("out", "/tmp/plank_kit"))
    os.makedirs(out, exist_ok=True)
    picture = atlas.paint(os.path.join(out, "plank_kit.png"))
    if names == ["street"]:
        for name, (model, how) in STREET.items():
            export(models.MODELS[model](**how), name, out, picture)
        names = list(models.PROPS)
    if names == ["all"]:
        names = list(models.MODELS)
    for n in names:
        how = {k: t(opt[k]) for k, t in (("seed", int), ("crook", float)) if k in opt}
        if n in houses.HOUSES:
            how.update({"skin": opt.get("skin", "grey"), "water": opt.get("on", "water") == "water"})
            how.update({q: int(opt[q]) for q in ("floors", "doors") if q in opt})
        elif n == "skiff" and "paint" in opt:
            how["paint"] = opt["paint"]
        export(models.MODELS[n](**how), opt.get("name", n) if len(names) == 1 else n, out, picture)


main()
