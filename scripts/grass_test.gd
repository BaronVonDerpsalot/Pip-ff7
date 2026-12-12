extends "res://scripts/world_map_test.gd"
## OpenGrass trial on the world map (THE-28, side experiment, kept off main). The world map test plus the OpenGrass
## addon (addons/open_grass, MIT) on the grassland, with a dirt road painted in so the density mask keeps it bare.
## Pip carries an OpenGrassBody3D, so the grass parts for him and he leaves a trail. The corner shows FPS and the
## grass quality; the buttons top right change the quality and run a benchmark (each level for a few seconds while
## Pip walks about), whose results stay on screen so they can be read off a phone.
## Command-line extras (after `--`): --level=low|medium|high|ultra|off, --demo (scripted walk), --bench=PATH
## (benchmark, write JSON to PATH, quit).

const GRASS_SCRIPT := preload("res://addons/open_grass/open_grass_3d.gd")
const BODY_SCRIPT := preload("res://addons/open_grass/open_grass_body_3d.gd")
const LEVELS: Array[String] = ["off", "low", "medium", "high", "ultra"]
const ROAD := [Vector2(255, 196), Vector2(253, 208), Vector2(256, 218), Vector2(255, 226), Vector2(252, 236),
		Vector2(254, 248), Vector2(258, 262), Vector2(262, 276)]
const BRANCH := [Vector2(255, 226), Vector2(266, 223), Vector2(278, 227), Vector2(292, 226)]
const ROAD_COLOUR := Color(0.70, 0.56, 0.38)

var _grass: Node3D
var _level := "medium"
var _quality_button: Button
var _bench_button: Button
var _result_label: Label
var _grass_label: Label
var _demo := false
var _demo_time := 0.0
var _bench_path := ""
var _bench_index := -1
var _bench_time := 0.0
var _bench_frames: Array[float] = []
var _bench_results := {}
var _bench_clock := 0.0
var _held: Array[String] = []


func _ready() -> void:
	start_cell = Vector2(255, 222)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--level="):
			_level = a.substr(8)
		elif a == "--demo":
			_demo = true
		elif a.begins_with("--bench="):
			_bench_path = a.substr(8)
	super._ready()
	var biome := _paint_road()
	(_materials[0] as ShaderMaterial).set_shader_parameter("biome_tex", biome[0])
	_build_grass(biome[1])
	_build_ui()
	if _bench_path != "":
		_start_bench()


## The land-cover image with a dirt road painted over it, as a texture, and the grass mask read from the same image
## (grass where the ground is grassland green, none on road, water, woods, cropland or rock).
func _paint_road() -> Array:
	var img := BIOME_TEX.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	var px := img.get_width() / float(_size - 1)
	for line: Array in [ROAD, BRANCH]:
		var pts := _smooth(line)
		for i in pts.size():
			_dab(img, pts[i] * px, 1.25 * px, ROAD_COLOUR)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var small := img.duplicate() as Image
	small.clear_mipmaps()
	small.resize(_size, _size, Image.INTERPOLATE_BILINEAR)
	var data := PackedByteArray()
	data.resize(_size * _size)
	var rgb := small.get_data()
	for i in _size * _size:
		var r := rgb[i * 3] / 255.0
		var g := rgb[i * 3 + 1] / 255.0
		var m := smoothstep(0.55, 0.65, g) * smoothstep(0.02, 0.18, g - r)
		data[i] = int(m * 255.0)
	var mask := ImageTexture.create_from_image(Image.create_from_data(_size, _size, false, Image.FORMAT_R8, data))
	return [tex, mask]


func _dab(img: Image, at: Vector2, radius: float, colour: Color) -> void:
	var r := int(ceil(radius)) + 1
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := int(at.x) + dx
			var y := int(at.y) + dy
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d := Vector2(x + 0.5, y + 0.5).distance_to(at)
			var k := 1.0 - smoothstep(radius * 0.55, radius, d)
			if k > 0.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(colour, k))


## Catmull-Rom through the control points, one point about every half cell.
func _smooth(pts: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in pts.size() - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		var steps := int(p1.distance_to(p2) * 2.0)
		for s in steps:
			var t := s / float(steps)
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	return out


func _build_grass(mask: Texture2D) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.0
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.378, -0.620, -0.688), Vector3.UP)
	add_child(sun)
	var peak := 0.001
	for h in _heights:
		peak = maxf(peak, h)
	var norm := PackedFloat32Array()
	norm.resize(_size * _size)
	for i in _heights.size():
		norm[i] = _heights[i] / peak
	var himg := Image.create_from_data(_size, _size, false, Image.FORMAT_RF, norm.to_byte_array())
	himg.convert(Image.FORMAT_RH)
	_grass = GRASS_SCRIPT.new()
	_grass.set("heightmap", ImageTexture.create_from_image(himg))
	_grass.set("height_scale", peak)
	# the shader reads the maps by uv over the whole texture, so the rectangle is the full 512 cells
	var rect := Rect2(-_size * 0.5, -_size * 0.5, _size, _size)
	_grass.set("terrain_rect", rect)
	_grass.set("mask", mask)
	_grass.set("mask_rect", rect)
	_grass.set("follow", _pip)
	add_child(_grass)
	_grass.call("apply_preset", "meadow")
	# brighter and bluer than the meadow preset, so the blades sit in the map's painted greens instead of speckling it
	_grass.set("root_color", Color(0.20, 0.40, 0.11))
	_grass.set("tip_color", Color(0.50, 0.74, 0.28))
	_grass.set("dry_color", Color(0.66, 0.70, 0.32))
	_grass.set("dryness", 0.12)
	_grass.set("blade_width", 0.035)
	_grass.set("wind_strength", 0.5)
	var body := BODY_SCRIPT.new() as Node3D
	body.set("radius", 0.9)
	body.position.y = 0.4
	_pip.add_child(body)
	_apply_level(_level)


