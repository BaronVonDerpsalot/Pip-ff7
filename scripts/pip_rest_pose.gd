class_name PipRestPose
extends SkeletonModifier3D
## Pip's escalating idles, posed on top of his idle loop (pip_live3d.gd): left alone he sits, then lies back,
## then rests his eyes (shut, keeping a leaf in the air: PipLeaf) or sinks into the marsh. No new animation: it bends the bones his rig already has, so the idle loop's
## breathing and blinks keep playing underneath. A modifier's pose lasts one frame, so nothing builds up.
## Each amount runs 0 (standing) to 1 (fully in that pose); PipLive3D eases them.

var sit := 0.0
var lie := 0.0
var sink := 0.0
## Resting his eyes: 0 awake to 1 eyes fully shut (PipLive3D). breath runs 0 to 1 and back with each puff at the leaf, and peek
## opens one eye to look at it, his left above 0 and his right below (PipLeaf sets both).
var doze := 0.0
var breath := 0.0
var peek := 0.0
## Each lid bone's shut rotation, taken from the blink in his idle loop (PipLive3D.shut_lids).
var shut_lids := {}
## A passing blink, 0 open to 1 shut, and each lid bone's rotation at its most shut (PipLive3D drives it at random).
var blink := 0.0
var blink_lids := {}
## Standing idle life (PipLive3D drives these): 0 to 1 how much applies (0 while he moves), breath 0 to 1 and back
## each breath, weight -1 (on his right foot) to 1 (left), shuffle a short 0 to 1 and back wiggle.
var life := 0.0
var breath_cycle := 0.0
var weight := 0.0
var shuffle := 0.0
var shuffle_dir := 1.0

## Wiping his feet on a mat (Pip.wipe_feet): how much of the pose applies, and how many strokes in, one foot then the
## other. Putting something in his pocket (Pip.pocket): 0 to 1 and back, his right hand out and down to his hip.
var wipe := 0.0
var wipe_stroke := 0.0
var pocket := 0.0

## 0 standing to 1 sitting up on a stool, his legs over the front of it. `seat` is how high the top of the stool is over his
## feet, in his model's units; `swing` kicks his feet, -1 to 1.
var perch := 0.0
var seat := 1.4
var swing := 0.0

const WIPE_SWING := 46.0
const WIPE_KNEE := 40.0

## Degrees and model units. All small on purpose: it should read as alive, not as a dance.
const BREATH_CHEST := -1.0
const BREATH_SPINE := -0.35
const BREATH_RISE := 0.004
const WEIGHT_SLIDE := 0.022
const WEIGHT_ROLL := 1.6
const WEIGHT_COUNTER := 1.3
const SHUFFLE_YAW := 2.2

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
## Degrees his chest lifts as he breathes in for a puff, and how far open the eye goes that peeks.
const PUFF_CHEST := -7.0
const PEEK_OPEN := 0.6
## Degrees his chin comes up when he rests his eyes on his feet, to blow at the leaf over him.
const CHIN_UP := -20.0
## On a stool: his hips over the seat (model units), and how his legs bend over its edge, in degrees.
const PERCH_HIPS := 0.36
const PERCH_THIGHS := -80.0
const PERCH_SHINS := 68.0
const PERCH_SWING := 18.0
## His hands come in off his sides and forward on to his knees.
const PERCH_ARMS_IN := 24.0
const PERCH_ARMS_ON := 34.0
const HIPS_STAND := 0.91


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if blink > 0.0 and doze < 1.0:
		for lid: String in blink_lids:
			var eye := skeleton.find_bone(lid)
			if eye >= 0:
				skeleton.set_bone_pose_rotation(eye, skeleton.get_bone_pose_rotation(eye).slerp(blink_lids[lid], blink * (1.0 - doze)))
	var f := life * (1.0 - maxf(sit, maxf(lie, sink)))
	if f > 0.0:
		_idle_life(skeleton, f)
	if wipe > 0.0:
		_wipe_feet(skeleton)
	if pocket > 0.0:
		_reach_pocket(skeleton)
	if perch > 0.0:
		_sit_up(skeleton)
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
				skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(shut_lids[lid], doze * (1.0 - PEEK_OPEN * maxf(peek * (1.0 if lid.ends_with(".L") else -1.0), 0.0))))
		_pitch(skeleton, "chest", PUFF_CHEST * breath)
		_pitch(skeleton, "head", CHIN_UP * doze * (1.0 - maxf(sit, lie)))


