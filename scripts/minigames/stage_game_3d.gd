class_name StageGame3D
extends Minigame3D
## What the music games share now they are played in the 3D world: Pip (the world's own, or one built for the arena),
## the cards and prompts, a flat layer that draws bars and words over things in the world, sounds, puffs, bursts,
## screen shake and the debug skip. A game fills in `_build`, `_view`, `_talk`, `_step`, `_draw_hud` and `_words`.
## The game's own space is the stage: +z is toward the camera and the crowd, -z away from it, metres, feet at y 0.
## Which square a game is played on is `stage` in data/minigames/spots.json (docs/recipes/minigames-3d.md).

const SIZE := Vector2(1920, 1080)
const INK := Color(0.16, 0.1, 0.09)
const GOLD := Color(1.0, 0.8, 0.35)
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const MURMUR := preload("res://assets/audio/ambience/crowd_murmur.ogg")
## As tall as he is in the districts.
const PIP_SCALE := 0.235

## Pad rumble per fart (0 = none).
@export_range(0.0, 1.0) var rumble := 1.0
## Plays itself (for checking the scene, and for probes).
@export var autopilot := false

## idle (the first card), playing, won, over, leaving. Games may add their own in between.
var _state := "idle"
## Set in the save once the game has been won.
var _done_flag := ""
var _clock := 0.0           # runs in every state
var _message := ""
var _pad := false           # whether the player last touched a pad: prompts follow
var _rng := RandomNumberGenerator.new()
var _hud: Node2D
var _hud_layer: CanvasLayer
var _big: Label
var _hint: Label
var _font: Font
var _murmur: AudioStreamPlayer
var _murmur_level := 0.0    # 0..1: how loud the crowd murmurs
var _voice: Babble
var _popups: Array[Dictionary] = []  # {text, pos (stage) or at (screen), colour, age, life}
var _plate: StyleBoxFlat
var _shake := 0.0

## Pip: where he stands on the stage, which way he faces (0 is toward the camera), and how he is stretched and leant.
var pip: Node3D
var pip_at := Vector3.ZERO
var pip_yaw := PI
var pip_lean := 0.0
var pip_tall := 1.0
var _pip_turn := PI         # what he shows: eases to pip_yaw
var _pip_anim: AnimationPlayer
var _pip_face: PipFace
var _pip_size := Vector3.ONE
var _pip_clip := ""
## False until he has walked to his place (MinigamePlace); the game leaves him alone till then.
var _pip_here := false
var _built_pip := false


## Fills the stage: called once, with the host, Pip and the HUD ready.
func _build() -> void:
	pass


## Where the camera goes, as `camera_mark` (which adds the shake).
func _view() -> Dictionary:
	return {"position": Vector3(0, 6.5, 10.0), "look_at": Vector3(0, 0.6, -2.0), "fov": 46.0, "glide": 1.3}


## `talk` was pressed: start, go again, play on.
func _talk() -> void:
	pass


## Any other press, not an echo and not while leaving.
func _press_event(_event: InputEvent) -> void:
	pass


func _step(_delta: float) -> void:
	pass


## Draws on `_hud`, in screen pixels (1920 x 1080). Pop-ups go on top by themselves.
func _draw_hud() -> void:
	pass


## The line under the message for the state it is in.
func _words() -> String:
	return ""


## States in which a card is up: a tap of ui_cancel leaves.
func _on_card() -> bool:
	return _state in ["idle", "won", "over"]


