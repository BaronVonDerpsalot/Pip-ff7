extends Node2D
## Puddle splashes (Later: Look and polish). A few shallow puddles lie on the path; when Pip steps into one
## (or into the screen's own water, from its shader-motion masks) droplets fly up and rings spread across the
## water. Running throws bigger splashes. Lives first among the characters (under World, at y 0, so the y-sort
## draws it behind them all), so hide-Pip shapes cover it as they cover him. A trial: off when the screen loads (`enabled`), F5 turns it on and off.

@export var enabled := false:
	set(value):
		enabled = value
		for p in _puddles:
			p.visible = enabled
## Each puddle: centre x, y and half-width, half-height on the screen, in pixels.
@export var puddles: Array[Vector4] = []
## Seconds between splashes while he keeps walking in water (one also comes the moment he steps in).
@export var splash_every := 0.42
## Droplets in a walking splash; running throws twice as many, higher.
@export var droplets := 14
@export var droplet_colour := Color(0.86, 0.92, 0.96, 0.9)

const TOGGLE := &"debug_look_splashes"
const RINGS := 4

var _screen: Screen
var _pip: Pip
var _puddles: Array[Sprite2D] = []
var _rings: Array[PackedVector4Array] = []  # per puddle
var _next_ring: Array[int] = []
var _masks: Array[Image] = []
var _was_wet := false
var _since := 0.0
var _setup_done := false


func _ready() -> void:
	LookTrial.add_key(TOGGLE, KEY_F5)
	_screen = owner as Screen
	var white := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	var tex := ImageTexture.create_from_image(white)
	for i in puddles.size():
		var p := puddles[i]
		var s := Sprite2D.new()
		s.texture = tex
		s.position = Vector2(p.x, p.y)
		s.scale = Vector2(p.z * 2.0, p.w * 2.0) / 8.0
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/puddle.gdshader")
		m.set_shader_parameter("seed", float(i) * 3.7 + 1.0)
		m.set_shader_parameter("size_px", Vector2(p.z * 2.0, p.w * 2.0))
		s.material = m
		s.visible = enabled
		add_child(s)
		_puddles.append(s)
		var empty := PackedVector4Array()
		empty.resize(RINGS)
		_rings.append(empty)
		_next_ring.append(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		enabled = not enabled
		LookTrial.announce(self, "Puddle splashes: " + ("on" if enabled else "off"))


## The screen's own water masks (pond and river), read once Pip's screen is ready.
func _setup() -> void:
	_setup_done = true
	_pip = _screen.get_node_or_null("World/Pip") as Pip if _screen != null else null
	var plate := _screen.get_node_or_null("Loop/SubViewport/Plate") as Sprite2D if _screen != null else null
	if plate != null and plate.material is ShaderMaterial:
		for mask: String in ["river_mask", "pond_mask"]:
			var t: Variant = (plate.material as ShaderMaterial).get_shader_parameter(mask)
			if t is Texture2D:
				var img := (t as Texture2D).get_image()
				if img.is_compressed():
					img.decompress()
				_masks.append(img)


func _process(delta: float) -> void:
	if not _setup_done:
		_setup()
	if not enabled or _pip == null:
		return
	for i in _rings.size():
		for k in RINGS:
			var r := _rings[i][k]
			if r.w > 0.0:
				r.z += delta
				_rings[i][k] = r
		(_puddles[i].material as ShaderMaterial).set_shader_parameter("rings", _rings[i])
	var feet := to_local(_pip.global_position)
	var puddle := _puddle_at(feet)
	var wet := puddle >= 0 or _water_at(_pip.global_position)
	var moving := _pip.gait != "idle"
	_since += delta
	if wet and (not _was_wet or (moving and _since >= splash_every)):
		_since = 0.0
		_splash(feet, _pip.gait == "run")
		if puddle >= 0:
			_ring(puddle, feet)
	_was_wet = wet


## The index of the puddle under a point, or -1.
func _puddle_at(p: Vector2) -> int:
	for i in puddles.size():
		var q := puddles[i]
		var d := Vector2((p.x - q.x) / q.z, (p.y - q.y) / q.w)
		if d.length() < 0.75:
			return i
	return -1


func _water_at(p: Vector2) -> bool:
	var size := _screen.painting_size()
	for img in _masks:
		var x := clampi(int(p.x * img.get_width() / size.x), 0, img.get_width() - 1)
		var y := clampi(int(p.y * img.get_height() / size.y), 0, img.get_height() - 1)
		if img.get_pixel(x, y).r > 0.5:
			return true
	return false


func _ring(i: int, feet: Vector2) -> void:
	var q := puddles[i]
	var uv := Vector2((feet.x - q.x) / (q.z * 2.0) + 0.5, (feet.y - q.y) / (q.w * 2.0) + 0.5)
	_rings[i][_next_ring[i]] = Vector4(uv.x, uv.y, 0.0, 1.0)
	_next_ring[i] = (_next_ring[i] + 1) % RINGS


## A fart blast at `at` (the fart system, FartReactions): every puddle within `radius` gets a ring from its
## nearest point to the blast, and a stronger blast throws droplets out of the nearest one.
func blast_ripple(at: Vector2, radius: float, power: float) -> void:
	if not enabled:
		return
	var p := to_local(at)
	for i in puddles.size():
		var q := puddles[i]
		var near := Vector2(clampf(p.x, q.x - q.z * 0.6, q.x + q.z * 0.6), clampf(p.y, q.y - q.w * 0.6, q.y + q.w * 0.6))
		if near.distance_to(p) <= radius:
			_ring(i, near)
			if power >= 0.6 and near.distance_to(p) <= radius * 0.5:
				_splash(near, true)


## A burst of droplets from his feet, thrown up and out, falling back under gravity. Sized to his height there.
var _drop_tex: Texture2D


## A soft round droplet, 16 px across (the particles scale it to his size).
func _droplet() -> Texture2D:
	if _drop_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.add_point(0.55, Color(1, 1, 1, 0.9))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 16
		t.height = 16
		_drop_tex = t
	return _drop_tex


func _splash(feet: Vector2, running: bool) -> void:
	var h := _screen.height_at(_pip.global_position.y)
	var drops := CPUParticles2D.new()
	drops.one_shot = true
	drops.emitting = false
	drops.amount = droplets * (2 if running else 1)
	drops.lifetime = 0.55
	drops.explosiveness = 0.95
	drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drops.emission_rect_extents = Vector2(h * 0.08, h * 0.015)
	drops.direction = Vector2(0, -1)
	drops.spread = 55.0
	var up := h * (1.5 if running else 1.0)
	drops.initial_velocity_min = up * 0.6
	drops.initial_velocity_max = up * 1.2
	drops.gravity = Vector2(0, h * 6.0)
	drops.texture = _droplet()
	drops.scale_amount_min = h * 0.0014
	drops.scale_amount_max = h * 0.0028
	var fade := Gradient.new()
	fade.set_color(0, droplet_colour)
	fade.set_color(1, Color(droplet_colour, 0.0))
	drops.color_ramp = fade
	drops.position = feet + Vector2(0, -h * 0.01)
	add_child(drops)
	drops.emitting = true
	drops.finished.connect(drops.queue_free)
