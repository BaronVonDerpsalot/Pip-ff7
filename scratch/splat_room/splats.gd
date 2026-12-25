class_name Splats
extends MultiMeshInstance3D
## A room's splats, and the room's floor and furniture as a grid of heights (prep.py). The order they're drawn in is worked
## out on another thread by SplatSorter (native/) whenever the camera has moved.

const BATCH := 128
const PER_ROW := 1024

var count := 0
## How many of them to draw: the most important ones come first in the file. Fewer are also drawn with tighter edges.
var share := 1.0:
	set(value):
		share = value
		_mat.set_shader_parameter("faintest", 0.008 if share > 0.9 else 0.016 if share > 0.4 else 0.025)
## Splats nearer the camera than this aren't drawn.
var near := 0.12
var sort_ms := 0.0
var cell := 0.05
var origin := Vector2.ZERO
var size := Vector2i.ZERO
var start := Vector2.ZERO
var boxes: Array = []
var _floor: PackedFloat32Array
var _top: PackedFloat32Array
var _sorter: RefCounted
var _mat := ShaderMaterial.new()
var _order: ImageTexture
var _blank: PackedByteArray
var _rows := 0
var _task := -1
var _seen := Transform3D(Basis.IDENTITY, Vector3(0, 1000, 0))
var _seen_share := 0.0
var _done: Image
var _done_count := 0


func open(name_: String) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://room/%s.json" % name_))
	count = int(info["count"])
	_rows = int(info["rows"])
	cell = info["cell"]
	origin = Vector2(info["origin"][0], info["origin"][1])
	size = Vector2i(int(info["size"][0]), int(info["size"][1]))
	start = Vector2(info["start"][0], info["start"][1])
	boxes = info["boxes"]
	var file := FileAccess.open("res://room/%s.bin" % name_, FileAccess.READ)
	var full := _rows * PER_ROW
	_mat.shader = preload("res://splats.gdshader")
	_mat.set_shader_parameter("pos_tex", _texture(file.get_buffer(full * 16), Image.FORMAT_RGBAF))
	_mat.set_shader_parameter("axes_a_tex", _texture(file.get_buffer(full * 8), Image.FORMAT_RGBAH))
	_mat.set_shader_parameter("axes_b_tex", _texture(file.get_buffer(full * 4), Image.FORMAT_RGH))
	_mat.set_shader_parameter("colour_tex", _texture(file.get_buffer(full * 4), Image.FORMAT_RGBA8))
	_sorter = ClassDB.instantiate(&"SplatSorter")
	_sorter.call(&"setup", file.get_buffer(count * 16).to_float32_array(), count)
	_floor = file.get_buffer(size.x * size.y * 4).to_float32_array()
	_top = file.get_buffer(size.x * size.y * 4).to_float32_array()
	_blank.resize(full * 4)
	_order = _texture(_blank, Image.FORMAT_RF)
	_mat.set_shader_parameter("order_tex", _order)

	var points := PackedVector3Array()
	var index := PackedInt32Array()
	for i in BATCH:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(Vector3(corner.x, corner.y, i))
		for k: int in [0, 1, 2, 0, 2, 3]:
			index.append(i * 4 + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _mat)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = ceili(float(count) / BATCH)
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3.ONE * -100.0, Vector3.ONE * 200.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _texture(bytes: PackedByteArray, format: Image.Format) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(PER_ROW, _rows, false, format, bytes))


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Takes in the last order if it's ready, and asks for a new one if the camera has moved since.
func follow(camera: Camera3D) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_order.update(_done)
		_mat.set_shader_parameter("count", _done_count)
		multimesh.visible_instance_count = ceili(float(_done_count) / BATCH)
	var t := camera.global_transform
	if share == _seen_share and t.origin.distance_to(_seen.origin) < 0.004 and t.basis.z.distance_to(_seen.basis.z) < 0.002:
		return
	_seen = t
	_seen_share = share
	var screen := get_viewport().get_visible_rect().size
	var ty := tan(deg_to_rad(camera.fov) * 0.5)
	var view := PackedFloat32Array([t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.y, t.basis.x.z,
		t.basis.y.x, t.basis.y.y, t.basis.y.z, -t.basis.z.x, -t.basis.z.y, -t.basis.z.z,
		ty * screen.x / screen.y, ty, near, count * share])
	_task = WorkerThreadPool.add_task(_sort.bind(view), true)


func _sort(view: PackedFloat32Array) -> void:
	var from := Time.get_ticks_usec()
	var bytes: PackedByteArray = _sorter.call(&"sort", _blank, view)
	_done_count = _sorter.call(&"count")
	_done = Image.create_from_data(PER_ROW, _rows, false, Image.FORMAT_RF, bytes)
	sort_ms = (Time.get_ticks_usec() - from) / 1000.0


## True once what's on the screen is in the right order for where the camera is now.
func settled() -> bool:
	return _task < 0


func shadow(at: Vector3, across: float, dark: float) -> void:
	_mat.set_shader_parameter("shadow_at", at)
	_mat.set_shader_parameter("shadow_size", across)
	_mat.set_shader_parameter("shadow_dark", dark)


func _index(x: float, z: float) -> int:
	var i := int((x - origin.x) / cell)
	var j := int((z - origin.y) / cell)
	return -1 if i < 0 or j < 0 or i >= size.x or j >= size.y else j * size.x + i


## The floor's own height, eased between the grid's squares.
func floor_at(x: float, z: float) -> float:
	var u := clampf((x - origin.x) / cell - 0.5, 0.0, size.x - 1.001)
	var v := clampf((z - origin.y) / cell - 0.5, 0.0, size.y - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * size.x + i
	return lerpf(lerpf(_floor[k], _floor[k + 1], u - i), lerpf(_floor[k + size.x], _floor[k + size.x + 1], u - i), v - j)


## How tall whatever stands here is, above the floor. 0 on open floor.
func thing_at(x: float, z: float) -> float:
	var k := _index(x, z)
	return 10.0 if k < 0 else _top[k]
