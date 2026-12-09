extends Node2D
## Minigame prototype (Later: Minigames, throwaway): fart flight. One button, gravity and scrolling obstacles:
## each fart lifts Pip over the marsh, between reed clumps and hanging willow fronds, with herons gliding in
## once he's doing well. Every fart puffs, plays the fart sound and rumbles the pad.
## Pip is his live model (PipLive3D), turned side-on, playing his fart action on every flap.
## Not part of the game: open scenes/minigames/fart_flight.tscn and run it (F6).
## Controls: fart (pad X, Q) flaps; talk (pad A, Space, Enter) also flaps, and starts a new run.

const BACKDROP := preload("res://assets/screens/marsh_wide/marsh_wide_bg.jpg")
const FART_SOUND := preload("res://assets/pip/fart.wav")
const SIZE := Vector2(1920, 1080)

## Pixels per second squared pulling him down, and the speed one fart sets him rising at.
@export var gravity := 2600.0
@export var lift := 900.0
## How fast the marsh scrolls, at the start and at its fastest.
@export var scroll_speed := 380.0
@export var max_scroll_speed := 620.0
## Gap between the reeds and the fronds, at the start and at its tightest.
@export var gap := 380.0
@export var min_gap := 270.0
## Pixels between obstacle pairs.
@export var spacing := 620.0
## Score from which herons start gliding in.
@export var herons_from := 5
## Pad rumble per fart (0 = none).
@export_range(0.0, 1.0) var rumble := 1.0
## Flies itself (for checking the scene without a pad, and for probes): farts whenever he sinks below the next gap.
@export var autopilot := false

const PIP_X := 520.0
const PIP_RADIUS := 52.0
const WATER_Y := 1010.0

var _rng := RandomNumberGenerator.new()
var _live: PipLive3D
var _pip: Sprite2D
var _vel := 0.0
var _state := "ready"      # ready, flying, down
var _score := 0
var _best := 0
var _scroll := 0.0
var _next_pair := 0.0
var _pairs: Array[Dictionary] = []    # {x, gap_y, gap, passed}
var _herons: Array[Dictionary] = []   # {pos, speed, flap}
var _heron_timer := 0.0
var _fart_time := 10.0
var _down_at := 0
var _back: TextureRect
var _back_mat: ShaderMaterial
var _label: Label
var _big: Label


