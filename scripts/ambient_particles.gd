extends Node2D
## Ambient particles (Later: Look and polish): pollen drifting on the breeze and midges dancing over the
## water by day, or fireflies for an evening visit. Drawn over the whole screen, characters included.
## A trial: nothing shows when the screen loads (`mode` 0), and F12 steps through off, day, evening.

enum Mode { OFF, DAY, EVENING }

@export var mode: Mode = Mode.OFF:
	set(value):
		mode = value
		_apply()
## Midge swarms: centre on the screen, and how far away it is (0 far .. 1 near, which sizes it).
@export var swarms: Array[Vector3] = [Vector3(1130, 410, 0.35), Vector3(330, 250, 0.15), Vector3(250, 720, 0.6)]
## Breeze, pixels per second across the screen (the pollen drifts with it).
@export var breeze := Vector2(14, -2)
@export var pollen_amount := 90
@export var firefly_amount := 28
## Evening mode darkens the screen towards this (multiplied), so the fireflies read; a stand-in for a real
## dusk grade of the painting.
@export var dusk := Color(0.42, 0.45, 0.66)

const TOGGLE := &"debug_look_ambient"

## Something else is drawing the midges and fireflies (the fart system's reactions, which can scatter them):
## hide ours. The pollen and the evening dusk stay.
var bugs_elsewhere := false:
	set(value):
		if value != bugs_elsewhere:
			bugs_elsewhere = value
			_apply()

var _pollen: CPUParticles2D
var _midges: Array[CPUParticles2D] = []
var _fireflies: CPUParticles2D
var _dusk: ColorRect
var _t := 0.0


func _ready() -> void:
	LookTrial.add_key(TOGGLE, KEY_F12)
	# Over the hide-Pip shapes too, which the screen stacks up to z 100 (Screen.LAYERS_TOP).
	z_index = Screen.LAYERS_TOP + 10
	var size := Screen.VIEW
	var screen := get_parent() as Screen
	if screen != null:
		size = screen.painting_size()
	_pollen = _make_pollen(size)
	add_child(_pollen)
	for s in swarms:
		var m := _make_midges(s.z)
		m.position = Vector2(s.x, s.y)
		add_child(m)
		_midges.append(m)
	_dusk = ColorRect.new()
	_dusk.size = size
	_dusk.color = dusk
	_dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_dusk.material = mul
	add_child(_dusk)
	_fireflies = _make_fireflies(size)
	add_child(_fireflies)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		mode = ((mode + 1) % 3) as Mode
		LookTrial.announce(self, "Ambient particles: " + ["off", "day (pollen, midges)", "evening (fireflies)"][mode])


func _apply() -> void:
	if _pollen == null:
		return
	_pollen.emitting = mode == Mode.DAY
	_pollen.visible = mode == Mode.DAY
	for m in _midges:
		m.emitting = mode == Mode.DAY and not bugs_elsewhere
		m.visible = mode == Mode.DAY and not bugs_elsewhere
	_fireflies.emitting = mode == Mode.EVENING and not bugs_elsewhere
	_fireflies.visible = mode == Mode.EVENING and not bugs_elsewhere
	_dusk.visible = mode == Mode.EVENING
	if mode != Mode.OFF:
		# Start full rather than filling up from nothing.
		for p: CPUParticles2D in [_pollen, _fireflies] + _midges:
			if p.emitting:
				p.preprocess = p.lifetime
				p.restart()


func _process(delta: float) -> void:
	if mode != Mode.DAY:
		return
	_t += delta
	# Each swarm wanders a little around its spot, as midge clouds do.
	for i in _midges.size():
		var s := swarms[i]
		var r := 10.0 + 25.0 * s.z
		_midges[i].position = Vector2(s.x, s.y) + Vector2(sin(_t * 0.7 + i * 2.1), sin(_t * 1.13 + i)) * r


## A soft round dot, `px` pixels across.
static func _dot(px: int, hard: float) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.add_point(hard, Color(1, 1, 1, 0.8))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = px
	t.height = px
	return t


## Pollen and seed fluff: pale specks spread over the whole screen, drifting on the breeze and bobbing.
func _make_pollen(size: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = pollen_amount
	p.lifetime = 16.0
	p.texture = _dot(12, 0.35)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = size * 0.5
	p.position = size * 0.5
	p.direction = breeze.normalized()
	p.spread = 40.0
	p.initial_velocity_min = breeze.length() * 0.5
	p.initial_velocity_max = breeze.length() * 1.4
	p.gravity = Vector2(0, 1.5)
	p.tangential_accel_min = -3.0
	p.tangential_accel_max = 3.0
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.1
	p.hue_variation_min = -0.03
	p.hue_variation_max = 0.03
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.97, 0.82, 0.0))
	fade.add_point(0.15, Color(1.0, 0.97, 0.82, 0.85))
	fade.add_point(0.85, Color(1.0, 0.95, 0.78, 0.85))
	fade.set_color(fade.get_point_count() - 1, Color(1.0, 0.95, 0.78, 0.0))
	p.color_ramp = fade
	return p


## A cloud of midges: tiny dark specks circling a spot fast, each living a second or two.
func _make_midges(near: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 26
	p.lifetime = 1.6
	p.texture = _dot(8, 0.6)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 14.0 + 26.0 * near
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 18.0 + 20.0 * near
	p.gravity = Vector2.ZERO
	p.orbit_velocity_min = -1.4
	p.orbit_velocity_max = 1.4
	p.radial_accel_min = -30.0
	p.radial_accel_max = -10.0
	p.scale_amount_min = 0.25 + 0.25 * near
	p.scale_amount_max = 0.45 + 0.35 * near
	var fade := Gradient.new()
	fade.set_color(0, Color(0.12, 0.12, 0.08, 0.0))
	fade.add_point(0.2, Color(0.12, 0.12, 0.08, 0.85))
	fade.add_point(0.8, Color(0.12, 0.12, 0.08, 0.85))
	fade.set_color(fade.get_point_count() - 1, Color(0.12, 0.12, 0.08, 0.0))
	p.color_ramp = fade
	return p


## Fireflies: slow-drifting yellow-green glows in the lower part of the screen, each blinking on and off a
## couple of times in its life. Added, not painted over, so they glow.
func _make_fireflies(size: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = firefly_amount
	p.lifetime = 7.0
	p.texture = _dot(32, 0.15)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x * 0.5, size.y * 0.32)
	p.position = Vector2(size.x * 0.5, size.y * 0.62)
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 14.0
	p.gravity = Vector2(0, -1.0)
	p.tangential_accel_min = -6.0
	p.tangential_accel_max = 6.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var c := Color(0.85, 1.0, 0.45)
	var blink := Gradient.new()
	blink.set_color(0, Color(c, 0.0))
	for k in [[0.12, 0.95], [0.25, 0.1], [0.42, 0.0], [0.55, 0.9], [0.7, 0.15], [0.86, 0.8]]:
		blink.add_point(k[0], Color(c, k[1]))
	blink.set_color(blink.get_point_count() - 1, Color(c, 0.0))
	p.color_ramp = blink
	return p
