class_name PipPianist
extends SkeletonModifier3D
## Pip at the piano, posed on top of his idle loop: he sits, his hands go to the keys, he sways, he looks about, and at the
## end he waves. No clip: it bends the bones his rig has (as PipRestPose does), so his breathing and blinks run on
## underneath. NightPiano sets the numbers every frame. Lengths are his model's own: he stands about 4.4 high and faces +z,
## his left is +x.

## 0 standing to 1 sitting on a stool `SEAT` high, his legs hanging.
var sit := 0.0
## The keys: 0 arms as they were, 1 hands at `left_at` and `right_at` (wrists).
var play := 0.0
var left_at := Vector3(0.6, 2.95, 0.8)
var right_at := Vector3(-0.6, 2.95, 0.8)
## Degrees: leaning in, swaying to his left, his head turned to his left, and down.
var lean := 0.0
var sway := 0.0
var head_turn := 0.0
var head_down := 0.0
## 0 to 1: his face turned to `gaze_at` (a point in the world), whatever else his head does.
var gaze := 0.0
var gaze_at := Vector3.ZERO
## 0 to 1: his right hand up by his shoulder; and which way it is tipped, -1 to 1.
var wave := 0.0
var wave_tip := 0.0
## 0 to 1.
var smile := 0.0
var eyes_shut := 0.0
## His feet swing, -1 to 1.
var swing := 0.0
var shut_lids := {}

const SEAT := 1.76
const HIPS := 0.91
## Where his right wrist is when he waves, sitting: beside his cheek, no higher.
const WAVE_AT := Vector3(-1.24, 3.8, 0.42)
## How far he can turn his face, in degrees.
const NECK := 70.0


## His lids as they are at the bottom of the blink in his idle loop.
static func lids_shut(idle: Animation) -> Dictionary:
	var shut := {}
	for track in idle.get_track_count():
		var bone := String(idle.track_get_path(track).get_concatenated_subnames())
		if not bone.begins_with("lid_") or idle.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var open: Quaternion = idle.track_get_key_value(track, 0)
		var best := open
		for k in idle.track_get_key_count(track):
			var q: Quaternion = idle.track_get_key_value(track, k)
			if open.angle_to(q) > open.angle_to(best):
				best = q
		shut[bone] = best
	return shut


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if sit > 0.0:
		var hips := sk.find_bone("hips")
		var at := sk.get_bone_pose_position(hips)
		at.y += (SEAT - HIPS) * sit
		sk.set_bone_pose_position(hips, at)
		for side: String in [".L", ".R"]:
			_turn(sk, "thigh" + side, Vector3.RIGHT, -80.0 * sit)
			_turn(sk, "shin" + side, Vector3.RIGHT, (72.0 + 16.0 * swing * (1.0 if side == ".L" else -1.0)) * sit)
	_turn(sk, "spine", Vector3.RIGHT, lean)
	_turn(sk, "spine", Vector3.BACK, -sway)
	_turn(sk, "head", Vector3.BACK, sway * 0.4)
	_turn(sk, "head", Vector3.RIGHT, head_down - lean * 0.6)
	_turn(sk, "chest", Vector3.UP, head_turn * 0.25)
	_turn(sk, "head", Vector3.UP, head_turn * 0.75)
	if gaze > 0.0:
		_face(sk)
	if play > 0.0:
		_reach(sk, ".L", left_at, 1.0, play, Vector3(0.0, -0.55, 0.85))
		_reach(sk, ".R", right_at, -1.0, play, Vector3(0.0, -0.55, 0.85))
	if wave > 0.0:
		_reach(sk, ".R", WAVE_AT + Vector3(0.05 * wave_tip, 0, 0), -1.0, wave, Vector3(0.42 * wave_tip - 0.12, 1.0, 0.12))
	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		if smile > 0.0:
			var corner := sk.find_bone("mouth_corner" + String(side[0]))
			sk.set_bone_pose_position(corner, sk.get_bone_pose_position(corner) + _in_parent(sk, corner, Vector3(0.05 * side[1], 0.08, -0.02) * smile))
	if eyes_shut > 0.0:
		for lid: String in shut_lids:
			var bone := sk.find_bone(lid)
			sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(shut_lids[lid], eyes_shut))