func enter(p_host: Node, p_anchor: Transform3D) -> void:
	super.enter(p_host, p_anchor)
	_rng.randomize()
	_pad = not Input.get_connected_joypads().is_empty()
	_font = UIStyle.menu_font()
	_setup_pip()
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 20
	add_child(_hud_layer)
	_hud = Node2D.new()
	_hud.draw.connect(_draw_all)
	_hud_layer.add_child(_hud)
	_big = _make_label(64, 16)
	_big.position = Vector2(0, 150)
	_hud_layer.add_child(_big)
	_hint = _make_label(36, 12)
	_hint.position = Vector2(0, 246)
	_hud_layer.add_child(_hint)
	if DebugMenu.enabled():
		_add_skip_button()
	_murmur = AudioStreamPlayer.new()
	_murmur.stream = MURMUR
	_murmur.bus = GameSettings.bus("Effects")
	_murmur.volume_db = Music.SILENT_DB
	_murmur.finished.connect(_murmur.play)
	add_child(_murmur)
	_murmur.play()
	_voice = Babble.new()
	add_child(_voice)
	_build()
	if place_pip == null:
		pip_arrived()


func exit() -> Dictionary:
	_state = "leaving"
	if place_pip != null and is_instance_valid(pip):
		pip.scale = _pip_size
		pip.rotation.x = 0.0
		pip.rotation.z = 0.0
		_pip_anim.speed_scale = 1.0
		_pip_anim.play("pip_idle")
		if _pip_face != null:
			_pip_face.fidgets = true
	return {}


func camera_mark() -> Dictionary:
	var mark := _view()
	if _shake > 0.0:
		mark["position"] += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _shake * 0.12
	return mark


## Once he's on the stage the game moves Pip itself, and the district leaves him alone.
func drives_pip() -> bool:
	return _pip_here


## MinigamePlace: he has walked to the anchor.
func pip_arrived() -> void:
	if place_pip != null:
		pip_at = to_local(pip.global_position)
		pip_at.y = 0.0
		_pip_turn = pip.global_rotation.y - global_rotation.y
	_pip_here = true
	_pip_clip = ""


## The ground's height under a point of the stage, in the stage's own space.
func ground(x: float, z: float) -> float:
	if host == null or not host.has_method("ground_y"):
		return 0.0
	var g := global_transform * Vector3(x, 0, z)
	return float(host.call("ground_y", g.x, g.z)) - global_position.y


func _process(delta: float) -> void:
	_clock += delta
	_shake = maxf(0.0, _shake - delta * 3.0)
	_step(delta)
	_pose_pip(delta)
	for p in _popups:
		p.age += delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return p.age < p.life)
	_murmur.volume_db = move_toward(_murmur.volume_db, linear_to_db(maxf(_murmur_level, 0.0001)), delta * 60.0)
	_hud.queue_redraw()


# --- Input ---

## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		if _hint != null:
			_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or ScreenChanger.busy or _state == "leaving":
		return
	if event.is_action_pressed("ui_cancel"):
		# While playing it has to be held, which MinigameLink watches.
		if _on_card() and MinigameLink.active():
			get_viewport().set_input_as_handled()  # or the world behind opens its pause menu
			_state = "leaving"
			MinigameLink.leave()
		return
	if event.is_action_pressed("talk"):
		_talk()
		return
	_press_event(event)


# --- Pip ---

func _setup_pip() -> void:
	pip = place_pip
	if pip == null:
		_built_pip = true
		pip = PIP.instantiate() as Node3D
		pip.scale = Vector3.ONE * PIP_SCALE
		_dress_pip(pip)
		add_child(pip)
		_shadow(pip, 0.45 / PIP_SCALE)
	_pip_size = pip.scale
	_pip_anim = pip.get_node("AnimationPlayer") as AnimationPlayer
	_pip_face = PipFace.of(pip) if place_pip != null else PipFace.wake(pip)
	if _pip_face != null:
		_pip_face.fidgets = false


## Which clip he plays, and how fast against its own pace (pip_idle, pip_run, pip_walk, pip_creep, pip_fart). A fart plays once, from its start each time.
func pip_play(clip: String, speed := 1.0) -> void:
	_pip_anim.speed_scale = speed * PipLoops.beat(clip)
	if clip == _pip_clip and (clip != "pip_fart" or _pip_anim.is_playing()):
		return
	_pip_clip = clip
	_pip_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE if clip == "pip_fart" else Animation.LOOP_LINEAR
	_pip_anim.play(clip, 0.12)


