"""Pip pushing the festival wheelbarrow: bakes three loops onto a copy of his game model (THE-204).

Reads assets/pip/live3d/pip_live.glb (never written) and writes assets/pip/live3d/pip_barrow_clips.glb, which holds only
his skeleton and the clips pip_barrow_idle, pip_barrow_walk and pip_barrow_run. scripts/pip_barrow.gd adds them to his
AnimationPlayer while he has the barrow. The legs, bounce and big-head proportions are his own loops'; the lean and the
arms (IK to the handles) are laid on top.

    python3.13 -m venv /tmp/bvenv && /tmp/bvenv/bin/pip install bpy
    /tmp/bvenv/bin/python tools/pip_barrow_gen.py [folder for check renders]

The barrow's numbers below are repeated in scripts/pip_barrow.gd: change them in both.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIP = os.path.join(REPO, "assets/pip/live3d/pip_live.glb")
BARROW = os.path.join(REPO, "assets/creatures/wheelbarrow/wheelbarrow_live.glb")
OUT = os.path.join(REPO, "assets/pip/live3d/pip_barrow_clips.glb")

# The barrow, in Pip's model units (he stands about 4.4 high). In Blender's axes he faces -Y and his left is +X.
SIZE = 4.6                          # its model is 1 long, so this is its length
GRIP_MODEL = Vector((0.46, 0.143, -0.016))   # the left handle's grip, in the barrow model's own axes (handles point +X)
AXLE_MODEL = Vector((-0.37, 0.0, -0.132))
WHEEL_R = 0.13
GRIP_Y = -1.35                      # how far in front of him the grips are
PITCH = 12.0                        # degrees the handles are lifted, so its legs clear the ground
BOB = {"idle": 0.5, "walk": 1.0, "run": 1.6}   # degrees of pitch bounce, twice a loop

CLIPS = {  # name: (his own loop to stand on, lean in degrees for spine, chest, head)
    "idle": ("pip_idle", (5.0, 5.0, -8.0)),
    "walk": ("pip_walk", (10.0, 7.0, -13.0)),
    "run": ("pip_run", (3.0, 4.0, -7.0)),  # his run already leans
}
FRAMES = 8
STRIDE = {"idle": 1.0, "walk": 1.35, "run": 1.1}   # longer steps than his own loops, so his feet slip less at race pace


def barrow_matrix(pitch: float) -> Matrix:
    """The barrow model's place: wheel on the ground, turned to point ahead of him, handles lifted by `pitch` degrees."""
    turn = Matrix.Rotation(math.radians(90), 4, "Z")  # the model's handles (+X) point back at him (+Y)
    grip0 = Matrix.Rotation(math.radians(PITCH), 4, "X") @ (turn @ ((GRIP_MODEL - AXLE_MODEL) * SIZE))
    axle = Vector((0, GRIP_Y - grip0.y, WHEEL_R * SIZE))
    return (Matrix.Translation(axle) @ Matrix.Rotation(math.radians(pitch), 4, "X") @ turn
            @ Matrix.Scale(SIZE, 4) @ Matrix.Translation(-AXLE_MODEL))


def pitch_at(kind: str, phase: float) -> float:
    return PITCH + BOB[kind] * math.sin(phase * 4.0 * math.pi)


