extends Node2D
## Minigame prototype (Later: Minigames, throwaway): stone skimming. Two timing meters, power then angle, then
## the stone flies out over the pond and every skip leaves a ripple ring (the screens' water code, reused in
## stone_skim_water.gdshader). Count the skips. A flat throw at about 20 degrees with plenty of power goes furthest.
## Pip stands on the bank, seen from behind, as his live model (PipLive3D).
## Not part of the game: open scenes/minigames/stone_skimming.tscn and run it (F6).
## Controls: talk or fart (pad A or X, Space, Enter, Q) stops each meter; again to throw another.

const WATER := preload("res://scripts/minigames/stone_skim_water.gdshader")
const SIZE := Vector2(1920, 1080)
const HORIZON := 430.0
## The camera: its height above the water and focal length, in the pond's own units (metres-ish).
const CAM_HEIGHT := 4.0
const FOCAL := 700.0
const NEAR := 2.2

## Meter sweeps per second.
@export var power_speed := 1.1
@export var angle_speed := 0.9
## The best launch angle, in degrees: the further off it, the more speed each skip loses.
@export var sweet_angle := 20.0
## Angles the angle meter sweeps between, in degrees.
@export var min_angle := 0.0
@export var max_angle := 50.0

const GRAVITY := 9.8

var _rng := RandomNumberGenerator.new()
var _state := "power"   # power, angle, flying, done
var _meter := 0.0       # 0..1, sweeps back and forth
var _meter_t := 0.0
var _power := 0.0
var _angle := 0.0
var _skips := 0
var _best := 0
var _stone := Vector3.ZERO     # x sideways, y up, z forward (metres from the bank)
var _vel := Vector3.ZERO
var _rings: Array[Vector4] = []
var _trail: Array[Vector2] = []
var _water: ColorRect
var _water_mat: ShaderMaterial
var _live: PipLive3D
var _pip: Sprite2D
var _label: Label
var _big: Label


