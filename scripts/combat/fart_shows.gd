class_name FartShows
extends RefCounted
## Every fart as a quick scene from a film, on a road (docs/recipes/road-fights.md, "Farts as a show"): black bars, cuts, a hold
## with the timed tap (FartRing), the cloud, and a last shot of whoever it was for. TurnFight calls `play`, does the fart's
## damage and statuses in that last shot, and then `curtain`. A new one is a function here, a line in `play` and one in SHORT.
## The whole of it plays the first time in each fight; after that it is the short one, cut in at the punchline (`_short`).
##
## Everybody still moves about the flat resting screen (BattleStage), so where Pip goes is in its pixels; where the camera goes
## is in the world, mostly by `BattleStage.by`: metres towards the other one, out to the near side, and up.

const NEON: Array[Color] = [Color(1.0, 0.2, 0.75), Color(0.2, 1.0, 0.4), Color(0.25, 0.6, 1.0), Color(1.0, 0.85, 0.1), Color(0.6, 1.0, 0.1)]
const HOT: Array[Color] = [Color(1.0, 0.25, 0.1), Color(1.0, 0.6, 0.1), Color(0.8, 0.1, 0.2)]
const DYES := {
	"toot": [Color(0.45, 0.85, 0.15), Color(0.75, 0.9, 0.2), Color(0.2, 0.65, 0.3)],
	"stink": [Color(0.32, 0.5, 0.06), Color(0.5, 0.62, 0.1), Color(0.2, 0.34, 0.1)],
	"squeak": [Color(1.0, 0.95, 0.35), Color(1.0, 0.8, 0.5), Color(0.95, 1.0, 0.7)],
	"bubble": [Color(0.4, 0.8, 1.0), Color(0.7, 0.95, 1.0), Color(0.5, 0.6, 1.0)],
	"snooze": [Color(0.6, 0.5, 1.0), Color(0.45, 0.45, 0.9), Color(0.85, 0.65, 1.0)],
	"rhythm": [Color(1.0, 0.75, 0.15), Color(1.0, 0.5, 0.15), Color(0.95, 0.9, 0.35)],
	"tide_turner": [Color(0.1, 0.7, 0.8), Color(0.2, 0.9, 0.7), Color(0.15, 0.4, 0.9)],
	"compost": [Color(0.5, 0.36, 0.12), Color(0.35, 0.5, 0.12), Color(0.65, 0.55, 0.2)],
	"feed": [Color(1.0, 0.9, 0.35), Color(0.8, 0.95, 0.3), Color(1.0, 0.7, 0.25)],
}
## How big a cloud is by how the tap went, beside the show's own size, and how long it pours.
const GRADE_SIZE := {"perfect": 1.5, "good": 1.0, "miss": 0.4}
const GRADE_JET := {"perfect": 1.35, "good": 1.0, "miss": 0.4}
## Toot's jump: how far to the side of the foe he hangs, in pixels, and how high, in metres.
const TOOT_OFF := 150.0
const TOOT_UP := 0.55
const HOME := TurnFight.PIP_AT
## The short ones, where they start: `at` metres from the foe (and `out` to the near side), how he holds himself, his face, the
## camera (metres towards home, out, up, and how high it looks), and then the cloud: size, seconds, how high his bottom is, pitch, `nearer`.
const SHORT := {
	"toot": {"hold": &"hang", "mood": &"puffed", "cloud": [0.72, 0.5, 0.28, 1.0, 0.7], "flat": -0.48},
	"stink": {"at": 0.75, "out": 0.25, "hold": &"cock", "mood": &"cheeky", "cam": [1.7, 0.45, 0.72, 0.62], "cloud": [0.62, 0.8, 0.42, 0.62, -0.7], "flat": -0.3},
	"squeak": {"at": 0.7, "out": 0.2, "hold": &"clench", "mood": &"worried", "cam": [1.1, 0.2, 0.85, 0.79], "cloud": [0.3, 0.3, 0.42, 2.1, -0.5], "flat": -0.5},
	"bubble": {"hold": &"strain", "mood": &"angry", "cloud": [0.6, 0.5, 0.42, 0.85, 0.7], "flat": 0.0},
	"snooze": {"at": 1.0, "out": 0.1, "hold": &"cradle", "mood": &"happy", "cam": [-0.2, 3.0, 0.5, 0.5], "cloud": [0.7, 0.8, 0.42, 0.78, 0.7], "flat": 0.0},
	"rhythm": {"at": 1.5, "out": 0.15, "hold": &"tuba", "mood": &"puffed", "cam": [1.6, 1.2, 0.3, 0.55], "cloud": [0.95, 0.6, 0.42, 0.55, 0.7], "flat": -0.55},
	"tide_turner": {"at": 1.9, "out": 0.2, "hold": &"handstand", "mood": &"puffed", "cam": [1.5, 1.3, 0.2, 0.6], "cloud": [1.1, 0.7, 0.85, 0.7, 0.7], "flat": -0.4},
	"compost": {"at": 2.1, "out": 0.45, "hold": &"read_cocked", "mood": &"cheeky", "cam": [], "cloud": [1.1, 0.9, 0.2, 0.5, 0.7], "flat": -0.3},
}
## The hold is in slow motion and the fart comes out of it faster than life: how fast the world goes in each, and for how long the second.
const HOLD := 0.18
const BLOW := {"perfect": 1.9, "good": 1.6}
const BLOW_TIME := 0.26
const BEAT := 0.42           ## Oompah's, in seconds
const BAR := 118.0           ## the black bars, in pixels

