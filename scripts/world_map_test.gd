extends Node3D
## World-map test (Later: Creatures and world card "Fully 3D world map, FF7-style"). Throwaway: a rough answer
## to whether an FF7-style 3D world map built from real elevation data can run, before anything is designed.
##
## The ground is the Lake District, from Copernicus GLO-30 heights and ESA WorldCover land cover, turned into
## two images by tools/world_map/make_world_map.py. Heights are exaggerated, the land cover paints the ground and
## puts trees on the woods, and the map curves away over the horizon as FF7's does. Pip walks on it with the move
## actions (camera-relative), runs with run_toggle, and can't walk into water. The corner shows FPS, draw calls
## and triangles, since the web build's speed is the open risk. Plain heightmap meshes, in chunks so the camera
## skips the ones it can't see; Terrain3D (the card's likely route) couldn't be downloaded from the cloud.

const HEIGHT_TEX := preload("res://assets/world_map/height.png")
const BIOME_TEX := preload("res://assets/world_map/biome.png")
const TERRAIN := preload("res://scripts/world_map_terrain.gdshader")
const WATER := preload("res://scripts/world_map_water.gdshader")
const TREE := preload("res://scripts/world_map_tree.gdshader")
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const LOOK := preload("res://scripts/world_map_look.gd")

## The height map's range in metres (printed by make_world_map.py).
@export var metres_low := 0.0
@export var metres_high := 957.9
## Metres per world unit across the ground: the map is about 65 km wide over 512 units.
@export var metres_per_unit := 127.0
## How much taller than real the fells are drawn.
@export var exaggeration := 2.5
## Grid cells per chunk side (the map is 512 cells across).
@export var chunk_cells := 64
## How strongly the map curves away (0: flat). The water and trees share it.
@export var curve := 0.0018
## At most this many trees, spread over the woods.
@export var max_trees := 8000
@export var pip_height := 1.6
@export var walk_speed := 5.0
@export var run_speed := 11.0
## Where Pip starts, in map cells (0-512 across, 0-512 down from the north edge): Borrowdale, looking north
## over Derwentwater to Skiddaw.
@export var start_cell := Vector2(234.0, 214.0)
## The camera's offset behind and above Pip, and how far ahead of him it looks (so the horizon shows).
@export var camera_offset := Vector3(0.0, 15.0, 19.0)

@export var look_ahead := 10.0

var _size := 0
var _heights := PackedFloat32Array()
var _water := PackedByteArray()
var _materials: Array[ShaderMaterial] = []
var _pip: Node3D
var _pip_anim: AnimationPlayer
var _camera: Camera3D
var _label: Label
var _yaw := 0.0
var _tree_count := 0
var _running := false


