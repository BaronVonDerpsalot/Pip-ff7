extends StageGame3D
## The frog fart duet, a Simon Says. Four frogs sit round Pip on lily pads, one for each direction. They croak a
## tune, one note longer each round; Pip turns his back on each frog in turn and farts the tune back at it.
## He starts with two notes and wins at WIN_NOTES. The frogs forgive PATIENCE wrong notes: the frog he should have
## picked hops, and they croak the tune again. The one after that ends the duet. Easy mode has a shorter tune and more
## patience. After a win he can carry on for an encore, which has no end.
## In Wickwater it is played out on Lantern Lake: Pip hops over from the bank, pad by pad, and the lake is the pond. In
## the arena it has a pond of its own.
## Croaks are synthesised; Pip's farts are his own, pitched to the note; the frogs' cheers and grumbles are Bulratha's
## voice. Started by the frog on the bank (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: talk starts, plays again and asks to hear the tune again; move_* farts at that frog; ui_cancel leaves
## from the first and last cards (held, it leaves at any time: MinigameLink).
## Every wait goes through `_wait`, which stops with the pause menu and dies with the scene.

const FROG := preload("res://assets/creatures/frog/frog_live.glb")
const POND := preload("res://scripts/minigames/frog_pond.gdshader")
const SKINS := [
	"", # the frog's own
	"res://assets/creatures/frog/skins/croaksworth.png",
	"res://assets/creatures/frog/skins/bulratha.png",
	"res://assets/creatures/frog/skins/spawnbury.png",
]
## Directions in frog order (W, N, E, S), the input action for each, and each frog's note (a major chord and
## the octave: the pitch ratio Pip's fart is played at, and the croak's frequency).
const ACTIONS: Array[StringName] = [&"move_left", &"move_up", &"move_right", &"move_down"]
const DIRS: Array[Vector3] = [Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1)]
const RATIOS: Array[float] = [1.0, 1.26, 1.5, 2.0]
## Each frog's colour, on its arrow, its lit pad and its dots.
const COLOURS: Array[Color] = [Color(0.45, 0.75, 1.0), Color(1.0, 0.62, 0.8), Color(1.0, 0.82, 0.3), Color(0.72, 0.95, 0.4)]
const PAD_COLOUR := Color(0.38, 0.62, 0.32)
const BASE_HZ := 130.8  # C3

const START_NOTES := 2
## The tune's length that wins the duet.
const WIN_NOTES := 8
## Notes past the win, in the encore, that the frog has special words for.
const GREAT_MORE := 3
const EASY_WIN_NOTES := 6
## Wrong notes the frogs forgive.
const PATIENCE := 3
const EASY_PATIENCE := 5
const RADIUS := 2.6
const FROG_SCALE := 1.1
## The stick counts as pushed past STICK_ON, and must come back inside STICK_OFF before it counts again.
const STICK_ON := 0.6
const STICK_OFF := 0.4
const HOP_TIME := 0.3
## Pip on his pad, and on his way out to it: how long a hop is, how far and how high.
const PAD_Y := 0.06
const LEAP_TIME := 0.36
const LEAP := 1.9
const LEAP_HEIGHT := 0.75
## The best tune so far, kept in the save.
const BEST_FLAG := "frog_duet_best"
const DONE_FLAG := "frog_duet_done"

## Seconds per note when the frogs croak, at the start and at its quickest.
@export var note_time := 0.7
@export var min_note_time := 0.4
var _frogs: Array[Node3D] = []
var _pad_mats: Array[ShaderMaterial] = []
var _croaks: Array[AudioStreamWAV] = []
var _pond_mat: ShaderMaterial
var _tune: Array[int] = []
var _played := 0
var _croaked := -1  # the note of the tune the frogs are on, or -1
## On top of the stage's states: coming (Pip hopping out), croaking (the frogs' go, or a pause between goes) and yours.
var _patience := PATIENCE
var _allowed := PATIENCE  # what he had to start with
var _best := 0
var _encore := false
var _stick_ready := false  # false until the stick has been at rest once
var _label: Label
# Per frog: seconds since its last hop, how high, seconds of light left, seconds since its ring, and its droop (0..1).
var _hop_age: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _hop_height: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lit: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _ring_age: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _droop := 0.0
var _sulking := false
var _auto := 0.0


