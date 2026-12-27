#!/usr/bin/env python3
"""Makes Tidesend's plank-and-post models as Blender scripts: no Meshy, no credits, low poly from the start.
Needs `pip install bpy pillow` (Python 3.13), or run it inside Blender: blender -b -P tools/plank_kit/build.py -- shack --out=/tmp/k

  python3 tools/plank_kit/build.py all --out=/tmp/k
  python3 tools/plank_kit/build.py shop --out=/tmp/k --crook=1.6 --seed=4 --skin=teal --on=land --name=shop_teal
  python3 tools/plank_kit/build.py street --out=/tmp/k       every house in the skins and places street.gd shows

--crook is how crooked: 0 straight, 1 as designed, 2 about to fall over. --seed deals other planks. For a house, --skin is a set
of colours from parts.SKINS and --on is water (stilts) or land; for the skiff, --paint is a row of the picture. Recipe: docs/recipes/plank-kit.md."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import atlas, houses, models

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


def export(kit, name, out, picture):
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


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    opt = dict(a[2:].split("=", 1) for a in args if a.startswith("--"))
    names = [a for a in args if not a.startswith("--")]
    if not names:
        raise SystemExit(__doc__ + "\n\nModels: " + ", ".join(models.MODELS))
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
        elif n == "skiff" and "paint" in opt:
            how["paint"] = opt["paint"]
        export(models.MODELS[n](**how), opt.get("name", n) if len(names) == 1 else n, out, picture)


main()
