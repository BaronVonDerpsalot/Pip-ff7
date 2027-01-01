class_name PipLoops
extends RefCounted
## Pip's walk, trot, run, creep and standing loops, worked out from the numbers in GAITS instead of keyed on his rig (THE-297,
## docs/recipes/pip-loops.md). The loops in pip_live.glb took tiny crossing steps with limp arms, and in the 3D town one of
## them played at a fixed rate whatever his speed, so he glided along on a shuffle.
## `learn` gives one Pip these loops under the same names (pip_walk, pip_run, pip_creep, pip_idle), plus pip_trot, which is
## his walk at the town's pace, pip_sprint, and the ones for hills (HILLS). `gait` picks the loop and its pace from his real speed.
##
## Each moving loop is two steps long. His left foot lands at the start of the loop and his right one half way through.

const MODEL := "res://assets/pip/live3d/pip_live.glb"
const LENGTH := 1.0 / 3.0   ## as the .glb's loops, so whatever steps through them by frame still can
const SAMPLES := 24
const IDLE_LENGTH := 3.2
const IDLE_SAMPLES := 32

## Angles in degrees, distances in his model's units (he is about 4.4 tall, his legs 0.8).
## `down`: the share of the loop a foot spends on the ground. `ahead` and `behind`: how far from his hips it lands and leaves.
## `lift`: how high it swings. `toe_up`: the foot's tilt as it lands (below 0 lands on the toes). `kick`: the tilt as it leaves.
## `apart`: the feet's distance from his middle, as a share of standing. `hips`, `bob`: his hips' height against standing, and
## how much they rise and fall. `low`: where in the step they are lowest. `lean`, `yaw`, `roll`: his body forward, turning with
## his legs, and tipping over the foot he stands on. `arm`, `elbow`, `out`: swing, bend, and how far his arms are held off his
## sides. `reach`: arms held out ahead. `ears`: their flap. `squash`: how much he stretches and squashes with the bob.
## `legs`: how long his legs are against the model's own, which are too short to stride. `nod`: his head with the bob.
## `leap`: how high he sails between steps, feet and all. `droop`: his head hanging, in degrees.
## `steps`: steps a second at which it looks right. `stride`: the ground two steps cover then.
const GAITS := {
	"pip_walk": {"down": 0.56, "ahead": 0.62, "behind": 0.62, "lift": 0.17, "toe_up": 24.0, "kick": 50.0, "apart": 1.28,
		"legs": 1.3, "hips": 0.12, "bob": 0.04, "low": 0.12, "lean": 3.0, "yaw": 9.0, "roll": 4.0, "arm": 36.0, "elbow": 22.0, "out": 4.0,
		"reach": 0.0, "ears": 7.0, "squash": 0.02, "nod": 2.5, "steps": 3.6, "stride": 1.8},
	"pip_trot": {"down": 0.36, "ahead": 0.62, "behind": 0.75, "lift": 0.24, "toe_up": 20.0, "kick": 80, "apart": 1.2,
		"legs": 1.32, "hips": 0.13, "bob": 0.12, "low": 0.17, "lean": 8.0, "yaw": 12.0, "roll": 4.0, "arm": 50.0, "elbow": 52.0, "out": 8.0,
		"reach": 0.0, "ears": 13.0, "squash": 0.035, "nod": 3.5, "steps": 4.8, "stride": 5.6},
	"pip_run": {"down": 0.28, "ahead": 0.62, "behind": 0.88, "lift": 0.34, "toe_up": 8.0, "kick": 95.0, "apart": 1.1,
		"legs": 1.34, "hips": 0.12, "bob": 0.15, "low": 0.14, "lean": 19.0, "yaw": 14.0, "roll": 3.0, "arm": 62.0, "elbow": 84.0, "out": 6.0,
		"reach": 0.0, "ears": 18.0, "squash": 0.045, "nod": 4.0, "steps": 6.4, "stride": 9.0},
	"pip_sprint": {"down": 0.17, "ahead": 0.85, "behind": 1.05, "lift": 0.30, "toe_up": 6.0, "kick": 100.0, "apart": 1.05, "leap": 0.72,
		"legs": 1.5, "hips": 0.0, "bob": 0.07, "low": 0.085, "lean": 25.0, "yaw": 20.0, "roll": 3.0, "arm": 84.0, "elbow": 70.0, "out": 12.0,
		"reach": 0.0, "ears": 30.0, "squash": 0.07, "nod": 5.0, "steps": 3.9, "stride": 22.0},
	"pip_creep": {"down": 0.62, "ahead": 0.52, "behind": 0.42, "lift": 0.34, "toe_up": -26.0, "kick": 42.0, "apart": 1.25,
		"legs": 1.25, "hips": 0.02, "bob": 0.045, "low": 0.3, "lean": 17.0, "yaw": 5.0, "roll": 6.0, "arm": 9.0, "elbow": 70.0, "out": 0.0,
		"reach": 46.0, "ears": 5.0, "squash": 0.02, "nod": 2.0, "steps": 2.6, "stride": 1.3},
}
## What a hill makes of any of them, the more the steeper. Up: bent into it, knees high, shoulders heaving, head hanging, slower feet.
const CLIMB := {"down": 0.62, "ahead": 0.72, "behind": 0.34, "lift": 0.36, "toe_up": -8.0, "kick": 42.0, "apart": 1.4, "leap": 0.0, "droop": 20.0,
	"legs": 1.34, "hips": 0.02, "bob": 0.11, "low": 0.12, "lean": 42.0, "yaw": 17.0, "roll": 11.0, "arm": 60.0, "elbow": 58.0, "out": 9.0,
	"reach": 12.0, "ears": 7.0, "squash": 0.06, "nod": 7.0, "steps": 3.7, "stride": 6.4}
