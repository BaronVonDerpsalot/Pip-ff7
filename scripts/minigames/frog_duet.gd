extends Node3D
## Minigame prototype (Later: Minigames, throwaway): the frog fart duet, a Simon Says. Four frogs sit round Pip
## on lily pads, one for each direction. They croak a tune, one note longer each round; Pip turns his back on
## each frog in turn and farts the tune back at it. Get it wrong and the frogs stop and stare.
## Frogs are the creature kit's frog in four skins, dressed like the lineup (toon fill, hull lines); Pip is his
## live model playing his real fart action. Croaks are synthesised; Pip's farts are fart.wav pitched to the note.
## Not part of the game: open scenes/minigames/frog_duet.tscn and run it (F6).
## Controls: talk (pad A, Space, Enter) starts; move_* (d-pad, stick, WASD, arrows) farts at that frog.

const FROG := preload("res://assets/creatures/frog/frog_live.glb")
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const FART_SOUND := preload("res://assets/pip/fart.wav")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const SKINS := [
	"", # the frog's own
	"res://assets/creatures/frog/skins/croaksworth.png",
	"res://assets/creatures/frog/skins/bulratha.png",
	"res://assets/creatures/frog/skins/spawnbury.png",
]
## Directions in frog order (W, N, E, S), the input action for each, and each frog's note (a major chord and
## the octave: the pitch ratio Pip's fart is played at, and the croak's frequency).
const ACTIONS := ["move_left", "move_up", "move_right", "move_down"]
const DIRS := [Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1)]
const RATIOS := [1.0, 1.26, 1.5, 2.0]
const BASE_HZ := 130.8  # C3

## Seconds per note when the frogs croak, at the start and at its quickest.
@export var note_time := 0.7
@export var min_note_time := 0.35
## Pad rumble per fart (0 = none).
@export_range(0.0, 1.0) var rumble := 1.0

const RADIUS := 2.6

var _rng := RandomNumberGenerator.new()
var _frogs: Array[Node3D] = []
var _pads: Array[MeshInstance3D] = []
var _pad_mats: Array[ShaderMaterial] = []
var _croaks: Array[AudioStreamWAV] = []
var _pip: Node3D
var _pip_anim: AnimationPlayer
var _pip_yaw := 0.0
var _hull: ShaderMaterial
var _tune: Array[int] = []
var _played := 0
var _state := "idle"    # idle, croaking, yours, wrong
var _best := 0
var _label: Label
var _big: Label
var _fart_clock := 10.0


