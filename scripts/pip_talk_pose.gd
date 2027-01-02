class_name PipTalkPose
extends SkeletonModifier3D
## Pip talking, listening and passing the time, on top of whatever clip he is playing (LPR-31). His model has no clip for any
## of it, so like PipRestPose this bends the bones he has, and a modifier's pose lasts one frame, so nothing builds up.
## Get one with PipLive3D.talk_pose(), then either set the amounts yourself or `play` one of the BITS.

## How much he is talking (his hands and head go with it), and how far his mouth is open.
var talk := 0.0
var mouth := 0.0
## Holding a word back: he leans in, a finger up, and looks at you sideways.
var tease := 0.0
## Shouting: thrown back, both arms up, mouth as wide as it goes.
var bellow := 0.0
## A shadow puppet: one arm out with its hand for a head, nodding, the other held up behind for a tail. Made to be seen as a shadow (WoodCamp).
var puppet := 0.0
## Something heavy held over his head: both arms up, and a wobble (SwampWood).
var lift := 0.0

## Little things he does by himself, and how many seconds each takes.
const BITS := {&"look": 2.6, &"wave": 1.8, &"scratch": 1.9, &"stretch": 2.4, &"tap": 2.2, &"nod": 1.1, &"shake": 1.4, &"cheer": 1.5}
const IDLES: Array[StringName] = [&"look", &"scratch", &"stretch", &"tap", &"look", &"wave"]

## Degrees an arm lifts out to the side. Any higher and his big head and ears hide it.
const ARM_UP := 72.0

var bit := &""
var _left := 0.0
var _time := 0.0
var _idle_in := 1.2
var _last := &""


func play(which: StringName) -> void:
	bit = which
	_left = BITS[which]


## Call every frame. `idling` lets him pick something to do by himself now and then, never the same twice running.
func step(delta: float, idling: bool) -> void:
	_time += delta
	if bit != &"":
		_left -= delta
		if _left <= 0.0:
			bit = &""
			_idle_in = randf_range(0.7, 2.2)
	elif idling:
		_idle_in -= delta
		if _idle_in <= 0.0:
			var pick := _last
			while pick == _last:
				pick = IDLES[randi() % IDLES.size()]
			_last = pick
			play(pick)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if talk > 0.0:
		# One hand makes the point while the other rests, then they swap; his head keeps time.
		var beat := _time * 5.2
		var swap := smoothstep(-0.25, 0.25, sin(_time * 1.35))
		for side: Array in [[".R", swap, -1.0], [".L", 1.0 - swap, 1.0]]:
			var up: float = talk * (0.3 + 0.7 * float(side[1]))
			_turn(sk, "upper_arm" + String(side[0]), Vector3.RIGHT, -up * (34.0 + 12.0 * sin(beat)))
			_turn(sk, "forearm" + String(side[0]), Vector3.RIGHT, -up * (42.0 + 22.0 * sin(beat + 0.8)))
		_turn(sk, "head", Vector3.RIGHT, talk * 5.0 * sin(beat * 0.5))
		_turn(sk, "head", Vector3.BACK, talk * 6.0 * sin(_time * 2.1))
		_turn(sk, "spine", Vector3.UP, talk * 7.0 * sin(_time * 1.35))
	if tease > 0.0:
		_turn(sk, "spine", Vector3.RIGHT, 9.0 * tease)
		_turn(sk, "head", Vector3.BACK, 15.0 * tease)
		_turn(sk, "head", Vector3.UP, -14.0 * tease)
		_turn(sk, "upper_arm.R", Vector3.RIGHT, -62.0 * tease)
		_turn(sk, "forearm.R", Vector3.RIGHT, -78.0 * tease)
	if bellow > 0.0:
		_turn(sk, "spine", Vector3.RIGHT, -14.0 * bellow)
		_turn(sk, "head", Vector3.RIGHT, -12.0 * bellow)
		for side: Array in [[".R", -1.0], [".L", 1.0]]:
			_turn(sk, "upper_arm" + String(side[0]), Vector3.BACK, float(side[1]) * bellow * (ARM_UP + 8.0 * sin(_time * 40.0)))
	if puppet > 0.0:
		var nod := sin(_time * 5.0)
		_turn(sk, "upper_arm.R", Vector3.BACK, -puppet * (ARM_UP + 16.0 + 4.0 * nod))
		_turn(sk, "forearm.R", Vector3.BACK, puppet * (38.0 + 20.0 * nod))
		_turn(sk, "upper_arm.L", Vector3.BACK, puppet * (ARM_UP - 8.0))
		_turn(sk, "forearm.L", Vector3.BACK, puppet * (34.0 + 24.0 * sin(_time * 9.0)))
		_turn(sk, "spine", Vector3.BACK, puppet * 5.0 * nod)
	if lift > 0.0:
		for side: Array in [[".R", -1.0], [".L", 1.0]]:
			_turn(sk, "upper_arm" + String(side[0]), Vector3.BACK, float(side[1]) * lift * (ARM_UP + 20.0 + 3.0 * sin(_time * 23.0)))
			_turn(sk, "forearm" + String(side[0]), Vector3.BACK, float(side[1]) * lift * 30.0)
		_turn(sk, "spine", Vector3.BACK, 3.0 * lift * sin(_time * 7.0))
	_jaw(sk, clampf(maxf(mouth, bellow), 0.0, 1.0))
	if bit != &"":
		_do(sk)