## Down: leaning back against it on quick stiff feet, arms out to keep his balance.
const BRACE := {"down": 0.40, "ahead": 0.60, "behind": 0.42, "lift": 0.24, "toe_up": 16.0, "kick": 40.0, "apart": 1.45, "leap": 0.05, "droop": 8.0,
	"legs": 1.3, "hips": 0.0, "bob": 0.08, "low": 0.18, "lean": -15.0, "yaw": 10.0, "roll": 8.0, "arm": 26.0, "elbow": 30.0, "out": 62.0,
	"reach": 0.0, "ears": 24.0, "squash": 0.05, "nod": 4.0, "steps": 6.6, "stride": 8.2}
## The steepnesses there are loops for. `grade`: metres up for each metre along. `much`: how far towards CLIMB or BRACE.
## `from`: the steepness it starts at. At the steepest every pace comes to the same one loop.
const HILLS := {
	1: {"grade": 0.28, "much": 0.35, "from": 0.15}, 2: {"grade": 0.58, "much": 0.72, "from": 0.43}, 3: {"grade": 0.92, "much": 1.0, "from": 0.75},
	-1: {"grade": -0.30, "much": 0.5, "from": -0.17}, -2: {"grade": -0.66, "much": 1.0, "from": -0.48},
}
const STAY := 0.05   ## a hill has to be this much gentler than where a loop started before he leaves it
const ON_HILLS: Array[String] = ["pip_trot", "pip_run", "pip_sprint"]
## Below this speed (his model's units a second) he walks, above it he trots. The town's walk is about 15.
const TROT_FROM := 6.5
## How far under his ankle the sole is.
const SOLE := 0.1
## The slowest and fastest a loop is played against its own `steps`.
const PACE := Vector2(0.55, 1.35)

## His loops as one library, made the first time they're asked for and shared by every Pip.
static var _library: AnimationLibrary
static var _lids := {}
static var _hills := {}
static var _open := {}


## Gives this Pip the loops here in place of the .glb's. `smooth` eases from one to the next instead of cutting; leave it
## off where something seeks through the clips by hand.
static func learn(anim: AnimationPlayer, smooth := true) -> void:
	if anim == null or not anim.has_animation(&"pip_idle") or anim.has_animation(&"pip_trot"):
		return
	if _library == null:
		_library = _make()
	var playing := anim.current_animation
	anim.stop()
	anim.remove_animation_library(&"")
	anim.add_animation_library(&"", _library)
	if smooth:
		anim.playback_default_blend_time = 0.14
	if playing != "":
		anim.play(playing)


## The loop for a speed over the ground, and the speed_scale to play it at. `speed` is in his model's units a second (metres
## a second divided by his scale). His legs are too short to cover the ground he does at a run, so past `steps` they only
## quicken with the square root of his speed: any more would blur.
## `hill` is a key of HILLS, or 0 on the flat (`hill`).
static func gait(speed: float, running: bool, sprinting := false, hill := 0) -> Array:
	var clip := "pip_sprint" if sprinting else "pip_run" if running else ("pip_trot" if speed > TROT_FROM else "pip_walk")
	if hill != 0:
		clip = _on_hill("pip_trot" if clip == "pip_walk" else clip, hill)
	return [clip, pace(clip, speed)]