func _init() -> void:
	_done_flag = DONE_FLAG


func _view() -> Dictionary:
	return {"position": Vector3(0, 6.6, 7.6), "look_at": Vector3(0, 0.25, -0.5), "fov": 42.0, "glide": 1.8}


## He hops out to his pad himself.
func brings_pip() -> bool:
	return true


func _build() -> void:
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	if place_pip == null:
		var pm := PlaneMesh.new()
		pm.size = Vector2(40, 40)
		_pond_mat = ShaderMaterial.new()
		_pond_mat.shader = POND
		_part(self, pm, Vector3.ZERO, _pond_mat)
	# A few spare lily pads drifting round the edge, for the pond.
	for k in 14:
		var a := k * TAU / 14.0 + _rng.randf() * 0.3
		var r := _rng.randf_range(4.4, 7.0)
		_lily(Vector3(cos(a) * r, 0.02, sin(a) * r * 0.7), _rng.randf_range(0.3, 0.6), _rng.randf() * TAU, Color(0.27, 0.5, 0.32))
	_build_cast()
	_label = _make_label(40, 12)
	_label.position = Vector2(48, 30)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hud_layer.add_child(_label)
	_say("The frogs want a duet!")


## Out over the water from wherever he stands: a pad comes up under each hop and sinks behind him.
func pip_arrived() -> void:
	super()
	pip_yaw = 0.0
	if place_pip == null:
		pip_at = Vector3(0, PAD_Y, 0)
		return
	_state = "coming"
	_refresh()
	var from := Vector3(pip_at.x, to_local(pip.global_position).y, pip_at.z)
	pip_at = from
	pip_yaw = atan2(-from.x, -from.z)
	var hops := maxi(1, ceili(Vector2(from.x, from.z).length() / LEAP))
	for k in hops:
		var to := from.lerp(Vector3.ZERO, float(k + 1) / hops)
		to.y = PAD_Y
		if k < hops - 1:
			_passing_pad(to)
		var start := pip_at
		var leap := create_tween()
		leap.tween_method(func(t: float) -> void:
			pip_at = start.lerp(to, t) + Vector3(0, sin(t * PI) * LEAP_HEIGHT, 0)
			pip_tall = 1.0 + 0.14 * sin(t * TAU), 0.0, 1.0, LEAP_TIME)
		await leap.finished
		_play(_croaks[k % 4], 1.6, -16.0)
		_splash(to)
	pip_tall = 1.0
	pip_yaw = 0.0
	if _state == "coming":
		_state = "idle"
		_say(_message)


## A pad to hop on, that sinks once he's gone.
func _passing_pad(at: Vector3) -> void:
	var pad := Node3D.new()
	pad.position = Vector3(at.x, 0.03, at.z)
	add_child(pad)
	_lily(Vector3.ZERO, 0.6, _rng.randf() * TAU, PAD_COLOUR, pad)
	var tw := pad.create_tween()
	tw.tween_interval(LEAP_TIME * 2.5)
	tw.tween_property(pad, "position:y", -0.3, 0.6)
	tw.tween_callback(pad.queue_free)


func _splash(at: Vector3) -> void:
	_shockwave(Vector3(at.x, 0.05, at.z), Color(0.85, 0.97, 0.95, 0.8), 1.5, 0.7)


## The water is the ground here.
func ground(_x: float, _z: float) -> float:
	return 0.0