## Up on a stool, legs hanging. Hands down on his thighs.
func _sit_up(skeleton: Skeleton3D) -> void:
	var hips := skeleton.find_bone("hips")
	var at := skeleton.get_bone_pose_position(hips)
	at.y += (seat + PERCH_HIPS - HIPS_STAND) * perch
	skeleton.set_bone_pose_position(hips, at)
	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		_pitch(skeleton, "thigh" + String(side[0]), PERCH_THIGHS * perch)
		_pitch(skeleton, "shin" + String(side[0]), (PERCH_SHINS + PERCH_SWING * swing * float(side[1])) * perch)
		_turn(skeleton, "upper_arm" + String(side[0]), Vector3.BACK, -PERCH_ARMS_IN * float(side[1]) * perch)
		_pitch(skeleton, "upper_arm" + String(side[0]), -PERCH_ARMS_ON * perch)


## One foot scrapes back along the mat and lifts forward again, twice, then the other. He leans into it.
func _wipe_feet(skeleton: Skeleton3D) -> void:
	var left := int(wipe_stroke / 2.0) % 2 == 0
	var side := ".L" if left else ".R"
	var part := fmod(wipe_stroke, 1.0)
	# Quick lift forward over the first third, then a long scrape back.
	var swing := lerpf(1.0, -1.0, smoothstep(0.0, 0.3, part)) if part < 0.3 else lerpf(-1.0, 1.0, smoothstep(0.3, 1.0, part))
	var lift := sin(clampf(part / 0.3, 0.0, 1.0) * PI)
	_pitch(skeleton, "thigh" + side, wipe * (WIPE_SWING * swing - 14.0 * lift))
	_pitch(skeleton, "shin" + side, wipe * (WIPE_KNEE * lift + 8.0))
	var lean := 1.0 if left else -1.0
	_turn(skeleton, "spine", Vector3.BACK, wipe * lean * 7.0)
	_pitch(skeleton, "spine", wipe * 6.0)
	_pitch(skeleton, "head", wipe * 10.0)  # watching his feet
	for arm: Array in [[".L", 1.0], [".R", -1.0]]:
		_turn(skeleton, "upper_arm" + String(arm[0]), Vector3.BACK, wipe * float(arm[1]) * (12.0 + 8.0 * swing))


func _reach_pocket(skeleton: Skeleton3D) -> void:
	# Out in front first, then down and back to the hip.
	var out := sin(clampf(pocket / 0.6, 0.0, 1.0) * PI)
	var down := smoothstep(0.45, 0.7, pocket) * (1.0 - smoothstep(0.85, 1.0, pocket))
	_pitch(skeleton, "upper_arm.R", -70.0 * out)
	_pitch(skeleton, "forearm.R", -25.0 * out + 20.0 * down)
	_turn(skeleton, "spine", Vector3.BACK, 9.0 * down)
	_pitch(skeleton, "head", 14.0 * down)


## Breathing, weight on one foot and the odd shuffle, as small offsets on the idle pose.
func _idle_life(skeleton: Skeleton3D, f: float) -> void:
	var hips := skeleton.find_bone("hips")
	if hips < 0:
		return
	var breath := sin(breath_cycle * PI)
	var w := weight * f
	var yaw := shuffle_dir * SHUFFLE_YAW * sin(shuffle * PI) * f
	var roll := Quaternion(Vector3.BACK, deg_to_rad(WEIGHT_ROLL * w))
	var turn := Quaternion(Vector3.UP, deg_to_rad(yaw))
	skeleton.set_bone_pose_rotation(hips, turn * roll * skeleton.get_bone_pose_rotation(hips))
	var at := skeleton.get_bone_pose_position(hips)
	at.x += WEIGHT_SLIDE * w
	at.y += BREATH_RISE * breath * f - 0.004 * absf(w)
	skeleton.set_bone_pose_position(hips, at)
	_turn(skeleton, "spine", Vector3.BACK, -WEIGHT_COUNTER * w)
	_turn(skeleton, "spine", Vector3.UP, -yaw * 0.6)
	_turn(skeleton, "head", Vector3.BACK, -WEIGHT_COUNTER * 0.5 * w)
	_turn(skeleton, "head", Vector3.UP, -yaw * 0.5)
	_pitch(skeleton, "chest", BREATH_CHEST * breath * f)
	_pitch(skeleton, "spine", BREATH_SPINE * breath * f)


## Turns a bone about the skeleton's left-right axis (through the bone's own head), whatever its parents did.
func _pitch(skeleton: Skeleton3D, bone_name: String, degrees: float) -> void:
	_turn(skeleton, bone_name, Vector3.RIGHT, degrees)


## The same about any skeleton axis.
func _turn(skeleton: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0 or is_zero_approx(degrees):
		return
	var parent := skeleton.get_bone_parent(bone)
	var up := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	var turn := Quaternion(axis, deg_to_rad(degrees))
	skeleton.set_bone_pose_rotation(bone, (up.inverse() * turn * up) * skeleton.get_bone_pose_rotation(bone))