## Which of HILLS a slope is (metres up for each metre along, below 0 going down), given the one he is on now.
static func hill(grade: float, now := 0) -> int:
	var side := 1 if grade > 0.0 else -1
	var at := 0
	while HILLS.has(at + side):
		var from := absf(HILLS[at + side]["from"])
		if absf(grade) < (from - STAY if now * side >= absi(at + side) else from):
			break
		at += side
	return at


static func _on_hill(clip: String, hill: int) -> String:
	if HILLS[hill]["much"] >= 1.0:
		return "pip_climb" if hill > 0 else "pip_brace"
	return "%s_%s%d" % [clip, "up" if hill > 0 else "down", absi(hill)]


## The numbers behind a loop of steps: one of GAITS, or one of those on a hill. Empty for any other clip.
static func numbers(clip: String) -> Dictionary:
	if GAITS.has(clip):
		return GAITS[clip]
	if _hills.is_empty():
		for hill: int in HILLS:
			for base in ON_HILLS:
				var g := {}
				var to := CLIMB if hill > 0 else BRACE
				for key: String in to:
					g[key] = lerpf(float(GAITS[base].get(key, 0.0)), to[key], HILLS[hill]["much"])
				g["grade"] = HILLS[hill]["grade"]
				_hills[_on_hill(base, hill)] = g
	return _hills.get(clip, {})


## Starts a loop. From one loop of steps to another he carries on with the same step.
static func play(anim: AnimationPlayer, clip: String) -> void:
	var was := String(anim.current_animation)
	var step := -1.0
	if was != "" and not numbers(was).is_empty() and not numbers(clip).is_empty():
		step = anim.current_animation_position / anim.current_animation_length
	anim.play(clip)
	if step >= 0.0:
		anim.seek(step * anim.current_animation_length)


## The speed_scale at which a loop takes its own `steps` a second, for a Pip who is walked about by a script.
static func beat(clip: String) -> float:
	var g := numbers(clip)
	return float(g["steps"]) * 0.5 * LENGTH if not g.is_empty() else 1.0


## As `beat`, quickened or slowed for how fast he is really going.
static func pace(clip: String, speed: float) -> float:
	var g := numbers(clip)
	var natural: float = g["steps"] * 0.5 * g["stride"]
	return beat(clip) * clampf(sqrt(speed / natural), PACE.x, PACE.y)


## His dance: DANCE_BEATS beats of the music, a half second to a beat as it is made. Four steps side to side with his arms going
## over, two beats of twisting, and a jump right round to land with his arms up.
const DANCE := &"pip_dance"
const HANG := &"pip_hang"      ## holding on to a line over his head with his left paw, legs dangling
const WAVE := &"pip_wave"      ## both arms up, waving at two people at once
const DANCE_BEATS := 8
const DANCE_SAMPLES := 80


## Dances in time: joins in where the music is, and plays at its pace. Call it as often as you like. `stop_dance` puts him back to standing.
static func dance(anim: AnimationPlayer, beat: float, bpm: float) -> void:
	if anim == null or not anim.has_animation(DANCE) or (anim.current_animation == DANCE and anim.is_playing()):
		return
	anim.play(DANCE, 0.3)
	anim.speed_scale = bpm / 120.0
	anim.seek(fposmod(beat, DANCE_BEATS) * 0.5)


static func stop_dance(anim: AnimationPlayer) -> void:
	if anim != null and anim.current_animation == DANCE:
		anim.play(&"pip_idle", 0.35)
		anim.speed_scale = 1.0


## Each lid bone's rotation with his eyes shut: the blink the .glb's idle was keyed with, which the loop here leaves out.
static func lids() -> Dictionary:
	if _lids.is_empty():
		var model := (load(MODEL) as PackedScene).instantiate()
		var idle := (model.get_node("AnimationPlayer") as AnimationPlayer).get_animation(&"pip_idle")
		for t in idle.get_track_count():
			var bone := String(idle.track_get_path(t).get_concatenated_subnames())
			if not bone.begins_with("lid_") or idle.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var open: Quaternion = idle.track_get_key_value(t, 0)
			var shut := open
			for k in idle.track_get_key_count(t):
				var q: Quaternion = idle.track_get_key_value(t, k)
				if open.angle_to(q) > open.angle_to(shut):
					shut = q
			_lids[bone] = shut
			_open[bone] = open
		model.free()
	return _lids


## The same with his eyes open.
static func lids_open() -> Dictionary:
	lids()
	return _open


