"""Keys pip_fart, Pip's fart, on his rig (M6): a fast drop into a squat with his arms tucked in, a half-second push
while the fart comes out (grimacing, one eye squeezed shut and the other popping wide), and a fast return to his
idle. Run it inside Blender with preprocessing/pip_live3d/pip_live3d_work.blend open:

    exec(open(r"<the repo>/tools/pip_fart_gen.py").read())

It makes (or remakes) only the action pip_fart and leaves it on the armature to play. pip_idle is read for his
resting pose and is never changed. Frames run at 24 a second from frame 0; the release is frame RELEASE, which
pip.gd's fart_release_at gives in seconds (the cloud, the sound and the villagers' cue wait for it). Export as
docs/recipes/pip-blender.md says ("Live 3D Pip"); pip_live3d.gd plays it once while he farts.
"""
import math
import re

import bpy
from mathutils import Quaternion, Vector

NAME = "pip_fart"
RELEASE = 8
END = 24

arm = bpy.data.objects["Armature"]
pb = arm.pose.bones


def fcurves(act):
    out = []
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                out += list(bag.fcurves)
    return out


def idle_pose(frame):
    """pip_idle's values at a frame: {bone: {property: [values]}}."""
    pose = {}
    for fc in fcurves(bpy.data.actions["pip_idle"]):
        m = re.match(r'pose\.bones\["(.+)"\]\.(\w+)', fc.data_path)
        if not m:
            continue
        bone, prop = m.groups()
        size = 4 if prop == "rotation_quaternion" else 3
        pose.setdefault(bone, {}).setdefault(prop, [0.0] * size)[fc.array_index] = fc.evaluate(frame)
    return pose


BASE = idle_pose(1)   # his resting pose, with the head x1.16 and chubbier body that every action carries
BLINK = idle_pose(7)  # pip_idle's blink: the lids shut
REST = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
REST3 = {b.name: b.matrix_local.to_3x3() for b in arm.data.bones}

# Armature axes (Pip faces -Y). PITCH leans an upright bone forward and swings a hanging one back. OUT raises a
# bone that points out to Pip's left (an ear, his left arm), and tilts the outer end of his left brow up. BACK
# swings a bone that points out to his left towards his back. The .R twin of a .L bone gets the mirror image.
PITCH = (1, 0, 0)
OUT = (0, -1, 0)
BACK = (0, 0, 1)

KEYED = sorted(set(BASE) | {
    "ear_2.L", "ear_2.R", "brow.L", "brow.R", "jaw", "mouth_corner.L", "mouth_corner.R", "eye.L", "eye.R",
    "upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R", "hand.L", "hand.R",
    "upper_lip.L", "upper_lip.R", "upper_lip", "lower_lip.L", "lower_lip.R", "lower_lip"})


def twin(bone):
    return bone[:-2] + ".R" if bone.endswith(".L") else None


def mirrored(r):
    return Quaternion((r.w, r.x, -r.y, -r.z))


def _turn(bone, r):
    p = pb[bone]
    rest = REST[bone]
    p.rotation_quaternion = (rest.inverted() @ r @ rest) @ Quaternion(p.rotation_quaternion)


def rot(bone, axis, deg):
    """Turns a bone about an armature axis through its head, on top of its pose (and its .R twin, mirrored)."""
    r = Quaternion(Vector(axis).normalized(), math.radians(deg))
    _turn(bone, r)
    if twin(bone):
        _turn(twin(bone), mirrored(r))


def move(bone, offset):
    """Moves a bone by an armature-space offset (and its .R twin, mirrored)."""
    d = Vector(offset)
    p = pb[bone]
    p.location = Vector(p.location) + REST3[bone].inverted() @ d
    if twin(bone):
        t = pb[twin(bone)]
        t.location = Vector(t.location) + REST3[twin(bone)].inverted() @ Vector((-d.x, d.y, d.z))


def scale(bone, factors):
    for name in [bone] + ([twin(bone)] if twin(bone) else []):
        p = pb[name]
        p.scale = Vector([s * f for s, f in zip(p.scale, factors)])


def _frame(bone):
    """The turn that carries armature axes to where a bone's pose has taken them."""
    p = pb[bone]
    return (p.matrix @ p.bone.matrix_local.inverted()).to_quaternion()


def _point(name, want):
    """Turns a bone so it points along an armature-space direction (a few passes, as his squash skews them)."""
    for _ in range(3):
        bpy.context.view_layer.update()
        p = pb[name]
        turn = (p.tail - p.head).normalized().rotation_difference(want.normalized())
        parent = _frame(p.parent.name)
        _turn(name, parent.inverted() @ turn @ parent)