def grip(kind: str, phase: float, side: int) -> Vector:
    m = barrow_matrix(pitch_at(kind, phase))
    # the model's +Y becomes -X after the turn, so his left (+X) is its -Y
    return m @ Vector((GRIP_MODEL.x, -side * GRIP_MODEL.y, GRIP_MODEL.z))


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=PIP)
    scene = bpy.context.scene
    scene.render.fps = 24
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = [o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere"]
    base = {a.name: a for a in bpy.data.actions}

    def use(action) -> None:
        arm.animation_data.action = action
        arm.animation_data.action_slot = action.slots[0]

    targets = {}
    for s, side in (("L", 1), ("R", -1)):
        wrist = bpy.data.objects.new("wrist." + s, None)
        point = bpy.data.objects.new("point." + s, None)
        pole = bpy.data.objects.new("pole." + s, None)
        for o in (wrist, point, pole):
            scene.collection.objects.link(o)
        targets[s] = (wrist, point, pole, side)

    poses = {}
    use(base["pip_idle"])
    scene.frame_set(1)
    # his idle blinks every loop, which reads as a flutter: the barrow one keeps his eyes open
    lids = {pb.name: pb.rotation_quaternion.copy() for pb in arm.pose.bones if pb.name.startswith("lid_")}
    for kind, (loop, lean) in CLIPS.items():
        use(base[loop])
        middle = {}
        for name in ("thigh.L", "thigh.R"):
            total = Vector((0, 0, 0, 0))
            for f in range(FRAMES):
                scene.frame_set(1 + f)
                q = Vector(arm.pose.bones[name].matrix_basis.to_quaternion())
                total += q if q.dot(total) >= 0 else -q
            middle[name] = Quaternion(total.normalized())
        for f in range(FRAMES):
            for pb in arm.pose.bones:
                for c in list(pb.constraints):
                    pb.constraints.remove(c)
            phase = f / FRAMES
            arm.animation_data.action = base[loop]
            use(base[loop])
            scene.frame_set(1 + f)
            keep = {pb.name: (pb.location.copy(), pb.rotation_quaternion.copy(), pb.scale.copy()) for pb in arm.pose.bones}
            arm.animation_data.action = None
            for pb in arm.pose.bones:
                pb.rotation_mode = "QUATERNION"
                pb.location, pb.rotation_quaternion, pb.scale = keep[pb.name]
            if kind == "idle":
                for name, rot in lids.items():
                    arm.pose.bones[name].rotation_quaternion = rot
            for name, mid in middle.items():
                pb = arm.pose.bones[name]
                axis, angle = (mid.inverted() @ pb.rotation_quaternion).to_axis_angle()
                if angle > math.pi:
                    angle -= 2.0 * math.pi
                pb.rotation_quaternion = mid @ Quaternion(axis, angle * STRIDE[kind])
            for name, deg in zip(("spine", "chest", "head"), lean):
                pb = arm.pose.bones[name]
                pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion((1, 0, 0), math.radians(deg))
            for s, (wrist, point, pole, side) in targets.items():
                g = grip(kind, phase, side)
                hand_dir = Vector((-0.10 * side, -0.88, -0.45)).normalized()
                wrist.location = g - hand_dir * 0.42
                point.location = g + hand_dir * 3.0
                pole.location = Vector((side * 2.6, 1.6, -1.5))
                fore = arm.pose.bones["forearm." + s]
                ik = fore.constraints.new("IK")
                ik.target, ik.chain_count = wrist, 2
                ik.pole_target = pole
                ik.use_stretch = False
                ik.pole_angle = POLE[s]
                dt = arm.pose.bones["hand." + s].constraints.new("DAMPED_TRACK")
                dt.target, dt.track_axis = point, "TRACK_Y"
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            ev = arm.evaluated_get(dg)
            snap = {pb.name: pb.matrix.copy() for pb in ev.pose.bones}
            out = {}
            for pb in arm.pose.bones:
                if pb.name.split(".")[0] in ("upper_arm", "forearm", "hand"):
                    m = arm.convert_space(pose_bone=pb, matrix=snap[pb.name], from_space="POSE", to_space="LOCAL")
                    out[pb.name] = (pb.location.copy(), m.to_quaternion().normalized(), pb.scale.copy())
                else:
                    out[pb.name] = (pb.location.copy(), pb.rotation_quaternion.copy(), pb.scale.copy())
            poses[(kind, f)] = out
    for pb in arm.pose.bones:
        for c in list(pb.constraints):
            pb.constraints.remove(c)

    made = []
    for kind in CLIPS:
        act = bpy.data.actions.new("pip_barrow_" + kind)
        made.append(act)
        arm.animation_data.action = act
        last = {}
        for f in range(FRAMES + 1):
            for name, (loc, rot, sca) in poses[(kind, f % FRAMES)].items():
                pb = arm.pose.bones[name]
                if name in last and last[name].dot(rot) < 0:
                    rot = -rot
                last[name] = rot
                pb.location, pb.rotation_quaternion, pb.scale = loc, rot, sca
                for path in ("location", "rotation_quaternion", "scale"):
                    pb.keyframe_insert(path, frame=f)
    # how close the hands come to the handles, and how far a planted foot travels
    for kind, act in zip(CLIPS, made):
        use(act)
        worst = 0.0
        slide = []
        for i in range(FRAMES * 4):
            t = i / 4.0
            scene.frame_set(int(t), subframe=t - int(t))
            for s, (_w, _p, _o, side) in targets.items():
                pb = arm.pose.bones["hand." + s]
                a, b, g = pb.head, pb.tail, grip(kind, t / FRAMES, side)
                along = max(0.0, (g - a).dot((b - a).normalized()))
                worst = max(worst, (a + (b - a).normalized() * along - g).length)
            slide.append([(arm.pose.bones["toe." + s].head.z, arm.pose.bones["toe." + s].head.y) for s in "LR"])
        speeds = []
        for i in range(len(slide)):
            now, nxt = slide[i], slide[(i + 1) % len(slide)]
            k = 0 if now[0][0] < now[1][0] else 1
            speeds.append((nxt[k][1] - now[k][1]) * 4 * 24)
        low = [min(z for z, _y in both) for both in slide]
        print("CLIP %s: lowest toe %.2f to %.2f over the loop; worst hand gap %.3f units (%.1f cm in game); planted foot moves back at %.2f units/s (%.2f m/s in game)" % (
            kind, min(low), max(low), worst, worst * 23.5, sum(speeds) / len(speeds), sum(speeds) / len(speeds) * 0.235))

    if len(sys.argv) > 1:
        renders(sys.argv[1], arm, made, use)
    for a in list(bpy.data.actions):
        if a not in made:
            bpy.data.actions.remove(a)
    for o in list(bpy.data.objects):
        if o is not arm:
            bpy.data.objects.remove(o, do_unlink=True)
    use(made[0])
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=1)
    print("wrote", OUT, os.path.getsize(OUT))