# --- Making the loops ----------------------------------------------------------------------------------------------

static func _make() -> AnimationLibrary:
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	var from := model.get_node("AnimationPlayer") as AnimationPlayer
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var idle := from.get_animation(&"pip_idle")
	var root := String(idle.track_get_path(0)).get_slice(":", 0)
	var stand := _stance(idle, sk)
	var lib := AnimationLibrary.new()
	lib.add_animation(&"pip_fart", from.get_animation(&"pip_fart"))
	for clip: String in GAITS:
		lib.add_animation(clip, _bake(sk, stand, root, LENGTH, SAMPLES, _step_pose.bind(GAITS[clip], clip == "pip_creep")))
	numbers("")
	for clip: String in _hills:
		lib.add_animation(clip, _bake(sk, stand, root, LENGTH, SAMPLES, _step_pose.bind(_hills[clip], false)))
	lib.add_animation(DANCE, _bake(sk, stand, root, DANCE_BEATS * 0.5, DANCE_SAMPLES, _dance_pose))
	lib.add_animation(HANG, _bake(sk, stand, root, 1.2, 18, _hang_pose))
	lib.add_animation(WAVE, _bake(sk, stand, root, 0.9, 18, _wave_pose))
	lib.add_animation(&"pip_idle", _bake(sk, stand, root, IDLE_LENGTH, IDLE_SAMPLES, _idle_pose))
	model.free()
	return lib


## The first frame of his old idle: standing, with the big head and round belly every loop of his carries as scales.
static func _stance(idle: Animation, sk: Skeleton3D) -> Array[Transform3D]:
	sk.reset_bone_poses()
	for t in idle.get_track_count():
		var b := sk.find_bone(idle.track_get_path(t).get_concatenated_subnames())
		if b < 0:
			continue
		match idle.track_get_type(t):
			Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(b, idle.track_get_key_value(t, 0))
			Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(b, idle.track_get_key_value(t, 0))
			Animation.TYPE_SCALE_3D: sk.set_bone_pose_scale(b, idle.track_get_key_value(t, 0))
	var out: Array[Transform3D] = []
	for b in sk.get_bone_count():
		out.append(sk.get_bone_pose(b))
	return out


static func _bake(sk: Skeleton3D, stand: Array[Transform3D], root: String, length: float, samples: int, pose: Callable) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	var keys: Array = []   # [sample][bone] = Transform3D
	for s in samples:
		for b in sk.get_bone_count():
			sk.set_bone_pose(b, stand[b])
		pose.call(sk, float(s) / samples)
		var row: Array[Transform3D] = []
		for b in sk.get_bone_count():
			row.append(Transform3D(Basis(sk.get_bone_pose_rotation(b)) * Basis.from_scale(sk.get_bone_pose_scale(b)), sk.get_bone_pose_position(b)))
		keys.append(row)
	for b in sk.get_bone_count():
		if sk.get_bone_name(b).contains("_end"):
			continue
		var path := NodePath("%s:%s" % [root, sk.get_bone_name(b)])
		for kind: int in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D, Animation.TYPE_SCALE_3D]:
			var t := a.add_track(kind)
			a.track_set_path(t, path)
			var still := true
			for s in samples:
				still = still and (keys[s][b] as Transform3D).is_equal_approx(keys[0][b])
			for s in (1 if still else samples + 1):
				var at: Transform3D = keys[s % samples][b]
				var time := length * s / samples
				match kind:
					Animation.TYPE_ROTATION_3D: a.rotation_track_insert_key(t, time, at.basis.get_rotation_quaternion())
					Animation.TYPE_POSITION_3D: a.position_track_insert_key(t, time, at.origin)
					Animation.TYPE_SCALE_3D: a.scale_track_insert_key(t, time, at.basis.get_scale())
	return a


## Standing: one slow breath a loop, his arms and ears going with it. PipFace and PipRestPose add the rest.
static func _idle_pose(sk: Skeleton3D, u: float) -> void:
	var breath := 0.5 - 0.5 * cos(u * TAU)
	var late := 0.5 - 0.5 * cos((u - 0.1) * TAU)
	_swell(sk, "chest", Vector3(1.0 + 0.022 * breath, 1.0 + 0.008 * breath, 1.0 + 0.03 * breath))
	_swell(sk, "spine", Vector3(1.0 + 0.012 * late, 1.0, 1.0 + 0.02 * late))
	turn(sk, "chest", Vector3.RIGHT, -1.2 * breath)
	turn(sk, "head", Vector3.RIGHT, 1.6 * late)
	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		turn(sk, "upper_arm" + String(side[0]), Vector3.BACK, float(side[1]) * (-5.0 + 3.0 * late))
		turn(sk, "forearm" + String(side[0]), Vector3.RIGHT, -9.0 - 2.0 * late)
		turn(sk, "ear_1" + String(side[0]), Vector3.BACK, float(side[1]) * (-1.0 + 2.0 * late))