## Turns his face toward `gaze_at`, no further than his neck goes.
func _face(sk: Skeleton3D) -> void:
	var head := sk.find_bone("head")
	var pose := sk.get_bone_global_pose(head)
	var rest := sk.get_bone_global_rest(head).basis
	var forward := (pose.basis * rest.inverse() * Vector3.BACK).normalized()
	var eyes := pose.origin + pose.basis * rest.inverse() * Vector3(0, 0.7, 0.5)
	var want := (sk.global_transform.affine_inverse() * gaze_at - eyes).normalized()
	var yaw := wrapf(atan2(want.x, want.z) - atan2(forward.x, forward.z), -PI, PI)
	var pitch := asin(clampf(forward.y, -1.0, 1.0)) - asin(clampf(want.y, -1.0, 1.0))
	yaw = clampf(yaw, -deg_to_rad(NECK), deg_to_rad(NECK))
	var side := Vector3.UP.cross(Vector3(forward.x, 0, forward.z).normalized())
	var turn := Quaternion(Vector3.UP, yaw * gaze) * Quaternion(side, pitch * gaze)
	pose.basis = Basis(turn) * pose.basis
	sk.set_bone_global_pose(head, pose)


## Two bones to a wrist, then the hand pointed along `along`. `side` is 1 for his left.
func _reach(sk: Skeleton3D, end: String, target: Vector3, side: float, weight: float, along: Vector3) -> void:
	var arm := sk.find_bone("upper_arm" + end)
	var fore := sk.find_bone("forearm" + end)
	var hand := sk.find_bone("hand" + end)
	var tip := sk.find_bone("hand_end" + end)
	var s := sk.get_bone_global_pose(arm).origin
	var e := sk.get_bone_global_pose(fore).origin
	var h := sk.get_bone_global_pose(hand).origin
	var goal := h.lerp(target, weight)
	var a := s.distance_to(e)
	var b := e.distance_to(h)
	var far := s.distance_to(goal)
	if far < 0.001:
		return
	var d := clampf(far, absf(a - b) + 0.01, a + b - 0.01)
	var u := (goal - s) / far
	var on := (a * a - b * b + d * d) / (2.0 * d)
	var off := sqrt(maxf(a * a - on * on, 0.0))
	var pole := Vector3(side * 0.6, -1.0, -0.35)
	pole = (pole - u * pole.dot(u)).normalized()
	_aim(sk, arm, e - s, s + u * on + pole * off - s)
	var from := sk.get_bone_global_pose(fore).origin
	_aim(sk, fore, sk.get_bone_global_pose(hand).origin - from, s + u * d - from)
	var now := sk.get_bone_global_pose(tip).origin - sk.get_bone_global_pose(hand).origin
	_aim(sk, hand, now, now.normalized().slerp(along.normalized(), weight))


func _aim(sk: Skeleton3D, bone: int, now: Vector3, want: Vector3) -> void:
	var pose := sk.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(now.normalized(), want.normalized())) * pose.basis
	sk.set_bone_global_pose(bone, pose)


## A move given in the skeleton's axes, in the bone's parent's.
func _in_parent(sk: Skeleton3D, bone: int, by: Vector3) -> Vector3:
	var parent := sk.get_bone_parent(bone)
	return by if parent < 0 else sk.get_bone_global_pose(parent).basis.orthonormalized().inverse() * by


## Turns a bone about one of the skeleton's axes, whatever its parents did.
func _turn(sk: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := sk.find_bone(bone_name)
	if bone < 0 or is_zero_approx(degrees):
		return
	var parent := sk.get_bone_parent(bone)
	var up := sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(bone, (up.inverse() * Quaternion(axis, deg_to_rad(degrees)) * up) * sk.get_bone_pose_rotation(bone))
