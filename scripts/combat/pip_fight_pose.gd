class_name PipFightPose
extends SkeletonModifier3D
## What a fight does to Pip, on top of whatever clip he is playing: thrown back by a blow, ducking out of the way of one,
## bracing, and drawing back before a headbutt. His model has no clip for any of it, so like PipTalkPose this bends the
## bones he has, and a modifier's pose lasts one frame, so nothing builds up. Get one with PipLive3D.fight_pose().

## Seconds each one takes, from the start of it to standing again.
const MOVES := {&"reel": 0.7, &"duck": 0.75, &"butt": 0.34, &"let_go": 0.5}

## Defending: 0 to 1, eased towards while `braced`.
var braced := false
var _brace := 0.0
## Hanging in the air with his bottom out, about to let one go: 0 to 1, eased towards while `hanging`.
var hanging := false
var _hang := 0.0
var _move := &""
var _gone := 0.0


func play(which: StringName) -> void:
	_move = which
	_gone = 0.0


func _process(delta: float) -> void:
	_brace = move_toward(_brace, 1.0 if braced else 0.0, delta / 0.18)
	_hang = move_toward(_hang, 1.0 if hanging else 0.0, delta / 0.16)
	if _move != &"":
		_gone += delta
		if _gone >= float(MOVES[_move]):
			_move = &""


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _brace > 0.0:
		var b := smoothstep(0.0, 1.0, _brace)
		_drop(sk, 0.16 * b)
		_turn(sk, "spine", Vector3.RIGHT, 13.0 * b)
		_turn(sk, "head", Vector3.RIGHT, 8.0 * b)
		for side in [".L", ".R"]:   # his hands up in front of his face
			_turn(sk, "upper_arm" + side, Vector3.RIGHT, -58.0 * b)
			_turn(sk, "forearm" + side, Vector3.RIGHT, -62.0 * b)
	if _hang > 0.0:
		var h := smoothstep(0.0, 1.0, _hang)
		_turn(sk, "spine", Vector3.RIGHT, 34.0 * h)
		_turn(sk, "head", Vector3.RIGHT, -26.0 * h)   # looking where he isn't aiming
		_arms_out(sk, 62.0 * h)
		for side in [".L", ".R"]:   # knees up
			_turn(sk, "thigh" + side, Vector3.RIGHT, -72.0 * h)
			_turn(sk, "shin" + side, Vector3.RIGHT, 84.0 * h)
	if _move == &"":
		return
	var t := _gone / float(MOVES[_move])
	match _move:
		&"reel":   # snapped back at once, a wobble, and up again
			var on := smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.45, 1.0, t))
			var wobble := sin(t * 26.0) * (1.0 - t) * on
			_turn(sk, "spine", Vector3.RIGHT, -30.0 * on)
			_turn(sk, "head", Vector3.RIGHT, -20.0 * on)
			_turn(sk, "head", Vector3.BACK, 14.0 * wobble)
			_arms_out(sk, 70.0 * on + 16.0 * wobble)
			_turn(sk, "thigh.L", Vector3.RIGHT, -26.0 * on)
		&"let_go":   # everything at once, out of the one end
			var on := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.5, 1.0, t))
			_turn(sk, "spine", Vector3.RIGHT, -44.0 * on)
			_turn(sk, "head", Vector3.RIGHT, -18.0 * on)
			_arms_out(sk, 40.0 * on)
			for side in [".L", ".R"]:
				_turn(sk, "thigh" + side, Vector3.RIGHT, 58.0 * on)
				_turn(sk, "shin" + side, Vector3.RIGHT, -50.0 * on)
		&"duck":   # down and over to one side, arms out for balance
			var on := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.6, 1.0, t))
			_drop(sk, 0.3 * on)
			_turn(sk, "spine", Vector3.BACK, -30.0 * on)
			_turn(sk, "spine", Vector3.RIGHT, 16.0 * on)
			_turn(sk, "head", Vector3.BACK, 16.0 * on)
			_arms_out(sk, 58.0 * on)
		&"butt":   # his head goes back, then through it
			var back := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.25, 0.42, t))
			var through := smoothstep(0.28, 0.45, t) * (1.0 - smoothstep(0.6, 1.0, t))
			_turn(sk, "spine", Vector3.RIGHT, -20.0 * back + 34.0 * through)
			_turn(sk, "head", Vector3.RIGHT, -16.0 * back + 24.0 * through)
			_arms_out(sk, 34.0 * through)


func _arms_out(sk: Skeleton3D, degrees: float) -> void:
	_turn(sk, "upper_arm.L", Vector3.BACK, degrees)
	_turn(sk, "upper_arm.R", Vector3.BACK, -degrees)


## His hips come down and his knees take it up, so his feet stay about where they are.
func _drop(sk: Skeleton3D, by: float) -> void:
	var hips := sk.find_bone("hips")
	if hips < 0:
		return
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) - Vector3(0.0, by, 0.0))
	for side in [".L", ".R"]:
		_turn(sk, "thigh" + side, Vector3.RIGHT, -150.0 * by)
		_turn(sk, "shin" + side, Vector3.RIGHT, 200.0 * by)


## Turns a bone about one of the skeleton's own axes, whatever its parents did (as PipTalkPose).
func _turn(sk: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := sk.find_bone(bone_name)
	if bone < 0 or is_zero_approx(degrees):
		return
	var parent := sk.get_bone_parent(bone)
	var up := sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(bone, (up.inverse() * Quaternion(axis, deg_to_rad(degrees)) * up) * sk.get_bone_pose_rotation(bone))