def aim(bone, direction):
    """Points a .L bone along a direction in armature axes as his chest has them, so it leans with him (and its
    .R twin along the mirror image)."""
    d = Vector(direction)
    for name, want in ((bone, d), (twin(bone), Vector((-d.x, d.y, d.z)))):
        bpy.context.view_layer.update()
        _point(name, _frame("chest") @ want)


def side_of(bone, side):
    """A .L bone's name on one side: "L" or "R"."""
    return bone if side == "L" else twin(bone)


def rot_side(bone, side, axis, deg):
    """rot() on one side only (bone is the .L name)."""
    r = Quaternion(Vector(axis).normalized(), math.radians(deg))
    _turn(side_of(bone, side), r if side == "L" else mirrored(r))


def move_side(bone, side, offset):
    """move() on one side only (bone is the .L name)."""
    d = Vector(offset) if side == "L" else Vector((-offset[0], offset[1], offset[2]))
    name = side_of(bone, side)
    pb[name].location = Vector(pb[name].location) + REST3[name].inverted() @ d



def lid(side, upper, lower=None):
    """One eye's lids: 0 open as at rest, 1 shut as in pip_idle's blink, past 1 squeezed, below 0 wide open."""
    lower = upper if lower is None else lower
    for bone, amount in (("lid_upper", upper), ("lid_lower", lower)):
        name = f"{bone}.{side}"
        axis, angle = Quaternion(BLINK[name]["rotation_quaternion"]).to_axis_angle()
        pb[name].rotation_quaternion = Quaternion(axis, angle * amount)


def lids(upper, lower=None):
    """Both eyes' lids, as lid()."""
    for side in "LR":
        lid(side, upper, lower)


def legs(hips, thigh, shin, toe=0.0):
    """The hips' tilt and both legs, in degrees of PITCH: thigh and shin are where those bones point in the world,
    the feet are turned back flat (plant() finishes the job), and the shins thicken as the knees bend, as in the
    run and creep loops."""
    rot("hips", PITCH, hips)
    rot("thigh.L", PITCH, thigh - hips)
    rot("shin.L", PITCH, shin - thigh)
    rot("foot.L", PITCH, toe - shin)
    k = min(1.0, max(0.0, shin - thigh) / 64.0)
    for side in "LR":
        pb[f"shin.{side}"].scale = (1.12 + 0.232 * k, 0.9 - 0.153 * k, 1.12)


def reset():
    for p in pb:
        p.rotation_mode = "QUATERNION"
        b = BASE.get(p.name, {})
        p.location = b.get("location", (0.0, 0.0, 0.0))
        p.rotation_quaternion = b.get("rotation_quaternion", (1.0, 0.0, 0.0, 0.0))
        p.scale = b.get("scale", (1.0, 1.0, 1.0))


FEET = {}


def _pitch(v):
    return math.atan2(v.z, -v.y)


def remember_feet():
    reset()
    bpy.context.view_layer.update()
    for side in "LR":
        FEET[side] = (pb[f"foot.{side}"].matrix.col[1].to_3d().normalized(), pb[f"ankle.{side}"].head.copy())


def plant(lift=0.0, toe=0.0):
    """Feet back where they stand in the idle pose and flat, or lifted by `lift` and pointed down by `toe` degrees:
    the hips move to put the ankles there, so nothing slides."""
    for _ in range(5):
        bpy.context.view_layer.update()
        for side in "LR":
            want = _pitch(FEET[side][0]) - math.radians(toe)
            have = _pitch(pb[f"foot.{side}"].matrix.col[1].to_3d())
            _turn(f"foot.{side}", Quaternion((1, 0, 0), have - want))
        bpy.context.view_layer.update()
        miss = sum((FEET[s][1] - pb[f"ankle.{s}"].head for s in "LR"), Vector()) / 2 + Vector((0, 0, lift))
        miss.x = 0.0
        pb["hips"].location = Vector(pb["hips"].location) + REST3["hips"].inverted() @ miss


# The poses, in order. Each starts from his idle pose.

def idle():
    reset()


def crouch(depth, squash):
    """The squat: hips down and back, knees out front, leaning in a little with his face kept to the front.
    depth 1 is the push; squash 1 the push's squash of his body. Shallow enough that his belly doesn't fold
    over his thighs."""
    legs(16 * depth, -30 * depth, 24 * depth)
    rot("spine", PITCH, -10 * depth)
    rot("chest", PITCH, -2 * depth)
    rot("head", PITCH, -8 * depth)
    scale("spine", (1 + 0.03 * squash, 1 - 0.05 * squash, 1 + 0.03 * squash))
    scale("chest", (1 + 0.02 * squash, 1 - 0.02 * squash, 1 + 0.02 * squash))