func _ready() -> void:
	_rng.randomize()
	_water = ColorRect.new()
	_water.position = Vector2.ZERO
	_water.size = SIZE
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = WATER
	_water_mat.set_shader_parameter("horizon", HORIZON)
	_water_mat.set_shader_parameter("pond_amp", 2.5)
	_water_mat.set_shader_parameter("pond_glints", 0.3)
	_water_mat.set_shader_parameter("rings", 0.6)
	_water.material = _water_mat
	# The pond fills the screen below the horizon; the sky and far bank are drawn over its top.
	var back := CanvasLayer.new()
	back.layer = -1
	back.add_child(_water)
	add_child(back)

	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.position = Vector2(430, 1050)
	_pip.offset = Vector2(0, -116)
	_pip.scale = Vector2.ONE * 1.5
	add_child(_pip)

	var layer := CanvasLayer.new()
	add_child(layer)
	_label = _make_label(48, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_big = _make_label(68, 16)
	_big.position = Vector2(0, 200)
	_big.size = Vector2(SIZE.x, 300)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_new_throw()


func _new_throw() -> void:
	_state = "power"
	_meter_t = 0.0
	_skips = 0
	_trail.clear()
	_big.text = "Press A to set the power"
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not (event.is_action_pressed("talk") or event.is_action_pressed("fart")):
		return
	match _state:
		"power":
			_power = _meter
			_state = "angle"
			_meter_t = 0.0
			_big.text = "...and the angle"
		"angle":
			_angle = lerpf(min_angle, max_angle, _meter)
			_throw()
		"done":
			_new_throw()


func _throw() -> void:
	_state = "flying"
	_big.text = ""
	var speed := lerpf(4.0, 13.0, _power)
	var a := deg_to_rad(_angle)
	_stone = Vector3(0.3, 1.1, 0.0)
	_vel = Vector3(_rng.randf_range(-0.4, 0.4), speed * sin(a), speed * cos(a))
	var t := create_tween()
	t.tween_property(_pip, "rotation", -0.25, 0.1)
	t.tween_property(_pip, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_live.step(Vector2(0.15, -1.0), "idle", 1.0, delta)  # facing away from us, out over the pond
	if _state == "power" or _state == "angle":
		_meter_t += delta * (power_speed if _state == "power" else angle_speed)
		_meter = 1.0 - absf(fmod(_meter_t, 2.0) - 1.0)
	elif _state == "flying":
		_fly(delta)

	for i in _rings.size():
		_rings[i].z += delta
	_rings = _rings.filter(func(r: Vector4) -> bool: return r.z < 3.6)
	var packed: Array[Vector4] = []
	for i in 16:
		packed.append(_rings[i] if i < _rings.size() else Vector4(0, 0, -1, 0))
	_water_mat.set_shader_parameter("skips", packed)
	queue_redraw()


func _fly(delta: float) -> void:
	# Small sub-steps so a fast stone can't pass through the water between frames.
	for k in 4:
		var dt := delta / 4.0
		_vel.y -= GRAVITY * dt
		_stone += _vel * dt
		if _stone.y <= 0.0 and _vel.y < 0.0:
			_stone.y = 0.0
			var forward := Vector2(_vel.x, _vel.z).length()
			var impact := rad_to_deg(atan2(-_vel.y, forward))
			var screen := _project(_stone)
			var scale_here := _scale_at(_stone.z)
			if forward < 3.0 or impact > 28.0:
				# Too slow or too steep: plop.
				_rings.append(Vector4(screen.x, screen.y, 0.0, scale_here * 1.4))
				_finish()
				return
			_skips += 1
			_update_label()
			_rings.append(Vector4(screen.x, screen.y, 0.0, scale_here))
			# Each skip loses speed; the further the launch was from the sweet angle, the more.
			var keep := clampf(0.86 - absf(_angle - sweet_angle) / 120.0, 0.4, 0.9)
			_vel.x *= keep
			_vel.z *= keep
			_vel.y = -_vel.y * 0.55
	_trail.append(_project(_stone))
	if _trail.size() > 18:
		_trail.pop_front()


func _finish() -> void:
	_state = "done"
	_best = maxi(_best, _skips)
	_update_label()
	var line := "Plop." if _skips == 0 else ("%d skip!" % _skips if _skips == 1 else "%d skips!" % _skips)
	if _skips > 0 and _skips >= _best and _skips >= 5:
		line += "  New best!"
	_big.text = line + "\n(A to throw again)"


## Pond coordinates to the screen: a simple pinhole camera on the bank.
func _project(p: Vector3) -> Vector2:
	var z := p.z + NEAR
	return Vector2(SIZE.x * 0.5 + 80.0 + p.x * FOCAL / z, HORIZON + (CAM_HEIGHT - p.y) * FOCAL / z)


func _scale_at(z: float) -> float:
	return clampf(FOCAL / (z + NEAR) / 100.0, 0.08, 1.6)


func _draw() -> void:
	# Sky, the far bank's trees and reeds along the water line.
	var sky_top := Color(0.55, 0.75, 0.92)
	var sky_low := Color(0.95, 0.9, 0.78)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(SIZE.x, 0), Vector2(SIZE.x, HORIZON), Vector2(0, HORIZON)]),
		PackedColorArray([sky_top, sky_top, sky_low, sky_low]))
	var trees := PackedVector2Array([Vector2(0, HORIZON)])
	for k in 41:
		var x := k * SIZE.x / 40.0
		trees.append(Vector2(x, HORIZON - 40.0 - 50.0 * absf(sin(k * 1.3)) - 30.0 * absf(sin(k * 0.37))))
	trees.append(Vector2(SIZE.x, HORIZON))
	draw_colored_polygon(trees, Color(0.32, 0.48, 0.32))
	draw_rect(Rect2(0, HORIZON - 6, SIZE.x, 8), Color(0.42, 0.55, 0.33))
	# Near bank under Pip.
	var bank := PackedVector2Array([Vector2(0, 950), Vector2(380, 925), Vector2(820, 960), Vector2(1100, 1080), Vector2(0, 1080)])
	draw_colored_polygon(bank, Color(0.45, 0.58, 0.3))
	draw_polyline(bank, Color(0.16, 0.1, 0.09), 4.0)

	# The stone and its trail while it flies, and its shadow on the water.
	if _state == "flying":
		for i in _trail.size():
			draw_circle(_trail[i], 2.0 + i * 0.25, Color(1, 1, 1, 0.08 + 0.02 * i))
		var at := _project(_stone)
		var r := 26.0 * _scale_at(_stone.z)
		var shadow := _project(Vector3(_stone.x, 0.0, _stone.z))
		draw_set_transform(shadow, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.25))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, r + 2.0, Color(0.16, 0.1, 0.09))
		draw_circle(Vector2.ZERO, r, Color(0.62, 0.6, 0.58))
		draw_set_transform(Vector2.ZERO)

	if _state == "power" or _state == "angle":
		_draw_meters()


func _draw_meters() -> void:
	var ink := Color(0.16, 0.1, 0.09)
	# Power: a bar that fills and empties.
	var bar := Rect2(1280, 760, 520, 46)
	draw_rect(bar.grow(5), ink)
	draw_rect(bar, Color(1, 0.98, 0.92))
	var p := _meter if _state == "power" else _power
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * p, bar.size.y)), Color(0.95, 0.55, 0.2).lerp(Color(0.85, 0.15, 0.1), p))
	_draw_text("POWER", bar.position + Vector2(0, -14))
	# Angle: a needle sweeping a quarter circle, with the sweet spot shaded.
	if _state == "angle":
		var centre := Vector2(1300, 1020)
		var radius := 170.0
		draw_arc(centre, radius, -deg_to_rad(max_angle), -deg_to_rad(min_angle), 24, ink, 6.0)
		var sweet_from := -deg_to_rad(sweet_angle + 6.0)
		var sweet_to := -deg_to_rad(sweet_angle - 6.0)
		draw_arc(centre, radius - 10.0, sweet_from, sweet_to, 8, Color(0.3, 0.7, 0.3), 16.0)
		var a := -deg_to_rad(lerpf(min_angle, max_angle, _meter))
		draw_line(centre, centre + Vector2(cos(a), sin(a)) * radius, ink, 8.0)
		draw_line(centre, centre + Vector2(cos(a), sin(a)) * radius, Color(1, 0.98, 0.92), 4.0)
		draw_circle(centre, 12.0, ink)
		_draw_text("ANGLE", centre + Vector2(radius + 20.0, -10.0))


func _draw_text(text: String, at: Vector2) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, Color(0.16, 0.1, 0.09))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)


func _update_label() -> void:
	_label.text = "Skips: %d     Best: %d" % [_skips, maxi(_best, _skips)]


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	l.add_theme_constant_override("outline_size", outline)
	return l
