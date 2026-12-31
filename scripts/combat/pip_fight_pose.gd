class_name PipFightPose
extends SkeletonModifier3D
## What a fight does to Pip, on top of whatever clip he is playing: thrown back by a blow, ducking out of the way of one,
## bracing, and drawing back before a headbutt. His model has no clip for any of it, so like PipTalkPose this bends the
## bones he has, and a modifier's pose lasts one frame, so nothing builds up. Get one with PipLive3D.fight_pose().

## Seconds each one takes, from the start of it to standing again.
const MOVES := {&"reel": 0.7, &"duck": 0.75, &"butt": 0.34, &"swing": 0.62, &"let_go": 0.5, &"both_ways": 0.75, &"page": 0.5, &"bump_l": 0.4, &"bump_r": 0.4}

## Defending: 0 to 1, eased towards while `braced`.
var braced := false
var _brace := 0.0
## What he holds till told otherwise, for the farts' shows (FartShows): one of the names in `_held_pose`, or none.
var hold := &""
var gather := 0.0    ## 0 to 1: everything drawing in before the fart, on top of any of those
var _held := {}      ## name -> 0 to 1, eased towards while it is `hold`
var _t := 0.0
var _move := &""
var _gone := 0.0


func play(which: StringName) -> void:
	_move = which
	_gone = 0.0


func _process(delta: float) -> void:
	_brace = move_toward(_brace, 1.0 if braced else 0.0, delta / 0.18)
	_t += delta
	if hold != &"" and not _held.has(hold):
		_held[hold] = 0.0
	for which: StringName in _held.keys():
		_held[which] = move_toward(_held[which], 1.0 if which == hold else 0.0, delta / 0.16)
		if _held[which] <= 0.0 and which != hold:
			_held.erase(which)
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
	for which: StringName in _held:
		_held_pose(sk, which, smoothstep(0.0, 1.0, _held[which]))
	if gather > 0.0:
		if hold not in [&"hang", &"handstand", &"read_cocked"]:
			_drop(sk, 0.12 * gather)
		_turn(sk, "spine", Vector3.RIGHT, 13.0 * gather)
		_turn(sk, "head", Vector3.RIGHT, -17.0 * gather)
		_arms_out(sk, 20.0 * gather)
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
		&"both_ways":   # is anybody looking?
			_turn(sk, "head", Vector3.UP, 48.0 * sin(t * TAU) * (1.0 - t * 0.3))
			_turn(sk, "spine", Vector3.UP, 12.0 * sin(t * TAU))
		&"page":   # his right hand over to the left, and back
			var over := sin(t * PI)
			_turn(sk, "forearm.R", Vector3.UP, 46.0 * over)
			_turn(sk, "head", Vector3.UP, 10.0 * sin(t * TAU))
		&"bump_l", &"bump_r":   # a hip out to one side, everything else to the other
			var to := 1.0 if _move == &"bump_l" else -1.0
			var on := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.5, 1.0, t))
			_drop(sk, 0.14 * on)
			_turn(sk, "spine", Vector3.BACK, 26.0 * to * on)
			_turn(sk, "spine", Vector3.RIGHT, 18.0 * on)
			_turn(sk, "head", Vector3.BACK, -20.0 * to * on)
		&"duck":   # down and over to one side, arms out for balance
			var on := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.6, 1.0, t))
			_drop(sk, 0.3 * on)
			_turn(sk, "spine", Vector3.BACK, -30.0 * on)
			_turn(sk, "spine", Vector3.RIGHT, 16.0 * on)
			_turn(sk, "head", Vector3.BACK, 16.0 * on)
			_arms_out(sk, 58.0 * on)
		&"swing":   # up and back over his shoulder, then right round to the other side
			var up := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.62, 1.0, t))
			var round_ := smoothstep(0.34, 0.52, t) * (1.0 - smoothstep(0.7, 1.0, t))
			var back := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.34, 0.5, t))
			_turn(sk, "spine", Vector3.UP, -42.0 * back + 58.0 * round_)
			_turn(sk, "spine", Vector3.RIGHT, -10.0 * back + 16.0 * round_)
			_turn(sk, "head", Vector3.UP, 26.0 * back - 34.0 * round_)   # his eyes stay on it
			_turn(sk, "upper_arm.R", Vector3.BACK, -88.0 * up)
			_turn(sk, "upper_arm.R", Vector3.UP, 62.0 * round_ - 30.0 * back)
			_turn(sk, "upper_arm.L", Vector3.BACK, 40.0 * up)
		&"butt":   # his head goes back, then through it
			var back := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.25, 0.42, t))
			var through := smoothstep(0.28, 0.45, t) * (1.0 - smoothstep(0.6, 1.0, t))
			_turn(sk, "spine", Vector3.RIGHT, -20.0 * back + 34.0 * through)
			_turn(sk, "head", Vector3.RIGHT, -16.0 * back + 24.0 * through)
			_arms_out(sk, 34.0 * through)