func _build_cast() -> void:
	for i in 4:
		var at: Vector3 = DIRS[i] * RADIUS
		_pad_mats.append(_lily(at + Vector3(0, 0.03, 0), 0.8, atan2(-DIRS[i].z, DIRS[i].x) + 0.9, PAD_COLOUR))
		var frog := _make_frog(SKINS[i])
		add_child(frog)
		frog.position = at + Vector3(0, PAD_Y, 0)
		frog.rotation.y = atan2(-at.x, -at.z)
		_frogs.append(frog)
		_croaks.append(_make_croak(BASE_HZ * RATIOS[i]))
	_lily(Vector3(0, 0.03, 0), 0.7, 0.7, PAD_COLOUR)


func _talk() -> void:
	match _state:
		"idle", "over":
			_start()
		"won":
			_start_encore()
		"yours":
			_sing_again()


func _press_event(event: InputEvent) -> void:
	# The stick is read in _step: it sends an event for every wobble, and each would count as another fart.
	if event is InputEventJoypadMotion:
		return
	for i in 4:
		if event.is_action_pressed(ACTIONS[i]):
			_stick_ready = false  # _step sees this press too
			if _state == "yours":
				_answer(i)
			return


## One push of the stick is one fart, toward whichever way it leans most.
func _read_stick() -> void:
	var v := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down", 0.0)
	if v.length() < STICK_OFF:
		_stick_ready = true
	elif _stick_ready and v.length() > STICK_ON:
		_stick_ready = false
		if _state == "yours" and not ScreenChanger.busy:
			_answer((2 if v.x > 0.0 else 0) if absf(v.x) > absf(v.y) else (3 if v.y > 0.0 else 1))


func _start() -> void:
	_tune.clear()
	_refill_patience()
	_encore = false
	_sulking = false
	while _tune.size() < START_NOTES - 1:
		_add_note()
	_next_round()


func _refill_patience() -> void:
	_allowed = EASY_PATIENCE if MinigameAssist.easy() else PATIENCE
	_patience = _allowed


func _win_at() -> int:
	return EASY_WIN_NOTES if MinigameAssist.easy() else WIN_NOTES


func _start_encore() -> void:
	_refill_patience()
	_encore = true
	_next_round()


## Adds a note to the tune, never the same frog three times running.
func _add_note() -> void:
	var n := _tune.size()
	var i := _rng.randi_range(0, 3)
	if n >= 2 and _tune[n - 1] == i and _tune[n - 2] == i:
		i = (i + _rng.randi_range(1, 3)) % 4
	_tune.append(i)


func _next_round() -> void:
	_add_note()
	_sing("Listen...")


func _sing_again() -> void:
	_sing("Once more, then...")


## The frogs croak the whole tune, then it's Pip's go from the first note.
func _sing(message: String) -> void:
	_state = "croaking"
	_played = 0
	_say(message)
	await _wait(0.8)
	var gap := maxf(min_note_time, note_time - _tune.size() * 0.03)
	for n in _tune.size():
		if _state != "croaking":
			return
		var i := _tune[n]
		_croaked = n
		pip_yaw = atan2(DIRS[i].x, DIRS[i].z)
		_croak(i, gap * 0.8)
		# His go starts while the last croak dies away, so a quick answer isn't lost.
		await _wait(gap if n < _tune.size() - 1 else gap * 0.55)
	_croaked = -1
	if _state != "croaking":  # the debug skip
		return
	_state = "yours"
	_say("Your turn, Pip!")


func _answer(i: int) -> void:
	_fart_at(i)
	if i != _tune[_played]:
		_wrong()
		return
	_played += 1
	if _played < _tune.size():
		_refresh()
		return
	_state = "croaking"
	_keep_best(_tune.size())
	if _tune.size() >= _win_at() and not _encore:
		_win()
		return
	_say("Ribbit! %s!" % _notes(_tune.size()))
	await _wait(0.45)
	_cheer(0.35)
	await _wait(0.9)
	if _state == "croaking":
		_next_round()


