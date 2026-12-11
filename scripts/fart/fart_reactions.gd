class_name FartReactions
extends Node2D
## The world reacts to Pip's farts (the fart system, FartPower, adds this to the screen): reeds and grass around
## him are flattened and blown away from him, then spring back; fireflies (or midges, by day with the ambient
## particles on) scatter and drift home; still water and puddles ripple out in big rings. How far and how hard
## all follow the fart's power. Does nothing while the fart system is off.

## What reacts.
@export var reeds := true
@export var bugs := true
@export var ripples := true
## Pixels the tips of a stem are blown aside at most, at power 1, close to the camera.
@export var bend := 46.0
## Share of a stem's height a power-1 fart squashes down.
@export_range(0.0, 0.6) var flatten := 0.5
## Bug swarms: centre x, y and how near (0 far .. 1 near). Empty: the ambient particles' midge swarms, or
## three spots of its defaults.
@export var swarms: Array[Vector3] = []
@export var bugs_per_swarm := 10

const RINGS := 2
const SWAY := preload("res://scripts/motion_sway.gdshader")

var _screen: Screen
var _pip: Pip
var _ready_done := false
var _mats: Array[ShaderMaterial] = []
var _plate_mat: ShaderMaterial
var _ambient: Node
var _puddles: Node
## The latest blast: where, how strong, how big, seconds since.
var _blast_at := Vector2(-10000, -10000)
var _blast_power := 0.0
var _blast_radius := 200.0
var _blast_t := 99.0
## How hard the swaying pieces thrash after a fart (0..1, follows its power, dies away).
var _agitate := 0.0
var _rings: Array[Vector4] = []
var _next_ring := 0
## Bugs.
var _home := PackedVector2Array()
var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _phase := PackedFloat32Array()
var _size := PackedFloat32Array()
var _panic := 0.0
var _t := 0.0
var _glow: Texture2D
var _speck: Texture2D
var _fireflies := true


func _ready() -> void:
	z_as_relative = false
	z_index = Screen.LAYERS_TOP + 12  # over the hide-Pip shapes, with the ambient particles
	_screen = get_parent() as Screen
	for i in RINGS:
		_rings.append(Vector4.ZERO)
	_glow = _dot(32, 0.15)
	_speck = _dot(8, 0.6)


func _setup() -> void:
	_ready_done = true
	if _screen == null:
		return
	_pip = _screen.get_node_or_null("World/Pip") as Pip
	if _pip != null:
		_pip.fart_blast.connect(_on_blast)
	for node in _screen.find_children("*", "CanvasItem", true, false):
		var m := (node as CanvasItem).material as ShaderMaterial
		if m != null and m.shader == SWAY and not _mats.has(m):
			if node is Sprite2D and not m.get_shader_parameter("depth_mode"):
				m.set_shader_parameter("piece_pos", (node as Sprite2D).position)
			_mats.append(m)
		var script := node.get_script() as Script
		if script != null and script.resource_path.ends_with("ambient_particles.gd"):
			_ambient = node
		if node.has_method("blast_ripple"):
			_puddles = node
	var plate := _screen.get_node_or_null("Loop/SubViewport/Plate") as Sprite2D
	if plate != null:
		_plate_mat = plate.material as ShaderMaterial
	var spots := swarms
	if spots.is_empty() and _ambient != null:
		spots = _ambient.get("swarms")
	if spots.is_empty():
		var s := _screen.painting_size()
		spots = [Vector3(s.x * 0.6, s.y * 0.4, 0.35), Vector3(s.x * 0.2, s.y * 0.3, 0.15), Vector3(s.x * 0.15, s.y * 0.68, 0.6)]
	for spot in spots:
		for i in bugs_per_swarm:
			var r := 30.0 + 70.0 * spot.z
			var p := Vector2(spot.x, spot.y) + Vector2(randf_range(-r, r), randf_range(-r, r) * 0.6)
			_home.append(p)
			_pos.append(p)
			_vel.append(Vector2.ZERO)
			_phase.append(randf() * TAU)
			_size.append(0.5 + 0.6 * spot.z)


func _on_blast(at: Vector2, power: float) -> void:
	var h := _screen.height_at(at.y)
	_blast_at = at
	_blast_power = power
	_blast_radius = h * (0.9 + 1.6 * power)
	_blast_t = 0.0
	if ripples:
		_ring(at, 0.6 + 0.8 * power)
		if power >= 0.9:
			get_tree().create_timer(0.22).timeout.connect(_ring.bind(at, 0.5 + 0.5 * power))
		if _puddles != null:
			_puddles.call("blast_ripple", at, _blast_radius * 1.3, power)
	if bugs:
		_panic = minf(_panic + power * 4.0, 6.0)
		for i in _pos.size():
			var d := _pos[i] - (at + Vector2(0, -h * 0.3))
			var dist := d.length()
			var reach := _blast_radius * 2.2
			if dist < reach * 1.6:
				var shove := power * 1100.0 * exp(-pow(dist / reach, 2.0))
				_vel[i] += (d / maxf(dist, 1.0)) * shove + Vector2(randf_range(-80, 80), -randf_range(60, 200) * power)


