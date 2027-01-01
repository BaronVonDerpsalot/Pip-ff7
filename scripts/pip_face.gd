class_name PipFace
extends SkeletonModifier3D
## Pip's face, on top of whatever clip he is playing (THE-297, docs/recipes/pip-loops.md): moods that ease in and out, eyes
## that wander, a mouth that moves while he speaks, and blinks. His rig has the bones for it but no clip uses them.
## `wake` gives a Pip in a 3D scene this and PipLoops' loops, and he then looks after himself: he grins as he runs, is
## pleased with himself after a fart, fidgets when left standing, and speaks his own lines in the dialogue box.
## PipLive3D adds one too, and sets `own_blink` false because it blinks him itself.

## What each mood does to his face. Lids: 0 open, 1 shut, below 0 wider than open. `corner`: the corners of his mouth, out,
## forward and up, in model units. `lip`: the middle of his lips, up. `brow` up, `brow_turn` in degrees, below 0 worried and
## above 0 cross. `jaw`, `nod` and `tilt` in degrees. `smirk` and `quirk` lift one corner and one brow only. Small moves: a
## hard-pulled face ages him (docs/recipes/pip-rig.md).
const MOODS := {
	&"neutral": {},
	&"happy": {"jaw": 9.0, "corner": Vector3(0.035, 0.0, 0.045), "lid_up": 0.08, "lid_low": 0.42, "brow": 0.05, "tilt": -4.0},
	&"worried": {"jaw": 3.0, "corner": Vector3(0.02, 0.0, -0.05), "lip": 0.04, "brow": 0.05, "brow_turn": -18.0, "nod": 5.0},
	&"surprised": {"jaw": 15.0, "corner": Vector3(-0.05, 0.0, -0.01), "brow": 0.09, "lid_up": -0.12, "lid_low": -0.1, "nod": -5.0},
	&"sad": {"corner": Vector3(0.015, 0.0, -0.06), "lip": 0.045, "brow": 0.03, "brow_turn": -24.0, "lid_up": 0.3, "nod": 9.0, "tilt": 3.0},
	&"angry": {"corner": Vector3(-0.01, 0.0, -0.05), "lip": 0.035, "brow": -0.015, "brow_turn": 38.0, "lid_up": 0.3, "lid_low": 0.25, "nod": 7.0},
	&"strain": {"corner": Vector3(0.01, 0.0, -0.05), "lip": 0.05, "brow": -0.03, "brow_turn": 40.0, "lid_up": 0.45, "lid_low": 0.4, "nod": 8.0},
	&"yawn": {"jaw": 17.0, "corner": Vector3(-0.045, 0.0, -0.01), "brow": 0.08, "lid_up": 0.92, "lid_low": 0.5},
	&"puffed": {"jaw": 8.0, "corner": Vector3(0.035, 0.0, 0.035), "lid_low": 0.25, "brow": 0.05},
	&"blow": {"jaw": 5.0, "corner": Vector3(-0.085, 0.03, 0.0), "brow": 0.03},
	&"cheeky": {"jaw": 2.0, "corner": Vector3(0.03, 0.0, 0.025), "smirk": 0.045, "quirk": 0.075, "lid_up": 0.24, "lid_low": 0.35, "tilt": 7.0},
	&"wry": {"corner": Vector3(0.024, 0.0, 0.028), "lid_up": 0.14, "lid_low": 0.28, "brow": 0.02},   # a slight smile, eyes to the front
	&"aside": {"quirk": 0.13, "lid_up": 0.12, "tilt": 13.0},   # to the player: a dead straight face, and one eyebrow
}
## How fast a mood comes over him (the share of the way a second, roughly).
const EASE := 11.0
## Degrees his jaw drops at the widest of a syllable, and seconds a syllable lasts.
const TALK_JAW := 11.0
const SYLLABLE := Vector2(0.07, 0.15)
## How far his eyes wander, in degrees, and how long they stay.
const DART := Vector2(11.0, 5.0)
const DART_EVERY := Vector2(0.9, 3.4)
## Seconds he stands before he fidgets, and between fidgets.
const FIDGET_EVERY := Vector2(5.0, 11.0)
const FIDGETS: Array[StringName] = [&"look", &"scratch", &"stretch", &"look", &"tap"]

var mood := &"neutral"
var talking := false
## Where his eyes point, in degrees: to his left, and up. Wanders by itself while `wander` is on.
var gaze := Vector2.ZERO
var wander := true
var own_blink := true
## Degrees each eye turns in towards his nose (he crosses them holding one in, in Tad's garage).
var crossed := 0.0
## 0 leaves his face to the clip (the fart pulls its own) or to sleep.
var strength := 1.0
## Whether he scratches, stretches and looks round him when left standing. Off where something else moves his body.
var fidgets := true
## Whether his face follows his own lines in the dialogue box.
var follows_talk := true

var _now := {"jaw": 0.0, "corner": Vector3.ZERO, "lip": 0.0, "brow": 0.0, "brow_turn": 0.0, "lid_up": 0.0, "lid_low": 0.0,
		"nod": 0.0, "tilt": 0.0, "smirk": 0.0, "quirk": 0.0}
