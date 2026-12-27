#!/usr/bin/env python3
"""Makes Tidesend's plank-and-post models as Blender scripts: no Meshy, no credits, low poly from the start.
Needs `pip install bpy pillow` (Python 3.13), or run it inside Blender: blender -b -P tools/plank_kit/build.py -- shack --out=/tmp/k

  python3 tools/plank_kit/build.py all --out=/tmp/k
  python3 tools/plank_kit/build.py shack --out=/tmp/k --crook=1.6 --seed=4 --skin=teal --name=shack_teal

--crook is how crooked: 0 straight, 1 as designed, 2 about to fall over. --seed deals other planks. --skin (shack only) is a
set of colours from models.SKINS; --shape (shack only) is one
of models.SHAPES; --paint (skiff only) is a row of the picture. Recipe: docs/recipes/plank-kit.md."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import atlas, models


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
    print(f"KIT {name}: {sum(len(f) - 2 for f in kit.faces)} triangles, {os.path.getsize(path) // 1024} KB")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    opt = dict(a[2:].split("=", 1) for a in args if a.startswith("--"))
    names = [a for a in args if not a.startswith("--")]
    if not names:
        raise SystemExit(__doc__)
    if names == ["all"]:
        names = list(models.MODELS)
    out = os.path.abspath(opt.get("out", "/tmp/plank_kit"))
    os.makedirs(out, exist_ok=True)
    picture = atlas.paint(os.path.join(out, "plank_kit.png"))
    for n in names:
        how = {k: t(opt[k]) for k, t in (("seed", int), ("crook", float), ("skin", str), ("shape", str)) if k in opt and (k not in ("skin", "shape") or n == "shack")}
        if "paint" in opt and n == "skiff":
            how["paint"] = opt["paint"]
        export(models.MODELS[n](**how), opt.get("name", n) if len(names) == 1 else n, out, picture)


main()
