class_name Landmark
extends Node3D
## One thing you know a district by (THE-321): something solid, in one mesh with its colours painted on its corners, and whatever
## moves on it, in one MultiMesh. A landmark says what those are (`_make`) and what of it blocks the way (`solids`); this draws
## them, thins out whatever comes between the camera and Pip, and on Low keeps it all still, with no shadow or ink.
## Who stands where: town_landmarks.gd. Recipe: docs/recipes/washing-lane.md.

const CLOTH := preload("res://scripts/landmarks/cloth.gdshader")
const PAINTED := preload("res://scripts/landmarks/painted.gdshader")
const INK := preload("res://scripts/landmarks/painted_ink.gdshader")
const GROUP := &"landmarks"
const LOOK_EVERY := 0.5
const CLEAR_MOST := 14.0       ## however far the camera, whatever is beyond this shows
const FLOATS := 20             ## one card in the MultiMesh's buffer: 12 of place, 4 of colour, 4 of custom

enum What { SHEET, STRIPES, SHIRT, LONGJOHNS, SOCK, PATCHWORK, ROPE, BANNER, RIBBON }

static var _made := {}         # a landmark's name -> its mesh and its cards, made once

var _host: Node3D
var _solid: MeshInstance3D
var _moving: MultiMeshInstance3D
var _cards := PackedFloat32Array()
var _out := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
var _mats: Array[ShaderMaterial] = []
var _wait := 0.0


## Puts it in the square being built, with its middle at `at`, turned so its front (+z) looks along `yaw` (radians).
func stand(host: Node3D, at: Vector3, yaw := 0.0) -> void:
	_host = host
	position = at
	rotation.y = yaw
	add_to_group(GROUP)
	host.add_child(self)
	var turn := Basis(Vector3.UP, yaw)
	for s: Vector3 in solids():
		var p := turn * Vector3(s.x, 0, s.y)
		host._blockers.append({"c": Vector2(at.x + p.x, at.z + p.z), "r": s.z})


## What Pip walks round: x, z and how wide, in the landmark's own metres.
func solids() -> Array[Vector3]:
	return []


## Fills `_out` (with _tube, _ball, _box) and `_cards` (with _card, _strip).
func _make() -> void:
	pass


## What it was made as: two that differ need two names.
func _key() -> String:
	return String((get_script() as Script).resource_path)


## The mesh every card is drawn with, and what it is painted with.
func _card_mesh() -> Mesh:
	var card := QuadMesh.new()
	card.subdivide_width = 5
	card.subdivide_depth = 6
	card.center_offset = Vector3(0, -0.5, 0)
	return card


func _card_shader() -> Shader:
	return CLOTH


func _ready() -> void:
	if _solid != null:
		return   # it is moved under its square once it is made
	if not _made.has(_key()):
		_make()
		_made[_key()] = [_mesh(), _cards, _card_mesh()]
	var made: Array = _made[_key()]
	_solid = MeshInstance3D.new()
	_solid.mesh = made[0]
	_solid.material_override = _paint(PAINTED)
	add_child(_solid)
	var ink := MeshInstance3D.new()
	ink.mesh = _host._smooth_twin(made[0])
	ink.material_override = _paint(INK)
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Quality.tag_ink(ink)
	_solid.add_child(ink)
	var cards: PackedFloat32Array = made[1]
	if cards.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = made[2]
	mm.instance_count = cards.size() / FLOATS
	mm.buffer = cards
	_moving = MultiMeshInstance3D.new()
	_moving.multimesh = mm
	_moving.material_override = _paint(_card_shader())
	_moving.custom_aabb = mm.get_aabb().grow(1.0)
	add_child(_moving)


