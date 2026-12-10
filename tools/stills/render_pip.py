"""Pose Pip's game model (assets/pip/live3d/pip_live.glb, never changed) for one cinematic still, and render it.

Runs in plain Python with Blender as a module (`pip install bpy`; blender.org is blocked from cloud threads):
    python -I tools/stills/render_pip.py tools/stills/shots/<id>.json <outdir>
Writes pip_color.png (RGBA), pip_depth.png (near = white), and props_color.png when the shot has props or
kit creatures (their alpha is the mask stills.py repaints harder). Recipe: docs/recipes/pip-blender.md, "Cinematic stills".
Shot keys: action/frame, pose {bone: [x,y,z] degrees, bone-local, on top of the action}, turn, lift, camera
(azimuth 0 = facing Pip, elevation, distance in Pip-heights, lens, aim [x,y,z] Pip-heights from his feet, shift),
size, samples, lighting (sky, sky_strength, sun_*, points), props (knapsack, sword, barrow) and models
(kit creatures by name: height and at in Pip-heights, -y is in front of him; turn; glow)."""
import bpy, json, sys, math, os
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from mathutils import Vector, Euler, Quaternion
shot = json.load(open(sys.argv[1])); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(REPO, "assets/pip/live3d/pip_live.glb"))
for o in list(bpy.data.objects):
    if o.name.startswith("Icosphere"): bpy.data.objects.remove(o)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
PIP = set(bpy.data.objects)
sc = bpy.context.scene
arm.animation_data_create()
act = bpy.data.actions[shot.get("action", "pip_idle")]
arm.animation_data.action = act
try:
    arm.animation_data.action_slot = act.slots[0]
except Exception: pass
sc.frame_set(int(shot.get("frame", 1)))
# extra rotations: {"bone": [x,y,z] degrees, bone-local euler, multiplied onto the action pose}
bpy.context.view_layer.update()
for bn, rot in shot.get("pose", {}).items():
    pb = arm.pose.bones[bn]
    pb.rotation_mode = 'QUATERNION'
    q = Euler([math.radians(a) for a in rot], 'XYZ').to_quaternion()
    pb.rotation_quaternion = pb.rotation_quaternion @ q
    pb.keyframe_insert("rotation_quaternion", frame=sc.frame_current)
for bn, loc in shot.get("loc", {}).items():
    pb = arm.pose.bones[bn]; pb.location = pb.location + Vector(loc)
    pb.keyframe_insert("location", frame=sc.frame_current)
arm.rotation_mode = 'XYZ'
arm.rotation_euler.z += math.radians(shot.get("turn", 0))
arm.location.z += shot.get("lift", 0)
sc.frame_set(sc.frame_current)
bpy.context.view_layer.update()
def flat(name, rgb, rough=0.8):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = rough
    return m
def dots(name, base, dot):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    b = nt.nodes["Principled BSDF"]; v = nt.nodes.new("ShaderNodeTexVoronoi"); v.inputs["Scale"].default_value = 9
    mr = nt.nodes.new("ShaderNodeMix"); mr.data_type = 'RGBA'
    lt = nt.nodes.new("ShaderNodeMath"); lt.operation = 'LESS_THAN'; lt.inputs[1].default_value = 0.22
    nt.links.new(v.outputs["Distance"], lt.inputs[0]); nt.links.new(lt.outputs[0], mr.inputs["Factor"])
    mr.inputs[6].default_value = (*base, 1); mr.inputs[7].default_value = (*dot, 1)
    nt.links.new(mr.outputs[2], b.inputs["Base Color"]); return m
def cyl(a, b, r, mat):
    a, b = Vector(a), Vector(b); d = b - a
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, location=(a + b) / 2, vertices=12)
    o = bpy.context.object; o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); o.data.materials.append(mat); return o
def box(c, size, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c); o = bpy.context.object
    o.scale = size; o.rotation_euler = [math.radians(x) for x in rot]; o.data.materials.append(mat); return o