func _wrong() -> void:
	_state = "croaking"
	_croaked = -1
	_patience -= 1
	_sulking = true
	_say("The frogs stop and stare.")
	Feel.vibrate(0.2, 0.6, 0.5)
	await _wait(0.35)
	_play(_croaks[0], 0.6)
	await _wait(0.75)
	if _state != "croaking":
		return
	_say("It was this one.")
	_croak(_tune[_played], 0.7)
	await _wait(0.9)
	if _state != "croaking":
		return
	if _patience >= 0:
		_sulking = false
		_sing("They'll croak it again.")
		return
	_state = "over"
	MinigameLink.went_by(_tune.size() - 1 if _tune.size() > START_NOTES else 0, _win_at(), _win_at() + GREAT_MORE)
	_voice.say("bulratha", "Well. I never did.", "grumpy")
	_say("The frogs have heard enough.")


## The whole tune, frogs and Pip together, then everybody cheers.
func _win() -> void:
	MinigameLink.went_by(_tune.size(), _win_at(), _win_at() + GREAT_MORE)
	GameState.set_flag(DONE_FLAG)
	_say("All together now!")
	await _wait(1.0)
	for i in _tune:
		if _state != "croaking":
			return
		_croak(i, 0.25)
		_fart_at(i)
		await _wait(0.32)
	await _wait(0.2)
	if _state != "croaking":
		return
	pip_yaw = 0.0
	_cheer(0.6)
	_voice.say("bulratha", "Bravo, little one, bravo!", "happy")
	Feel.rumble(&"heavy")
	_state = "won"
	WinFlourish.throw(self, false)
	_say("Bravo! The pond is yours.")


## Every frog hops and croaks at once: the four notes are a chord.
func _cheer(height: float) -> void:
	for i in 4:
		_play(_croaks[i], 1.0, -7.0)
		_light(i, 0.4)
		_hop(i, height)


## A frog croaks note i: its pad lights, it puffs up and hops, and its croak plays.
func _croak(i: int, length: float) -> void:
	_play(_croaks[i])
	_light(i, length)
	_hop(i, 0.25)


## Pip turns his back on frog i and farts at it, pitched to that frog's note.
func _fart_at(i: int) -> void:
	var away: Vector3 = -DIRS[i]
	pip_yaw = atan2(away.x, away.z)
	pip_fart_again()
	var toot := PipSounds.tuned_fart()
	_play(toot[0], RATIOS[i] * float(toot[1]))
	_light(i, 0.3)
	_puff(Vector3(0, 0.45, 0) + DIRS[i] * 0.25, DIRS[i])
	if rumble > 0.0:
		Feel.vibrate(0.4 * rumble, 0.7 * rumble, 0.12)


## Waits, stopping with the pause menu. If the scene goes, so does the wait.
func _wait(seconds: float) -> void:
	var t := create_tween()
	t.tween_interval(seconds)
	await t.finished


## For probes: the right frog each time, a beat apart.
func _play_itself(delta: float) -> void:
	_auto -= delta
	if _state == "yours" and _auto <= 0.0:
		_auto = 0.4
		_answer(_tune[_played])


func _step(delta: float) -> void:
	_big.position.y = 150.0 if _on_card() else 24.0  # over the dots
	_read_stick()
	if autopilot:
		_play_itself(delta)
	if _pip_here and (_pip_clip != "pip_fart" or not _pip_anim.is_playing()):
		pip_play("pip_idle")
	_label.text = "Best: %s" % _notes(_best) if _best > 0 else ""
	_droop = move_toward(_droop, 1.0 if _sulking else 0.0, delta * 3.0)
	var rings := PackedVector3Array()
	for i in 4:
		_hop_age[i] += delta
		_lit[i] = maxf(0.0, _lit[i] - delta)
		_ring_age[i] += delta
		rings.append(Vector3(DIRS[i].x * RADIUS, DIRS[i].z * RADIUS, _ring_age[i] if _ring_age[i] < 1.4 else -1.0))
		_pose_frog(i)
		var rest := PAD_COLOUR.lerp(Color(0.6, 0.45, 0.45), _droop)
		_pad_mats[i].set_shader_parameter("base_colour", COLOURS[i] if _lit[i] > 0.0 else rest)
	if _pond_mat != null:
		_pond_mat.set_shader_parameter("rings", rings)