func _paint(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	_mats.append(m)
	return m


func _tell(what: StringName, v: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(what, v)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		_look()
	# whatever stands or hangs between the camera and Pip thins out, so it never hides him
	var cam := get_viewport().get_camera_3d()
	if cam != null and _host._pip != null:
		_tell(&"clear_to", clampf(cam.global_position.distance_to(_host._pip.global_position) - 1.0, 5.0, CLEAR_MOST))


## Twice a second: the picture quality and the time of day.
func _look() -> void:
	var low := Quality.current() == Quality.Tier.LOW
	_tell(&"wind", 0.0 if low else 1.0)
	_tell(&"ink", 0.0 if low else 1.0)
	var sun: DirectionalLight3D = _host._sun
	_tell(&"daylight", clampf(sun.light_energy * sun.light_color.get_luminance(), 0.0, 1.0))
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_solid.cast_shadow = shade
	if _moving != null:
		_moving.cast_shadow = shade


# --- Things that move ---------------------------------------------------------------------------------------------

## A cloth hung by its top edge at `at`, which runs `along`.
func _card(what: int, at: Vector3, along: Vector3, size: Vector2, col: Color, wind: float, pattern: float, rng: RandomNumberGenerator) -> void:
	_put(what, at, along.normalized() * size.x, Vector3.UP * size.y, Vector3(along.x, 0, along.z).normalized().cross(Vector3.UP), col, wind, pattern, rng.randf(), 0.0)


## A strip of cloth made fast at both ends.
func _strip(what: int, top: Vector3, bottom: Vector3, wide: float, col: Color, wind: float, rng: RandomNumberGenerator) -> void:
	var down := top - bottom
	var across := down.cross(Vector3.UP).normalized()
	_put(what, top, across * wide, down, across.cross(down).normalized(), col, wind, 0.0, rng.randf(), 1.0)


func _put(what: int, at: Vector3, x: Vector3, y: Vector3, z: Vector3, col: Color, wind: float, pattern: float, seed_: float, pinned: float) -> void:
	var c := col.srgb_to_linear()
	_cards.append_array([x.x, y.x, z.x, at.x, x.y, y.y, z.y, at.y, x.z, y.z, z.z, at.z, c.r, c.g, c.b, pattern, what, seed_, wind, pinned])


# --- Things that stand --------------------------------------------------------------------------------------------

func _tube(col: Color, bottom: float, top: float, h: float, foot: Vector3, sides := 10, turn := Basis(), shine := 0.0) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	_add(m, col, Transform3D(turn, foot + turn.y * h / 2.0), shine)


## A tube from one point to another.
func _limb(col: Color, a: Vector3, b: Vector3, thick: float, thin: float, sides := 8) -> void:
	_tube(col, thick, thin, a.distance_to(b), a, sides, Basis(Quaternion(Vector3.UP, (b - a).normalized())))


func _ball(col: Color, r: float, at: Vector3) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 9
	m.rings = 5
	_add(m, col, Transform3D(Basis(), at))


func _box(col: Color, size: Vector3, at: Transform3D) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(m, col, at)


## `shine` paints bright and dark streaks down it, as on polished metal.
func _add(m: PrimitiveMesh, col: Color, at: Transform3D, shine := 0.0) -> void:
	var arrays := m.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var first: int = _out["v"].size()
	_out["v"].append_array(at * verts)
	_out["n"].append_array(Transform3D(at.basis, Vector3.ZERO) * norms)
	var c := col.srgb_to_linear()
	var cols := PackedColorArray()
	cols.resize(verts.size())
	cols.fill(c)
	if shine > 0.0:
		for i in verts.size():
			var streak := sin(atan2(norms[i].x, norms[i].z) * 3.0 + 0.9)
			var lit := c.lerp(Color(1.0, 0.93, 0.68), shine * maxf(streak, 0.0)) if streak > 0.0 else c * (1.0 + shine * 0.6 * streak)
			cols[i] = Color(lit.r, lit.g, lit.b, col.a)
	_out["c"].append_array(cols)
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		_out["i"].append(first + i)


## What `_out` holds, as a mesh, and empties it.
func _mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _out["v"]
	arrays[Mesh.ARRAY_NORMAL] = _out["n"]
	arrays[Mesh.ARRAY_COLOR] = _out["c"]
	arrays[Mesh.ARRAY_INDEX] = _out["i"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_out = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	return mesh