## `h`: how far into it he is, 0 to 1.
func _held_pose(sk: Skeleton3D, which: StringName, h: float) -> void:
	match which:
		&"hang":   # in the air with his bottom out and his knees up, looking where he isn't aiming
			_turn(sk, "spine", Vector3.RIGHT, 34.0 * h)
			_turn(sk, "head", Vector3.RIGHT, -26.0 * h)
			_arms_out(sk, 62.0 * h)
			for side in [".L", ".R"]:
				_turn(sk, "thigh" + side, Vector3.RIGHT, -72.0 * h)
				_turn(sk, "shin" + side, Vector3.RIGHT, 84.0 * h)
		&"stroll":   # hands behind his back, admiring the sky
			_turn(sk, "head", Vector3.RIGHT, -24.0 * h)
			_turn(sk, "head", Vector3.BACK, 9.0 * sin(_t * 5.0) * h)
			_turn(sk, "spine", Vector3.RIGHT, -8.0 * h)
			for side in [".L", ".R"]:
				_turn(sk, "upper_arm" + side, Vector3.RIGHT, 34.0 * h)
				_turn(sk, "forearm" + side, Vector3.RIGHT, 22.0 * h)
		&"cock", &"fan":   # one leg up and out, leaning off it
			_turn(sk, "spine", Vector3.BACK, 20.0 * h)
			_turn(sk, "head", Vector3.BACK, -13.0 * h)
			_turn(sk, "thigh.L", Vector3.BACK, 46.0 * h)
			_turn(sk, "thigh.L", Vector3.RIGHT, -34.0 * h)
			_turn(sk, "shin.L", Vector3.RIGHT, 58.0 * h)
			_turn(sk, "upper_arm.R", Vector3.BACK, -50.0 * h)
			if which == &"fan":   # and a hand going behind him
				_turn(sk, "upper_arm.L", Vector3.RIGHT, 50.0 * h)
				_turn(sk, "forearm.L", Vector3.BACK, (20.0 + 40.0 * sin(_t * 30.0)) * h)
		&"clench":   # knees together, both hands on the problem, all of him shaking
			_drop(sk, 0.1 * h)
			_turn(sk, "spine", Vector3.RIGHT, (15.0 + 2.5 * sin(_t * 50.0)) * h)
			_turn(sk, "head", Vector3.RIGHT, -14.0 * h)
			_turn(sk, "head", Vector3.BACK, 3.0 * sin(_t * 61.0) * h)
			_turn(sk, "thigh.L", Vector3.BACK, -13.0 * h)
			_turn(sk, "thigh.R", Vector3.BACK, 13.0 * h)
			for side in [".L", ".R"]:
				_turn(sk, "upper_arm" + side, Vector3.RIGHT, 38.0 * h)
				_turn(sk, "forearm" + side, Vector3.RIGHT, 18.0 * h)
		&"strain":   # a squat with his fists up
			_drop(sk, 0.26 * h)
			_turn(sk, "spine", Vector3.RIGHT, (16.0 + 2.0 * sin(_t * 46.0)) * h)
			_turn(sk, "head", Vector3.RIGHT, -12.0 * h)
			_turn(sk, "head", Vector3.BACK, 3.0 * sin(_t * 57.0) * h)
			_arms_out(sk, 18.0 * h)
			for side in [".L", ".R"]:
				_turn(sk, "upper_arm" + side, Vector3.RIGHT, -30.0 * h)
				_turn(sk, "forearm" + side, Vector3.RIGHT, -88.0 * h)
		&"float":   # a starfish with nothing to hold on to
			_arms_out(sk, (74.0 + 14.0 * sin(_t * 7.0)) * h)
			_turn(sk, "thigh.L", Vector3.BACK, 26.0 * h)
			_turn(sk, "thigh.R", Vector3.BACK, -26.0 * h)
			_turn(sk, "thigh.L", Vector3.RIGHT, 20.0 * sin(_t * 8.0) * h)
			_turn(sk, "thigh.R", Vector3.RIGHT, -20.0 * sin(_t * 8.0) * h)
		&"cradle":   # rocking a baby who isn't there
			var rock := sin(_t * 3.4)
			_turn(sk, "spine", Vector3.BACK, 11.0 * rock * h)
			_turn(sk, "head", Vector3.BACK, 11.0 * h - 9.0 * rock * h)
			_turn(sk, "head", Vector3.RIGHT, 14.0 * h)
			for side: Array in [[".L", 1.0], [".R", -1.0]]:
				_turn(sk, "upper_arm" + String(side[0]), Vector3.RIGHT, -34.0 * h)
				_turn(sk, "forearm" + String(side[0]), Vector3.RIGHT, -56.0 * h)
				_turn(sk, "forearm" + String(side[0]), Vector3.UP, -50.0 * float(side[1]) * h)
		&"brolly":   # one hand up on the handle, the other out, ankles together
			_turn(sk, "upper_arm.R", Vector3.BACK, -128.0 * h)
			_turn(sk, "upper_arm.L", Vector3.BACK, 48.0 * h)
			_turn(sk, "head", Vector3.BACK, 10.0 * sin(_t * 3.0) * h)
			for side in [".L", ".R"]:
				_turn(sk, "thigh" + side, Vector3.RIGHT, 12.0 * sin(_t * 3.0) * h)
		&"cheese":   # chest out, arms wide, everybody in
			_arms_out(sk, 66.0 * h)
			_turn(sk, "spine", Vector3.RIGHT, -9.0 * h)
			_turn(sk, "head", Vector3.BACK, 13.0 * h)
		&"swan":   # both arms up round his head
			_arms_out(sk, 118.0 * h)
			_turn(sk, "head", Vector3.RIGHT, -10.0 * h)
			_turn(sk, "forearm.L", Vector3.BACK, 34.0 * h)
			_turn(sk, "forearm.R", Vector3.BACK, -34.0 * h)
		&"leap":   # the splits, in the air
			_arms_out(sk, 92.0 * h)
			_turn(sk, "head", Vector3.RIGHT, -12.0 * h)
			_turn(sk, "thigh.L", Vector3.RIGHT, -78.0 * h)
			_turn(sk, "thigh.R", Vector3.RIGHT, 70.0 * h)
		&"curtsy":   # down on one knee, bottom up, arms back
			_drop(sk, 0.16 * h)
			_turn(sk, "spine", Vector3.RIGHT, 38.0 * h)
			_turn(sk, "head", Vector3.RIGHT, -20.0 * h)
			_arms_out(sk, 74.0 * h)
			_turn(sk, "thigh.R", Vector3.RIGHT, 40.0 * h)
		&"tuba":   # bent over, playing something big
			_turn(sk, "spine", Vector3.RIGHT, 14.0 * h)
			_turn(sk, "head", Vector3.RIGHT, -12.0 * h)
			for side in [".L", ".R"]:
				_turn(sk, "upper_arm" + side, Vector3.RIGHT, -46.0 * h)
				_turn(sk, "forearm" + side, Vector3.RIGHT, -74.0 * h)
		&"handstand":   # FartShows turns him over: arms over his head, and his legs whirling
			_arms_out(sk, 128.0 * h)
			_turn(sk, "thigh.L", Vector3.BACK, 62.0 * h)
			_turn(sk, "thigh.R", Vector3.BACK, -62.0 * h)
			_turn(sk, "shin.L", Vector3.RIGHT, 30.0 * h)
			_turn(sk, "shin.R", Vector3.RIGHT, 30.0 * h)
		&"read", &"read_cocked":   # sitting, a book in front of him; cocked, with room made underneath
			_turn(sk, "head", Vector3.RIGHT, 14.0 * h)
			for side: Array in [[".L", 1.0], [".R", -1.0]]:
				_turn(sk, "upper_arm" + String(side[0]), Vector3.RIGHT, -30.0 * h)
				_turn(sk, "forearm" + String(side[0]), Vector3.RIGHT, -48.0 * h)
			if which == &"read_cocked":
				_turn(sk, "spine", Vector3.BACK, 19.0 * h)
				_turn(sk, "head", Vector3.BACK, -12.0 * h)
				_turn(sk, "thigh.L", Vector3.RIGHT, -22.0 * h)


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