## A frog's place and shape, worked out afresh each frame, so hops can overlap and never add up.
func _pose_frog(i: int) -> void:
	var k := clampf(_hop_age[i] / HOP_TIME, 0.0, 1.0)
	var lift := sin(k * PI) * _hop_height[i]
	var breath := sin(Time.get_ticks_msec() * 0.0022 + i * 1.7) * 0.015
	var tall := 1.0 + breath + 0.12 * sin(k * TAU) - 0.2 * _droop
	var wide := 1.0 - breath + (0.14 if _lit[i] > 0.0 and k < 1.0 else 0.0) * sin(k * PI)
	_frogs[i].scale = Vector3(wide, tall, wide) * FROG_SCALE
	_frogs[i].position = DIRS[i] * RADIUS + Vector3(0, PAD_Y + lift, 0)


func _light(i: int, length: float) -> void:
	_lit[i] = length
	_ring_age[i] = 0.0
	if _pond_mat == null:  # the lake's own water
		_splash(DIRS[i] * RADIUS)


func _hop(i: int, height: float) -> void:
	_hop_age[i] = 0.0
	_hop_height[i] = height


func _keep_best(n: int) -> void:
	if n > _best:
		_best = n
		GameState.set_flag(BEST_FLAG, n)


# --- Words and marks ---

func _words() -> String:
	var talk := _button(&"talk")
	match _state:
		"idle":
			return "The frogs croak a tune. Fart it back, frog by frog, with %s.\n%s: start%s" % [_move_name(), talk, _leave_words()]
		"yours":
			return "Fart at each frog with %s     %s: hear it again" % [_move_name(), talk]
		"won":
			return "%s: play an encore%s" % [talk, _leave_words()]
		"over":
			var got := "You got to %s.\n" % _notes(_tune.size() - 1) if _tune.size() > START_NOTES else ""
			return "%s%s: try again%s" % [got, talk, _leave_words()]
	return ""


func _move_name() -> String:
	return "the stick or D-pad" if _pad else "the arrow keys"


## An arrow over each frog in its colour, a dot for each note of the tune, and a lily for each slip still forgiven.
func _draw_hud() -> void:
	if _state in ["idle", "over", "won", "coming"]:
		return
	for i in 4:
		# Over the frog's head; the near frog's sits beside it, clear of Pip and the words below.
		var spot := DIRS[i] * RADIUS + (Vector3(0, 1.65, 0) if i != 3 else Vector3(0.95, 0.7, 0))
		var on := _lit[i] > 0.0
		_draw_arrow(on_screen(spot), Vector2(DIRS[i].x, DIRS[i].z), 40.0 if on else 30.0,
			COLOURS[i] if on or _state == "yours" else COLOURS[i].darkened(0.35))
	var shown := _tune.size()
	var step := minf(46.0, 1100.0 / maxf(shown, 1.0))
	for n in shown:
		var at := Vector2(960.0 + (n - (shown - 1) / 2.0) * step, 146.0)
		var filled := n < _played or n == _croaked
		if n == _croaked or (n == _played and _state == "yours"):  # where the tune has got to
			_hud.draw_circle(at, step * 0.33 + 10.0, Color.WHITE)
		_hud.draw_circle(at, step * 0.33 + 5.0, Color(0.16, 0.1, 0.09))
		_hud.draw_circle(at, step * 0.33, COLOURS[_tune[n]] if filled else Color(0.85, 0.9, 0.85, 0.55))
	for n in _allowed:
		_draw_lily(Vector2(74.0 + n * 62.0, 116.0), n < _patience)


func _draw_arrow(at: Vector2, dir: Vector2, size: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(1, 0), Vector2(0, 0.95), Vector2(0, 0.4), Vector2(-0.9, 0.4), Vector2(-0.9, -0.4),
			Vector2(0, -0.4), Vector2(0, -0.95)]:
		points.append(at + p.rotated(dir.angle()) * size)
	_hud.draw_colored_polygon(points, colour)
	points.append(points[0])
	points.append(points[1])
	_hud.draw_polyline(points, Color(0.16, 0.1, 0.09), 6.0, true)