var _shown := 1.0
var _open := 0.0
var _open_to := 0.0
var _syllable := 0.0
var _eyes := Vector2.ZERO
var _dart_in := 1.0
var _blink_in := 2.0
var _blink_t := -1.0
var _flash := &""
var _flash_t := 0.0
var _lids := {}

var _anim: AnimationPlayer
var _pose: PipTalkPose
var _fidget_in := 6.0
var _last_fidget := &""
var _last_clip := ""

## What Pip is saying outside the dialogue box (bubbles over his head): how it feels, and until when (ticks, ms).
static var _aloud_mood := &"neutral"
static var _aloud_until := 0
static var _aloud_wave := false
static var _still_until := 0


## Pip says something out loud for `seconds`: every Pip on show moves his mouth, and waves if it's a hello.
static func say_aloud(seconds: float, how := &"neutral", wave := false) -> void:
	_aloud_wave = wave
	_aloud_mood = how if MOODS.has(how) else &"neutral"
	_aloud_until = Time.get_ticks_msec() + int(seconds * 1000.0)


## Gives a Pip standing in a 3D scene his loops and his face. `model` is an instance of pip_live.glb.
static func wake(model: Node3D) -> PipFace:
	var anim := model.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if anim == null or skeletons.is_empty():
		return null
	PipLoops.learn(anim)
	PipHat.dress(model)
	var face := PipFace.new()
	face._anim = anim
	face._pose = PipTalkPose.new()
	skeletons[0].add_child(face._pose)
	skeletons[0].add_child(face)
	return face


## No fidgeting for a moment: a cutscene calls this every frame it runs.
static func keep_still() -> void:
	_still_until = Time.get_ticks_msec() + 500


## The face `wake` gave this Pip, or null.
static func of(model: Node) -> PipFace:
	var found := model.find_children("*", "PipFace", true, false) if model != null else []
	return found[0] as PipFace if not found.is_empty() else null


## A big yawn and a stretch, while he stands: first thing in the morning.
func yawn() -> void:
	_pose.play(&"stretch")
	_fidget_in = FIDGET_EVERY.y
	flash(&"yawn", 1.9)


## A look that passes over his face for a moment, whatever his mood.
func flash(how: StringName, seconds: float) -> void:
	_flash = how
	_flash_t = seconds


func _ready() -> void:
	_lids = PipLoops.lids()
	_blink_in = randf_range(1.0, 4.0)


func _process(delta: float) -> void:
	var want := mood
	var speaks := talking
	var others := false
	if follows_talk:
		if Time.get_ticks_msec() < _aloud_until:
			speaks = true
			want = _aloud_mood
		var line := DialogueBox.on_show
		if not line.is_empty():
			var his: bool = line["speaker"] == "Pip"
			others = not his
			speaks = his and line["talking"]
			if his and MOODS.has(StringName(line["expression"])):
				want = StringName(line["expression"])
	if _anim != null:
		want = _live(delta, want, speaks, others)
	if _flash_t > 0.0:
		_flash_t -= delta
		want = _flash
	_ease_to(MOODS.get(want, {}), 1.0 - exp(-EASE * delta))
	_shown = move_toward(_shown, strength, delta * 8.0)
	_mouth(delta, speaks)
	_look_about(delta)
	_blink(delta)


## For a Pip who looks after himself: what his body is doing decides his face when nothing else has.
func _live(delta: float, want: StringName, speaks: bool, others: bool) -> StringName:
	var clip := _anim.current_animation
	strength = 0.0 if clip == "pip_fart" else 1.0
	if _last_clip == "pip_fart" and clip != "pip_fart":
		flash(&"cheeky", 1.8)
	_last_clip = clip
	var standing := clip == "pip_idle"
	_pose.talk = move_toward(_pose.talk, 0.5 if speaks and standing else 0.0, delta * 3.0)
	if _aloud_wave and speaks and fidgets:
		_pose.play(&"wave")
	_aloud_wave = false
	if _pose.bit == &"wave":
		_pose.talk = 0.0
	elif standing and fidgets and not speaks and not others and Time.get_ticks_msec() > _still_until:
		_fidget_in -= delta
		if _fidget_in <= 0.0:
			_fidget_in = randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
			var pick := _last_fidget
			while pick == _last_fidget:
				pick = FIDGETS.pick_random()
			_last_fidget = pick
			_pose.play(pick)
	else:
		_fidget_in = randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
		_pose.bit = &""
	_pose.step(delta, false)
	if want == &"neutral" and not speaks and clip.ends_with("_run"):
		return &"puffed"
	return want


func _ease_to(face: Dictionary, k: float) -> void:
	for part: String in _now:
		var to: Variant = face.get(part, Vector3.ZERO if part == "corner" else 0.0)
		_now[part] = lerp(_now[part], to, k)


func _mouth(delta: float, speaks: bool) -> void:
	if speaks:
		_syllable -= delta
		if _syllable <= 0.0:
			_syllable = randf_range(SYLLABLE.x, SYLLABLE.y)
			_open_to = 0.05 if randf() < 0.25 or _open_to > 0.75 else randf_range(0.4, 1.0)
	else:
		_open_to = 0.0
	_open = lerpf(_open, _open_to, 1.0 - exp(-26.0 * delta))


