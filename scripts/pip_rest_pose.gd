class_name PipRestPose
extends SkeletonModifier3D
## Pip's escalating idles, posed on top of his idle loop (pip_live3d.gd): left alone he sits, then lies back,
## then falls asleep (eyes shut, snoring) or sinks into the marsh. No new animation: it bends the bones his rig already has, so the idle loop's
## breathing and blinks keep playing underneath. A modifier's pose lasts one frame, so nothing builds up.
## Each amount runs 0 (standing) to 1 (fully in that pose); PipLive3D eases them.

var sit := 0.0
var lie := 0.0
var sink := 0.0
## Asleep: 0 awake to 1 eyes fully shut. breath runs 0 to 1 and back with each snore (PipLive3D sets both).
var doze := 0.0
var breath := 0.0
## Each lid bone's shut rotation, taken from the blink in his idle loop (PipLive3D._shut_lids).
var shut_lids := {}
## A passing blink, 0 open to 1 shut, and each lid bone's rotation at its most shut (PipLive3D drives it at random).
var blink := 0.0
var blink_lids := {}

## How far his hips drop to sit (model units; his hips stand 0.91 above his feet).
const SIT_DROP := 0.62
## How far they drop more to lie back, and to sink in.
const LIE_DROP := 0.2
const SINK_DROP := 1.6
## How far his hips slide toward his toes as he lies back, so he lies across where he stood (and inside his frame).
const LIE_SLIDE := 0.95
## Degrees, about his own left-right axis: thighs come forward to sit, his body tips back to lie.
const SIT_THIGHS := -82.0
const SIT_SHINS := 12.0
const SIT_LEAN := -10.0
const LIE_BACK := -78.0
const LIE_THIGHS := -28.0
## Degrees his jaw drops at the top of a snore, and his chest lifts. Small: a hard-pulled face ages him
## (recipes/pip-rig.md).
const SNORE_JAW := 9.0
const SNORE_CHEST := -5.0


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if blink > 0.0 and doze < 1.0:
		for lid: String in blink_lids:
			var eye := skeleton.find_bone(lid)
			if eye >= 0:
				skeleton.set_bone_pose_rotation(eye, skeleton.get_bone_pose_rotation(eye).slerp(blink_lids[lid], blink * (1.0 - doze)))
	if (sit <= 0.0 and lie <= 0.0 and sink <= 0.0 and doze <= 0.0):
		return
	var hips := skeleton.find_bone("hips")
	if hips < 0:
		return
	var tip := Quaternion(Vector3.RIGHT, deg_to_rad(LIE_BACK * lie))
	skeleton.set_bone_pose_rotation(hips, tip * skeleton.get_bone_pose_rotation(hips))
	var at := skeleton.get_bone_pose_position(hips)
	at.y -= SIT_DROP * sit + LIE_DROP * lie + SINK_DROP * sink
	at.z += LIE_SLIDE * lie
	skeleton.set_bone_pose_position(hips, at)

	var thighs := SIT_THIGHS * sit * (1.0 - lie) + LIE_THIGHS * lie
	for side in [".L", ".R"]:
		_pitch(skeleton, "thigh" + side, thighs)
		_pitch(skeleton, "shin" + side, SIT_SHINS * sit)
	_pitch(skeleton, "spine", SIT_LEAN * sit * (1.0 - lie))

	if doze > 0.0:
		# Lids slide to the idle blink's shut pose; the blink itself is then hidden under them.
		for lid: String in shut_lids:
			var bone := skeleton.find_bone(lid)
			if bone >= 0:
				skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(shut_lids[lid], doze))
		_pitch(skeleton, "chest", SNORE_CHEST * breath)
		_pitch(skeleton, "jaw", SNORE_JAW * breath)


## Turns a bone about the skeleton's left-right axis (through the bone's own head), whatever its parents did.
func _pitch(skeleton: Skeleton3D, bone_name: String, degrees: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0 or is_zero_approx(degrees):
		return
	var parent := skeleton.get_bone_parent(bone)
	var up := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	var turn := Quaternion(Vector3.RIGHT, deg_to_rad(degrees))
	skeleton.set_bone_pose_rotation(bone, (up.inverse() * turn * up) * skeleton.get_bone_pose_rotation(bone))
