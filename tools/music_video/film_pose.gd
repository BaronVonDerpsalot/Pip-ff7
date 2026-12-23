class_name FilmPose
extends SkeletonModifier3D
## Poses for Pip in the film, made of turns on top of whatever loop he is playing, as PipTalkPose does. Set how much of each
## applies in `on` (0 to 1, any number at once) and the time in `now`; the same time always gives the same pose.
## Sides: .L is his own left, and turning an arm by BACK times his side's sign lifts it out from his body.

const NAMES: Array[StringName] = [&"hero", &"giggle", &"wiggle", &"crouch", &"star", &"tuck", &"strut", &"sass", &"shrug",
	&"point", &"flat", &"bow", &"reach_up", &"over_shoulder", &"fold", &"kiss", &"wink", &"wind"]

var on := {}
var now := 0.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for pose: StringName in on:
		var k: float = on[pose]
		if k > 0.0:
			_do(sk, pose, k)


func _do(sk: Skeleton3D, pose: StringName, k: float) -> void:
	match pose:
		&"hero":   # fists on hips, chest out, chin up, feet planted wide
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.BACK, s[1] * 44.0 * k)
				_t(sk, "upper_arm" + s[0], Vector3.RIGHT, 16.0 * k)
				_t(sk, "forearm" + s[0], Vector3.BACK, -s[1] * 98.0 * k)
				_t(sk, "thigh" + s[0], Vector3.BACK, s[1] * 13.0 * k)
				_t(sk, "foot" + s[0], Vector3.BACK, -s[1] * 13.0 * k)
			_t(sk, "chest", Vector3.RIGHT, -9.0 * k)
			_t(sk, "head", Vector3.RIGHT, -7.0 * k)
		&"giggle":   # both paws to his mouth, shoulders going
			var shake := sin(now * 34.0)
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.RIGHT, -52.0 * k)
				_t(sk, "forearm" + s[0], Vector3.RIGHT, -88.0 * k)
				_t(sk, "forearm" + s[0], Vector3.UP, -s[1] * 46.0 * k)
				_t(sk, "ear_1" + s[0], Vector3.BACK, s[1] * 5.0 * shake * k)
			_t(sk, "spine", Vector3.RIGHT, (10.0 + 1.6 * shake) * k)
			_t(sk, "head", Vector3.RIGHT, (4.0 + 2.4 * shake) * k)
			_drop(sk, (0.03 + 0.022 * shake) * k)
		&"wiggle":   # bottom out and swinging
			var way := sin(now * TAU / 0.857)
			_t(sk, "hips", Vector3.RIGHT, 40.0 * k)
			_t(sk, "hips", Vector3.UP, 15.0 * way * k)
			_t(sk, "hips", Vector3.BACK, 9.0 * way * k)
			for s: String in [".L", ".R"]:
				_t(sk, "thigh" + s, Vector3.RIGHT, -46.0 * k)
				_t(sk, "shin" + s, Vector3.RIGHT, 18.0 * k)
				_t(sk, "foot" + s, Vector3.RIGHT, -12.0 * k)
			_t(sk, "head", Vector3.RIGHT, -26.0 * k)
		&"crouch":
			_legs(sk, 42.0 * k)
			_t(sk, "spine", Vector3.RIGHT, 24.0 * k)
			_t(sk, "head", Vector3.RIGHT, -16.0 * k)
			for s: String in [".L", ".R"]:
				_t(sk, "upper_arm" + s, Vector3.RIGHT, -34.0 * k)
				_t(sk, "forearm" + s, Vector3.RIGHT, -58.0 * k)
		&"star":   # arms and legs flung out, for leaps and cartwheels
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.BACK, s[1] * 112.0 * k)
				_t(sk, "thigh" + s[0], Vector3.BACK, s[1] * 40.0 * k)
				_t(sk, "ear_1" + s[0], Vector3.BACK, s[1] * 14.0 * k)
		&"tuck":   # knees up, for a roll in the air
			for s: String in [".L", ".R"]:
				_t(sk, "thigh" + s, Vector3.RIGHT, -96.0 * k)
				_t(sk, "shin" + s, Vector3.RIGHT, 88.0 * k)
				_t(sk, "upper_arm" + s, Vector3.RIGHT, -58.0 * k)
				_t(sk, "forearm" + s, Vector3.RIGHT, -44.0 * k)
			_t(sk, "spine", Vector3.RIGHT, 34.0 * k)
			_t(sk, "head", Vector3.RIGHT, 14.0 * k)
		&"strut":   # over his walk: hips and shoulders against each other, chin up, on the beat (a step each)
			var way := sin(now * PI * 140.0 / 60.0)
			_t(sk, "hips", Vector3.BACK, 11.0 * way * k)
			_t(sk, "hips", Vector3.UP, 10.0 * way * k)
			_t(sk, "chest", Vector3.BACK, -15.0 * way * k)
			_t(sk, "chest", Vector3.UP, -12.0 * way * k)
			_t(sk, "chest", Vector3.RIGHT, -10.0 * k)
			_t(sk, "head", Vector3.BACK, 7.0 * way * k)
			_t(sk, "head", Vector3.RIGHT, -5.0 * k)
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.BACK, s[1] * 20.0 * k)
				_t(sk, "forearm" + s[0], Vector3.RIGHT, -26.0 * k)
		&"sass":   # one paw on a hip that's stuck out, the other flicked up
			_t(sk, "hips", Vector3.BACK, 11.0 * k)
			_t(sk, "chest", Vector3.BACK, -15.0 * k)
			_t(sk, "head", Vector3.BACK, 12.0 * k)
			_t(sk, "upper_arm.L", Vector3.BACK, 44.0 * k)
			_t(sk, "upper_arm.L", Vector3.RIGHT, 14.0 * k)
			_t(sk, "forearm.L", Vector3.BACK, -98.0 * k)
			_t(sk, "upper_arm.R", Vector3.BACK, -34.0 * k)
			_t(sk, "forearm.R", Vector3.BACK, -76.0 * k)
			_t(sk, "hand.R", Vector3.BACK, 40.0 * k)
		&"shrug":
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.BACK, s[1] * 26.0 * k)
				_t(sk, "forearm" + s[0], Vector3.BACK, s[1] * 74.0 * k)
				_t(sk, "hand" + s[0], Vector3.BACK, s[1] * 30.0 * k)
			_t(sk, "head", Vector3.BACK, 11.0 * k)
			_t(sk, "spine", Vector3.RIGHT, -5.0 * k)
		&"point":   # both paws at whoever is watching
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.RIGHT, -78.0 * k)
				_t(sk, "upper_arm" + s[0], Vector3.UP, s[1] * 8.0 * k)
			_t(sk, "hips", Vector3.BACK, 8.0 * k)
			_t(sk, "spine", Vector3.RIGHT, -8.0 * k)
			_t(sk, "head", Vector3.BACK, -9.0 * k)
		&"flat":   # back against a wall, arms out along it, on tiptoe
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.BACK, s[1] * 58.0 * k)
				_t(sk, "upper_arm" + s[0], Vector3.RIGHT, 10.0 * k)
				_t(sk, "foot" + s[0], Vector3.RIGHT, 24.0 * k)
			_t(sk, "spine", Vector3.RIGHT, -7.0 * k)
		&"bow":
			_t(sk, "spine", Vector3.RIGHT, 46.0 * k)
			_t(sk, "chest", Vector3.RIGHT, 20.0 * k)
			_t(sk, "upper_arm.R", Vector3.RIGHT, -40.0 * k)
			_t(sk, "forearm.R", Vector3.UP, 80.0 * k)
			_t(sk, "upper_arm.L", Vector3.BACK, 70.0 * k)
			_t(sk, "upper_arm.L", Vector3.RIGHT, 30.0 * k)
		&"reach_up":   # one fist to the sky
			_t(sk, "upper_arm.R", Vector3.BACK, -110.0 * k)
			_t(sk, "upper_arm.L", Vector3.BACK, 44.0 * k)
			_t(sk, "upper_arm.L", Vector3.RIGHT, 14.0 * k)
			_t(sk, "forearm.L", Vector3.BACK, -98.0 * k)
			_t(sk, "chest", Vector3.BACK, 7.0 * k)
			_t(sk, "head", Vector3.RIGHT, -15.0 * k)
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "thigh" + s[0], Vector3.BACK, s[1] * 15.0 * k)
				_t(sk, "foot" + s[0], Vector3.BACK, -s[1] * 15.0 * k)
		&"over_shoulder":   # looking back at whoever is behind him
			_t(sk, "spine", Vector3.UP, 28.0 * k)
			_t(sk, "chest", Vector3.UP, 24.0 * k)
			_t(sk, "head", Vector3.UP, 62.0 * k)
			_t(sk, "head", Vector3.BACK, 8.0 * k)
		&"fold":   # arms folded
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "upper_arm" + s[0], Vector3.RIGHT, -38.0 * k)
				_t(sk, "forearm" + s[0], Vector3.RIGHT, -42.0 * k)
				_t(sk, "forearm" + s[0], Vector3.UP, -s[1] * 82.0 * k)
			_t(sk, "chest", Vector3.RIGHT, -7.0 * k)
		&"kiss":   # a paw to his lips and away
			_t(sk, "upper_arm.R", Vector3.RIGHT, -74.0 * k)
			_t(sk, "forearm.R", Vector3.RIGHT, -78.0 * k)
			_t(sk, "forearm.R", Vector3.UP, 26.0 * k)
			_t(sk, "head", Vector3.BACK, 10.0 * k)
		&"wink":
			var lids := PipLoops.lids()
			for lid: String in lids:
				if lid.ends_with(".L"):
					var i := sk.find_bone(lid)
					sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(lids[lid], k))
		&"wind":   # his ears in the breeze
			for s: Array in [[".L", 1.0], [".R", -1.0]]:
				_t(sk, "ear_1" + s[0], Vector3.BACK, s[1] * (6.0 * sin(now * 5.0 + s[1]) + 3.0 * sin(now * 11.0)) * k)
				_t(sk, "ear_2" + s[0], Vector3.BACK, s[1] * 8.0 * sin(now * 5.0 + s[1] - 0.8) * k)


## Knees bent by so many degrees, his feet staying flat where they are.
func _legs(sk: Skeleton3D, bend: float) -> void:
	for s: String in [".L", ".R"]:
		_t(sk, "thigh" + s, Vector3.RIGHT, -bend)
		_t(sk, "shin" + s, Vector3.RIGHT, bend * 1.9)
		_t(sk, "foot" + s, Vector3.RIGHT, -bend * 0.9)
	_drop(sk, 0.8 * (1.0 - cos(deg_to_rad(bend))) + 0.05 * bend / 42.0)


func _drop(sk: Skeleton3D, by: float) -> void:
	var hips := sk.find_bone("hips")
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3.DOWN * by)


func _t(sk: Skeleton3D, bone: String, axis: Vector3, degrees: float) -> void:
	PipLoops.turn(sk, bone, axis, degrees)