func pip_fart_again() -> void:
	_pip_clip = ""
	_pip_anim.stop()
	pip_play("pip_fart")


func _pose_pip(delta: float) -> void:
	if not _pip_here or pip == null or _state == "leaving":
		return
	_pip_turn = rotate_toward(_pip_turn, pip_yaw, 14.0 * delta)
	var wide := 1.0 / sqrt(maxf(pip_tall, 0.3))
	pip.global_position = to_global(Vector3(pip_at.x, pip_at.y + ground(pip_at.x, pip_at.z), pip_at.z))
	pip.global_basis = global_basis * Basis(Vector3.BACK, pip_lean) * Basis(Vector3.UP, _pip_turn) \
			* Basis.from_scale(_pip_size * Vector3(wide, pip_tall, wide))


## Over Pip's head, or `up` metres over his feet.
func over_pip(up := 1.45) -> Vector3:
	return pip_at + Vector3(0, up, 0)


static func _dress_pip(node: Node) -> void:
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", 0.022)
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
				mat.next_pass = hull
			mi.set_surface_override_material(k, mat)


# --- Building the stage ---

## A plain floor for the arena, where there is no village to stand in.
func _arena_floor(colour := Color(0.55, 0.62, 0.36)) -> void:
	if place_pip != null:
		return
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(120, 120)
	var mi := MeshInstance3D.new()
	mi.mesh = floor_mesh
	mi.material_override = _flat(colour)
	mi.position.y = -0.01
	add_child(mi)