func _ready() -> void:
	_rng.randomize()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.78, 0.86)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 5.2, 7.6), Vector3(0, 0.2, -0.5), Vector3.UP)

	var pond := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	pond.mesh = pm
	pond.material_override = _flat(Color(0.3, 0.52, 0.55))
	add_child(pond)
	# A few spare lily pads drifting round the edge, for the pond.
	for k in 14:
		var a := k * TAU / 14.0 + _rng.randf() * 0.3
		var r := _rng.randf_range(4.2, 7.0)
		var deco := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = _rng.randf_range(0.3, 0.6)
		dm.bottom_radius = dm.top_radius
		dm.height = 0.04
		deco.mesh = dm
		deco.position = Vector3(cos(a) * r, 0.02, sin(a) * r * 0.7)
		deco.material_override = _flat(Color(0.33, 0.55, 0.3))
		add_child(deco)

	_hull = ShaderMaterial.new()
	_hull.shader = HULL
	for i in 4:
		var at: Vector3 = DIRS[i] * RADIUS
		_add_pad(at, i)
		var frog := _make_frog(SKINS[i])
		add_child(frog)
		frog.look_at_from_position(at + Vector3(0, 0.06, 0), Vector3(0, 0.06, 0), Vector3.UP, true)
		frog.scale = Vector3.ONE * 1.1
		_frogs.append(frog)
		_croaks.append(_make_croak(BASE_HZ * RATIOS[i]))
	_add_pad(Vector3.ZERO, -1)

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

	var layer := CanvasLayer.new()
	add_child(layer)
	_label = _make_label(46, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_big = _make_label(64, 16)
	_big.position = Vector2(0, 40)
	_big.size = Vector2(1920, 300)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_big.text = "The frogs want a duet.\nPress A to start"
	_update_label()
	if DebugMenu.enabled():
		_add_skip_button(layer)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if (_state == "idle" or _state == "wrong") and event.is_action_pressed("talk"):
		_tune.clear()
		_next_round()
		return
	if _state != "yours":
		return
	for i in 4:
		if event.is_action_pressed(ACTIONS[i]):
			_answer(i)
			return


func _next_round() -> void:
	_tune.append(_rng.randi_range(0, 3))
	_played = 0
	_state = "croaking"
	_big.text = "Listen..."
	_update_label()
	var gap := maxf(min_note_time, note_time - _tune.size() * 0.03)
	await get_tree().create_timer(0.8).timeout
	for i in _tune:
		_croak(i, gap * 0.8)
		await get_tree().create_timer(gap).timeout
	_state = "yours"
	_big.text = "Your turn, Pip!"


func _answer(i: int) -> void:
	_fart_at(i)
	if i != _tune[_played]:
		_wrong()
		return
	_played += 1
	if _played == _tune.size():
		_state = "croaking"
		_best = maxi(_best, _tune.size())
		_update_label()
		_big.text = "Ribbit! (%s)" % _notes(_tune.size())
		for f in _frogs:
			_hop(f, 0.35)
		await get_tree().create_timer(1.1).timeout
		_next_round()


func _wrong() -> void:
	_state = "wrong"
	_best = maxi(_best, _tune.size() - 1)
	_update_label()
	_big.text = "The frogs stop and stare.\n%s. A to try again" % _notes(_tune.size() - 1)
	# Every frog turns to look straight at Pip, then droops.
	for f in _frogs:
		var t := create_tween()
		t.tween_property(f, "scale", Vector3(1.0, 0.8, 1.0) * f.scale.x, 0.4)
	for k in 4:
		_pad_mats[k].set_shader_parameter("base_colour", Color(0.6, 0.45, 0.45))
	Feel.vibrate(0.2, 0.6, 0.5)
	await get_tree().create_timer(0.8).timeout
	for f in _frogs:
		create_tween().tween_property(f, "scale", Vector3.ONE * f.scale.x, 0.3)
	for k in 4:
		_pad_mats[k].set_shader_parameter("base_colour", Color(0.38, 0.62, 0.32))


## A frog croaks note i: its pad lights, it puffs up and hops, and its croak plays.
func _croak(i: int, length: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _croaks[i]
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	_light(i, length)
	_hop(_frogs[i], 0.25)


## Pip turns his back on frog i and farts at it, pitched to that frog's note.
func _fart_at(i: int) -> void:
	var away: Vector3 = -DIRS[i]
	_pip_yaw = atan2(away.x, away.z)
	_pip_anim.stop()
	_pip_anim.play("pip_fart")
	_fart_clock = 0.0
	var player := AudioStreamPlayer.new()
	player.stream = FART_SOUND
	player.pitch_scale = RATIOS[i]
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	_light(i, 0.3)
	_puff(DIRS[i])
	if rumble > 0.0:
		Feel.vibrate(0.4 * rumble, 0.7 * rumble, 0.12)


func _process(delta: float) -> void:
	_pip.rotation.y = rotate_toward(_pip.rotation.y, _pip_yaw, 18.0 * delta)
	_fart_clock += delta
	if not _pip_anim.is_playing():
		_pip_anim.play("pip_idle")


func _light(i: int, length: float) -> void:
	_pad_mats[i].set_shader_parameter("base_colour", Color(1.0, 0.9, 0.45))
	await get_tree().create_timer(length).timeout
	if _state != "wrong":
		_pad_mats[i].set_shader_parameter("base_colour", Color(0.38, 0.62, 0.32))


func _hop(frog: Node3D, height: float) -> void:
	var base := frog.position
	var s := frog.scale
	var t := create_tween()
	t.tween_property(frog, "scale", Vector3(s.x * 1.15, s.y * 0.85, s.z * 1.15), 0.06)
	t.tween_property(frog, "scale", s, 0.08)
	t.parallel().tween_property(frog, "position", base + Vector3(0, height, 0), 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(frog, "position", base, 0.14).set_ease(Tween.EASE_IN)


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


func _add_pad(at: Vector3, i: int) -> void:
	var pad := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75 if i >= 0 else 0.65
	cyl.bottom_radius = cyl.top_radius
	cyl.height = 0.06
	pad.mesh = cyl
	pad.position = at + Vector3(0, 0.03, 0)
	var mat := _flat(Color(0.38, 0.62, 0.32))
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", 0.02)
	mat.next_pass = hull
	pad.material_override = mat
	add_child(pad)
	if i >= 0:
		_pads.append(pad)
		_pad_mats.append(mat)


func _make_frog(skin_path: String) -> Node3D:
	var frog := FROG.instantiate() as Node3D
	var anim := frog.get_node("AnimationPlayer") as AnimationPlayer
	anim.play(anim.get_animation_list()[0])
	anim.seek(0.0, true)
	anim.pause()
	frog.scale = Vector3.ONE * 1.1
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", 0.025 / 1.1)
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


func _update_label() -> void:
	_label.text = "Notes: %d     Best: %d" % [_tune.size(), _best]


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
	GameState.set_flag("frog_duet_done")
	if MinigameLink.active():
		MinigameLink.leave()
	else:
		get_tree().quit()