## Both arms high and waving, up on his toes with it.
static func _wave_pose(sk: Skeleton3D, u: float) -> void:
	var swing := sin(u * TAU)
	var bounce := 0.5 - 0.5 * cos(u * TAU * 2.0)
	_idle_pose(sk, u)
	turn(sk, "chest", Vector3.RIGHT, -7.0)
	turn(sk, "chest", Vector3.BACK, 5.0 * swing)
	turn(sk, "head", Vector3.BACK, -6.0 * swing)
	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		turn(sk, "upper_arm" + String(side[0]), Vector3.BACK, float(side[1]) * 80.0 + 14.0 * swing)
		turn(sk, "forearm" + String(side[0]), Vector3.BACK, float(side[1]) * 34.0 + 26.0 * sin((u - 0.1) * TAU))
		turn(sk, "ear_1" + String(side[0]), Vector3.BACK, float(side[1]) * 9.0 * bounce)
	_swell(sk, "spine", Vector3(1.0 - 0.02 * bounce, 1.0 + 0.035 * bounce, 1.0 - 0.02 * bounce))


## One moment of dangling from a line: the left arm straight up, everything else swinging under it.
static func _hang_pose(sk: Skeleton3D, u: float) -> void:
	var swing := sin(u * TAU)
	_idle_pose(sk, 0.0)
	turn(sk, "head", Vector3.BACK, -7.0)
	turn(sk, "upper_arm.L", Vector3.BACK, 84.0)
	turn(sk, "forearm.L", Vector3.BACK, 40.0)
	turn(sk, "upper_arm.R", Vector3.BACK, -40.0 + 18.0 * swing)
	turn(sk, "forearm.R", Vector3.BACK, 24.0 * sin((u - 0.1) * TAU))
	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		turn(sk, "thigh" + String(side[0]), Vector3.RIGHT, float(side[1]) * 24.0 * swing)
		turn(sk, "shin" + String(side[0]), Vector3.RIGHT, 18.0)
		turn(sk, "ear_1" + String(side[0]), Vector3.BACK, float(side[1]) * 6.0 * swing)