func _ready() -> void:
	_read_heights()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.80, 0.95)
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color(0.70, 0.84, 0.96)
	env.environment.fog_mode = Environment.FOG_MODE_DEPTH
	env.environment.fog_depth_begin = 90.0
	env.environment.fog_depth_end = 320.0
	add_child(env)

	_build_terrain()
	_build_water()
	_build_trees()
	_build_pip()

	_camera = Camera3D.new()
	_camera.fov = 45.0
	_camera.far = 600.0
	add_child(_camera)

	var hud := CanvasLayer.new()
	add_child(hud)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	hud.add_child(_label)
	var credit := Label.new()
	credit.text = "Heights: Copernicus DEM GLO-30 (ESA, EU). Land cover: ESA WorldCover 2021, CC BY 4.0."
	credit.position = Vector2(16, 1040)
	credit.add_theme_font_size_override("font_size", 18)
	credit.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	credit.add_theme_color_override("font_outline_color", Color.BLACK)
	credit.add_theme_constant_override("outline_size", 4)
	hud.add_child(credit)

	# Look levers (keys 1 to 5, 0 for all), off until pressed.
	var look := LOOK.new()
	add_child(look)
	look.setup(env.environment, _materials)
	var on := OS.get_environment("LOOK").split(",")  # probes: LOOK=paint,light,grade,tilt,wind or all
	if on.has("all"):
		look.set_all(true)
	else:
		look.paint = on.has("paint")
		look.light = on.has("light")
		look.grade = on.has("grade")
		look.tilt = on.has("tilt")
		look.wind = on.has("wind")

	_pip.position = _to_world(_dry_near(start_cell))
	_follow(1.0)


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := run_speed if _running else walk_speed
	if input.length() > 0.05:
		var move := Vector3(input.x, 0.0, input.y) * speed * delta
		var at := _pip.position
		# Slide along the shore: try the whole step, then each axis on its own.
		for step: Vector3 in [move, Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
			if step.length() > 0.0 and not _is_water(at + step):
				at += step
				break
		_pip.position = at
		_yaw = rotate_toward(_yaw, atan2(input.x, input.y), 12.0 * delta)
		_play("pip_walk", speed / walk_speed)
	else:
		_play("pip_idle", 1.0)
	_pip.position.y = height_at(_pip.position)
	_pip.rotation.y = _yaw
	_follow(minf(1.0, delta * 5.0))
	for m in _materials:
		m.set_shader_parameter("curve_centre", _pip.position)
	_label.text = "FPS %d   draw calls %d   triangles %dk   trees %d   (%s)" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
		_tree_count, "running" if _running else "walking"]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("run_toggle"):
		_running = not _running


## The ground's height (world units) under a world point, between the height map's cells.
func height_at(p: Vector3) -> float:
	var c := _to_cell(p)
	var x := clampf(c.x, 0.0, _size - 1.001)
	var y := clampf(c.y, 0.0, _size - 1.001)
	var ix := int(x)
	var iy := int(y)
	var fx := x - ix
	var fy := y - iy
	var a := lerpf(_h(ix, iy), _h(ix + 1, iy), fx)
	var b := lerpf(_h(ix, iy + 1), _h(ix + 1, iy + 1), fx)
	return lerpf(a, b, fy)


func _h(x: int, y: int) -> float:
	return _heights[y * _size + x]


func _is_water(p: Vector3) -> bool:
	var c := _to_cell(p).round()
	if c.x < 0 or c.y < 0 or c.x >= _size or c.y >= _size:
		return true
	return _water[int(c.y) * _size + int(c.x)] != 0


func _to_cell(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) + Vector2.ONE * (_size - 1) * 0.5


func _to_world(cell: Vector2) -> Vector3:
	var p := Vector3(cell.x - (_size - 1) * 0.5, 0.0, cell.y - (_size - 1) * 0.5)
	p.y = height_at(p)
	return p


## The nearest dry cell to `cell`, searching outward.
func _dry_near(cell: Vector2) -> Vector2:
	for r in range(0, 60):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2(dx, dy)
				if not _is_water(_to_world(c)):
					return c
	return cell


## Unpacks height.png: red and green are a 16-bit height over the map's range, blue marks water.
func _read_heights() -> void:
	var img := HEIGHT_TEX.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	_size = img.get_width()
	var data := img.get_data()
	_heights.resize(_size * _size)
	_water.resize(_size * _size)
	var scale := (metres_high - metres_low) / 65535.0 / metres_per_unit * exaggeration
	for i in _size * _size:
		var q := (data[i * 3] << 8) | data[i * 3 + 1]
		_heights[i] = (metres_low / metres_per_unit * exaggeration) + q * scale
		_water[i] = 1 if data[i * 3 + 2] > 127 else 0


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("curve", curve)
	_materials.append(m)
	return m


