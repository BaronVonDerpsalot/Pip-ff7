class_name FilmFlock
extends Node3D
## Hundreds of Pips drawn at once: each is one of the run's still poses, and the poses take turns so that they all run.
## `put` places Pip number i for this frame; call `begin` before and `done` after.

var _packs: Array[MultiMesh] = []
var _counts := PackedInt32Array()
var _beat := 0.0


## `meshes`: from FilmPip.flock_meshes. `most`: how many Pips there may be.
func setup(meshes: Array[ArrayMesh], most: int, shadows := true) -> void:
	for m in meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = most
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3.ONE * -600.0, Vector3.ONE * 1200.0)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_packs.append(mm)
	_counts.resize(meshes.size())


## `turns`: how many times round the run's loop they are.
func begin(turns: float) -> void:
	_beat = turns
	_counts.fill(0)


func put(i: int, at: Vector3, basis_: Basis) -> void:
	var k := int(fposmod(_beat + i * 0.618034, 1.0) * _packs.size()) % _packs.size()
	var n := _counts[k]
	if n < _packs[k].instance_count:
		_packs[k].set_instance_transform(n, Transform3D(basis_, at))
		_counts[k] = n + 1


func done() -> void:
	for k in _packs.size():
		_packs[k].visible_instance_count = _counts[k]
