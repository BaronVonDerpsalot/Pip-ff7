# Puts a current creature's skeleton and clips onto a new still model: weights copied from the nearest surface of the old body.
#   pip install bpy; python3 transfer_rig.py old_live.glb new_still.glb out.glb [yaw_degrees]
import bpy, sys, math
from mathutils import Vector, Matrix
old, new, out = sys.argv[1:4]
yaw = math.radians(float(sys.argv[4])) if len(sys.argv) > 4 else 0.0
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=old)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
src = max((o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups), key=lambda o: len(o.data.vertices))
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=new)
mesh = next(o for o in set(bpy.data.objects) - before if o.type == "MESH")
mw = mesh.matrix_world.copy(); mesh.parent = None; mesh.data.transform(Matrix.Rotation(yaw, 4, "Z") @ mw); mesh.matrix_world = Matrix()
arm.data.pose_position = "REST"; bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
def box(pts):
    lo = Vector(map(min, zip(*pts))); hi = Vector(map(max, zip(*pts))); return lo, hi
ev = src.evaluated_get(dg)
olo, ohi = box([ev.matrix_world @ v.co for v in ev.data.vertices])
nlo, nhi = box([v.co for v in mesh.data.vertices])
s = (ohi.z - olo.z) / (nhi.z - nlo.z)
oc = (olo + ohi) / 2; nc = (nlo + nhi) / 2
mesh.data.transform(Matrix.Translation((oc.x, oc.y, olo.z)) @ Matrix.Scale(s, 4) @ Matrix.Translation((-nc.x, -nc.y, -nlo.z)))
for g in src.vertex_groups: mesh.vertex_groups.new(name=g.name)
m = mesh.modifiers.new("w", "DATA_TRANSFER"); m.object = src; m.use_vert_data = True
m.data_types_verts = {"VGROUP_WEIGHTS"}; m.vert_mapping = "POLYINTERP_NEAREST"
m.layers_vgroup_select_src = "ALL"; m.layers_vgroup_select_dst = "NAME"
bpy.context.view_layer.objects.active = mesh
bpy.ops.object.modifier_apply(modifier=m.name)
loose = sum(1 for v in mesh.data.vertices if not any(g.weight > 0 for g in v.groups))
world = mesh.matrix_world.copy(); mesh.parent = arm; mesh.matrix_world = world
mesh.modifiers.new("arm", "ARMATURE").object = arm
for o in [o for o in bpy.data.objects if o.type == "MESH" and o != mesh]: bpy.data.objects.remove(o)
arm.data.pose_position = "POSE"
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
print("unweighted vertices:", loose, "of", len(mesh.data.vertices))