def renders(folder: str, arm, made, use) -> None:
    os.makedirs(folder, exist_ok=True)
    scene = bpy.context.scene
    had = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=BARROW)
    new = [o for o in bpy.data.objects if o not in had]
    hold = bpy.data.objects.new("hold", None)
    scene.collection.objects.link(hold)
    for o in new:
        if o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
        elif o.parent is None:
            o.parent = hold
    if "Icosphere" in bpy.data.objects:
        bpy.data.objects["Icosphere"].hide_render = True
    bpy.ops.mesh.primitive_plane_add(size=40)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.world = bpy.data.worlds.new("w")
    scene.world.color = (1, 1, 1)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 4
    sun.rotation_euler = (0.7, 0.4, 0)
    scene.collection.objects.link(sun)
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 360
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 8.5
    scene.collection.objects.link(cam)
    scene.camera = cam
    aim = Vector((0, -2.2, 1.8))
    for view, at in (("side", (14, -2.2, 3)), ("quarter", (9, -12, 7)), ("back", (5, 12, 8))):
        cam.location = at
        cam.rotation_euler = (aim - Vector(at)).to_track_quat("-Z", "Y").to_euler()
        for act in made:
            kind = act.name.split("_")[-1]
            use(act)
            for f in ((0, 2) if kind != "idle" else (0,)):
                scene.frame_set(f)
                hold.matrix_world = barrow_matrix(pitch_at(kind, f / FRAMES))
                scene.render.filepath = os.path.join(folder, "%s_%s_%d.png" % (view, kind, f))
                bpy.ops.render.render(write_still=True)


POLE = {"L": math.radians(-90), "R": math.radians(-90)}

if __name__ == "__main__":
    main()