func _ready() -> void:
	_rng.randomize()
	_back = TextureRect.new()
	_back.texture = BACKDROP
	_back.size = SIZE
	_back.stretch_mode = TextureRect.STRETCH_SCALE
	_back_mat = ShaderMaterial.new()
	_back_mat.shader = _scroll_shader()
	_back_mat.set_shader_parameter("aspect", float(BACKDROP.get_width()) / BACKDROP.get_height() / (SIZE.x / SIZE.y))
	_back.material = _back_mat
	# Behind everything, so the obstacles this node draws show in front of it.
	var back_layer := CanvasLayer.new()
	back_layer.layer = -1
	back_layer.add_child(_back)
	add_child(back_layer)

	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.scale = Vector2.ONE * 0.75
	_pip.offset = Vector2(0, -50)  # his middle, not his feet, sits on the flight line
	add_child(_pip)

	var layer := CanvasLayer.new()
	add_child(layer)
	_label = _make_label(52, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_big = _make_label(76, 18)
	_big.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_reset()


func _reset() -> void:
	_state = "ready"
	_vel = 0.0
	_score = 0
	_pairs.clear()
	_herons.clear()
	_heron_timer = 3.0
	_next_pair = SIZE.x + 200.0
	_pip.position = Vector2(PIP_X, SIZE.y * 0.45)
	_pip.rotation = 0.0
	_big.text = "Fart to fly!"
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	var flap := event.is_action_pressed("fart") or event.is_action_pressed("talk")
	if not flap:
		return
	if _state == "down":
		if Time.get_ticks_msec() - _down_at > 700:  # so mashing fart doesn't skip the splash
			_reset()
		return
	if _state == "ready":
		_state = "flying"
		_big.text = ""
	_flap()


func _flap() -> void:
	_vel = -lift
	_fart_time = 0.0
	_live.restart()
	_puff()
	var player := AudioStreamPlayer.new()
	player.stream = FART_SOUND
	player.pitch_scale = _rng.randf_range(0.9, 1.35)
	player.volume_db = -4.0
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	_rumble()


func _process(delta: float) -> void:
	# Pip faces right, plays the fart on each flap and his idle in between.
	_fart_time += delta
	var gait := "fart" if _fart_time < _live.clip_length(PipLive3D.FART_CLIP) else "idle"
	_live.step(Vector2(1, 0.25), gait, 1.0, delta)

	var speed := minf(max_scroll_speed, scroll_speed + _score * 12.0)
	if _state == "ready":
		_pip.position.y = SIZE.y * 0.45 + sin(Time.get_ticks_msec() / 300.0) * 14.0
		_scroll += delta * speed * 0.4
	elif _state == "flying":
		_scroll += delta * speed
		_vel += gravity * delta
		_pip.position.y += _vel * delta
		_pip.rotation = lerp_angle(_pip.rotation, clampf(_vel / 1800.0, -0.35, 0.9), 10.0 * delta)
		if _pip.position.y < PIP_RADIUS:
			_pip.position.y = PIP_RADIUS
			_vel = maxf(_vel, 0.0)
		_spawn_and_move(delta, speed)
		if autopilot:
			_steer()
		if _pip.position.y + PIP_RADIUS > WATER_Y or _hits():
			_down()
	elif _state == "down":
		if _pip.position.y < WATER_Y - 10.0:
			_vel += gravity * delta
			_pip.position.y = minf(_pip.position.y + _vel * delta, WATER_Y - 10.0)
		_pip.rotation = lerp_angle(_pip.rotation, 1.2, 6.0 * delta)
	_back_mat.set_shader_parameter("scroll", _scroll / SIZE.x)
	queue_redraw()


func _spawn_and_move(delta: float, speed: float) -> void:
	_next_pair -= delta * speed
	if _next_pair <= SIZE.x + 160.0:
		var g := maxf(min_gap, gap - _score * 6.0)
		_pairs.append({"x": SIZE.x + 160.0, "gap_y": _rng.randf_range(180.0 + g / 2.0, WATER_Y - 90.0 - g / 2.0), "gap": g, "passed": false,
			"seed": _rng.randf() * 100.0})
		_next_pair += spacing
	for p in _pairs:
		p["x"] -= delta * speed
		if not p["passed"] and p["x"] < PIP_X:
			p["passed"] = true
			_score += 1
			_update_label()
	_pairs = _pairs.filter(func(p: Dictionary) -> bool: return p["x"] > -200.0)

	if _score >= herons_from:
		_heron_timer -= delta
		if _heron_timer <= 0.0:
			_heron_timer = _rng.randf_range(2.5, 5.0)
			_herons.append({"pos": Vector2(SIZE.x + 120.0, _rng.randf_range(150.0, 800.0)), "speed": speed + _rng.randf_range(150.0, 320.0), "flap": 0.0})
	for h in _herons:
		h["pos"] = (h["pos"] as Vector2) + Vector2(-h["speed"] * delta, sin(h["flap"]) * 40.0 * delta)
		h["flap"] += delta * 7.0
	_herons = _herons.filter(func(h: Dictionary) -> bool: return (h["pos"] as Vector2).x > -200.0)


func _steer() -> void:
	var target := SIZE.y * 0.5
	for p in _pairs:
		if p["x"] + 60.0 > PIP_X - PIP_RADIUS:
			target = p["gap_y"] + p["gap"] * 0.15
			break
	if _pip.position.y > target and _vel > -lift * 0.3:
		_flap()


## Circle (Pip) against each obstacle's boxes and each heron's body.
func _hits() -> bool:
	var c := _pip.position
	for p in _pairs:
		var half := 55.0
		var top := Rect2(p["x"] - half, -100.0, half * 2.0, p["gap_y"] - p["gap"] / 2.0 + 100.0)
		var bottom := Rect2(p["x"] - half, p["gap_y"] + p["gap"] / 2.0, half * 2.0, SIZE.y)
		for r in [top, bottom]:
			var nearest := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
			if nearest.distance_to(c) < PIP_RADIUS * 0.85:
				return true
	for h in _herons:
		if (h["pos"] as Vector2).distance_to(c) < PIP_RADIUS + 40.0:
			return true
	return false


func _down() -> void:
	_state = "down"
	_down_at = Time.get_ticks_msec()
	_vel = 0.0
	_best = maxi(_best, _score)
	_update_label()
	_big.text = "Splash!\n%d reeds cleared\n\n(fart or talk to fly again)" % _score
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, 0.4, 0.9, 0.35)


func _draw() -> void:
	# Water line along the bottom, then each reed clump and frond curtain, then the herons.
	draw_rect(Rect2(0, WATER_Y, SIZE.x, SIZE.y - WATER_Y), Color(0.22, 0.42, 0.5, 0.85))
	for i in 24:
		var x := fmod(i * 97.0 - _scroll * 1.0, SIZE.x + 100.0) - 50.0
		draw_line(Vector2(x, WATER_Y + 18 + (i % 3) * 18), Vector2(x + 40, WATER_Y + 18 + (i % 3) * 18), Color(0.8, 0.92, 0.95, 0.5), 3.0)
	for p in _pairs:
		_draw_reeds(p["x"], p["gap_y"] + p["gap"] / 2.0, p["seed"])
		_draw_fronds(p["x"], p["gap_y"] - p["gap"] / 2.0, p["seed"])
	for h in _herons:
		_draw_heron(h["pos"], h["flap"])


