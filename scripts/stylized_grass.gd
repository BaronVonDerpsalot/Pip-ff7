class_name StylizedGrass
extends Node3D
## Stylized grass trial for the 3D overworld (world map). Binbun's CC0 grass shader (scripts/stylized_grass.gdshader)
## on one MultiMesh of billboard blades scattered over the grassland around Pip. Off by default; the debug menu's
## "Stylized grass" page turns it on and tunes it. The user judges the look by eye, nothing here is a decision.
##
## Cost: one draw call, and `blades` is the most that exist at once. They are re-scattered around Pip when he
## walks more than `rescatter_after` from where they were laid, so the count (not the map size) sets the cost.

const SHADER := preload("res://scripts/stylized_grass.gdshader")
const ATLAS := preload("res://assets/world_map/stylized_grass/grass_basic_atlas.png")
const SHAPE := preload("res://assets/world_map/stylized_grass/grass_basic_02.png")
## Binbun's palette_01: light, mid and dark leaf green.
const PALETTE: Array[Color] = [Color(0.659, 0.792, 0.345), Color(0.459, 0.655, 0.263), Color(0.275, 0.510, 0.196)]

## Grass on or off.
@export var grass_on := false: set = _set_enabled
## How many blades exist at once around Pip (the frame cost: the PC's GPU is a 4 GB GTX 1050 Ti Max-Q).
@export_range(500, 20000, 100) var blades := 8000: set = _set_blades
## Fraction of those blades that are drawn, 0 to 1. Lower thins the grass without re-scattering.
@export_range(0.0, 1.0, 0.05) var density := 1.0: set = _set_density
## How far from Pip the grass reaches, in map units.
@export_range(8.0, 90.0, 1.0) var radius := 55.0: set = _set_radius
## Blade height in map units (Pip is 1.6 tall).
@export_range(0.2, 2.0, 0.05) var blade_height := 1.0: set = _set_size
## Blade width in map units.
@export_range(0.1, 1.5, 0.05) var blade_width := 0.7: set = _set_size
## How hard the wind bends the blades (0 still, 1 as the shader ships, 3 gale).
@export_range(0.0, 4.0, 0.05) var wind_amount := 1.0: set = _set_wind
## How fast the wind pattern drifts.
@export_range(0.0, 8.0, 0.1) var wind_speed := 1.5: set = _set_wind
## Colour: -1 cooler blue-green, 0 as drawn, 1 warmer yellow-green.
@export_range(-1.0, 1.0, 0.05) var yellowness := 0.0: set = _set_tint
## Colour: how light the leaves are (1 as drawn).
@export_range(0.3, 1.6, 0.05) var brightness := 1.0: set = _set_tint
## Share of blades that get a lighter highlight patch colour (0 none).
@export_range(0.0, 1.0, 0.01) var highlights := 0.02: set = _set_highlights
## Edge of a blade: 0 soft see-through, 1 dithered dots, 2 hard cut.
@export_range(0, 2, 1) var edge_mode := 1: set = _set_edge
## Distance Pip must walk before the blades are laid out again around him.
@export_range(2.0, 30.0, 1.0) var rescatter_after := 10.0

var _map: Node3D
var _mat := ShaderMaterial.new()
var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _mask: Image
var _mask_size := 0
var _laid_at := Vector3(1e9, 0, 1e9)
var _ready_done := false


## `map` is the world-map test; it supplies height_at(), the biome picture and the horizon curve.
func setup(map: Node3D, biome: Image, curve: float) -> void:
	_map = map
	_mask = _grass_mask(biome)
	_mask_size = _mask.get_width()
	var noise := FastNoiseLite.new()
	noise.seed = 6
	noise.frequency = 0.008
	var tint_noise := NoiseTexture2D.new()
	tint_noise.noise = noise
	tint_noise.seamless = true
	tint_noise.seamless_blend_skirt = 0.2
	var wind_noise := FastNoiseLite.new()
	wind_noise.fractal_octaves = 3
	var wind_tex := NoiseTexture2D.new()
	wind_tex.width = 256
	wind_tex.height = 256
	wind_tex.seamless = true
	wind_tex.seamless_blend_skirt = 0.2
	wind_tex.noise = wind_noise
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.166667, 0.5, 0.833333])
	grad.colors = PackedColorArray(PALETTE)
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	_mat.shader = SHADER
	_mat.set_shader_parameter("shape_atlas", ATLAS)
	_mat.set_shader_parameter("shape_texture", SHAPE)
	_mat.set_shader_parameter("use_atlas", true)
	_mat.set_shader_parameter("noise_texture", tint_noise)
	_mat.set_shader_parameter("color_gradient", grad_tex)
	_mat.set_shader_parameter("wind_texture", wind_tex)
	_mat.set_shader_parameter("curve", curve)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mmi = MultiMeshInstance3D.new()
	_mmi.multimesh = _mm
	_mmi.material_override = _mat
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.extra_cull_margin = 400.0
	add_child(_mmi)
	_ready_done = true
	_set_size()
	_set_wind()
	_set_tint()
	_set_highlights(highlights)
	_set_edge(edge_mode)
	_set_enabled(grass_on)