var on := false              ## a show is playing
var seen := {}               ## the farts whose whole show has played in this fight
var brief := false           ## this one is the short one
var hers := false            ## and it has Firefly in it. In any other shot she is out of the way (TurnFight._process)
var _f: TurnFight
var _stage: BattleStage
var _pose: PipFightPose
var _bars: Array[ColorRect] = []
var _barring: Tween
var _breath: Tween           ## what `_hold_breath` has going
var _going: Tween            ## Pip on his way home


func _init(fight: TurnFight, stage: BattleStage) -> void:
	_f = fight
	_stage = stage
	_pose = fight._pip_live.fight_pose()
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(2400, BAR + 200)
		bar.position = Vector2(-240, -bar.size.y if i == 0 else 1080.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fight._ui.add_child(bar)
		fight._ui.move_child(bar, i)   # under the numbers and the banner
		_bars.append(bar)


## The whole of fart `id` up to its last shot. `t` is who it is for (null when it is for nobody), `all` everybody it reaches.
## Gives back how well it was timed.
func play(id: String, t: BattleFoe, all: Array[BattleFoe], power: bool) -> String:
	if int(GameSettings.value("fart_tap")) != 2 and Combat.first_time("tap"):
		_f._end_announce()
		await _f._card(BattleData.status("tap"))
	lights()
	if brief:
		return await _short(id, t, all, power)
	seen[id] = true
	match id:
		"stink":
			return await _stink(t, power)
		"squeak":
			return await _squeak(t, power)
		"bubble":
			return await _bubble(power)
		"snooze":
			return await _snooze(t, power)
		"rhythm":
			return await _oompah(t, power)
		"tide_turner":
			return await _tide(all, power)
		"compost":
			return await _compost(all, power)
	return await _toot(t if t != null else all[0], power)


# --- The bars, the windows and the cuts ----------------------------------------------------------------------------------

## The bars come in, the windows go, and Firefly gets out of the shot unless it is hers.
func lights(for_her := false) -> void:
	on = true
	hers = for_her
	if _stage.on_film():
		_bar_to(1.0, 0.22)


## Back to the fight. Waits for Pip to be home and for anybody still bursting.
func curtain() -> void:
	if not on:
		return
	while _f._bursting > 0:
		await _f._pause(0.05)
	_stage.home(0.3 if brief else 0.5)
	_bar_to(0.0, 0.2 if brief else 0.35)
	brief = false
	hers = false
	if _going != null and _going.is_running():
		await _going.finished
	_at_home()
	on = false


func _bar_to(k: float, seconds: float) -> void:
	if _barring != null:
		_barring.kill()
	_barring = _f.create_tween().set_parallel()
	_barring.tween_property(_bars[0], "position:y", lerpf(-_bars[0].size.y, BAR - _bars[0].size.y, k), seconds).set_trans(Tween.TRANS_SINE)
	_barring.tween_property(_bars[1], "position:y", lerpf(1080.0, 1080.0 - BAR, k), seconds).set_trans(Tween.TRANS_SINE)
	for thing: CanvasItem in [_f._foe_win, _f._party_win, _f._hints]:
		_barring.tween_property(thing, "modulate:a", 1.0 - k, seconds * 0.6)


## A shot of `f` for what happens to it, close and from below, creeping in.
func reaction(f: BattleFoe, seconds := 1.6) -> void:
	var tall := _f._tall(f)
	var look := _stage.on_ground(f.at) + Vector3.UP * tall * 0.55
	var off := 1.0 + tall * 1.25
	_stage.shot(_stage.by(f.at, HOME, off * 0.62, off * 0.85, 0.28), look, 44.0)
	_stage.shot(_stage.by(f.at, HOME, off * 0.5, off * 0.68, 0.34), look, 40.0, seconds)


## All of `them` from Pip's side.
func reaction_all(them: Array[BattleFoe], seconds := 2.0) -> void:
	if them.size() == 1:
		reaction(them[0], seconds)
		return
	var mid := _middle(them)
	var look := _stage.on_ground(mid) + Vector3.UP * 0.45
	_stage.shot(_stage.by(mid, HOME, 1.7, 2.7, 0.45), look, 50.0)
	_stage.shot(_stage.by(mid, HOME, 1.4, 2.2, 0.5), look, 47.0, seconds)


func _middle(them: Array[BattleFoe]) -> Vector2:
	var sum := Vector2.ZERO
	for g in them:
		sum += g.at
	return sum / maxi(them.size(), 1)


# --- What the shows are made of ------------------------------------------------------------------------------------------

func _wait(seconds: float) -> void:
	await _f._pause(seconds)


## The spot on the resting screen `metres` from the foe on Pip's side, and `out` towards the camera.
func _beside(t: BattleFoe, metres: float, out := 0.0) -> Vector2:
	return _stage.px_of(_stage.by(t.at, HOME, metres, out, 0.0))


## The way from one spot to another as Pip's heading has it: over the ground, not over the screen.
func _way(from: Vector2, to: Vector2) -> Vector2:
	var d := _stage.on_ground(to) - _stage.on_ground(from)
	return Vector2(d.x, d.z).normalized()


func _pip() -> Vector2:
	return _f._pip_sprite.position


func _pip_mid(up := 0.55) -> Vector3:
	return _stage.on_ground(_pip()) + Vector3.UP * (up + float(_stage._lifts.get(_f._pip_sprite, 0.0)))


func _go(to: Vector2, seconds: float, gait: String) -> void:
	_f._pip_heading = _way(_pip(), to)
	_f._pip_gait = gait
	var t := _f.create_tween()
	t.tween_property(_f._pip_sprite, "position", to, seconds)
	await t.finished
	_f._pip_gait = "idle"


func _face(mood: StringName, seconds: float) -> void:
	if _f._pip_live.face != null:
		_f._pip_live.face.flash(mood, seconds)


## The ring closes on him, wherever he is seen; back comes how the tap went.
func _tap(up := 0.55) -> String:
	_hold_breath(FartRing.MEETS)
	var grade: String = await _f._timed_tap(func() -> Vector2: return _stage.seen(_pip_mid(up)))
	_breathe_out(grade)
	return grade


## Everything slows right down but the camera, which goes on closing in, and the music sinks away. `_breathe_out` ends it.
func _hold_breath(seconds: float) -> void:
	Feel.slow(HOLD, 6.0, 0.16)
	if _breath != null:
		_breath.kill()
	_breath = _f.create_tween().set_parallel().set_ignore_time_scale()
	_breath.tween_property(_stage, "squeeze", 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_breath.tween_property(_pose, "gather", 1.0, seconds).set_trans(Tween.TRANS_SINE)
	_breath.tween_method(func(_k: float) -> void:
		if is_instance_valid(Music._instance):
			Music._instance.hush(-16.0), 0.0, 1.0, seconds + 0.4)   # it comes back by itself once nobody asks


## And lets go: faster than life for a moment, then as it was. A poor one gets no such thing.
func _breathe_out(grade: String) -> void:
	if grade == "miss":
		Feel.slow(1.0, 0.05)
	else:
		Feel.slow(BLOW[grade], BLOW_TIME)
	if _breath != null:
		_breath.kill()
	_breath = _f.create_tween().set_parallel().set_ignore_time_scale()
	_breath.tween_property(_stage, "squeeze", 0.0, 0.07)
	_breath.tween_property(_pose, "gather", 0.0, 0.05)


func dyes_of(id: String, grade: String, power: bool) -> Array[Color]:
	if power:
		return HOT
	var out: Array[Color] = []
	out.assign(DYES.get(id, DYES["toot"]))
	if grade == "perfect":
		out.append_array(NEON)
	return out


## It comes out of him towards `to`: the cloud, the noise, the pad and the shake. `up` is how high his bottom is, `nearer` how far in front of him the cloud rolls.
func _let_go(id: String, grade: String, power: bool, to: Vector3, size: float, jet: float, up := 0.42, pitch := 1.0, nearer := 0.7) -> void:
	var big := size * float(GRADE_SIZE[grade]) * (1.25 if power else 1.0)
	_stage.blow(_pip_mid(up), to, big, dyes_of(id, grade, power), jet * float(GRADE_JET[grade]), nearer)
	_f._fart_sound(grade, pitch)
	_face(&"worried" if grade == "miss" else &"happy", 1.4)
	if grade == "miss":
		Combat.rumble(0.3, 0.2, 0.2)
		return
	Combat.rumble(0.9, 1.0, 0.7 if grade == "perfect" else 0.4)
	_f._shake_world((16.0 if grade == "perfect" else 7.0) * minf(size * 1.4, 1.3), 0.35)


func _chest(f: BattleFoe) -> Vector3:
	return _stage.on_ground(f.at) + Vector3.UP * _f._tall(f) * 0.5


## Off home, in his own time: nothing waits for it but the curtain.
func _off_home(seconds: float, gait := "run") -> void:
	_going = _f.create_tween()
	_going.tween_callback(func() -> void:
		_f._pip_heading = _way(_pip(), HOME)
		_f._pip_gait = gait)
	_going.tween_property(_f._pip_sprite, "position", HOME, seconds)
	_going.tween_callback(_at_home)


func _at_home() -> void:
	_f._pip_sprite.position = HOME
	_stage.lift(0.0, _f._pip_sprite)
	_stage.tumble(_f._pip_sprite, 0.0)
	_pose.hold = &""
	_f._pip_live.rest = PipLive3D.Rest.STAND
	_f._pip_gait = "idle"
	_f._pip_heading = TurnFight.PIP_FACING


## How flat the foe goes when it lands.
func _flat(grade: String, most: float) -> void:
	if grade == "perfect":
		Feel.hit_stop(0.08)
	_f._flatten = {"perfect": most * 1.25, "good": most, "miss": -0.1}[grade]


# --- The shows -----------------------------------------------------------------------------------------------------------

## Toot: he runs in, spins twice on the way up, stops at the top with his back to them and lets go downwards. It blows him home.
func _toot(t: BattleFoe, power: bool) -> String:
	var over := t.at + Vector2(TOOT_OFF, 6.0)
	var run_to := over + Vector2(230, 20)
	_f._end_announce()   # its name is across the sky, where he is going
	# Low beside him as he comes.
	_stage.shot(_stage.by(HOME, t.at, 1.6, 0.9, 0.2), _stage.on_ground(HOME) + Vector3.UP * 0.6, 50.0)
	_stage.shot(_stage.by(run_to, t.at, 0.9, 1.3, 0.2), _stage.on_ground(run_to) + Vector3.UP * 0.6, 50.0, 0.42)
	await _go(run_to, 0.42, "run")
	# From the foe's feet: up he goes against the sky.
	var top := _stage.on_ground(over) + Vector3.UP * (TOOT_UP + 0.45)
	_stage.shot(_stage.by(t.at, HOME, 1.9, 1.5, 0.12), top - Vector3.UP * 0.25, 54.0)
	_stage.shot(_stage.by(t.at, HOME, 1.6, 1.3, 0.14), top - Vector3.UP * 0.12, 48.0, 1.4)
	var turn_speed := _f._pip_live.turn_speed
	_f._pip_live.turn_speed = 60.0
	var from := _f._pip_heading.angle()
	var to := Vector2(0.92, 0.12).angle() + TAU * 2.0
	var up := _f.create_tween().set_parallel()
	up.tween_property(_f._pip_sprite, "position", over, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	up.tween_method(func(k: float) -> void:
		_stage.lift(k * TOOT_UP, _f._pip_sprite), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	up.tween_method(func(k: float) -> void:
		_f._pip_heading = Vector2.from_angle(lerpf(from, to, k)), 0.0, 1.0, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait(0.3)
	_pose.hold = &"hang"
	_face(&"puffed", 1.6)
	await up.finished
	var grade := await _tap(0.5)
	_pose.hold = &""
	_pose.play(&"let_go")
	_f._pip_live.turn_speed = turn_speed
	# Side on and wide, for the bang.
	_stage.shot(_stage.by(t.at, HOME, 0.9, 3.5, 0.7), _stage.by(t.at, HOME, 0.6, 0.0, 0.75), 46.0)
	_stage.shot(_stage.by(t.at, HOME, 0.5, 2.7, 0.5), _stage.by(t.at, HOME, 0.3, 0.0, 0.6), 42.0, 1.6)
	_let_go("toot", grade, power, _chest(t), 0.72, 0.5, 0.28)
	_blown_home(grade)
	await _wait(0.16)
	_flat(grade, -0.48)
	return grade


## The fart throws him back to his place, the harder the better it was. A poor one only lets him down.
func _blown_home(grade: String) -> void:
	if grade == "miss":
		var down := _f.create_tween()
		down.tween_method(func(k: float) -> void: _stage.lift(TOOT_UP * (1.0 - k * k), _f._pip_sprite), 0.0, 1.0, 0.3)
		down.tween_callback(func() -> void: _pose.play(&"reel"))
		_going = _f.create_tween()
		_going.tween_interval(0.65)
		_going.tween_callback(func() -> void:
			_f._pip_heading = _way(_pip(), HOME)
			_f._pip_gait = "run")
		_going.tween_property(_f._pip_sprite, "position", HOME, 0.4)
		_going.tween_callback(_at_home)
		return
	var high := 1.0 if grade == "perfect" else 0.45
	var secs := 0.62 if grade == "perfect" else 0.5
	_going = _f.create_tween()
	_going.tween_property(_f._pip_sprite, "position", HOME, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_going.parallel().tween_method(func(k: float) -> void:
		_stage.lift(TOOT_UP * (1.0 - k * k) + sin(k * PI) * high * 0.35, _f._pip_sprite)
		if grade == "perfect":   # head over heels
			_stage.tumble(_f._pip_sprite, TAU * k), 0.0, 1.0, secs)
	_going.tween_callback(_at_home)


## Stink cloud: nothing to see here. He strolls up looking at the sky, checks both ways, cocks a leg, and fans it over.
func _stink(t: BattleFoe, power: bool) -> String:
	var tall := _f._tall(t)
	var spot := _beside(t, 0.75 + tall * 0.45, 0.25)
	_f._end_announce()
	# Over the foe's shoulder: here he comes.
	_stage.shot(_stage.by(t.at, HOME, -1.1 - tall * 0.5, 0.75, 0.35 + tall * 0.75), _stage.on_ground(HOME) + Vector3.UP * 0.55, 40.0)
	_stage.shot(_stage.by(t.at, HOME, -0.9 - tall * 0.5, 0.65, 0.35 + tall * 0.7), _stage.on_ground(spot) + Vector3.UP * 0.6, 46.0, 1.1)
	_pose.hold = &"stroll"
	_face(&"blow", 1.2)
	await _go(spot, 1.1, "walk")
	# In front of him, with the foe behind.
	_f._pip_heading = _way(t.at, HOME)
	_stage.shot(_stage.by(spot, HOME, 1.9, 0.5, 0.75), _stage.on_ground(spot) + Vector3.UP * 0.62, 40.0)
	_stage.shot(_stage.by(spot, HOME, 1.45, 0.42, 0.7), _stage.on_ground(spot) + Vector3.UP * 0.62, 38.0, 2.2)
	_pose.play(&"both_ways")
	await _wait(0.75)
	_pose.hold = &"cock"
	_face(&"cheeky", 2.0)
	var grade := await _tap()
	_let_go("stink", grade, power, _chest(t), 0.62, 1.1, 0.42, 0.62, -0.7)
	await _wait(0.55)
	if grade == "miss":
		_pose.hold = &""
		_pose.play(&"reel")
		await _wait(0.3)
	else:   # have some of that
		_pose.hold = &"fan"
		_face(&"happy", 1.2)
		await _wait(0.6)
	reaction(t)
	_pose.hold = &"stroll"
	_off_home(1.0, "walk")
	_flat(grade, -0.3)
	await _wait(0.15)
	return grade


## Squeaker: up behind it on tiptoe, holding it in, eyes watering, and out comes the smallest noise in the world.
func _squeak(t: BattleFoe, power: bool) -> String:
	var tall := _f._tall(t)
	var spot := _beside(t, 0.7 + tall * 0.4, 0.2)
	_f._end_announce()
	var tiptoe_from := _stage.px_of(_stage.by(t.at, HOME, 2.0 + tall * 0.4, 0.3, 0.0))
	_f._pip_sprite.position = tiptoe_from   # the cut hides how he got there
	# At floor level: his feet come in.
	_stage.shot(_stage.by(spot, HOME, 0.2, 2.3, 0.14), _stage.on_ground(spot) + Vector3.UP * 0.55, 46.0)
	await _go(spot, 1.0, "creep")
	_f._pip_heading = _way(t.at, HOME)
	_pose.hold = &"clench"
	_face(&"worried", 2.6)
	await _wait(0.18)
	# Right up to his face.
	_stage.shot(_stage.by(spot, HOME, 1.25, 0.25, 0.85), _stage.on_ground(spot) + Vector3.UP * 0.78, 40.0)
	_stage.shot(_stage.by(spot, HOME, 0.95, 0.16, 0.85), _stage.on_ground(spot) + Vector3.UP * 0.8, 36.0, 1.5)
	await _wait(0.35)
	var grade := await _tap(0.75)
	_let_go("squeak", grade, power, _chest(t), 0.3, 0.3, 0.42, 2.1, -0.5)
	_pose.hold = &""
	_face(&"surprised", 0.6)
	await _wait(0.32)
	# And the foe goes through the roof.
	var look := _stage.on_ground(t.at) + Vector3.UP * (tall * 0.5 + 0.35)
	_stage.shot(_stage.by(t.at, HOME, 1.5 + tall, 1.5, 0.15), look, 52.0)
	_off_home(0.7)
	if grade != "miss":
		var jump := _f.create_tween()
		jump.tween_property(t.live, "squash", 0.55, 0.08)
		jump.parallel().tween_method(func(h: float) -> void: _stage.lift(h, t.sprite), 0.0, 0.95, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jump.tween_method(func(h: float) -> void: _stage.lift(h, t.sprite), 0.95, 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		jump.tween_property(t.live, "squash", 0.0, 0.01)
		await jump.finished
	_flat(grade, -0.5)
	return grade


## Bubble guff: he squats and strains, and it comes out all round him, picks him up, turns him over and sets him down.
func _bubble(power: bool) -> String:
	var foe := _f._alive()[0]
	_f._end_announce()
	_stage.shot(_stage.by(HOME, foe.at, 1.7, 1.0, 0.25), _pip_mid(0.5), 46.0)
	_stage.shot(_stage.by(HOME, foe.at, 1.2, 0.75, 0.3), _pip_mid(0.55), 40.0, 1.7)
	_pose.hold = &"strain"
	_face(&"angry", 2.4)
	await _wait(0.7)
	var grade := await _tap()
	_stage.shot(_stage.by(HOME, foe.at, 1.5, 3.0, 0.5), _pip_mid(0.95), 48.0)
	_stage.shot(_stage.by(HOME, foe.at, 3.2, 1.0, 0.8), _pip_mid(0.85), 46.0, 2.1)
	_let_go("bubble", grade, power, _pip_mid(1.2), 0.6, 0.5, 0.42, 0.85)
	var full: float = {"perfect": 1.0, "good": 0.92, "miss": 0.8}[grade]
	var high: float = {"perfect": 0.75, "good": 0.5, "miss": 0.12}[grade]
	_pose.hold = &"float"
	_face(&"surprised" if grade != "miss" else &"worried", 1.8)
	_f._bubble_big = 0.05
	var up := _f.create_tween()
	up.tween_property(_f, "_bubble_big", full, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	up.parallel().tween_method(func(h: float) -> void: _stage.lift(h, _f._pip_sprite), 0.0, high, 0.8).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_method(func(a: float) -> void: _stage.tumble(_f._pip_sprite, a), 0.0, -TAU if grade != "miss" else 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	up.tween_method(func(h: float) -> void: _stage.lift(h, _f._pip_sprite), high, 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await up.finished
	_f._bubble_big = 1.0
	_at_home()
	return grade


## Snoozer: he rocks a baby nobody can see, the camera rocks with him, and then he turns round, ever so gently.
func _snooze(t: BattleFoe, power: bool) -> String:
	var tall := _f._tall(t)
	var spot := _beside(t, 1.0 + tall * 0.45, 0.1)
	var both := _stage.by(t.at, HOME, 0.5 + tall * 0.2, 0.0, 0.5)
	_f._end_announce()
	_stage.shot(_stage.by(t.at, HOME, 0.9, 3.9, 0.65), both, 40.0)
	_stage.sway = 5.0
	_stage.shot(_stage.by(t.at, HOME, 0.9, 3.6, 0.6), both, 33.0, 3.4)
	await _go(spot, 0.75, "walk")
	_pose.hold = &"cradle"
	_face(&"happy", 1.6)
	await _wait(1.3)
	_f._pip_heading = _way(t.at, HOME)
	await _wait(0.2)
	var grade := await _tap()
	_let_go("snooze", grade, power, _chest(t), 0.7, 1.0, 0.42, 0.78)
	await _wait(0.75)
	_pose.hold = &""
	reaction(t, 2.4)
	_stage.sway = 4.0
	_off_home(1.0, "creep")
	await _wait(0.3)
	return grade


## Oompah: a bump and a parp to each side, a cut on every beat, and the big one on the next.
func _oompah(t: BattleFoe, power: bool) -> String:
	var spot := _beside(t, 1.5 + _f._tall(t) * 0.4, 0.15)
	_f._end_announce()
	_stage.shot(_stage.by(HOME, t.at, 1.2, 1.9, 0.4), _stage.by(HOME, t.at, 0.8, 0.0, 0.5), 50.0)
	await _go(spot, 0.45, "run")
	_f._pip_heading = _way(t.at, HOME)
	_pose.hold = &"tuba"
	_face(&"puffed", 3.0)
	for beat: Array in [[1.15, -1.2, &"bump_l", 0.62], [1.15, 1.2, &"bump_r", 1.25], [1.6, 0.2, &"bump_l", 1.25]]:
		_stage.shot(_stage.by(spot, HOME, beat[0], beat[1], 0.35), _stage.on_ground(spot) + Vector3.UP * 0.55, 50.0)
		_pose.play(beat[2])
		_stage.punch(spot, 0.1)
		_stage.blow(_pip_mid(0.42), _chest(t), 0.2, dyes_of("rhythm", "good", power), 0.14, 0.0)
		_f._fart_sound("good", beat[3])
		Combat.rumble(0.4, 0.5, 0.12)
		await _wait(BEAT)
	# Behind the foe's back is where the big one is heading.
	_stage.shot(_stage.by(spot, HOME, 1.9, 1.7, 0.3), _stage.by(spot, t.at, 0.5, 0.0, 0.55), 52.0)
	_stage.shot(_stage.by(spot, HOME, 1.5, 1.4, 0.3), _stage.by(spot, t.at, 0.5, 0.0, 0.55), 48.0, 1.6)
	var grade := await _tap()
	_pose.hold = &""
	_pose.play(&"let_go")
	_let_go("rhythm", grade, power, _chest(t), 0.95, 0.6, 0.42, 0.55)
	await _wait(0.3)
	reaction(t)
	_off_home(0.6)
	_flat(grade, -0.55)
	return grade


## Tide-turner: on to his hands, bottom to the sky, round and round like a garden sprinkler.
func _tide(all: Array[BattleFoe], power: bool) -> String:
	var mid := _middle(all)
	var spot := _stage.px_of(_stage.by(mid, HOME, 1.9, 0.2, 0.0))
	_f._end_announce()
	_stage.shot(_stage.by(HOME, mid, 1.4, 1.6, 0.2), _stage.by(HOME, mid, 0.9, 0.0, 0.5), 50.0)
	await _go(spot, 0.4, "run")
	_stage.shot(_stage.by(spot, HOME, 1.3, 1.6, 0.18), _stage.on_ground(spot) + Vector3.UP * 0.6, 50.0)
	_stage.shot(_stage.by(spot, HOME, 1.9, 0.6, 0.22), _stage.on_ground(spot) + Vector3.UP * 0.62, 50.0, 1.9)
	_pose.hold = &"handstand"
	_face(&"puffed", 2.6)
	var over := _f.create_tween()
	over.tween_method(func(a: float) -> void: _stage.tumble(_f._pip_sprite, a), 0.0, -PI, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	over.parallel().tween_method(func(k: float) -> void: _stage.lift(sin(k * PI) * 0.3 + k * 0.12, _f._pip_sprite), 0.0, 1.0, 0.35)
	await over.finished
	var turn_speed := _f._pip_live.turn_speed
	_f._pip_live.turn_speed = 60.0
	var from := _f._pip_heading.angle()
	var spin := _f.create_tween()
	spin.tween_method(func(a: float) -> void: _f._pip_heading = Vector2.from_angle(from + a), 0.0, TAU * 9.0, 4.5)
	var grade := await _tap()
	# Wide, for the whole wash of it.
	_stage.shot(_stage.by(mid, HOME, 1.6, 3.9, 1.0), _stage.by(mid, HOME, 0.6, 0.0, 0.45), 50.0)
	_stage.shot(_stage.by(mid, HOME, 0.9, 3.2, 0.8), _stage.by(mid, HOME, 0.3, 0.0, 0.45), 46.0, 1.6)
	_let_go("tide_turner", grade, power, _stage.on_ground(mid) + Vector3.UP * 0.2, 1.1, 0.9, 0.85, 0.7)
	await _wait(0.35)
	if grade != "miss":
		for i in all.size():
			_f._swept(all[i], 0.09 * i)
	await _wait(0.35)
	spin.kill()
	_f._pip_live.turn_speed = turn_speed
	_pose.hold = &""
	var down := _f.create_tween()
	down.tween_method(func(k: float) -> void:
		_stage.tumble(_f._pip_sprite, -PI - PI * k)
		_stage.lift(0.12 * (1.0 - k) + sin(k * PI) * 0.45, _f._pip_sprite), 0.0, 1.0, 0.4)
	await down.finished
	_stage.tumble(_f._pip_sprite, 0.0)
	_off_home(0.5)
	reaction_all(all, 1.8)
	_flat(grade, -0.4)
	return grade


## Compost cloud: he sits down with a good book. The camera doesn't move. Nor, much, does he.
func _compost(all: Array[BattleFoe], power: bool) -> String:
	var mid := _middle(all)
	var spot := _stage.px_of(_stage.by(mid, HOME, 2.1, 0.45, 0.0))
	_f._end_announce()
	var fwd := (_stage.by(spot, HOME, 0.55, 0.85, 0.0) - _stage.on_ground(spot)).normalized()
	var from := _stage.on_ground(spot) + fwd * 2.9 + Vector3.UP * 0.55
	_stage.shot(from, _stage.on_ground(spot) + Vector3.UP * 0.45 - fwd * 0.4, 40.0)
	await _go(spot, 1.0, "walk")
	# Three-quarters on, so there is no missing that he has sat down.
	fwd = fwd.rotated(Vector3.UP, 0.75)
	_f._pip_heading = Vector2(fwd.x, fwd.z)
	_f._pip_live.rest = PipLive3D.Rest.SIT
	await _wait(0.8)
	_pose.hold = &"read"
	_open_book(_stage.on_ground(spot), fwd)
	_face(&"neutral", 2.0)
	await _wait(0.8)
	_pose.play(&"page")
	await _wait(0.6)
	_pose.hold = &"read_cocked"
	_face(&"cheeky", 1.4)
	var grade := await _tap(0.35)
	_let_go("compost", grade, power, _stage.on_ground(mid) + Vector3.UP * 0.6, 1.1, 1.3, 0.2, 0.5)
	_face(&"neutral", 2.0)
	await _wait(0.5)
	_pose.hold = &"read"
	await _wait(0.35)
	_pose.play(&"page")   # not a flicker
	await _wait(0.55)
	reaction_all(all)
	_stage.book.visible = false
	_pose.hold = &""
	_f._pip_live.rest = PipLive3D.Rest.STAND
	_going = _f.create_tween()
	_going.tween_interval(0.4)
	_going.tween_callback(func() -> void:
		_f._pip_heading = _way(_pip(), HOME)
		_f._pip_gait = "walk")
	_going.tween_property(_f._pip_sprite, "position", HOME, 0.9)
	_going.tween_callback(_at_home)
	_flat(grade, -0.3)
	return grade


## Any of them again in the same fight: he is there already, in the pose it is all about, and the ring is closing.
func _short(id: String, t: BattleFoe, all: Array[BattleFoe], power: bool) -> String:
	var s: Dictionary = SHORT.get(id, SHORT["toot"])
	var toot: bool = s["hold"] == &"hang"
	if t == null and toot:
		t = all[0]
	var to_foes := t.at if t != null else _middle(all)
	var spot := HOME
	if toot:
		spot = to_foes + Vector2(TOOT_OFF, 6.0)
	elif s.has("at"):
		var clear := _f._tall(t) * 0.45 if t != null else 0.0
		spot = _stage.px_of(_stage.by(to_foes, HOME, float(s["at"]) + clear, s["out"], 0.0))
	_f._pip_sprite.position = spot   # the cut hides how he got there
	_f._pip_heading = TurnFight.PIP_FACING if id == "bubble" else Vector2(0.92, 0.12) if toot else _way(to_foes, HOME)
	_pose.hold = s["hold"]
	_face(s["mood"], 1.4)
	var ground := _stage.on_ground(spot)
	var turn_speed := _f._pip_live.turn_speed
	_f._pip_live.turn_speed = 60.0   # he has been standing like that all along
	var spin: Tween = null
	match id:
		"bubble":
			_stage.shot(_stage.by(HOME, to_foes, 1.5, 1.6, 0.35), _pip_mid(0.65), 46.0)
			_stage.shot(_stage.by(HOME, to_foes, 1.7, 2.0, 0.45), _pip_mid(0.8), 48.0, 1.6)
		"compost":
			var fwd := (_stage.by(spot, HOME, 0.55, 0.85, 0.0) - ground).normalized()
			_stage.shot(ground + fwd * 2.6 + Vector3.UP * 0.55, ground + Vector3.UP * 0.45 - fwd * 0.4, 40.0)
			fwd = fwd.rotated(Vector3.UP, 0.75)
			_f._pip_heading = Vector2(fwd.x, fwd.z)
			_f._pip_live.rest = PipLive3D.Rest.SIT
			_open_book(ground, fwd)
		"tide_turner":
			_stage.tumble(_f._pip_sprite, -PI)
			_stage.lift(0.12, _f._pip_sprite)
			var from := _f._pip_heading.angle()
			spin = _f.create_tween()
			spin.tween_method(func(a: float) -> void: _f._pip_heading = Vector2.from_angle(from + a), 0.0, TAU * 6.0, 3.0)
	if toot:
		_stage.lift(TOOT_UP, _f._pip_sprite)
		_stage.shot(_stage.by(to_foes, HOME, 1.8, 1.5, 0.13), ground + Vector3.UP * (TOOT_UP + 0.25), 50.0)
	elif not (s.get("cam", []) as Array).is_empty():
		var c: Array = s["cam"]
		_stage.shot(_stage.by(spot, HOME, c[0], c[1], c[2]), ground + Vector3.UP * float(c[3]), 42.0)
		_stage.shot(_stage.by(spot, HOME, float(c[0]) * 0.85, float(c[1]) * 0.85, c[2]), ground + Vector3.UP * float(c[3]), 40.0, 1.0)
	await _wait(0.2)   # to see where he is, before there is a ring to watch
	if spin == null:
		_f._pip_live.turn_speed = turn_speed
	var grade := await _tap(0.35 if id == "compost" else 0.5)
	_f._end_announce()
	var cloud: Array = s["cloud"]
	var at := _chest(t) if t != null else _pip_mid(1.2) if id == "bubble" else _stage.on_ground(to_foes) + Vector3.UP * 0.4
	_let_go(id, grade, power, at, cloud[0], cloud[1], cloud[2], cloud[3], cloud[4])
	if id == "bubble":
		await _quick_bubble(grade)
		return grade
	if toot or id == "rhythm":
		_pose.hold = &""
		_pose.play(&"let_go")
	await _wait(0.36)
	if spin != null:
		spin.kill()
		_f._pip_live.turn_speed = turn_speed
	# Whoever got it, while he slips home behind the cut.
	if t != null:
		reaction(t, 0.9)
	else:
		reaction_all(all, 0.9)
	_stage.book.visible = false
	_at_home()
	_flat(grade, s["flat"])
	if id == "tide_turner" and grade != "miss":
		for i in all.size():
			_f._swept(all[i], 0.05 * i)
	return grade


func _quick_bubble(grade: String) -> void:
	_pose.hold = &"float"
	_f._bubble_big = 0.05
	var up := _f.create_tween()
	up.tween_property(_f, "_bubble_big", {"perfect": 1.0, "good": 0.92, "miss": 0.8}[grade], 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.parallel().tween_method(func(k: float) -> void: _stage.lift(sin(k * PI) * 0.4, _f._pip_sprite), 0.0, 1.0, 0.6)
	await up.finished
	_f._bubble_big = 1.0
	_at_home()


## The book, open in front of him where he sits.
func _open_book(ground: Vector3, fwd: Vector3) -> void:
	var book := _stage.book
	book.position = ground + fwd * 0.33 + Vector3.UP * 0.42
	book.rotation = Vector3(0.0, atan2(-fwd.x, -fwd.z), 0.0)
	book.rotate_object_local(Vector3.RIGHT, -0.3)
	book.visible = true


# --- Not from the list ---------------------------------------------------------------------------------------------------

## Feed: a small one for Firefly, who takes it in one gulp.
func feed() -> void:
	lights(true)
	_f._end_announce()
	var her := _stage.level_with_pip(TurnFight.FIREFLY_AT + Vector2(0, -60))
	var pip := _stage.on_ground(HOME)
	var mid := (her + pip + Vector3.UP * 0.6) * 0.5
	_stage.shot(mid + Vector3(0.2, 0.1, 2.7), mid, 44.0)
	_stage.shot(mid + Vector3(0.0, 0.1, 2.3), mid, 42.0, 1.0)
	_f._pip_heading = Vector2(1.0, 0.45).normalized()
	_pose.hold = &"cock"
	_face(&"cheeky", 1.2)
	await _wait(0.5)
	_stage.blow(_pip_mid(0.42), her, 0.36, dyes_of("feed", "good", false), 0.4, 0.2)
	_f._fart_sound("good", 1.35)
	Combat.rumble(0.5, 0.4, 0.2)
	await _wait(0.45)
	_stage.shot(her + Vector3(-0.25, 0.05, 1.35), her + Vector3.UP * 0.05, 42.0)
	_stage.shot(her + Vector3(-0.15, 0.05, 1.05), her + Vector3.UP * 0.05, 40.0, 1.0)
	_pose.hold = &""
	var size: Vector2 = _f._ff_sprite.scale
	var gulp := _f.create_tween()
	gulp.tween_property(_f._ff_sprite, "scale", size * Vector2(0.85, 1.25), 0.12)
	gulp.tween_property(_f._ff_sprite, "scale", size * 1.45, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	gulp.tween_property(_f._ff_sprite, "scale", size, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await _wait(0.28)
	_f._pip_heading = TurnFight.PIP_FACING


## Trouser thunder: three blasts, each seen from further off than the last, and the last one takes him with it.
## `hit` does the damage of one blast to whoever is still up and gives back who the next is for, or null.
func limit(t: BattleFoe, hit: Callable) -> void:
	lights()
	_f._end_announce()
	var spot := _stage.px_of(_stage.by(_f._middle_of_foes(), HOME, 2.3, 0.2, 0.0))
	_stage.shot(_stage.by(HOME, t.at, 1.3, 1.5, 0.2), _stage.by(HOME, t.at, 0.8, 0.0, 0.5), 50.0)
	await _go(spot, 0.4, "run")
	_f._pip_heading = _way(t.at, HOME)
	# His face, as it dawns on him.
	_pose.hold = &"strain"
	_face(&"angry", 1.3)
	_stage.shot(_stage.by(spot, HOME, 1.35, 0.35, 0.4), _stage.on_ground(spot) + Vector3.UP * 0.65, 42.0)
	_stage.shot(_stage.by(spot, HOME, 0.95, 0.15, 0.6), _stage.on_ground(spot) + Vector3.UP * 0.75, 38.0, 1.1)
	_f._shake_world(8.0, 0.6)
	await _wait(0.6)
	_hold_breath(0.8)
	await _f.get_tree().create_timer(0.8, true, false, true).timeout
	_breathe_out("perfect")
	for blast in 3:
		var last := blast == 2
		var look := _stage.by(t.at, HOME, 1.4, 0.0, 0.6 + 0.15 * blast)
		_stage.shot(_stage.by(t.at, HOME, 1.7 - 0.4 * blast, 3.0 + 0.8 * blast, 0.3 + 0.25 * blast), look, 46.0 + 3.0 * blast)
		_stage.shot(_stage.by(t.at, HOME, 1.5 - 0.4 * blast, 2.7 + 0.7 * blast, 0.3 + 0.2 * blast), look, 44.0 + 3.0 * blast, 1.2)
		_pose.hold = &""
		_pose.play(&"let_go")
		_face(&"surprised" if last else &"puffed", 1.2)
		_f._white()
		_stage.blow(_pip_mid(0.42), _chest(t), 0.8 + 0.4 * blast, dyes_of("toot", "perfect" if last else "good", false), 0.55 + 0.3 * blast)
		_f._fart_sound("perfect", 1.1 - 0.2 * blast)
		Combat.rumble(1.0, 1.0, 0.45)
		_f._shake_world(18.0 + 8.0 * blast, 0.5)
		if last:   # off he goes, over the horizon and back again
			Feel.slow(0.35, 0.5)
			_going = _f.create_tween()
			_going.tween_property(_f._pip_sprite, "position", HOME, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_going.parallel().tween_method(func(k: float) -> void:
				_stage.lift(sin(k * PI) * 2.6, _f._pip_sprite)
				_stage.tumble(_f._pip_sprite, TAU * 3.0 * k), 0.0, 1.0, 1.5)
			_going.tween_callback(_at_home)
			_going.tween_callback(func() -> void: _pose.play(&"reel"))
		await _wait(0.18)
		_f._flatten = -0.5
		t = hit.call(blast)
		if t == null:
			break
		await _wait(0.5)
	if _going == null or not _going.is_running():
		if _pip() != HOME:
			_off_home(0.6)
	await _wait(0.5)