for p in shot.get("props", []):
    if p["type"] == "knapsack":
        hb = arm.pose.bones[p.get("hand", "hand.R")]
        h = arm.matrix_world @ hb.tail
        tip = h + Vector(p["dir"]); start = h - Vector(p["dir"]) * 0.12
        cyl(start, tip, 0.06, flat("stick", (0.35, 0.2, 0.08)))
        bpy.ops.mesh.primitive_uv_sphere_add(radius=p.get("size", 0.75), location=tip + Vector((0, 0, -0.45 * p.get("size", 0.75))))
        o = bpy.context.object; o.scale = (1, 0.9, 0.85); o.data.materials.append(dots("sack", (0.75, 0.08, 0.06), (0.95, 0.92, 0.85)))
        bpy.ops.object.shade_smooth()
    if p["type"] == "sword":
        hb = arm.pose.bones[p.get("hand", "hand.R")]; h = arm.matrix_world @ hb.tail; d = Vector(p["dir"])
        steel = flat("steel", (0.7, 0.72, 0.78), 0.3)
        cyl(h - d * 0.25, h, 0.07, flat("grip", (0.3, 0.18, 0.08)))
        cyl(h, h + d, 0.09, steel)
        box(h + d * 0.02, (0.6, 0.12, 0.12), flat("guard", (0.6, 0.5, 0.2)))
    if p["type"] == "barrow":
        wood = flat("wood", (0.42, 0.27, 0.14)); z = p.get("floor", 1.5); L, W, Hh = 4.6, 3.4, p.get("wall", 0.9)
        cx, cy = p.get("at", (0, 0))
        box((cx, cy, z - 0.1), (W, L, 0.2), wood)
        for sx in (-1, 1): box((cx + sx * W / 2, cy, z + Hh / 2), (0.15, L, Hh), wood)
        for sy in (-1, 1): box((cx, cy + sy * L / 2, z + Hh / 2), (W, 0.15, Hh), wood)
        wr = p.get("wheel", 0.85); bpy.ops.mesh.primitive_cylinder_add(radius=wr, depth=0.35, location=(cx, cy - L / 2 - 0.6, wr if not p.get("wheel_up") else wr + 1.2), vertices=24)
        w = bpy.context.object; w.rotation_euler = (0, math.radians(90), 0); w.data.materials.append(flat("wheel", (0.25, 0.16, 0.08)))
        for sx in (-1, 1):
            cyl((cx + sx * W * 0.4, cy - L / 2 - 0.6, w.location.z), (cx + sx * W * 0.45, cy + L / 2 + 2.2, z + 0.6), 0.12, wood)
        for sx in (-1, 1): cyl((cx + sx * W * 0.4, cy + L / 2 - 0.3, z - 0.2), (cx + sx * W * 0.4, cy + L / 2 - 0.3, z - 0.2 - p.get("legs", 1.3)), 0.12, wood)
bpy.context.view_layer.update()
# bounds of the posed body
dg = bpy.context.evaluated_depsgraph_get()
pts = []
for o in bpy.data.objects:
    if o.type == 'MESH' and o in PIP:
        e = o.evaluated_get(dg); m = e.to_mesh()
        pts += [e.matrix_world @ v.co for v in m.vertices]; e.to_mesh_clear()
lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
centre = (lo + hi) / 2; height = hi.z - lo.z
print("BOUNDS", tuple(lo), tuple(hi))
for mdl in shot.get("models", []):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(REPO, "assets/creatures/%s/%s_live.glb" % (mdl["name"], mdl["name"])))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.name.startswith("Icosphere"): bpy.data.objects.remove(o)
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None]
    bpy.context.view_layer.update()
    for o in new:
        if o.type == 'ARMATURE' and o.animation_data: o.animation_data.action = None
    bpy.context.view_layer.update(); dg2 = bpy.context.evaluated_depsgraph_get(); P = []
    for o in new:
        if o.type == 'MESH':
            e = o.evaluated_get(dg2); m = e.to_mesh(); P += [e.matrix_world @ v.co for v in m.vertices]; e.to_mesh_clear()
    mlo = Vector([min(p[i] for p in P) for i in range(3)]); mhi = Vector([max(p[i] for p in P) for i in range(3)])
    k = mdl.get("height", 1.0) * (hi.z - lo.z) / (mhi.z - mlo.z)
    base = Vector(((mlo.x + mhi.x) / 2, (mlo.y + mhi.y) / 2, mlo.z))
    pivot = bpy.data.objects.new("pivot_" + mdl["name"], None); sc.collection.objects.link(pivot)
    for r in roots: r.parent = pivot; r.location = (r.location - base)
    pivot.scale = (k, k, k); pivot.rotation_euler = (0, 0, math.radians(mdl.get("turn", 0)))
    h = hi.z - lo.z; at = mdl.get("at", [0, 0, 0])  # in Pip-heights from his feet; +y is behind him
    pivot.location = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)) + Vector(at) * h
    for o in new:
        if o.type == 'MESH' and mdl.get("glow"):
            for ms in o.data.materials:
                if ms and ms.use_nodes and "Principled BSDF" in ms.node_tree.nodes:
                    b = ms.node_tree.nodes["Principled BSDF"]; b.inputs["Emission Color"].default_value = (*mdl["glow"], 1); b.inputs["Emission Strength"].default_value = mdl.get("glow_strength", 0.3)
