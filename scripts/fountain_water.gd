class_name FountainWater
extends Node2D

## Water for a painted fountain that has none, made in the engine with no Flow clip: droplets thrown from the
## fountain's mouth and ripple rings on the pond round its foot (docs/recipes/motion-overlay.md, "Without Flow").
## Put it in the screen right after `Background`, before `World`. Positions are in the painting's own pixels;
## the node scales itself with the sibling `Background`, like MotionOverlay.

## Where the water leaves the fountain.
@export var mouth := Vector2(732.0, 216.0)
## How wide the mouth is, how high the jets throw (px) and how many drops are in the air at once.
@export var mouth_width := 46.0
@export var jet_height := 85.0
@export var drops := 120
## Middle of the pond ripples at the fountain's foot, the ellipse they spread to (full width and height)
## and how far in, as a fraction of it, they start (the fountain's own foot).
@export var ripple_center := Vector2(732.0, 318.0)
@export var ripple_size := Vector2(560.0, 190.0)
@export_range(0.0, 0.95, 0.01) var ripple_inner := 0.5
@export_range(0.0, 1.0, 0.01) var ripple_strength := 0.9
@export var tint := Color(0.86, 0.95, 1.0)
@export var playing := true

var _jets: CPUParticles2D
var _mist: CPUParticles2D
var _ripples: Sprite2D
var _clock := 0.0


func _ready() -> void:
	var bg := get_parent().get_node_or_null("Background") as Sprite2D if get_parent() != null else null
	var painting_px := Vector2(1920.0, 1080.0)
	var painting: Texture2D = null
	if bg != null and bg.texture != null:
		painting = bg.texture
		painting_px = bg.texture.get_size()
		scale = bg.scale
	_build_ripples(painting, painting_px)
	_jets = _build_jets()
	_mist = _build_mist()


func _process(delta: float) -> void:
	if playing:
		_clock += delta
	if _ripples != null:
		(_ripples.material as ShaderMaterial).set_shader_parameter("clock", _clock)
	if _jets != null:
		_jets.emitting = playing
		_mist.emitting = playing


func _build_ripples(painting: Texture2D, painting_px: Vector2) -> void:
	_ripples = Sprite2D.new()
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_ripples.texture = ImageTexture.create_from_image(img)
	_ripples.position = ripple_center
	_ripples.scale = ripple_size / 4.0
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/fountain_ripples.gdshader")
	mat.set_shader_parameter("painting", painting)
	mat.set_shader_parameter("center_px", ripple_center)
	mat.set_shader_parameter("bounds_px", ripple_size)
	mat.set_shader_parameter("painting_px", painting_px)
	mat.set_shader_parameter("inner", ripple_inner)
	mat.set_shader_parameter("strength", ripple_strength)
	mat.set_shader_parameter("tint", tint)
	_ripples.material = mat
	add_child(_ripples)


## Short streaks that follow the drop's travel, thrown up and out, falling back under gravity.
func _build_jets() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = mouth
	p.amount = drops
	p.lifetime = 0.95
	p.preprocess = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(mouth_width * 0.5, 2.0)
	p.direction = Vector2(0, -1)
	p.spread = 26.0
	p.gravity = Vector2(0, 520)
	# peak height = v^2 / (2 g); the throw speed is chosen to reach jet_height
	var v := sqrt(2.0 * 520.0 * jet_height)
	p.initial_velocity_min = v * 0.7
	p.initial_velocity_max = v * 1.05
	p.particle_flag_align_y = true
	p.texture = _streak_texture(5, 18)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(tint, 0.0), Color(tint, 0.95), Color(tint, 0.85), Color(tint, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.08, 0.7, 1.0])
	p.color_ramp = ramp
	add_child(p)
	return p


## A soft haze that hangs at the top of the jets.
func _build_mist() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = mouth + Vector2(0, -jet_height * 0.55)
	p.amount = 14
	p.lifetime = 1.6
	p.preprocess = 1.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(mouth_width * 0.6, jet_height * 0.25)
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.texture = _blob_texture(48)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.1
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(tint, 0.0), Color(tint, 0.3), Color(tint, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	p.color_ramp = ramp
	add_child(p)
	return p


func _streak_texture(w: int, h: int) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var fx := 1.0 - absf((x + 0.5) / w * 2.0 - 1.0)
			var fy := 1.0 - absf((y + 0.5) / h * 2.0 - 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(fx * 1.6, 0.0, 1.0) * clampf(fy * 2.2, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _blob_texture(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2((x + 0.5) / size * 2.0 - 1.0, (y + 0.5) / size * 2.0 - 1.0).length()
			img.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.6)))
	return ImageTexture.create_from_image(img)