## One moment of his dance, `u` through its DANCE_BEATS beats. A beat is where he is lowest: he drops onto it.
static func _dance_pose(sk: Skeleton3D, u: float) -> void:
	const LEGS := 1.3
	var t := u * DANCE_BEATS
	var beat := int(t)
	var into := t - beat                                       # 0 on the beat, 1 on the next
	var stood := {}
	for side: String in [".L", ".R"]:
		stood[side] = _at(sk, sk.find_bone("foot" + side)).origin
		_swell(sk, "thigh" + side, Vector3(1.0, LEGS, 1.0))
		_swell(sk, "shin" + side, Vector3(1.0, LEGS, 1.0))
	# how much of each part is on just now; each runs into the next, and the last into the first
	var twist := smoothstep(3.7, 4.2, t) * (1.0 - smoothstep(5.6, 6.0, t))
	var leap := smoothstep(5.6, 6.0, t) * (1.0 - smoothstep(7.5, 8.0, t))
	var steps := 1.0 - twist - leap

	var up := sin(into * PI)                                   # 0 on the beat, 1 between
	var sway := cos(t * PI) * (1.0 - 0.35 * pow(absf(sin(t * PI)), 3.0))   # 1 over his left foot, -1 over his right
	var turning := sin(t * TAU)                                # the twist goes both ways in a beat
	var air := sin(clampf(t - 6.0, 0.0, 1.0) * PI)             # off the floor, beat 6 to 7
	var crouch := maxf(sin(clampf((t - 5.5) / 0.6, 0.0, 1.0) * PI), sin(clampf((t - 6.9) / 0.6, 0.0, 1.0) * PI))
	var spin := 360.0 * smoothstep(5.95, 7.0, t)
	var tada := smoothstep(6.7, 7.1, t) * (1.0 - smoothstep(7.5, 8.0, t))

	var hips := sk.find_bone("hips")
	var at := sk.get_bone_pose_position(hips)
	at.x += 0.26 * sway * steps
	at.y += 0.12 - 0.12 * (1.0 - up) * (1.0 - leap) - 0.24 * crouch * leap + 0.85 * air
	sk.set_bone_pose_position(hips, at)
	turn(sk, "hips", Vector3.BACK, -7.0 * sway * steps)
	turn(sk, "hips", Vector3.UP, 12.0 * sway * steps + 26.0 * turning * twist)

	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		var s: String = side[0]
		var way: float = side[1]
		var rest: Vector3 = stood[s]
		# the foot he isn't on comes off the floor and taps in beside the other
		var free := clampf(-way * sway, 0.0, 1.0)
		var ankle := Vector3(rest.x * 1.55, rest.y + (LEGS - 1.0) * 0.2 - SOLE, 0.0)
		ankle.x -= way * 0.3 * free * steps
		ankle.y += (0.20 * free * up + 0.85 * air * leap) * (steps + leap) + 0.10 * air
		ankle.z += rest.z + 0.16 * free * steps + way * 0.20 * turning * twist
		ankle.y += 0.05 * absf(turning) * twist
		var tip := deg_to_rad(26.0 * free * steps + 16.0 * twist + 38.0 * air)
		ankle.y += 0.31 * sin(tip) + SOLE * cos(tip)               # up on his toes, not through the floor
		_plant(sk, s, ankle, tip, 10.0 + 18.0 * way * turning * twist)

		# arms: up and over from side to side; then elbows out against the twist; then flung high as he lands
		var high := 118.0 + 26.0 * way * sway + 10.0 * up
		var lift := high * steps + 62.0 * twist + (150.0 * tada + 48.0 * (1.0 - tada)) * leap
		turn(sk, "upper_arm" + s, Vector3.BACK, way * (lift - 14.0))
		turn(sk, "upper_arm" + s, Vector3.RIGHT, -14.0 * steps + 34.0 * way * turning * twist)
		turn(sk, "forearm" + s, Vector3.BACK, way * (26.0 * up * steps + 12.0 * tada))
		turn(sk, "forearm" + s, Vector3.RIGHT, -70.0 * twist)
		var flap := cos((t - 0.16) * TAU)
		turn(sk, "ear_1" + s, Vector3.BACK, way * (16.0 * flap + 26.0 * air) - 10.0 * sway * steps)
		turn(sk, "ear_2" + s, Vector3.BACK, way * (13.0 * cos((t - 0.26) * TAU) + 20.0 * air))

	turn(sk, "spine", Vector3.BACK, 11.0 * sway * steps)       # his body answers his hips
	turn(sk, "chest", Vector3.UP, -10.0 * sway * steps - 44.0 * turning * twist)
	turn(sk, "chest", Vector3.RIGHT, 5.0 * (1.0 - up) - 9.0 * tada)
	turn(sk, "head", Vector3.BACK, -9.0 * sway * steps)
	turn(sk, "head", Vector3.UP, 16.0 * turning * twist)
	turn(sk, "head", Vector3.RIGHT, 6.0 * (1.0 - up) - 8.0 * tada)
	var give := 0.05 * (up - 0.5) * (1.0 - leap) + 0.07 * air - 0.07 * crouch * leap
	_swell(sk, "spine", Vector3(1.0 - give * 0.6, 1.0 + give, 1.0 - give * 0.6))
	turn(sk, "hips", Vector3.UP, spin)                         # last, so his feet go round with him