bpy.context.view_layer.update()
# camera: azimuth (0 = in front of Pip's face), elevation, distance in Pip-heights, lens
cam_d = bpy.data.cameras.new("cam"); cam = bpy.data.objects.new("cam", cam_d); sc.collection.objects.link(cam); sc.camera = cam
cam_d.lens = shot.get("lens", 50)
az = math.radians(shot.get("azimuth", 0)); el = math.radians(shot.get("elevation", 5)); dist = shot.get("distance", 3.0) * height
# Pip faces world -Y after import? measured by 'front' axis option
fwd = Vector(shot.get("front", [0, -1, 0]))
side = fwd.cross(Vector((0, 0, 1)))
dirv = (fwd * math.cos(az) + side * math.sin(az)) * math.cos(el) + Vector((0, 0, math.sin(el)))
target = centre + Vector((0, 0, shot.get("aim_z", 0) * height))
if "aim" in shot: target = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)) + Vector(shot["aim"]) * height
cam.location = target + dirv * dist
cam.rotation_euler = (target - cam.location).to_track_quat('-Z', 'Y').to_euler()
sh = shot.get("shift", [0, 0]); cam_d.shift_x, cam_d.shift_y = sh
W, H = shot.get("size", [1024, 576])
sc.render.resolution_x, sc.render.resolution_y = W, H
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = shot.get("samples", 48)
sc.render.film_transparent = True
sc.view_settings.view_transform = 'Standard'
# light
world = bpy.data.worlds.new("w"); sc.world = world; world.use_nodes = True
bg = world.node_tree.nodes["Background"]; bg.inputs[0].default_value = shot.get("sky", (0.75, 0.82, 0.95, 1)); bg.inputs[1].default_value = shot.get("sky_strength", 0.8)
sun_d = bpy.data.lights.new("sun", 'SUN'); sun_d.energy = shot.get("sun_energy", 3.5); sun_d.angle = math.radians(8)
sun_d.color = shot.get("sun_color", (1, 0.96, 0.88))
sun = bpy.data.objects.new("sun", sun_d); sc.collection.objects.link(sun)
sun.rotation_euler = Euler([math.radians(a) for a in shot.get("sun_rot", [50, 0, 30])])
for i, L in enumerate(shot.get("points", [])):
    ld = bpy.data.lights.new(f"pt{i}", 'POINT'); ld.energy = L["energy"]; ld.color = L["color"]; ld.shadow_soft_size = L.get("radius", 0.5)
    lo_ = bpy.data.objects.new(f"pt{i}", ld); sc.collection.objects.link(lo_); lo_.location = L["at"]
sc.render.filepath = os.path.join(out, "pip_color.png"); sc.render.image_settings.color_mode = 'RGBA'
bpy.ops.render.render(write_still=True)
# props only (Pip hidden): tells the painter which pixels are props it may repaint harder
pipobjs = [o for o in bpy.data.objects if o.type == 'MESH' and o in PIP]
if any(o.type == 'MESH' and o not in PIP for o in bpy.data.objects):
    for o in pipobjs: o.hide_render = True
    sc.cycles.samples = 4; sc.render.filepath = os.path.join(out, "props_color.png")
    bpy.ops.render.render(write_still=True)
    for o in pipobjs: o.hide_render = False
    sc.cycles.samples = shot.get("samples", 48)
# depth pass: emission of camera distance mapped near->white far->black, via material override
near = (cam.location - centre).length - height * shot.get("depth_near", 0.8); far = (cam.location - centre).length + height * shot.get("depth_far", 0.8)
mat = bpy.data.materials.new("depth"); mat.use_nodes = True; nt = mat.node_tree
for n in list(nt.nodes): nt.nodes.remove(n)
cd = nt.nodes.new("ShaderNodeCameraData"); mr = nt.nodes.new("ShaderNodeMapRange")
mr.inputs["From Min"].default_value = near; mr.inputs["From Max"].default_value = far
mr.inputs["To Min"].default_value = 1.0; mr.inputs["To Max"].default_value = 0.0
em = nt.nodes.new("ShaderNodeEmission"); outn = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(cd.outputs["View Distance"], mr.inputs["Value"]); nt.links.new(mr.outputs["Result"], em.inputs["Color"]); nt.links.new(em.outputs[0], outn.inputs[0])
bpy.context.view_layer.material_override = mat
bg.inputs[1].default_value = 0; sun_d.energy = 0
for o in bpy.data.objects:
    if o.type == 'LIGHT': o.data.energy = 0
sc.cycles.samples = 8; sc.view_settings.view_transform = 'Standard'
sc.render.filepath = os.path.join(out, "pip_depth.png")
bpy.ops.render.render(write_still=True)
json.dump({"near": near, "far": far, "height": height}, open(os.path.join(out, "meta.json"), "w"))