func _ring(at: Vector2, strength: float) -> void:
	_rings[_next_ring] = Vector4(at.x, at.y, 0.0, strength)
	_next_ring = (_next_ring + 1) % RINGS


func _process(delta: float) -> void:
	if not _ready_done:
		_setup()
	var on := _pip != null and _pip.fart_power != null and _pip.fart_power.enabled
	visible = on and bugs
	if _ambient != null:
		_ambient.set("bugs_elsewhere", on and bugs)
	if not on:
		return
	_t += delta
	_blast_t += delta
	_update_reeds()
	_update_rings(delta)
	_update_bugs(delta)
	queue_redraw()


func _update_reeds() -> void:
	if not reeds or _mats.is_empty():
		return
	# The thrash comes with the fart itself, not the charge: it jumps in at the blast, then dies away, and a
	# stronger fart thrashes further (power 1.3 reaches the padding's limit).
	_agitate = 0.0
	if _blast_t < 4.0:
		_agitate = clampf(_blast_power / 1.3, 0.0, 1.0) * (1.0 - exp(-40.0 * _blast_t)) * exp(-1.3 * _blast_t)
	for m in _mats:
		m.set_shader_parameter("agitate", _agitate)
	var t := _blast_t
	var amp := 0.0
	var flat := 0.0
	if t < 5.0:
		var k := _screen.height_at(_blast_at.y) / _screen.near_height
		var rise := 1.0 - exp(-28.0 * t)
		# Blown away, then springing back past upright and settling.
		amp = bend * k * minf(_blast_power, 1.3) * rise * exp(-1.1 * t) * cos(4.0 * t)
		flat = flatten * minf(_blast_power, 1.3) * rise * exp(-0.9 * t)
	for m in _mats:
		m.set_shader_parameter("blast_at", _blast_at)
		m.set_shader_parameter("blast_radius", _blast_radius)
		m.set_shader_parameter("blast_amp", amp)
		m.set_shader_parameter("blast_flat", flat)


func _update_rings(delta: float) -> void:
	if _plate_mat == null:
		return
	for i in RINGS:
		_rings[i].z += delta
	var packed := PackedVector4Array(_rings)
	_plate_mat.set_shader_parameter("blast_rings", packed)
	# Pip's reflection ripples with the water (scripts/pip_reflection.gd makes it on its first frame).
	var reflection := _screen.get_node_or_null("Loop/SubViewport/PipReflection") as CanvasItem
	if reflection != null and reflection.material is ShaderMaterial:
		(reflection.material as ShaderMaterial).set_shader_parameter("blast_rings", packed)


func _update_bugs(delta: float) -> void:
	if not bugs:
		return
	_panic = maxf(_panic - delta, 0.0)
	_fireflies = _ambient == null or int(_ambient.get("mode")) != 1  # 1 = day: midges
	var calm := 1.0 / (1.0 + _panic)
	for i in _pos.size():
		var ph := _phase[i]
		var wander := Vector2(sin(_t * 0.7 + ph) * 22.0, cos(_t * 0.53 + ph * 1.3) * 14.0)
		if not _fireflies:
			wander = Vector2(sin(_t * 5.0 + ph) * 14.0, cos(_t * 6.3 + ph) * 10.0)
		var target := _home[i] + wander
		# Pulled home gently (more gently while still spooked), and slowed by the air.
		var acc := (target - _pos[i]) * 1.6 * calm - _vel[i] * 1.3
		_vel[i] += acc * delta
		_pos[i] += _vel[i] * delta


func _draw() -> void:
	if not bugs:
		return
	for i in _pos.size():
		var ph := _phase[i]
		if _fireflies:
			# Blinking slowly, or fast and bright while spooked.
			var blink := 0.5 + 0.5 * sin(_t * (1.3 + _panic * 2.5) + ph * 3.0)
			var a := clampf(0.15 + 0.85 * blink * blink + _panic * 0.08, 0.0, 1.0)
			var s := 26.0 * _size[i]
			draw_texture_rect(_glow, Rect2(_pos[i] - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(0.85, 1.0, 0.45, a))
			draw_circle(_pos[i], 1.6 * _size[i], Color(1.0, 1.0, 0.8, a))
		else:
			var s := 7.0 * _size[i]
			draw_texture_rect(_speck, Rect2(_pos[i] - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(0.12, 0.12, 0.08, 0.85))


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
