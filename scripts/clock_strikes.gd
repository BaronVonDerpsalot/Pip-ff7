class_name ClockStrikes
extends Node3D
## The clock in the Market Square strikes, and everybody in the square stops what they are doing, pelts across it into rows behind Pip
## and dances, all of them in step (THE-308). Whoever can't leave a stall dances where they are. When the tune ends they go back to their shopping, and nobody will admit to it. The first time comes soon after Pip is
## there and free to look, then every GAP seconds or so. `clock_jigs` counts them: the more he has seen, the less well they hide it.
## What Pip and Firefly make of it: the `called` chats in lines/road_chat.txt. The tune: tools/music/clock_jig.py.

const SQUARE := "A"
const REACH := 27.0             ## metres from the middle that the dancing goes
const FIRST_WAIT := 16.0        ## seconds Pip has been about the square before the first
const WAIT := 6.0               ## and before a later one, once GAP has gone by
const GAP := 330.0
const FEWEST := 6               ## no show for an empty house
const BONGS := 3
const BONG_S := 1.25
const HUSH_S := 1.1             ## everybody looking at the clock, and nothing at all
const BPM := 138.0
const PARTS := {0: "dance_swing", 16: "dance_arms", 32: "dance_groove"}   ## the beat each starts on
const TURN_ROUND := 8           ## until this beat they do it to the clock, and from then on to the front
const SPINS: Array[int] = [28, 40]   ## a whole turn over four beats
const LAST := 48                ## the beat of the last chord
const HOLD := 4.0               ## beats they stand with their arms up
const COLS := 5                 ## of the rows behind Pip
const APART := 1.75             ## metres from one dancer to the next
const RUN_AT := 0.9             ## seconds after the first bong they set off, and how long they take over it, however far it is
const RUN_S := 3.0
const RUN_FROM := 26.0          ## nobody further away than this comes
const LET_GO := 2.5             ## Pip walking this far off gets his camera back
const DENY_S := 75.0            ## how long they go on saying it never happened
const COUNT := "clock_jigs"
const DENIALS: Array = [
	["What dance?", "Dance? What dance?", "I've been standing here. Just standing.", "Nobody danced, dear. You're peckish.",
		"I've never moved that fast in my life.", "The clock? It strikes. That's all it does.", "Dancing? With MY knees?"],
	["Again? What do you mean, AGAIN?", "You want a lie down, little one.", "I'd know if I'd danced. I'd be out of breath. Phew.",
		"We were shopping. All of us. In step.", "Ask him. No. Don't ask him.", "It's a very ordinary clock."],
	["We rehearse on Tuesdays. I've said too much.", "You were late on the turn.", "All right. Keep your voice down.",
		"There's a place going at the back. For what? Nothing.", "You're coming on. At what? NOTHING.", "My mother taught me this one. This what? Exactly."],
]
const BONG := preload("res://assets/audio/town/clock_bong.ogg")
const JIG := preload("res://assets/audio/town/clock_jig.ogg")

var state := "idle"             ## idle, striking, dancing, held
var strikes := 0                ## since this scene opened, for the probe
var dancers: Array[Dictionary] = []   # {"n", "body", "anim", "yaw", "y", "legs"}
var _host: Node3D
var _front := 0.0               # the way they all face: at the camera
var _spot := Vector2.ZERO       # where Pip stood when it struck
var _filming := false
var _t := 0.0
var _about := 0.0
var _since := INF
var _look := 0.0
var _part := -1
var _bongs := 0
var _tower: Node3D
var _tower_was := Transform3D.IDENTITY
var _tune := AudioStreamPlayer3D.new()
var _bell := AudioStreamPlayer3D.new()


static func attach(host: Node3D) -> ClockStrikes:
	var c := ClockStrikes.new()
	c.name = "ClockStrikes"
	c._host = host
	host.add_child(c)
	return c


func _ready() -> void:
	for p: AudioStreamPlayer3D in [_tune, _bell]:
		p.unit_size = 22.0
		p.max_distance = 70.0
		p.max_polyphony = BONGS
		add_child(p)
	_tune.stream = JIG
	_bell.stream = BONG
	_bell.max_db = -5.0   # right under it, it was the loudest thing in the game
	_tune.bus = GameSettings.bus("Music")
	_bell.bus = GameSettings.bus("Effects")


func _middle() -> Vector2:
	return _host.squares[SQUARE]["c"]


func _pip_at() -> Vector2:
	var pip: Node3D = _host.pip_node()
	return Vector2(pip.global_position.x, pip.global_position.z) if pip != null else Vector2.INF