## One moment of a step, `u` through the loop.
static func _step_pose(sk: Skeleton3D, u: float, g: Dictionary, sneaking: bool) -> void:
	var ankle := {}
	for side: String in [".L", ".R"]:
		ankle[side] = _at(sk, sk.find_bone("foot" + side)).origin
	var stride := cos(u * TAU)                                  # 1 with his left leg ahead, -1 with his right
	var rise := -cos((u - float(g["low"])) * 2.0 * TAU)         # 1 at the top of each step
	var over := sin((u + 0.5 - float(g["down"]) * 0.5 + 0.25) * TAU)   # 1 over his left foot, -1 over his right
	var hips := sk.find_bone("hips")
	var at := sk.get_bone_pose_position(hips)
	at.y += float(g["hips"]) + float(g["bob"]) * rise + _sail(u, g)
	at.x += 0.03 * over
	sk.set_bone_pose_position(hips, at)
	turn(sk, "hips", Vector3.UP, -float(g["yaw"]) * stride)
	turn(sk, "hips", Vector3.BACK, -float(g["roll"]) * 0.5 * over)
	turn(sk, "hips", Vector3.RIGHT, float(g["lean"]) * 0.35)

	for side: String in [".L", ".R"]:
		_swell(sk, "thigh" + side, Vector3(1.0, float(g["legs"]), 1.0))
		_swell(sk, "shin" + side, Vector3(1.0, float(g["legs"]), 1.0))
		_leg(sk, side, fposmod(u + (0.0 if side == ".L" else 0.5), 1.0), g, ankle[side])

	# His body goes against his legs, tips over the foot he is on, and gives a little as he lands.
	turn(sk, "spine", Vector3.RIGHT, float(g["lean"]) * 0.4 + 2.0 * rise)
	turn(sk, "chest", Vector3.RIGHT, float(g["lean"]) * 0.25)
	turn(sk, "spine", Vector3.UP, float(g["yaw"]) * 1.1 * stride)
	turn(sk, "chest", Vector3.UP, float(g["yaw"]) * 0.7 * stride)
	turn(sk, "spine", Vector3.BACK, -float(g["roll"]) * 0.5 * over)
	var give := float(g["squash"]) * rise
	_swell(sk, "spine", Vector3(1.0 - give * 0.6, 1.0 + give, 1.0 - give * 0.6))

	# Head: level and looking ahead, a beat behind his body.
	var late := -cos((u - float(g["low"]) - 0.09) * 2.0 * TAU)
	turn(sk, "head", Vector3.RIGHT, -float(g["lean"]) * 0.85 - float(g["nod"]) * late + float(g.get("droop", 0.0)))
	turn(sk, "head", Vector3.UP, -float(g["yaw"]) * 0.7 * cos((u - 0.05) * TAU))
	turn(sk, "head", Vector3.BACK, float(g["roll"]) * 0.45 * over)
	var flap := cos((u - float(g["low"]) - 0.13) * 2.0 * TAU)
	var flap_tip := cos((u - float(g["low"]) - 0.21) * 2.0 * TAU)

	for side: Array in [[".L", 1.0], [".R", -1.0]]:
		var s: String = side[0]
		var way: float = side[1]
		var swing := way * cos((u - 0.04) * TAU)                 # 1 with this arm furthest back
		var lag := way * cos((u - 0.11) * TAU)
		turn(sk, "upper_arm" + s, Vector3.BACK, way * (float(g["out"]) - 14.0))
		turn(sk, "upper_arm" + s, Vector3.RIGHT, float(g["arm"]) * swing - float(g["reach"]) + float(g["arm"]) * 0.12)
		turn(sk, "forearm" + s, Vector3.RIGHT, -float(g["elbow"]) * (0.8 - 0.35 * lag))
		if sneaking:
			turn(sk, "hand" + s, Vector3.RIGHT, 38.0)              # paws dangling
			turn(sk, "forearm" + s, Vector3.UP, -way * 16.0)
		turn(sk, "ear_1" + s, Vector3.BACK, way * float(g["ears"]) * flap)
		turn(sk, "ear_2" + s, Vector3.BACK, way * float(g["ears"]) * 0.8 * flap_tip)
		turn(sk, "ear_1" + s, Vector3.UP, way * maxf(float(g["lean"]), 0.0) * 0.9)   # blown back


## How high he sails at this moment: 0 with a foot down, and up and over in between.
static func _sail(u: float, g: Dictionary) -> float:
	var s := (fposmod(u, 0.5) - float(g["down"])) / maxf(0.5 - float(g["down"]), 0.01)
	return 4.0 * s * (1.0 - s) * float(g.get("leap", 0.0)) if s > 0.0 else 0.0