## The ground as chunks of chunk_cells x chunk_cells, each its own mesh so unseen ones are culled.
func _build_terrain() -> void:
	var mat := _material(TERRAIN)
	mat.set_shader_parameter("biome_tex", BIOME_TEX)
	mat.set_shader_parameter("map_size", float(_size - 1))
	var cells := _size - 1
	for cz in range(0, cells, chunk_cells):
		for cx in range(0, cells, chunk_cells):
			var mi := MeshInstance3D.new()
			mi.mesh = _chunk(cx, cz, mini(chunk_cells, cells - cx), mini(chunk_cells, cells - cz))
			mi.material_override = mat
			# The curve moves vertices down in the shader, so the box must reach below them.
			mi.extra_cull_margin = 40.0
			add_child(mi)


func _chunk(x0: int, z0: int, w: int, d: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var half := (_size - 1) * 0.5
	for z in range(z0, z0 + d + 1):
		for x in range(x0, x0 + w + 1):
			verts.append(Vector3(x - half, _h(x, z), z - half))
			var l := _h(maxi(x - 1, 0), z)
			var r := _h(mini(x + 1, _size - 1), z)
			var u := _h(x, maxi(z - 1, 0))
			var dn := _h(x, mini(z + 1, _size - 1))
			normals.append(Vector3(l - r, 2.0, u - dn).normalized())
	var row := w + 1
	for z in d:
		for x in w:
			var i := z * row + x
			indices.append_array([i, i + 1, i + row, i + 1, i + row + 1, i + row])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The sea: one big plane at sea level, reaching well past the map so the horizon is water.
func _build_water() -> void:
	var mat := _material(WATER)
	mat.set_shader_parameter("height_tex", HEIGHT_TEX)
	mat.set_shader_parameter("map_size", float(_size - 1))
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400, 1400)
	plane.subdivide_width = 140
	plane.subdivide_depth = 140
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position.y = metres_low / metres_per_unit * exaggeration + 0.15
	mi.extra_cull_margin = 400.0
	add_child(mi)


## Trees on the land cover's woods (its darkest green), one MultiMesh of little cones.
func _build_trees() -> void:
	var img := BIOME_TEX.get_image()
	if img.is_compressed():
		img.decompress()
	var spots: Array[Vector2] = []
	var w := img.get_width()
	var step := 2
	for y in range(0, w, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			if c.g > c.r * 1.8 and c.g < 0.5 and c.b < c.g:
				spots.append(Vector2(x, y) * float(_size - 1) / w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	spots.shuffle()
	_tree_count = mini(spots.size(), max_trees)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.35
	cone.height = 1.1
	cone.radial_segments = 6
	cone.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = _tree_count
	for i in _tree_count:
		var c: Vector2 = spots[i] + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8))
		var p := _to_world(c)
		var s := rng.randf_range(0.7, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s * rng.randf_range(0.9, 1.4), s)),
				p + Vector3(0, 0.5 * s, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _material(TREE)
	mmi.extra_cull_margin = 400.0
	add_child(mmi)


## Pip, from his rig, at map scale, with his toon fill and hull lines.
func _build_pip() -> void:
	_pip = Node3D.new()
	add_child(_pip)
	var model := PIP.instantiate() as Node3D
	_pip.add_child(model)
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	var top := 0.0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, mi.get_aabb().end.y)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var name := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if name.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif name == "pip_brow":
				mat.set_shader_parameter("base_tex", PIP_BROW)
			else:
				mat.set_shader_parameter("base_tex", PIP_TEX)
				mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
	var s := pip_height / maxf(top, 0.01)
	model.scale = Vector3.ONE * s
	hull.set_shader_parameter("thickness", 0.022)
	_pip_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	for clip: StringName in _pip_anim.get_animation_list():
		_pip_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR


func _play(clip: String, pace: float) -> void:
	if _pip_anim.has_animation(clip) and _pip_anim.current_animation != clip:
		_pip_anim.play(clip)
	_pip_anim.speed_scale = pace


func _follow(weight: float) -> void:
	var want := _pip.position + camera_offset
	_camera.position = _camera.position.lerp(want, weight)
	_camera.look_at(_pip.position + Vector3(0, pip_height * 0.6, -look_ahead), Vector3.UP)