## Something else has Pip's attention, or the square's.
func _in_the_way() -> bool:
	return _host._story.busy or _host._interior_open or _host._int_busy or _host.place_game != null or _host.debug_frozen


func _process(delta: float) -> void:
	_since += delta
	if state == "idle":
		_wait_for_it(delta)
		return
	if _in_the_way() or _tower == null or not is_instance_valid(_tower) or _pip_at().distance_to(_middle()) > REACH + 24.0:
		_over(false)
		return
	_t += delta
	match state:
		"striking":
			_strike()
		"dancing":
			_dance(_t * BPM / 60.0)
		"held":
			if _t > HOLD * 60.0 / BPM:
				_over(true)


func _wait_for_it(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	if _pip_at().distance_to(_middle()) > REACH - 5.0 or not _host.free_to_chat() or not _allowed():
		_about = 0.0
		return
	_about += 0.25
	if _about >= (FIRST_WAIT if strikes == 0 else WAIT) and _since > GAP:
		begin()


## Not in the murk, nor while the square is asleep, nor over somebody else's music.
func _allowed() -> bool:
	return GameState.get_flag("lm_welcomed", false) == true and not QuestLog.passes("ch:wk_murk") and _host.light_now() not in ["night", "murk"] \
			and not _host.district_music.held


## Off it goes. False when there's no clock, or hardly anybody to dance.
func begin() -> bool:
	_about = 0.0
	_tower = null
	for t in get_tree().get_nodes_in_group(NewModels.GROUP):
		if t.get_meta("new_model", "") == "clock_tower" and not t.is_queued_for_deletion():
			_tower = t
	if _tower == null or state != "idle":
		return false
	dancers.clear()
	for n: Dictionary in _host._active_npcs:
		var body := NpcReact.body_of(n)
		if body == null or n.has("reacting") or n.has("swirl_node") or Vector2(n["pos"].x, n["pos"].z).distance_to(_middle()) > REACH:
			continue
		dancers.append({"n": n, "body": body, "anim": NpcReact._anim(body), "yaw": body.rotation.y, "y": body.position.y, "legs": true})
	if dancers.size() < FEWEST:
		dancers.clear()
		return false
	for d in dancers:
		d["n"]["reacting"] = true
		if d["anim"] != null:
			SharedClips.stand(d["anim"])
	_line_up()
	state = "striking"
	strikes += 1
	_since = 0.0
	_t = 0.0
	_bongs = 0
	_part = -1
	_tower_was = _tower.transform
	_tune.global_position = _tower.global_position + Vector3(0, 4.0, 0)
	_bell.global_position = _tune.global_position
	_host.district_music.held = true
	if Music.current() != null:
		Music.current().silence(0.8)
	return true


## Hands out the places in the rows: behind Pip as the camera sees him, the nearest to each first.
func _line_up() -> void:
	var cam: Camera3D = _host._cam
	_spot = _pip_at()
	var back := (_spot - Vector2(cam.global_position.x, cam.global_position.z)).normalized()
	_front = atan2(-back.x, -back.y)
	var side := back.orthogonal()
	var routines: NpcRoutines = _host._routines
	var free: Array[Dictionary] = []
	for d in dancers:
		for s: Dictionary in routines.states:
			if is_same(s["n"], d["n"]) and not s["story"] and not s["inside"]:
				d["routine"] = s
				free.append(d)
	for row in 7:
		for k in COLS + row % 2:
			var out := (ceilf(k / 2.0) * (1.0 if k % 2 == 0 else -1.0) + (0.5 if row % 2 == 1 else 0.0)) * APART
			var p := _spot + back * (2.0 + row * APART) + side * out
			if free.is_empty():
				return
			if not routines.free_at(p) or not _host._walkable_ground(p):
				continue
			var best := {}
			for d in free:
				var from: Vector2 = d["routine"]["pos"]
				var far := from.distance_to(p)
				if far < RUN_FROM and (best.is_empty() or far < (best["routine"]["pos"] as Vector2).distance_to(p)) and _clear(from, p):
					best = d
			if not best.is_empty():
				best["from"] = best["routine"]["pos"]
				best["to"] = p
				free.erase(best)


func _clear(from: Vector2, to: Vector2) -> bool:
	var steps := int(from.distance_to(to) / 0.6)
	for i in range(2, steps):
		if not _host._routines.free_at(from.lerp(to, float(i) / steps)):
			return false
	return true


## Legs going, to their place in the row.
func _run_in(d: Dictionary, part: float) -> void:
	var s: Dictionary = d["routine"]
	if not is_instance_valid(d["body"]) or not is_instance_valid(s["node"]):
		return
	var way: Vector2 = d["to"] - d["from"]
	s["pos"] = (d["from"] as Vector2).lerp(d["to"], part)
	_host._routines._apply(s)
	d["y"] = (d["body"] as Node3D).position.y
	if part < 1.0:
		(d["body"] as Node3D).rotation.y = lerp_angle((d["body"] as Node3D).rotation.y, atan2(way.x, way.y), 0.35)
	if d["anim"] != null:
		if part < 1.0:
			SharedClips.walk(d["anim"])
			(d["anim"] as AnimationPlayer).speed_scale = clampf(way.length() / RUN_S / 1.3, 1.0, 4.0)
		else:
			(d["anim"] as AnimationPlayer).speed_scale = 1.0
			SharedClips.stand(d["anim"])


## The bongs, each a little flatter than the last. One by one they stop and turn to the clock.
func _strike() -> void:
	if _bongs < BONGS and _t >= _bongs * BONG_S:
		_bell.pitch_scale = [1.0, 1.0, 0.89][_bongs]
		_bell.play()
		_bongs += 1
	var since := _t - (_bongs - 1) * BONG_S
	_tower.transform = _tower_was * Transform3D(Basis(Vector3.BACK, 0.07 * sin(since * 16.0) * exp(-3.0 * since)), Vector3.ZERO)
	for i in dancers.size():
		var d := dancers[i]
		var off := RUN_AT + fmod(i * 0.37, 0.6)
		if d.has("to") and _t > off and not d.has("there"):
			var part := minf((_t - off) / RUN_S, 1.0)
			_run_in(d, part)
			if part >= 1.0:
				d["there"] = true
		elif _t > 0.15 + fmod(i * 0.23, 0.5):
			_face(d, _to_clock(d), 0.15)
	if _t >= BONGS * BONG_S + HUSH_S:
		_tune.play()
		_t = 0.0
		state = "dancing"
		_filming = _pip_at().distance_to(_spot) < LET_GO
		_light(true)


func _dance(beat: float) -> void:
	for from: int in PARTS:
		if beat >= from and _part < from:
			_part = from
			for d in dancers:
				d["legs"] = _step(d, PARTS[from], beat)
	if beat >= LAST:
		_finish()
		return
	var pip: Node3D = _host.pip_node()
	var bounce := absf(sin(beat * PI))
	_film()
	for d in dancers:
		if not is_instance_valid(d["body"]):
			continue
		var body: Node3D = d["body"]
		_face(d, _to_clock(d) if beat < TURN_ROUND else _front, 0.2)
		for s in SPINS:
			if beat >= s and beat < s + 4:
				body.rotation.y = float(d["yaw"]) + TAU * smoothstep(0.0, 1.0, (beat - s) / 4.0)
		if not d["legs"]:   # a goose does what it can
			body.position.y = float(d["y"]) + 0.16 * bounce
			body.rotation.z = 0.16 * sin(beat * PI)
	_tower.transform = _tower_was * Transform3D(Basis(Vector3.BACK, 0.035 * sin(beat * PI)).scaled(Vector3(1.0, 0.97 + 0.05 * bounce, 1.0)), Vector3.ZERO)
	if not _host._pip_moving and _host._fart_t <= 0.0:   # nobody told Pip he couldn't
		PipLoops.dance(_host._pip_anim, beat, BPM)
		pip.rotation.y = lerp_angle(pip.rotation.y, (_front if beat > TURN_ROUND + 3 else _front + PI) + 0.35 * sin(beat * PI), 0.2)
		for s in SPINS:   # late on the turn, and the other way
			if beat >= s + 1.5 and beat < s + 5.5:
				pip.rotation.y = _front - TAU * smoothstep(0.0, 1.0, (beat - s - 1.5) / 4.0)


## Gives one of them the part. False when that body hasn't the legs for it.
func _step(d: Dictionary, clip: String, beat: float) -> bool:
	if not is_instance_valid(d["body"]):
		return false
	var which := SharedClips.DANCES.keys().find(clip)
	if d["body"] is KitCreature:
		var kc := d["body"] as KitCreature
		if kc.can_dance():
			kc.dance(which, beat, BPM)
		return kc.can_dance()
	return d["anim"] != null and SharedClips.dance(d["anim"], which, beat, BPM)


## The camera stands back to take them all in, for as long as Pip stays put.
func _film() -> void:
	if _filming and _pip_at().distance_to(_spot) > LET_GO:
		_filming = false
		_host.cam_scene = {}
	if _filming:
		var back := -Vector2(sin(_front), cos(_front))
		var at := _spot + back * 2.5
		_host.cam_scene = {"at": Vector3(at.x, _host._ground_y(at.x, at.y) + 1.0, at.y), "yaw": _front, "pitch": deg_to_rad(15.0), "dist": 8.0}


## Firefly goes up over the middle of the rows, for a light, and out of the picture's way.
func _light(on: bool) -> void:
	if _host._firefly != null:
		var at := _spot - Vector2(sin(_front), cos(_front)) * 4.0
		_host._firefly.errand = Vector3(at.x, _host._ground_y(at.x, at.y) + 4.3, at.y) if on else Vector3.INF


func _to_clock(d: Dictionary) -> float:
	var to := _tower.global_position - (d["n"]["pos"] as Vector3)
	return atan2(to.x, to.z)


## Turns one of them to face `yaw`, `share` of the way there each frame, and remembers it for the spins.
func _face(d: Dictionary, yaw: float, share: float) -> void:
	if is_instance_valid(d["body"]):
		d["yaw"] = yaw
		(d["body"] as Node3D).rotation.y = lerp_angle((d["body"] as Node3D).rotation.y, yaw, share)


## The last chord: arms up, confetti, and hold it.
func _finish() -> void:
	state = "held"
	_t = 0.0
	_tower.transform = _tower_was
	PipLoops.stop_dance(_host._pip_anim)
	for d in dancers:
		if not is_instance_valid(d["body"]):
			continue
		_settle(d)
		if d["body"] is KitCreature:
			(d["body"] as KitCreature).play_clip("cheer")
		elif d["anim"] != null:
			SharedClips.act(d["anim"], "cheer")
	_confetti()


func _settle(d: Dictionary) -> void:
	if d["legs"]:
		return
	(d["body"] as Node3D).position.y = d["y"]
	(d["body"] as Node3D).rotation.z = 0.0


## Everybody back to what they were doing, as if nothing had happened. `whole`: it got to the end.
func _over(whole: bool) -> void:
	state = "idle"
	PipLoops.stop_dance(_host._pip_anim)
	_tune.stop()
	_light(false)
	if _filming:
		_filming = false
		_host.cam_scene = {}
	if is_instance_valid(_tower):
		_tower.transform = _tower_was
	var seen := int(GameState.get_flag(COUNT, 0))
	var words: Array = DENIALS[mini(seen, DENIALS.size() - 1)]
	var i := randi() % words.size()
	for d in dancers:
		(d["n"] as Dictionary).erase("reacting")
		if not is_instance_valid(d["body"]):
			continue
		_settle(d)
		if d["body"] is KitCreature:
			(d["body"] as KitCreature).play_clip("")
		elif d["anim"] != null:
			(d["anim"] as AnimationPlayer).speed_scale = 1.0
			SharedClips.stop_dance(d["anim"])
			SharedClips.stop_act(d["anim"])
		if whole:
			d["n"]["denies"] = [words[i % words.size()], Time.get_ticks_msec() + int(DENY_S * 1000.0)]
			i += 1
	dancers.clear()
	_host.district_music.held = false
	if whole:
		GameState.set_flag(COUNT, seen + 1)
		if _host._firefly != null:
			_host._firefly.chat.call_chat("clock_jig_%d" % (seen + 1))


## What somebody who danced says about it, "" once it has blown over.
static func denial(n: Dictionary) -> String:
	if not n.has("denies"):
		return ""
	if Time.get_ticks_msec() > int(n["denies"][1]):
		n.erase("denies")
		return ""
	return n["denies"][0]


func _confetti() -> void:
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = 90
	bits.lifetime = 3.6
	bits.explosiveness = 0.96
	bits.direction = Vector3.UP
	bits.spread = 65.0
	bits.initial_velocity_min = 4.0
	bits.initial_velocity_max = 8.5
	bits.gravity = Vector3(0, -3.2, 0)
	bits.damping_min = 1.0
	bits.damping_max = 2.0
	bits.angular_velocity_min = -400.0
	bits.angular_velocity_max = 400.0
	bits.particle_flag_rotate_y = true
	var paper := QuadMesh.new()
	paper.size = Vector2(0.13, 0.09)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.material = mat
	bits.mesh = paper
	var ink := Gradient.new()
	ink.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ink.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	ink.colors = PackedColorArray([Color("e2574c"), Color("f3c14b"), Color("6fae6a"), Color("5b8fc7")])
	bits.color_initial_ramp = ink
	add_child(bits)
	bits.global_position = _tower.global_position + Vector3(0, 5.6, 0)
	bits.finished.connect(bits.queue_free)
	bits.emitting = true