## One leg: where its foot is `u` after it landed, and the knee bent to put it there.
static func _leg(sk: Skeleton3D, side: String, u: float, g: Dictionary, stood: Vector3) -> void:
	var down: float = g["down"]
	var ahead: float = g["ahead"]
	var behind: float = g["behind"]
	var z := 0.0
	var up := 0.0
	var tilt := 0.0   # degrees, toes down
	if u < down:
		var s := u / down
		z = lerpf(ahead, -behind, s)
		tilt = -float(g["toe_up"]) * (1.0 - smoothstep(0.0, 0.28, s)) + float(g["kick"]) * 0.75 * smoothstep(0.5, 1.0, s)
	else:
		var s := (u - down) / (1.0 - down)
		# it trails back a little as it leaves, then whips through and reaches past where it will land
		z = lerpf(-behind, ahead, smoothstep(0.06, 0.92, s)) - 0.05 * sin(minf(s / 0.3, 1.0) * PI) + 0.05 * sin(clampf((s - 0.6) / 0.4, 0.0, 1.0) * PI)
		up = float(g["lift"]) * pow(sin(pow(s, 0.8) * PI), 1.2)
		tilt = lerpf(float(g["kick"]) * 0.75, float(g["kick"]), smoothstep(0.0, 0.25, s))
		tilt = lerpf(tilt, -float(g["toe_up"]), smoothstep(0.3, 0.95, s))
		up += _sail(u, g) * 1.35   # in the air his legs fold up and fling apart
	# The foot rolls over its heel or its toes, whichever is lower: that lifts the ankle.
	var grade: float = g.get("grade", 0.0)   # his foot lies along the hill, and goes up it
	var a := deg_to_rad(tilt) - atan(grade)
	var toe := Vector2(0.31, -SOLE)    # from the ankle: forward, up
	var heel := Vector2(-0.12, -SOLE)
	var pivot := toe if tilt > 0.0 else heel
	var turned := Vector2(pivot.x * cos(a) + pivot.y * sin(a), -pivot.x * sin(a) + pivot.y * cos(a))
	var ankle := Vector3(stood.x * float(g["apart"]), stood.y + (float(g["legs"]) - 1.0) * 0.2 - SOLE + up - turned.y + (z + pivot.x) * grade, z + pivot.x - turned.x)

	_plant(sk, side, ankle, a, 7.0)


## Bends a leg to put its ankle at `ankle`, the foot tipped `a` radians (toes down) and turned out `out` degrees.
static func _plant(sk: Skeleton3D, side: String, ankle: Vector3, a: float, out: float) -> void:
	var thigh := sk.find_bone("thigh" + side)
	var shin := sk.find_bone("shin" + side)
	var foot := sk.find_bone("foot" + side)
	var flat := sk.get_bone_global_rest(foot).basis.get_rotation_quaternion()
	var aim := ankle
	for again in 4:   # his bones carry scales, so turning one also stretches it a little: look where the foot got to, and correct
		var hip := _at(sk, thigh).origin
		var knee := _at(sk, shin).origin
		var end := _at(sk, foot).origin
		var l1 := hip.distance_to(knee)
		var l2 := knee.distance_to(end)
		var to := aim - hip
		var far := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
		to = to.normalized() * far
		var bend := acos(clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0))
		_swing(sk, thigh, knee - hip, to.normalized().rotated(Vector3.LEFT, bend) * l1)   # knees go forward
		knee = _at(sk, shin).origin
		end = _at(sk, foot).origin
		_swing(sk, shin, end - knee, hip + to - knee)
		aim += (ankle - _at(sk, foot).origin) * 0.8
	var parent := _at(sk, sk.get_bone_parent(foot)).basis.get_rotation_quaternion()
	var toes_out := Quaternion(Vector3.UP, deg_to_rad(out if side == ".L" else -out))
	sk.set_bone_pose_rotation(foot, parent.inverse() * toes_out * Quaternion(Vector3.RIGHT, a) * flat)


## Turns a bone so that what pointed along `from` points along `to` (both in the skeleton's axes).
static func _swing(sk: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	_turn_by(sk, bone, Quaternion(from.normalized(), to.normalized()))


## Where a bone is now, in the skeleton's axes. Out of the tree, Skeleton3D.get_bone_global_pose goes on giving the old pose.
static func _at(sk: Skeleton3D, bone: int) -> Transform3D:
	var at := sk.get_bone_pose(bone)
	var parent := sk.get_bone_parent(bone)
	while parent >= 0:
		at = sk.get_bone_pose(parent) * at
		parent = sk.get_bone_parent(parent)
	return at


static func _swell(sk: Skeleton3D, bone_name: String, by: Vector3) -> void:
	var b := sk.find_bone(bone_name)
	sk.set_bone_pose_scale(b, sk.get_bone_pose_scale(b) * by)


## Turns a bone about one of the skeleton's own axes, whatever its parents did.
static func turn(sk: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := sk.find_bone(bone_name)
	if bone >= 0 and not is_zero_approx(degrees):
		_turn_by(sk, bone, Quaternion(axis, deg_to_rad(degrees)))


static func _turn_by(sk: Skeleton3D, bone: int, by: Quaternion) -> void:
	var parent := sk.get_bone_parent(bone)
	var up := _at(sk, parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(bone, (up.inverse() * by * up) * sk.get_bone_pose_rotation(bone))
