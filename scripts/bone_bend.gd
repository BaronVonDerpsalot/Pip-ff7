class_name BoneBend
extends SkeletonModifier3D
## Turns single bones on top of whatever clip is playing, for acting a scene needs and no clip has: a paw up, a look down, one
## foot tapping (Cinema3D, `bend` and `tap`). The turns are degrees in the body's own frame: x tips it forward, y round, z to the side.
## It works on Pip and on any creature, because a modifier's work is undone each frame.

const NODE := ^"BoneBend"

var body: Node3D
var beat := 0.0
var _turns := {}   # bone name -> degrees
var _taps := {}    # bone name -> degrees at the top of the lift; it comes down on the beat


## The one on this body, made if it has none. Null for a body without a skeleton.
static func on(who: Node3D) -> BoneBend:
	var skel: Skeleton3D = null
	for s: Skeleton3D in who.find_children("*", "Skeleton3D", true, false):
		skel = s
		break
	if skel == null:
		return null
	var had := skel.get_node_or_null(NODE) as BoneBend
	if had != null:
		return had
	var made := BoneBend.new()
	made.name = "BoneBend"
	made.body = who
	skel.add_child(made)
	return made


## The bones that have a turn on them now.
func turned() -> Array:
	return _turns.keys()


func turn_of(bone: String) -> Vector3:
	return _turns.get(bone, Vector3.ZERO)


func set_turn(degrees: Vector3, bone: String) -> void:
	_turns[bone] = degrees


func set_tap(degrees: Vector3, bone: String) -> void:
	if degrees == Vector3.ZERO:
		_taps.erase(bone)
	else:
		_taps[bone] = degrees


## 0 on the beat, up between beats.
static func lift(at: float) -> float:
	return maxf(sin((fposmod(at, 1.0) - 0.3) / 0.7 * PI), 0.0)


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null or not is_instance_valid(body):
		return
	var to_body := body.global_basis.orthonormalized().inverse() * skel.global_basis.orthonormalized()
	var todo := {}
	for bone: String in _turns:
		todo[bone] = _turns[bone]
	for bone: String in _taps:
		todo[bone] = (todo.get(bone, Vector3.ZERO) as Vector3) + (_taps[bone] as Vector3) * lift(beat)
	for bone: String in todo:
		var i := skel.find_bone(bone)
		if i < 0:
			continue
		var deg: Vector3 = todo[bone]
		var by := to_body.inverse() * Basis.from_euler(deg * PI / 180.0) * to_body
		var pose := skel.get_bone_global_pose(i)
		pose.basis = by * pose.basis
		skel.set_bone_global_pose(i, pose)
