class_name SickClip
extends RefCounted
## The "sick" clip every biped shares: he sways, folds up with his hands to his belly, heaves twice and wobbles upright.
## Meshy's library has nothing like it, so it is keyed here by hand on the shared clips' own rig, and fitted to each creature like
## the bought ones (KitCreature.shared_clip_for). A clip called "sick" in any of KitCreature.CLIP_FILES takes its place.

const LENGTH := 3.6
const HEAVES: Array[float] = [1.05, 2.1]   ## when each heave lets go, in seconds (NpcSick pours then)
const FPS := 20.0
## Bone: how far it turns at a full heave, in degrees. x bends forward, z leans to the side.
const HEAVE := {
	"Spine02": Vector3(24, 0, 0), "Spine01": Vector3(22, 0, 0), "Spine": Vector3(16, 0, 0), "neck": Vector3(4, 0, 0), "Head": Vector3(-14, 0, 0),
	"LeftArm": Vector3(-38, 0, 0), "RightArm": Vector3(-38, 0, 0), "LeftForeArm": Vector3(-62, 0, 0), "RightForeArm": Vector3(-62, 0, 0),
	"LeftUpLeg": Vector3(-34, 0, 0), "RightUpLeg": Vector3(-34, 0, 0), "LeftLeg": Vector3(52, 0, 0), "RightLeg": Vector3(52, 0, 0),
	"LeftFoot": Vector3(-18, 0, 0), "RightFoot": Vector3(-18, 0, 0),
}
const SQUAT := 0.075   ## how far the hips sink at a full heave, as a share of their height


## How folded up he is at `t` (0 upright, 1 a full heave).
static func fold(t: float) -> float:
	var held := 0.55 * smoothstep(0.35, 0.85, t) * (1.0 - smoothstep(2.6, 3.4, t))
	var out := held
	for h in HEAVES:
		out += 0.45 * smoothstep(h - 0.16, h, t) * (1.0 - smoothstep(h + 0.35, h + 0.75, t))
		out -= 0.22 * smoothstep(h - 0.42, h - 0.2, t) * (1.0 - smoothstep(h - 0.2, h - 0.05, t))   # a breath in first
	return maxf(out, 0.0)


## Built on the shared clips' skeleton, over the first pose of its `idle`.
static func build(skel: Skeleton3D, idle: Animation) -> Animation:
	var frame := KitCreature._frame(skel)
	var out := Animation.new()
	out.length = LENGTH
	var count := int(LENGTH * FPS) + 1
	for src in idle.get_track_count():
		var bone := String(idle.track_get_path(src).get_concatenated_subnames())
		var i := skel.find_bone(bone)
		if i < 0 or idle.track_get_key_count(src) == 0:
			continue
		var type := idle.track_get_type(src)
		if type == Animation.TYPE_ROTATION_3D:
			var base: Quaternion = idle.track_get_key_value(src, 0)
			var parent := skel.get_bone_parent(i)
			var up := frame * (skel.get_bone_global_rest(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY)
			var t := out.add_track(type)
			out.track_set_path(t, idle.track_get_path(src))
			for k in count:
				var at := k / FPS
				var turn: Vector3 = HEAVE.get(bone, Vector3.ZERO) * fold(at)
				if bone == "Spine02":   # queasy: he sways before it comes and after
					turn.z = 7.0 * sin(at * 5.0) * (1.0 - clampf(fold(at), 0.0, 1.0)) * smoothstep(0.0, 0.3, at) * (1.0 - smoothstep(3.1, LENGTH, at))
				var q := Quaternion.from_euler(turn * (PI / 180.0))
				out.rotation_track_insert_key(t, at, (up.inverse() * q * up * base).normalized())
		elif type == Animation.TYPE_POSITION_3D and skel.get_bone_parent(i) < 0:
			var p0: Vector3 = idle.track_get_key_value(src, 0)
			var down := frame.inverse() * Vector3.DOWN * skel.get_bone_rest(i).origin.length() * SQUAT
			var t2 := out.add_track(type)
			out.track_set_path(t2, idle.track_get_path(src))
			for k in count:
				out.position_track_insert_key(t2, k / FPS, p0 + down * fold(k / FPS))
	return out