## Where grass may grow: grassland green in the land-cover picture (not water, woods, cropland, rock or road).
func _grass_mask(biome: Image) -> Image:
	var img := biome.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	img.clear_mipmaps()
	if img.get_width() > 512:
		img.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	var data := PackedByteArray()
	data.resize(img.get_width() * img.get_height())
	var rgb := img.get_data()
	for i in data.size():
		var r := rgb[i * 3] / 255.0
		var g := rgb[i * 3 + 1] / 255.0
		data[i] = int(smoothstep(0.55, 0.65, g) * smoothstep(0.02, 0.18, g - r) * 255.0)
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_R8, data)


func _process(_delta: float) -> void:
	if not grass_on or _map == null:
		return
	var at: Vector3 = _map.get("_pip").position
	_mat.set_shader_parameter("curve_centre", at)
	var d := Vector2(at.x - _laid_at.x, at.z - _laid_at.z)
	if d.length() > rescatter_after:
		_scatter(at)


## Lays `blades` blades over grassland within `radius` of `at`, from a fixed seed so the same spot grows the
## same blades. Each blade is a spot that passed the mask; the share that shows is set by `density`.
func _scatter(at: Vector3) -> void:
	_laid_at = at
	var rng := RandomNumberGenerator.new()
	var size: float = _map.get("_size")
	var half := (size - 1.0) * 0.5
	var buf := PackedFloat32Array()
	buf.resize(blades * 12)
	var n := 0
	var tries := 0
	while n < blades and tries < blades * 6:
		tries += 1
		# A grid cell per try keeps the scatter even: hash the spot so the same place always grows the same blade.
		var a := rng.randf() * TAU
		var r := radius * sqrt(rng.randf())
		var x := at.x + cos(a) * r
		var z := at.z + sin(a) * r
		var cx := int((x + half) / size * _mask_size)
		var cy := int((z + half) / size * _mask_size)
		if cx < 0 or cy < 0 or cx >= _mask_size or cy >= _mask_size:
			continue
		if _mask.get_pixel(cx, cy).r < 0.5:
			continue
		var y: float = _map.call("height_at", Vector3(x, 0, z))
		var s := rng.randf_range(0.8, 1.25)
		var o := n * 12
		# Transform3D laid out as 3 rows of (basis x, y, z, origin) for MultiMesh.buffer.
		buf[o] = s
		buf[o + 5] = s
		buf[o + 10] = s
		buf[o + 3] = x
		buf[o + 7] = y
		buf[o + 11] = z
		n += 1
	_mm.instance_count = 0
	_mm.use_custom_data = false
	_mm.instance_count = blades
	_mm.buffer = buf
	_mm.visible_instance_count = int(n * density) if n > 0 else 0
	_visible_total = n


var _visible_total := 0


func _apply_density() -> void:
	if _mm and _mm.instance_count > 0:
		_mm.visible_instance_count = int(_visible_total * density)


func _set_enabled(on: bool) -> void:
	grass_on = on
	if not _ready_done:
		return
	_mmi.visible = on
	if on:
		_laid_at = Vector3(1e9, 0, 1e9)  # lay the blades out at the next frame


func _set_blades(v: int) -> void:
	blades = v
	_laid_at = Vector3(1e9, 0, 1e9)


func _set_density(v: float) -> void:
	density = v
	_apply_density()


func _set_radius(v: float) -> void:
	radius = v
	_laid_at = Vector3(1e9, 0, 1e9)


func _set_size(_v: float = 0.0) -> void:
	if not _ready_done:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(blade_width, blade_height)
	quad.subdivide_depth = 3
	quad.center_offset = Vector3(0, blade_height * 0.5, 0)
	_mm.mesh = quad


func _set_wind(_v: float = 0.0) -> void:
	if not _ready_done:
		return
	_mat.set_shader_parameter("wind_amount", wind_amount)
	_mat.set_shader_parameter("wind_velocity", Vector2(1.0, 0.5) * wind_speed)


func _set_tint(_v: float = 0.0) -> void:
	if _ready_done:
		_mat.set_shader_parameter("tint", Vector3(1.0 + 0.35 * yellowness, 1.0, 1.0 - 0.35 * yellowness) * brightness)


func _set_highlights(v: float) -> void:
	highlights = v
	if _ready_done:
		_mat.set_shader_parameter("random_variation", v)


func _set_edge(v: int) -> void:
	edge_mode = v
	if _ready_done:
		_mat.set_shader_parameter("alpha_mode", v)