func _jaw(sk: Skeleton3D, open: float) -> void:
	_turn(sk, "jaw", Vector3.RIGHT, 16.0 * open)


func _do(sk: Skeleton3D) -> void:
	var long: float = BITS[bit]
	var gone := long - _left
	var on := smoothstep(0.0, 0.3, gone) * smoothstep(0.0, 0.3, _left)   # in and out of it
	match bit:
		&"look":   # one way, then the other
			var way := sin(gone / long * TAU)
			_turn(sk, "head", Vector3.UP, 34.0 * way * on)
			_turn(sk, "spine", Vector3.UP, 9.0 * way * on)
			_turn(sk, "head", Vector3.RIGHT, -4.0 * on)
		&"wave":
			_turn(sk, "upper_arm.R", Vector3.BACK, -(ARM_UP + 14.0) * on)
			_turn(sk, "forearm.R", Vector3.BACK, on * (-42.0 + 30.0 * sin(gone * 13.0)))
			_turn(sk, "head", Vector3.BACK, -11.0 * on)
		&"scratch":   # his tummy
			_turn(sk, "upper_arm.R", Vector3.RIGHT, -32.0 * on)
			_turn(sk, "forearm.R", Vector3.UP, on * 55.0)
			_turn(sk, "forearm.R", Vector3.RIGHT, on * (-25.0 + 12.0 * sin(gone * 20.0)))
			_turn(sk, "head", Vector3.RIGHT, 11.0 * on)
		&"stretch":
			for side: Array in [[".R", -1.0], [".L", 1.0]]:
				_turn(sk, "upper_arm" + String(side[0]), Vector3.BACK, float(side[1]) * (ARM_UP + 8.0) * on)
			_turn(sk, "spine", Vector3.RIGHT, -9.0 * on)
			_turn(sk, "head", Vector3.RIGHT, -13.0 * on)
			_jaw(sk, 0.8 * on * smoothstep(0.4, 0.9, gone))
		&"tap":   # a foot, waiting
			_turn(sk, "foot.L", Vector3.RIGHT, -on * 17.0 * maxf(sin(gone * 14.0), 0.0))
			_turn(sk, "thigh.L", Vector3.RIGHT, -on * 7.0)
			_turn(sk, "head", Vector3.BACK, on * 9.0)
			_turn(sk, "spine", Vector3.BACK, on * -4.0)
		&"nod":
			_turn(sk, "head", Vector3.RIGHT, on * 14.0 * sin(gone * 13.0))
		&"shake":
			_turn(sk, "head", Vector3.UP, on * 22.0 * sin(gone * 13.0))
			_turn(sk, "spine", Vector3.RIGHT, on * 7.0)
		&"cheer":
			for side: Array in [[".R", -1.0], [".L", 1.0]]:
				_turn(sk, "upper_arm" + String(side[0]), Vector3.BACK, float(side[1]) * on * (ARM_UP + 14.0 * sin(gone * 15.0)))
			_jaw(sk, 0.5 * on)
			var hips := sk.find_bone("hips")
			if hips >= 0:
				sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0.0, 0.16 * on * absf(sin(gone * 7.5)), 0.0))


## Turns a bone about one of the skeleton's own axes, whatever its parents did.
func _turn(sk: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := sk.find_bone(bone_name)
	if bone < 0 or is_zero_approx(degrees):
		return
	var parent := sk.get_bone_parent(bone)
	var up := sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(bone, (up.inverse() * Quaternion(axis, deg_to_rad(degrees)) * up) * sk.get_bone_pose_rotation(bone))