def tuck():
    """Arms in close to his ribs, elbows in, fists at his front: one move in as he pushes, one move out after."""
    aim("upper_arm.L", (0.36, 0.17, -0.92))
    aim("forearm.L", (-0.2, -0.85, -0.1))
    aim("hand.L", (-0.25, -0.75, -0.6))


def grimace():
    """His mouth stretched wide and flat, the corners down a touch and the middle up, just open: no smile."""
    rot("jaw", PITCH, 3)
    move("mouth_corner.L", (0.05, 0, -0.06))
    move("upper_lip.L", (0, 0, 0.035))
    move("upper_lip", (0, 0, 0.05))
    move("lower_lip.L", (0, 0, 0.021))
    move("lower_lip", (0, 0, 0.03))


def strain(widen, wide="L"):
    """The push's face, a grimace with one eye squeezed tight (its brow down, its ear back) and the other kept
    open the whole time: widen 1 pops it wide, its brow and ear up, as the fart comes out."""
    tight = "R" if wide == "L" else "L"
    lid(wide, -0.45 * widen, -0.3 * widen)
    move_side("brow.L", wide, (0, 0, 0.03 + 0.07 * widen))
    rot_side("brow.L", wide, OUT, -6 * widen)
    rot_side("ear_1.L", wide, OUT, 14 * widen)
    lid(tight, 1.0, 1.05)
    move_side("brow.L", tight, (0, 0, -0.03))
    rot_side("brow.L", tight, OUT, 12)
    rot_side("ear_1.L", tight, BACK, 18)
    grimace()


def drop():
    """Frame 4: down into the squat, fast, landing a touch lower than he holds; arms in, one eye screwed shut."""
    reset()
    crouch(1.06, 1.1)
    tuck()
    strain(0)
    plant()


def brace():
    """Frame 6: settled into the push."""
    reset()
    crouch(1.0, 1.0)
    tuck()
    strain(0)
    plant()


def release():
    """Frame RELEASE: it comes out. He bumps up a touch and his open eye pops wide; the other stays squeezed."""
    reset()
    crouch(0.96, 0.7)
    tuck()
    strain(1)
    plant()


def bear(amount):
    """Frame 12: he keeps pushing while it comes out, sinking a little lower."""
    reset()
    crouch(1.0 + 0.03 * amount, 1.0 + 0.15 * amount)
    tuck()
    strain(1)
    plant()


def relief():
    """Frame 16: done. Eyes half shut, a smile, head tilted, arms back down, rising out of the squat."""
    reset()
    crouch(0.92, 0.5)
    rot("head", PITCH, -10)
    lids(0.8, 0.5)
    move("brow.L", (0, 0, 0.03))
    rot("brow.L", OUT, -8)
    move("mouth_corner.L", (0, 0.01, 0.035))
    rot("head", OUT, 6)
    rot("ear_1.L", OUT, -6)
    plant()


def stand():
    """Frame 20: back up fast, stretching a little past his rest, still smiling."""
    reset()
    legs(-4, 0, 0)
    rot("chest", PITCH, -4)
    rot("head", PITCH, -3)
    rot("head", OUT, 4)
    scale("spine", (0.96, 1.05, 0.96))
    lids(0.45, 0.25)
    move("mouth_corner.L", (0, 0.01, 0.03))
    rot("ear_1.L", OUT, 8)
    plant()


KEYS = [
    (0, idle),
    (4, drop),
    (6, brace),
    (RELEASE, release),
    (12, lambda: bear(1.0)),
    (16, relief),
    (20, stand),
    (END, idle),
]

def build():
    act = bpy.data.actions.get(NAME)
    if act:
        bpy.data.actions.remove(act)
    act = bpy.data.actions.new(NAME)
    act.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = act
    remember_feet()
    prev = {}
    for frame, make in KEYS:
        make()
        bpy.context.view_layer.update()
        for name in KEYED:
            p = pb[name]
            r = Quaternion(p.rotation_quaternion)
            if name in prev and prev[name].dot(r) < 0:
                r.negate()
                p.rotation_quaternion = r
            prev[name] = r.copy()
            for prop in ("location", "rotation_quaternion", "scale"):
                p.keyframe_insert(prop, frame=frame, group=name)
    for fc in fcurves(act):
        for k in fc.keyframe_points:
            k.interpolation = "BEZIER"
            k.handle_left_type = "AUTO_CLAMPED"
            k.handle_right_type = "AUTO_CLAMPED"
        fc.update()
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 0, END
    scene.frame_set(0)
    return act


build()