func _apply_level(level: String) -> void:
	_level = level
	_grass.visible = level != "off"
	_grass.set_process(level != "off")
	if level != "off":
		_grass.call("apply_quality", level)
		# a wider full-density disc than the addon's own, since the camera sits well back from Pip
		_grass.set("full_density_distance", _grass.get("full_density_distance") + 6.0)
	if _quality_button:
		_quality_button.text = "Grass: " + level


func _build_ui() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	_quality_button = _button(hud, Vector2(1500, 12), "Grass: " + _level)
	_quality_button.pressed.connect(func() -> void:
		_apply_level(LEVELS[(LEVELS.find(_level) + 1) % LEVELS.size()]))
	_bench_button = _button(hud, Vector2(1500, 92), "Run benchmark")
	_bench_button.pressed.connect(_start_bench)
	_grass_label = Label.new()
	_grass_label.position = Vector2(16, 52)
	_result_label = Label.new()
	_result_label.position = Vector2(16, 100)
	for l: Label in [_grass_label, _result_label]:
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
		hud.add_child(l)


func _button(parent: Node, at: Vector2, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.position = at
	b.custom_minimum_size = Vector2(400, 70)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 32)
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	var mat = _grass.get("_material")
	if mat != null:
		mat.set_shader_parameter("world_curve", curve)
		mat.set_shader_parameter("curve_centre", _pip.position)
	_grass_label.text = "grass: %s   blades %dk" % [_level, int(_grass.call("blade_count") / 1000.0) if _level != "off" else 0]
	if _bench_index >= 0:
		_bench_step(delta)


func _physics_process(delta: float) -> void:
	if _demo or _bench_index >= 0:
		_demo_time += delta
		_drive(_demo_time)
	super._physics_process(delta)


## A scripted walk, so every run (and every quality) covers the same ground: up the road, off into the grass, round.
func _drive(t: float) -> void:
	var legs: Array = [["move_up"], ["move_up", "move_right"], ["move_right"], ["move_down", "move_right"],
			["move_down"], ["move_down", "move_left"], ["move_left"], ["move_up", "move_left"]]
	var want: Array = legs[int(t / 2.5) % legs.size()]
	for a in ["move_up", "move_down", "move_left", "move_right"]:
		if want.has(a):
			Input.action_press(a)
		else:
			Input.action_release(a)


func _start_bench() -> void:
	if _bench_index >= 0:
		return
	_bench_results.clear()
	_bench_index = 0
	_bench_time = 0.0
	_bench_frames.clear()
	_bench_clock = 0.0
	_bench_button.disabled = true
	_apply_level(LEVELS[0])


## Each level: two seconds to settle, then eight seconds sampled. Average FPS, and the worst 5% of frames as FPS.
func _bench_step(delta: float) -> void:
	_bench_time += delta
	if _bench_time > 2.0:
		_bench_frames.append(delta)
	var shown := "benchmark: " + _level + "\n"
	for k: String in _bench_results:
		shown += "%s  avg %d  low %d\n" % [k, _bench_results[k]["avg"], _bench_results[k]["low5"]]
	_result_label.text = shown
	if _bench_time >= 10.0:
		_bench_frames.sort()
		var total := 0.0
		for f in _bench_frames:
			total += f
		var worst := _bench_frames.slice(int(_bench_frames.size() * 0.95))
		var wsum := 0.0
		for f in worst:
			wsum += f
		_bench_results[_level] = {"avg": snappedf(_bench_frames.size() / total, 0.1),
				"low5": snappedf(worst.size() / maxf(wsum, 0.0001), 0.1)}
		print("bench ", _level, " ", _bench_results[_level])
		_bench_index += 1
		_bench_time = 0.0
		_bench_frames.clear()
		if _bench_index >= LEVELS.size():
			_bench_index = -1
			_bench_button.disabled = false
			var shown2 := "benchmark done:\n"
			for k: String in _bench_results:
				shown2 += "%s  avg %d  low %d\n" % [k, _bench_results[k]["avg"], _bench_results[k]["low5"]]
			_result_label.text = shown2
			for a in ["move_up", "move_down", "move_left", "move_right"]:
				Input.action_release(a)
			if _bench_path != "":
				var f := FileAccess.open(_bench_path, FileAccess.WRITE)
				f.store_string(JSON.stringify(_bench_results, "  "))
				f.close()
				get_tree().quit()
		else:
			_apply_level(LEVELS[_bench_index])
