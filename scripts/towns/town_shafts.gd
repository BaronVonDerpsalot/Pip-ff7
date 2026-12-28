class_name TownShafts
extends MultiMeshInstance3D
## Light falling into a cliff's cave (THE-358): through its two mouths, and down cracks in the roof half way between its jars. Every beam, the patch
## under it and the crack over it are cards in one draw (tidesend_shaft.gdshader). Nothing is lit by them, and nothing stops them.

const LOOK := preload("res://scripts/towns/tidesend_shaft.gdshader")
const BEAM := 0
const PATCH := 1
const CRACK := 2
const EVERY := 13.0          ## metres between cracks, as between jars (TownRock.jars)

var _cards: Array = []       # of [Transform3D, Color]
var _rng := RandomNumberGenerator.new()


func _init(rock: TownRock) -> void:
	_rng.seed = 358
	var l: PackedVector2Array = rock.cave["line"]
	var y: PackedFloat32Array = rock.cave["floor"]
	var tall := float(rock.cave["tall"])
	var wide := float(rock.cave["w"])
	var long := 0.0
	for i in range(1, l.size()):
		long += l[i].distance_to(l[i - 1])
	var run := 0.0
	var next := 15.5
	for i in range(1, l.size() - 1):
		run += l[i].distance_to(l[i - 1])
		if run > next and long - run > 7.0:
			next += EVERY
			_fall_in(Vector3(l[i].x, y[i], l[i].y), tall, (l[i + 1] - l[i]).normalized())
	for end: Array in [[0, 1], [l.size() - 1, -1]]:
		var at := l[end[0]]
		var into := (l[int(end[0]) + int(end[1]) * 3] - at).normalized()
		_mouth(Vector3(at.x, y[end[0]], at.y), Vector3(into.x, 0, into.y), tall, wide)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _card()
	multimesh.instance_count = _cards.size()
	for i in _cards.size():
		multimesh.set_instance_transform(i, _cards[i][0])
		multimesh.set_instance_custom_data(i, _cards[i][1])
	var m := ShaderMaterial.new()
	m.shader = LOOK
	TownEffects.add("shafts", m, "shafts", 1.0)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.0


func _fall_in(floor_at: Vector3, tall: float, along: Vector2) -> void:
	var way := Vector3(along.x, 0, along.y)
	var side := way.cross(Vector3.UP)
	var roof := floor_at + Vector3.UP * tall * 0.97 + side * _rng.randf_range(-0.6, 0.6)
	var land := floor_at + side * _rng.randf_range(-0.7, 0.7) + way * 1.1
	_flat(roof, way, 2.2, 0.55, CRACK, 0.9)
	for k in 4:
		var o := way * (k - 1.5) * 0.42
		_beam(roof + o, land + o * 1.5, _rng.randf_range(0.45, 0.95), _rng.randf_range(0.14, 0.26))
	_flat(land + Vector3.UP * 0.07, way, 3.0, 1.7, PATCH, 0.22)


func _mouth(at: Vector3, into: Vector3, tall: float, wide: float) -> void:
	var side := into.cross(Vector3.UP)
	for k in 4:
		var o := side * (k - 1.5) * wide * 0.2
		_beam(at + o + into * 0.4 + Vector3.UP * tall * 0.93, at + o * 1.1 + into * _rng.randf_range(5.0, 7.0), _rng.randf_range(0.7, 1.3), _rng.randf_range(0.08, 0.16))
	_flat(at + into * 5.4 + Vector3.UP * 0.12, into, 4.4, wide * 0.8, PATCH, 0.12)


func _beam(from: Vector3, to: Vector3, wide: float, strong: float) -> void:
	var way := to - from
	var side := way.cross(Vector3.RIGHT if absf(way.normalized().x) < 0.8 else Vector3.BACK).normalized()
	_cards.append([Transform3D(side * wide, way, way.cross(side).normalized(), from), Color(BEAM, _rng.randf(), strong)])


func _flat(at: Vector3, along: Vector3, long: float, wide: float, what: int, strong: float) -> void:
	var side := along.cross(Vector3.UP).normalized() * wide
	_cards.append([Transform3D(along * long, side, Vector3.UP, at), Color(what, _rng.randf(), strong)])


## One square: x across, y down it. A beam's hangs from its top, the others lie round their middle.
func _card() -> ArrayMesh:
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0.5, 0.5, 0), Vector3(-0.5, 0.5, 0)])
	made[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	made[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
	return mesh
