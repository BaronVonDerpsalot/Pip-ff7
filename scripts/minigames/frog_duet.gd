extends Node3D
## The frog fart duet, a Simon Says. Four frogs sit round Pip on lily pads, one for each direction. They croak a
## tune, one note longer each round; Pip turns his back on each frog in turn and farts the tune back at it.
## He starts with two notes and wins at WIN_NOTES. The frogs forgive PATIENCE wrong notes, croaking the tune again
## after each; the one after that ends the duet. After a win he can carry on for an encore, which has no end.
## Frogs are the creature kit's frog in four skins, dressed like the lineup (toon fill, hull lines); Pip is his
## live model playing his real fart action. Croaks are synthesised; Pip's farts are fart.wav pitched to the note;
## the frogs' cheers and grumbles are Bulratha's voice.
## Started by the frog on the lily pad (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: talk starts, plays again and asks to hear the tune again; move_* farts at that frog; ui_cancel leaves
## from the first and last cards (held, it leaves at any time: MinigameLink).
## Every wait goes through `_wait`, which stops with the pause menu and dies with the scene.

const FROG := preload("res://assets/creatures/frog/frog_live.glb")
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const FART_SOUND := preload("res://assets/pip/fart.wav")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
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
## Wrong notes the frogs forgive.
const PATIENCE := 3
const RADIUS := 2.6
const FROG_SCALE := 1.1
## The stick counts as pushed past STICK_ON, and must come back inside STICK_OFF before it counts again.
const STICK_ON := 0.6
const STICK_OFF := 0.4
const HOP_TIME := 0.3
## The best tune so far, kept in the save.
const BEST_FLAG := "frog_duet_best"
const DONE_FLAG := "frog_duet_done"

## Seconds per note when the frogs croak, at the start and at its quickest.
@export var note_time := 0.7
@export var min_note_time := 0.4
## Pad rumble per fart (0 = none).
@export_range(0.0, 1.0) var rumble := 1.0

var _rng := RandomNumberGenerator.new()
var _frogs: Array[Node3D] = []
var _pad_mats: Array[ShaderMaterial] = []
var _croaks: Array[AudioStreamWAV] = []
var _pond_mat: ShaderMaterial
var _camera: Camera3D
var _pip: Node3D
var _pip_anim: AnimationPlayer
var _pip_yaw := 0.0
var _hull: ShaderMaterial
var _tune: Array[int] = []
var _played := 0
## idle (the first card), croaking (the frogs' go, or a pause between goes), yours, won, over, leaving
var _state := "idle"
var _patience := PATIENCE
var _best := 0
var _encore := false
var _pad := false          # whether the player last touched a pad: prompts follow
var _stick_ready := false  # false until the stick has been at rest once
var _message := ""
var _label: Label
var _big: Label
var _hint: Label
var _marks: Control
var _voice: Babble
# Per frog: seconds since its last hop, how high, seconds of light left, seconds since its ring, and its droop (0..1).
var _hop_age: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _hop_height: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lit: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _ring_age: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _droop := 0.0
var _sulking := false


func _ready() -> void:
	_rng.randomize()
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_pad = not Input.get_connected_joypads().is_empty()
	_build_pond()
	_build_cast()
	_build_hud()
	_voice = Babble.new()
	add_child(_voice)
	_say("The frogs want a duet!")


func _build_pond() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.33, 0.42)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_camera = Camera3D.new()
	_camera.fov = 42.0
	add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 7.0, 7.4), Vector3(0, 0.1, -0.35), Vector3.UP)

	var pond := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	pond.mesh = pm
	_pond_mat = ShaderMaterial.new()
	_pond_mat.shader = POND
	pond.material_override = _pond_mat
	add_child(pond)
	# A few spare lily pads drifting round the edge, for the pond.
	for k in 14:
		var a := k * TAU / 14.0 + _rng.randf() * 0.3
		var r := _rng.randf_range(4.4, 7.0)
		_lily(Vector3(cos(a) * r, 0.02, sin(a) * r * 0.7), _rng.randf_range(0.3, 0.6), _rng.randf() * TAU, Color(0.27, 0.5, 0.32))