func _flat(colour: Color, unlit := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("use_texture", false)
	mat.set_shader_parameter("flat_tone", unlit)
	mat.set_shader_parameter("base_colour", colour)
	return mat


## Paint that glows a little and can fade: for rings, arrows and sparks.
func _glow(colour: Color, see_through := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour
	mat.disable_fog = true
	if see_through:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


func _box(on: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(on, mesh, at, mat)


func _part(on: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	return mi


## A flat ring lying on the ground, `radius` to its middle.
func _ring_mesh(radius: float, width := 0.12) -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - width * 0.5
	ring.outer_radius = radius + width * 0.5
	ring.rings = 48
	ring.ring_segments = 6
	return ring


## A soft dark patch under something standing on the ground.
func _shadow(on: Node3D, radius: float) -> void:
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color(0.05, 0.04, 0.08, 0.5))
	tex.gradient.set_color(1, Color(0.05, 0.04, 0.08, 0.0))
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var mat := _glow(Color.WHITE, true)
	mat.albedo_texture = tex
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	_part(on, quad, Vector3(0, 0.03 / maxf(on.scale.y, 0.01), 0), mat)


## A kit creature on the stage, facing `yaw` (0 is the camera). `height` is in metres.
func _creature(kind: String, skin: String, height: float, at: Vector3, yaw := 0.0, set_up := Callable()) -> KitCreature:
	var kc := KitCreature.new()
	kc.creature = kind
	kc.skin = skin
	kc.height = height
	if set_up.is_valid():
		set_up.call(kc)
	kc.position = Vector3(at.x, at.y + ground(at.x, at.z), at.z)
	kc.rotation.y = yaw
	add_child(kc)
	_shadow(kc, 0.55)
	return kc


# --- Effects ---

func shake(amount := 1.0) -> void:
	_shake = maxf(_shake, amount)


## The green cloud a fart leaves, blown `toward`.
func _puff(at: Vector3, toward: Vector3, power := 0.4) -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.8, 0.42, 0.75))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	var puff := _particles(int(lerpf(16.0, 60.0, power)), lerpf(1.0, 1.8, power), fade, lerpf(0.1, 0.2, power))
	puff.direction = toward + Vector3(0, 0.3, 0)
	puff.spread = lerpf(25.0, 180.0, power * power)
	puff.initial_velocity_min = lerpf(1.2, 3.0, power)
	puff.initial_velocity_max = lerpf(2.4, 7.0, power)
	puff.gravity = Vector3(0, 0.3, 0)
	puff.damping_min = 2.0
	puff.damping_max = 3.5
	puff.position = at


## Sparks flung out of a point.
func _burst(at: Vector3, colour: Color, count := 22, speed := 4.0, size := 0.06) -> void:
	var fade := Gradient.new()
	fade.set_color(0, colour.lightened(0.5))
	fade.set_color(1, Color(colour, 0.0))
	var sparks := _particles(count, 0.6, fade, size)
	sparks.direction = Vector3.UP
	sparks.spread = 80.0
	sparks.initial_velocity_min = speed * 0.5
	sparks.initial_velocity_max = speed
	sparks.gravity = Vector3(0, -7.0, 0)
	sparks.position = at


func _particles(count: int, life: float, fade: Gradient, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(count, 1)
	p.lifetime = life
	p.explosiveness = 0.95
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var mat := _glow(Color.WHITE, true)
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	p.mesh = mesh
	p.color_ramp = fade
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## A ring that runs out along the ground and fades.
func _shockwave(at: Vector3, colour: Color, to := 1.6, seconds := 0.35) -> void:
	var mat := _glow(colour, true)
	var ring := _part(self, _ring_mesh(1.0, 0.14), at, mat)
	ring.scale = Vector3.ONE * 0.2
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(to, 0.4, to), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds)
	tw.chain().tween_callback(ring.queue_free)


## Pip's fart, pitched: one of his own takes (PipSounds).
func _fart_sound(pitch := 1.0, volume_db := 0.0) -> void:
	_play(PipSounds.fart_stream(), pitch, volume_db)


func _play(stream: AudioStream, pitch := 1.0, volume_db := 0.0, from := 0.0, seconds := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.play(from)
	p.finished.connect(p.queue_free)
	if seconds > 0.0:
		var fade := p.create_tween()
		fade.tween_interval(seconds * 0.6)
		fade.tween_property(p, "volume_db", -50.0, seconds * 0.4)
		fade.tween_callback(p.queue_free)


# --- Words and marks ---

func _say(message: String) -> void:
	_message = message
	_refresh()


func _refresh() -> void:
	_big.text = _message
	_hint.text = _words()
	_hint.position.y = 246.0 if _on_card() else 990.0


## " Esc: leave" on a card, when there is somewhere to go back to.
func _leave_words() -> String:
	return "     %s: leave" % (GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc") if MinigameLink.active() else ""


## An action's button or key, as the player has it set. Space is the easiest of talk's keys to find.
func _button(action: StringName) -> String:
	var names := GameSettings.binding_name(action, _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _count(n: int, what: String) -> String:
	return "%d %s%s" % [n, what, "" if n == 1 else "s"]


## A pop-up over a point of the stage.
func _popup(text: String, at: Vector3, colour := Color.WHITE, life := 1.0) -> void:
	_popups.append({"text": text, "pos": at, "colour": colour, "age": 0.0, "life": life})


## A pop-up at a place on the screen.
func _popup_flat(text: String, at: Vector2, colour := Color.WHITE, life := 1.0) -> void:
	_popups.append({"text": text, "at": at, "colour": colour, "age": 0.0, "life": life})


## Where a point of the stage is on the screen; far off it when it is behind the camera.
func on_screen(at: Vector3) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector2(-999, -999)
	var g := to_global(at)
	return Vector2(-999, -999) if cam.is_position_behind(g) else cam.unproject_position(g)


func _draw_all() -> void:
	if _on_card():
		_draw_card_shade()
	elif _hint.text != "":
		var wide := _font.get_string_size(_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 72.0
		_draw_plate(Rect2((SIZE.x - wide) * 0.5, _hint.position.y - 8.0, wide, 64.0))
	_draw_hud()
	for p in _popups:
		var a := 1.0 - clampf((p.age - p.life * 0.6) / (p.life * 0.4), 0.0, 1.0)
		var at: Vector2 = p.at if p.has("at") else on_screen(p.pos)
		_draw_words(p.text, at + Vector2(0, -60.0 * p.age), int(46 + 16 * maxf(0.0, 1.0 - p.age * 6.0)), Color(p.colour, a))


## Behind a card's words, so they read over a bright street.
func _draw_card_shade() -> void:
	var lines := _hint.text.count("\n") + 1
	var foot := 262.0 + lines * 50.0
	var dark := Color(0.06, 0.05, 0.1, 0.55)
	_hud.draw_rect(Rect2(0, 130, SIZE.x, foot - 130.0), dark)
	for edge: Array in [[130.0, -1.0], [foot, 1.0]]:
		_hud.draw_polygon(PackedVector2Array([Vector2(0, edge[0]), Vector2(SIZE.x, edge[0]),
			Vector2(SIZE.x, edge[0] + 40.0 * edge[1]), Vector2(0, edge[0] + 40.0 * edge[1])]),
			PackedColorArray([dark, dark, Color(dark, 0.0), Color(dark, 0.0)]))


## A dark, round-ended patch behind words that would be lost on pale stone.
func _draw_plate(rect: Rect2) -> void:
	if _plate == null:
		_plate = StyleBoxFlat.new()
		_plate.bg_color = Color(0.06, 0.05, 0.1, 0.55)
		_plate.set_corner_radius_all(26)
	_hud.draw_style_box(_plate, rect)


func _draw_words(text: String, at: Vector2, font_size: int, colour := Color.WHITE, outline := 12) -> void:
	_hud.draw_string_outline(_font, at + Vector2(-500, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 1000, font_size, outline, Color(INK, colour.a))
	_hud.draw_string(_font, at + Vector2(-500, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 1000, font_size, colour)


func _draw_left(text: String, at: Vector2, font_size: int, colour := Color.WHITE) -> void:
	_hud.draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 12, INK)
	_hud.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _draw_bar(rect: Rect2, share: float, colour: Color, back := Color(0.3, 0.26, 0.26)) -> void:
	_hud.draw_rect(rect.grow(4.0), INK)
	_hud.draw_rect(rect, back)
	_hud.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0.0, 1.0), rect.size.y)), colour)


## A quaver: `at` is the middle of its head.
func _draw_note(at: Vector2, colour: Color, size := 1.0) -> void:
	for ink: bool in [true, false]:
		var c := Color(INK, colour.a) if ink else colour
		var fat := 4.0 if ink else 0.0
		_hud.draw_circle(at, 9.0 * size + fat, c)
		_hud.draw_line(at + Vector2(7 * size, fat), at + Vector2(7 * size, -36 * size - fat), c, 5.0 * size + fat * 2.0)
		_hud.draw_line(at + Vector2(7 * size - fat, -34 * size), at + Vector2(22 * size + fat, -20 * size), c, 7.0 * size + fat * 2.0)


func _draw_z(at: Vector2, size: float, colour: Color) -> void:
	var pts := PackedVector2Array([at + Vector2(-size, -size), at + Vector2(size, -size),
		at + Vector2(-size, size), at + Vector2(size, size)])
	_hud.draw_polyline(pts, Color(INK, colour.a), size * 0.35 + 4.0)
	_hud.draw_polyline(pts, colour, size * 0.35)


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.size = Vector2(SIZE.x, 60)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Debug only: counts the game as won and carries on. From the world it gives Pip back (MinigameLink); run on its own
## (F6) it just closes the scene.
func _add_skip_button() -> void:
	var b := Button.new()
	b.text = "Skip (debug)"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 34)
	b.position = Vector2(1920 - 330, 30)
	b.size = Vector2(290, 70)
	b.pressed.connect(_skip)
	_hud_layer.add_child(b)


func _skip() -> void:
	_state = "leaving"
	GameState.set_flag(_done_flag)
	if MinigameLink.active():
		MinigameLink.leave()
	else:
		get_tree().quit()