func _draw_reeds(x: float, top: float, seed_value: float) -> void:
	var ink := Color(0.16, 0.1, 0.09)
	for i in 7:
		var bx := x - 50.0 + i * 16.0
		var h := (SIZE.y - top) * (0.85 + 0.15 * sin(seed_value + i * 1.7))
		var tip := Vector2(bx + sin(Time.get_ticks_msec() / 500.0 + i) * 6.0, SIZE.y - h)
		draw_line(Vector2(bx, SIZE.y), tip, ink, 12.0)
		draw_line(Vector2(bx, SIZE.y), tip, Color(0.38, 0.6, 0.25), 7.0)
		if i % 2 == 0:
			var head := Rect2(tip.x - 9, tip.y + 10, 18, 48)
			draw_rect(head.grow(3), ink)
			draw_rect(head, Color(0.5, 0.3, 0.16))


func _draw_fronds(x: float, bottom: float, seed_value: float) -> void:
	var ink := Color(0.16, 0.1, 0.09)
	draw_rect(Rect2(x - 70, -10, 140, 40), ink)
	draw_rect(Rect2(x - 67, -10, 134, 37), Color(0.4, 0.3, 0.2))
	for i in 9:
		var fx := x - 56.0 + i * 14.0
		var sway := sin(Time.get_ticks_msec() / 700.0 + i * 0.7 + seed_value) * 8.0
		var end := Vector2(fx + sway, bottom - (14.0 if i % 2 else 0.0))
		draw_line(Vector2(fx, 20), end, ink, 11.0)
		draw_line(Vector2(fx, 20), end, Color(0.55, 0.72, 0.35), 6.0)
		draw_circle(end, 7.0, Color(0.6, 0.78, 0.38))


func _draw_heron(at: Vector2, flap: float) -> void:
	var ink := Color(0.16, 0.1, 0.09)
	var body := Color(0.78, 0.8, 0.85)
	var wing := sin(flap) * 45.0
	var pts := PackedVector2Array([at + Vector2(-40, 0), at + Vector2(10, -wing), at + Vector2(40, 0), at + Vector2(10, 8)])
	draw_colored_polygon(pts, body)
	draw_polyline(pts + PackedVector2Array([pts[0]]), ink, 4.0)
	draw_circle(at + Vector2(-48, -10), 12.0, ink)
	draw_circle(at + Vector2(-48, -10), 9.0, body)
	draw_line(at + Vector2(-58, -10), at + Vector2(-92, -4), Color(0.95, 0.7, 0.2), 5.0)
	draw_line(at + Vector2(38, 2), at + Vector2(80, 10), ink, 4.0)


func _puff() -> void:
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.amount = 18
	puff.lifetime = 1.0
	puff.explosiveness = 0.95
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 14.0
	puff.direction = Vector2(-1, 0.8)
	puff.spread = 35.0
	puff.initial_velocity_min = 120.0
	puff.initial_velocity_max = 260.0
	puff.gravity = Vector2(-200, -20)  # the cloud stays behind as the marsh scrolls past
	puff.damping_min = 60.0
	puff.damping_max = 90.0
	puff.scale_amount_min = 0.9
	puff.scale_amount_max = 2.0
	var blob := Gradient.new()
	blob.set_color(0, Color.WHITE)
	blob.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = blob
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 48
	soft.height = 48
	puff.texture = soft
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.8, 0.42, 0.75))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	puff.color_ramp = fade
	puff.position = _pip.position + Vector2(-38, 22)
	add_child(puff)
	move_child(puff, _pip.get_index())
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## A short thump and flutter per fart, a cut-down of Pip's own fart rumble.
func _rumble() -> void:
	if rumble <= 0.0:
		return
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, 0.5 * rumble, 0.8 * rumble, 0.12)


func _update_label() -> void:
	_label.text = "Reeds: %d     Best: %d" % [_score, maxi(_best, _score)]


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	l.add_theme_constant_override("outline_size", outline)
	return l


## The wide marsh, tiled with every other copy mirrored so the seams match, scrolled sideways and softened so
## the obstacles read in front of it.
func _scroll_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float scroll = 0.0;
uniform float aspect = 2.0;
void fragment() {
	float u = UV.x / aspect + scroll / aspect;
	float tile = floor(u);
	float f = fract(u);
	f = mod(tile, 2.0) < 1.0 ? f : 1.0 - f;
	vec3 col = texture(TEXTURE, vec2(f, UV.y)).rgb;
	col = mix(col, vec3(0.8, 0.88, 0.95), 0.18);
	COLOR = vec4(col, 1.0);
}
"""
	return sh