func _build_cast() -> void:
	_hull = ShaderMaterial.new()
	_hull.shader = HULL
	for i in 4:
		var at: Vector3 = DIRS[i] * RADIUS
		_pad_mats.append(_lily(at + Vector3(0, 0.03, 0), 0.8, atan2(-DIRS[i].z, DIRS[i].x) + 0.9, PAD_COLOUR))
		var frog := _make_frog(SKINS[i])
		add_child(frog)
		frog.look_at_from_position(at + Vector3(0, 0.06, 0), Vector3(0, 0.06, 0), Vector3.UP, true)
		_frogs.append(frog)
		_croaks.append(_make_croak(BASE_HZ * RATIOS[i]))
	_lily(Vector3(0, 0.03, 0), 0.7, 0.7, PAD_COLOUR)

	_pip = PIP.instantiate() as Node3D
	var s := 1.3 / 4.82
	_pip.scale = Vector3.ONE * s
	_pip.position = Vector3(0, 0.06, 0)
	_hull.set_shader_parameter("thickness", 0.025 / s)
	_dress_pip(_pip)
	add_child(_pip)
	_pip_anim = _pip.get_node("AnimationPlayer") as AnimationPlayer
	_pip_anim.get_animation("pip_idle").loop_mode = Animation.LOOP_LINEAR
	_pip_anim.get_animation("pip_fart").loop_mode = Animation.LOOP_NONE
	_pip_anim.play("pip_idle")


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_marks = Control.new()
	_marks.size = Vector2(1920, 1080)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	layer.add_child(_marks)
	_label = _make_label(40, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_big = _make_label(64, 16)
	_big.position = Vector2(0, 24)
	_big.size = Vector2(1920, 90)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_hint = _make_label(38, 12)
	_hint.position = Vector2(0, 930)
	_hint.size = Vector2(1920, 130)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	layer.add_child(_hint)
	if DebugMenu.enabled():
		_add_skip_button(layer)


## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	# The stick is read in _process: it sends an event for every wobble, and each would count as another fart.
	if event.is_echo() or event is InputEventJoypadMotion or ScreenChanger.busy:
		return
	if event.is_action_pressed("talk"):
		match _state:
			"idle", "over":
				_start()
			"won":
				_start_encore()
			"yours":
				_sing_again()
		return
	if event.is_action_pressed("ui_cancel") and _state in ["idle", "won", "over"] and MinigameLink.active():
		_state = "leaving"
		MinigameLink.leave()
		return
	for i in 4:
		if event.is_action_pressed(ACTIONS[i]):
			_stick_ready = false  # _process sees this press too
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
	_patience = PATIENCE
	_encore = false
	_sulking = false
	while _tune.size() < START_NOTES - 1:
		_add_note()
	_next_round()


func _start_encore() -> void:
	_patience = PATIENCE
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
	for i in _tune:
		if _state != "croaking":
			return
		_pip_yaw = atan2(DIRS[i].x, DIRS[i].z)
		_croak(i, gap * 0.8)
		await _wait(gap)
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
	if _tune.size() == WIN_NOTES and not _encore:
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
	_patience -= 1
	_sulking = true
	_say("The frogs stop and stare.")
	Feel.vibrate(0.2, 0.6, 0.5)
	await _wait(0.35)
	_play(_croaks[0], 0.6)
	await _wait(0.9)
	if _state != "croaking":
		return
	if _patience >= 0:
		_sulking = false
		_sing("They'll croak it again.")
		return
	_state = "over"
	_voice.say("bulratha", "Well. I never did.", "grumpy")
	_say("The frogs have heard enough.")


## The whole tune, frogs and Pip together, then everybody cheers.
func _win() -> void:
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
	_pip_yaw = 0.0
	_cheer(0.6)
	_voice.say("bulratha", "Bravo, little one, bravo!", "happy")
	Feel.rumble(&"heavy")
	_state = "won"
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
	_pip_yaw = atan2(away.x, away.z)
	_pip_anim.stop()
	_pip_anim.play("pip_fart")
	_play(FART_SOUND, RATIOS[i])
	_light(i, 0.3)
	_puff(DIRS[i])
	if rumble > 0.0:
		Feel.vibrate(0.4 * rumble, 0.7 * rumble, 0.12)


func _play(stream: AudioStream, pitch := 1.0, volume_db := 0.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


## Waits, stopping with the pause menu. If the scene goes, so does the wait.
func _wait(seconds: float) -> void:
	var t := create_tween()
	t.tween_interval(seconds)
	await t.finished


func _process(delta: float) -> void:
	_read_stick()
	_pip.rotation.y = rotate_toward(_pip.rotation.y, _pip_yaw, 18.0 * delta)
	if not _pip_anim.is_playing():
		_pip_anim.play("pip_idle")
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
	_pond_mat.set_shader_parameter("rings", rings)
	_marks.queue_redraw()


## A frog's place and shape, worked out afresh each frame, so hops can overlap and never add up.
func _pose_frog(i: int) -> void:
	var k := clampf(_hop_age[i] / HOP_TIME, 0.0, 1.0)
	var lift := sin(k * PI) * _hop_height[i]
	var breath := sin(Time.get_ticks_msec() * 0.0022 + i * 1.7) * 0.015
	var tall := 1.0 + breath + 0.12 * sin(k * TAU) - 0.2 * _droop
	var wide := 1.0 - breath + (0.14 if _lit[i] > 0.0 and k < 1.0 else 0.0) * sin(k * PI)
	_frogs[i].scale = Vector3(wide, tall, wide) * FROG_SCALE
	_frogs[i].position = DIRS[i] * RADIUS + Vector3(0, 0.06 + lift, 0)


func _light(i: int, length: float) -> void:
	_lit[i] = length
	_ring_age[i] = 0.0


func _hop(i: int, height: float) -> void:
	_hop_age[i] = 0.0
	_hop_height[i] = height


func _keep_best(n: int) -> void:
	if n > _best:
		_best = n
		GameState.set_flag(BEST_FLAG, n)


# --- Words and marks ---

func _say(message: String) -> void:
	_message = message
	_refresh()


func _refresh() -> void:
	_big.text = _message
	_label.text = "Best: %s" % _notes(_best) if _best > 0 else ""
	var talk := _talk_name()
	var leave := "B" if _pad else "Esc"
	match _state:
		"idle":
			_hint.text = "The frogs croak a tune. Fart it back, frog by frog, with %s.\n%s: start" % [_move_name(), talk]
		"yours":
			_hint.text = "Fart at each frog with %s\n%s: hear it again" % [_move_name(), talk]
		"won":
			_hint.text = "%s: play an encore%s" % [talk, "     %s: leave" % leave if MinigameLink.active() else ""]
		"over":
			var got := "You got to %s.\n" % _notes(_tune.size() - 1) if _tune.size() > START_NOTES else ""
			_hint.text = "%s%s: try again%s" % [got, talk, "     %s: leave" % leave if MinigameLink.active() else ""]
		_:
			_hint.text = ""


## The button or key for talk, as the player has it set. Space is the easiest of the keys to find.
func _talk_name() -> String:
	var names := GameSettings.binding_name(&"talk", _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _move_name() -> String:
	return "the stick or D-pad" if _pad else "the arrow keys"


## An arrow over each frog in its colour, a dot for each note of the tune, and a lily for each slip still forgiven.
func _draw_marks() -> void:
	for i in 4:
		# Over the frog's head; the near frog's sits beside it, clear of Pip and the words below.
		var spot := DIRS[i] * RADIUS + (Vector3(0, 1.65, 0) if i != 3 else Vector3(0.95, 0.7, 0))
		var on := _lit[i] > 0.0
		_draw_arrow(_camera.unproject_position(spot), Vector2(DIRS[i].x, DIRS[i].z), 40.0 if on else 30.0,
			COLOURS[i] if on or _state in ["yours", "idle"] else COLOURS[i].darkened(0.35))
	if _state == "idle":
		return
	var shown := _tune.size()
	var step := minf(46.0, 1100.0 / maxf(shown, 1.0))
	for n in shown:
		var at := Vector2(960.0 + (n - (shown - 1) / 2.0) * step, 146.0)
		_marks.draw_circle(at, step * 0.33 + 5.0, Color(0.16, 0.1, 0.09))
		var filled := n < _played or _state == "won"
		_marks.draw_circle(at, step * 0.33, COLOURS[_tune[n]] if filled else Color(0.85, 0.9, 0.85, 0.55))
	for n in PATIENCE:
		_draw_lily(Vector2(74.0 + n * 62.0, 116.0), n < _patience)


func _draw_arrow(at: Vector2, dir: Vector2, size: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(1, 0), Vector2(0, 0.95), Vector2(0, 0.4), Vector2(-0.9, 0.4), Vector2(-0.9, -0.4),
			Vector2(0, -0.4), Vector2(0, -0.95)]:
		points.append(at + p.rotated(dir.angle()) * size)
	_marks.draw_colored_polygon(points, colour)
	points.append(points[0])
	points.append(points[1])
	_marks.draw_polyline(points, Color(0.16, 0.1, 0.09), 6.0, true)


func _draw_lily(at: Vector2, open: bool) -> void:
	for k in 6:
		var a := k * TAU / 6.0
		var petal := at + Vector2(cos(a), sin(a)) * 14.0
		_marks.draw_circle(petal, 12.0, Color(0.16, 0.1, 0.09, 1.0 if open else 0.35))
	if not open:
		return
	for k in 6:
		var a := k * TAU / 6.0
		_marks.draw_circle(at + Vector2(cos(a), sin(a)) * 14.0, 9.0, Color(1.0, 0.86, 0.92))
	_marks.draw_circle(at, 8.0, Color(1.0, 0.82, 0.3))


# --- Building the pieces ---

## A lily pad with its notch, and a dark one a little bigger under it for the line. Returns the pad's paint.
func _lily(at: Vector3, radius: float, notch: float, colour: Color) -> ShaderMaterial:
	var mat := _flat(colour)
	for under: bool in [true, false]:
		var pad := MeshInstance3D.new()
		pad.mesh = _lily_mesh(radius + (0.04 if under else 0.0))
		pad.position = at - Vector3(0, 0.012 if under else 0.0, 0)
		pad.rotation.y = notch
		pad.material_override = _flat(Color(0.16, 0.1, 0.09)) if under else mat
		add_child(pad)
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


func _puff(toward: Vector3) -> void:
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.amount = 24
	puff.lifetime = 1.2
	puff.explosiveness = 0.9
	puff.direction = toward + Vector3(0, 0.3, 0)
	puff.spread = 25.0
	puff.initial_velocity_min = 1.5
	puff.initial_velocity_max = 3.0
	puff.gravity = Vector3(0, 0.3, 0)
	puff.damping_min = 2.0
	puff.damping_max = 3.0
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.3
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	puff.mesh = mesh
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.8, 0.42, 0.7))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	puff.color_ramp = fade
	puff.position = Vector3(0, 0.45, 0) + toward * 0.25
	add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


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


func _dress_pip(node: Node) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(k)
			var mat_name := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if mat_name.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif mat_name == "pip_brow":
				mat.set_shader_parameter("base_tex", PIP_BROW)
			else:
				mat.set_shader_parameter("base_tex", PIP_BODY)
				mat.next_pass = _hull
			mi.set_surface_override_material(k, mat)


func _flat(colour: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("use_texture", false)
	mat.set_shader_parameter("base_colour", colour)
	return mat


func _notes(n: int) -> String:
	return "1 note" if n == 1 else "%d notes" % n


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	l.add_theme_constant_override("outline_size", outline)
	return l


## Debug only: a button that counts the duet as done and carries on. From the world it flags the duet as played and
## brings Pip back (MinigameLink); run on its own (F6) it just closes the scene.
func _add_skip_button(layer: CanvasLayer) -> void:
	var b := Button.new()
	b.text = "Skip (debug)"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 34)
	b.position = Vector2(1920 - 330, 30)
	b.size = Vector2(290, 70)
	b.pressed.connect(_skip)
	layer.add_child(b)


func _skip() -> void:
	_state = "skipped"
	GameState.set_flag(DONE_FLAG)
	if MinigameLink.active():
		MinigameLink.leave()
	else:
		get_tree().quit()
