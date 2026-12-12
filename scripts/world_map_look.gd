extends Node
## World-map look trial (THE-28 area, "make the 3D overworld look less 90s"): levers for the test map, all off
## until switched on, so the map looks as it did. The user judges them by eye; none is a decision.
##
## 1 painted ground (brushy strokes, mottled meadow, tufts, rock strata, wobbling biome edges)
## 2 soft light (warm sun, cool shadow) and drifting cloud shadows
## 3 colour grade, bloom and vignette, plus warmer distance fog
## 4 tilt-shift blur (scripts/tilt_shift.gdshader)
## 5 wind: the trees sway, the water ripples harder
## 0 all of them on or all off

const GRADE := preload("res://scripts/world_map_grade.gdshader")
const TILT := preload("res://scripts/tilt_shift.gdshader")

var paint := false: set = _set_paint
var light := false: set = _set_light
var grade := false: set = _set_grade
var tilt := false: set = _set_tilt
var wind := false: set = _set_wind

var _terrain: ShaderMaterial
var _trees: ShaderMaterial
var _env: Environment
var _grade_mat := ShaderMaterial.new()
var _tilt_mat := ShaderMaterial.new()
var _grade_rect: ColorRect
var _tilt_rect: ColorRect
var _fog_begin := 0.0
var _fog_end := 0.0
var _fog_colour := Color.WHITE
var _bg_colour := Color.WHITE


## `materials` are the map's shader materials; the look picks out the terrain's and the trees'.
func setup(env: Environment, materials: Array[ShaderMaterial]) -> void:
	_env = env
	for m in materials:
		var path := m.shader.resource_path
		if path.ends_with("world_map_terrain.gdshader"):
			_terrain = m
		elif path.ends_with("world_map_tree.gdshader"):
			_trees = m
	# One tileable fractal-noise image feeds the ground shader's strokes, drift and cloud shadows.
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0 / 28.0
	noise.fractal_octaves = 4
	var img := noise.get_seamless_image(512, 512)
	img.generate_mipmaps()
	_terrain.set_shader_parameter("noise_tex", ImageTexture.create_from_image(img))
	_fog_begin = env.fog_depth_begin
	_fog_end = env.fog_depth_end
	_fog_colour = env.fog_light_color
	_bg_colour = env.background_color
	_grade_mat.shader = GRADE
	_tilt_mat.shader = TILT
	_tilt_mat.set_shader_parameter("focus_y", 0.62)
	_tilt_mat.set_shader_parameter("band", 0.18)
	_tilt_mat.set_shader_parameter("max_blur", 6.0)
	_grade_rect = _overlay(_grade_mat, -2)
	_tilt_rect = _overlay(_tilt_mat, -1)


func _overlay(mat: ShaderMaterial, layer_index: int) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	add_child(layer)
	var rect := ColorRect.new()
	rect.material = mat
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	layer.add_child(rect)
	return rect


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1: paint = not paint
		KEY_2: light = not light
		KEY_3: grade = not grade
		KEY_4: tilt = not tilt
		KEY_5: wind = not wind
		KEY_0: set_all(not (paint and light and grade and tilt and wind))


func set_all(on: bool) -> void:
	paint = on
	light = on
	grade = on
	tilt = on
	wind = on


func _set_paint(on: bool) -> void:
	paint = on
	if _terrain:
		_terrain.set_shader_parameter("paint", 1.0 if on else 0.0)


func _set_light(on: bool) -> void:
	light = on
	if _terrain:
		_terrain.set_shader_parameter("soft_light", 1.0 if on else 0.0)
		_terrain.set_shader_parameter("cloud", 1.0 if on else 0.0)
	if _trees:
		_trees.set_shader_parameter("soft_light", 1.0 if on else 0.0)


func _set_grade(on: bool) -> void:
	grade = on
	if _grade_rect:
		_grade_rect.visible = on
		_env.fog_light_color = _fog_colour.lerp(Color(0.86, 0.88, 0.96), 0.5) if on else _fog_colour
		_env.fog_depth_begin = _fog_begin * 0.6 if on else _fog_begin
		_env.fog_depth_end = _fog_end * 0.9 if on else _fog_end


func _set_tilt(on: bool) -> void:
	tilt = on
	if _tilt_rect:
		_tilt_rect.visible = on


func _set_wind(on: bool) -> void:
	wind = on
	if _trees:
		_trees.set_shader_parameter("wind", 1.0 if on else 0.0)