func _draw_lily(at: Vector2, open: bool) -> void:
	for k in 6:
		var a := k * TAU / 6.0
		var petal := at + Vector2(cos(a), sin(a)) * 14.0
		_hud.draw_circle(petal, 12.0, Color(0.16, 0.1, 0.09, 1.0 if open else 0.35))
	if not open:
		return
	for k in 6:
		var a := k * TAU / 6.0
		_hud.draw_circle(at + Vector2(cos(a), sin(a)) * 14.0, 9.0, Color(1.0, 0.86, 0.92))
	_hud.draw_circle(at, 8.0, Color(1.0, 0.82, 0.3))


# --- Building the pieces ---

## A lily pad with its notch, and a dark one a little bigger under it for the line. Returns the pad's paint.
func _lily(at: Vector3, radius: float, notch: float, colour: Color, on: Node3D = self) -> ShaderMaterial:
	var mat := _flat(colour)
	for under: bool in [true, false]:
		var pad := MeshInstance3D.new()
		pad.mesh = _lily_mesh(radius + (0.04 if under else 0.0))
		pad.position = at - Vector3(0, 0.012 if under else 0.0, 0)
		pad.rotation.y = notch
		pad.material_override = _flat(Color(0.16, 0.1, 0.09)) if under else mat
		on.add_child(pad)
	return mat


func _lily_mesh(radius: float) -> ArrayMesh:
	const STEPS := 40
	const NOTCH := 0.3  # half the notch's angle
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in STEPS:
		var a := lerpf(NOTCH, TAU - NOTCH, float(k) / STEPS)
		var b := lerpf(NOTCH, TAU - NOTCH, float(k + 1) / STEPS)
		st.add_vertex(Vector3(radius * 0.25, 0, 0))
		st.add_vertex(Vector3(cos(a), 0, sin(a)) * radius)
		st.add_vertex(Vector3(cos(b), 0, sin(b)) * radius)
	return st.commit()


## A croak, synthesised: a buzzy tone at the note that pulses three times, like a ribbit.
func _make_croak(hz: float) -> AudioStreamWAV:
	var rate := 22050
	var length := 0.38
	var data := PackedByteArray()
	data.resize(int(rate * length) * 2)
	var phase := 0.0
	for n in int(rate * length):
		var t := float(n) / rate
		var bend := 1.0 + 0.08 * sin(t * 30.0)
		phase += hz * bend / rate
		var saw := fmod(phase, 1.0) * 2.0 - 1.0
		var pulse := maxf(0.0, sin(t * TAU * 8.0)) ** 0.6
		var env := minf(1.0, t * 40.0) * clampf((length - t) * 8.0, 0.0, 1.0)
		var v := int(clampf(saw * pulse * env * 0.5, -1.0, 1.0) * 32767.0)
		data.encode_s16(n * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _make_frog(skin_path: String) -> Node3D:
	var frog := FROG.instantiate() as Node3D
	var anim := frog.get_node("AnimationPlayer") as AnimationPlayer
	anim.play(anim.get_animation_list()[0])
	anim.seek(0.0, true)
	anim.pause()
	frog.scale = Vector3.ONE * FROG_SCALE
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", 0.025 / FROG_SCALE)
	var skin: Texture2D = load(skin_path) if skin_path != "" else null
	for mi: MeshInstance3D in frog.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(k)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if skin:
				mat.set_shader_parameter("base_tex", skin)
			elif src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				mat.set_shader_parameter("base_tex", (src as BaseMaterial3D).albedo_texture)
			else:
				mat.set_shader_parameter("use_texture", false)
			mat.next_pass = hull
			mi.set_surface_override_material(k, mat)
	return frog


func _notes(n: int) -> String:
	return "1 note" if n == 1 else "%d notes" % n