func _look_about(delta: float) -> void:
	if wander:
		_dart_in -= delta
		if _dart_in <= 0.0:
			_dart_in = randf_range(DART_EVERY.x, DART_EVERY.y)
			# mostly straight ahead, or his glances stop meaning anything
			gaze = Vector2.ZERO if randf() < 0.45 else Vector2(randf_range(-DART.x, DART.x), randf_range(-DART.y, DART.y))
			if absf(gaze.x) > 7.0 and randf() < 0.4 and _blink_t < 0.0:
				_blink_in = 0.0   # a big look often comes with a blink
	_eyes = _eyes.lerp(gaze, 1.0 - exp(-24.0 * delta))


func _blink(delta: float) -> void:
	if not own_blink:
		return
	if _blink_t < 0.0:
		_blink_in -= delta
		if _blink_in <= 0.0:
			_blink_t = 0.0
		return
	_blink_t += delta
	if _blink_t >= PipLive3D.BLINK_CLOSE + PipLive3D.BLINK_HOLD + PipLive3D.BLINK_OPEN:
		_blink_t = -1.0
		_blink_in = PipLive3D.BLINK_DOUBLE_GAP if randf() < PipLive3D.BLINK_DOUBLE else randf_range(PipLive3D.BLINK_MIN, PipLive3D.BLINK_MAX)


## How shut the blink has his eyes, 0 to 1.
func _shut() -> float:
	if _blink_t < 0.0:
		return 0.0
	if _blink_t < PipLive3D.BLINK_CLOSE:
		return smoothstep(0.0, 1.0, _blink_t / PipLive3D.BLINK_CLOSE)
	return 1.0 - smoothstep(0.0, 1.0, (_blink_t - PipLive3D.BLINK_CLOSE - PipLive3D.BLINK_HOLD) / PipLive3D.BLINK_OPEN)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _shown <= 0.0:
		return
	var k := _shown
	_turn(sk, "head", Vector3.RIGHT, k * (float(_now["nod"]) - 1.5 * _open))
	_turn(sk, "head", Vector3.BACK, k * float(_now["tilt"]))
	var shut := _shut()
	for lid: String in _lids:
		var i := sk.find_bone(lid)
		var amount := float(_now["lid_up"] if lid.begins_with("lid_upper") else _now["lid_low"])
		amount = k * lerpf(amount, 1.0, shut)
		if is_zero_approx(amount):
			continue
		var open := sk.get_bone_pose_rotation(i)
		var turn := (open.inverse() * (_lids[lid] as Quaternion)).normalized()
		if turn.w < 0.0:
			turn = -turn
		if turn.get_angle() > 0.01:
			sk.set_bone_pose_rotation(i, open * Quaternion(turn.get_axis().normalized(), turn.get_angle() * amount))
	_turn(sk, "jaw", Vector3.RIGHT, k * (float(_now["jaw"]) * (1.0 - 0.5 * _open) + TALK_JAW * _open))
	var lip := float(_now["lip"]) * k
	_move(sk, "upper_lip", Vector3(0.0, lip, 0.0))
	_move(sk, "lower_lip", Vector3(0.0, lip * 0.6, 0.0))
	var c: Vector3 = _now["corner"]
	for side: Array in [["L", 1.0], ["R", -1.0]]:
		var way: float = side[1]
		var one := maxf(way, 0.0)
		_move(sk, "mouth_corner." + String(side[0]), k * Vector3((c.x - 0.03 * _open) * way, c.z + one * float(_now["smirk"]), c.y))
		_move(sk, "brow." + String(side[0]), k * Vector3(0.0, float(_now["brow"]) + one * float(_now["quirk"]) + 0.015 * _open, maxf(float(_now["brow_turn"]), 0.0) * 0.0025))
		_turn(sk, "brow." + String(side[0]), Vector3.BACK, k * -float(_now["brow_turn"]) * -way)
		_turn(sk, "eye." + String(side[0]), Vector3.UP, k * (_eyes.x - crossed * way))
		_turn(sk, "eye." + String(side[0]), Vector3.RIGHT, k * -_eyes.y)


## Moves a bone along his head's own axes (his left, up, forward), so it comes out the same whichever way he leans.
func _move(sk: Skeleton3D, bone_name: String, by: Vector3) -> void:
	if by.is_zero_approx():
		return
	var i := sk.find_bone(bone_name)
	var parent := sk.get_bone_parent(i)
	sk.set_bone_pose_position(i, sk.get_bone_pose_position(i) + sk.get_bone_global_rest(parent).basis.inverse() * by)


## Turns a bone about his head's own axes (about the skeleton's for the head itself).
func _turn(sk: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	if is_zero_approx(degrees):
		return
	var i := sk.find_bone(bone_name)
	var rest := sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(i, (rest.inverse() * Quaternion(axis, deg_to_rad(degrees)) * rest) * sk.get_bone_pose_rotation(i))
