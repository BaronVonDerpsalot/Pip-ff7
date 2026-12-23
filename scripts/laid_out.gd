class_name LaidOut
extends Node3D
## The end of a collecting quest (LPR-14): Pip takes each thing he found out of his pocket, one at a time, and lays it on the
## ground in a curve between him and whoever asked. The pocket move of Cutscene._carry backwards: they grow on the way out.
## Asked for by an npc block's `lays: <conversation> | <thing> <thing> ...` in lines/story_3d.txt (Story3D.talk).

const PROPS := "res://assets/creatures/props/"
const EACH := 0.55      ## seconds between one thing and the next
const MOVE := 0.9       ## seconds for one to get from his pocket to the ground
const REACH := 1.25     ## metres from Pip to the curve
const SPREAD := 0.62    ## metres along the curve from one thing to the next
const POP := 0.35       ## seconds for them to be gathered up when the talk ends

## thing: the model (empty: made here), its height, how far off the ground its middle floats when laid down
const THINGS := {
	"reed": ["", 0.85],
	"string": ["band_string.glb", 0.2],
	"skin": ["drum_skin.glb", 0.6],
	"bunting": ["bunting_strip.glb", 0.3],
	"pot": ["", 0.35],
	"carving": ["", 0.35],
}

var _from := Vector3.ZERO
var _laid: Array[Node3D] = []
var _gone := false
var _host: Node3D


## Lays `things` out in front of `pip`, towards `to`. `host` is the district, whose own kit and materials they are made of.
func lay(host: Node3D, things: PackedStringArray, pip: Node3D, to: Vector3) -> void:
	var ahead := to - pip.global_position
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else pip.global_basis.z
	_from = pip.global_position + Vector3(0.0, 0.45, 0.0)
	var n := things.size()
	for i in n:
		if not THINGS.has(things[i]):
			push_warning("LaidOut: no thing called '%s'" % things[i])
			continue
		var turn := (float(i) - float(n - 1) / 2.0) * SPREAD / REACH
		# laid to the near side of a straight line, so neither Pip nor the other one stands on them
		var dir := ahead.rotated(Vector3.UP, turn + PI * 0.36)
		var at := pip.global_position + dir * REACH
		var thing := _make(host, things[i])
		thing.rotation.y = atan2(-dir.x, -dir.z) + PI
		thing.visible = false
		add_child(thing)
		_laid.append(thing)
		var tween := create_tween()
		tween.tween_interval(0.35 + EACH * i)
		tween.tween_method(_move.bind(thing, at), 1.0, 0.0, MOVE)
	# the camera comes round to the side they are on and down close, and goes back to his shoulder in `gather`
	var side := ahead.rotated(Vector3.UP, PI * 0.36)
	_host = host
	_host.set("cam_scene", {"at": pip.global_position + side * REACH * 0.6 + Vector3(0.0, 0.1, 0.0), "yaw": atan2(side.x, side.z),
			"pitch": deg_to_rad(24.0), "dist": 5.2})


func _make(host: Node3D, what: String) -> Node3D:
	var spec: Array = THINGS[what]
	if String(spec[0]) != "":
		var piece: Node3D = host.call("_piece", PROPS + String(spec[0]), Vector3.ZERO, 0.0, 0.0, float(spec[1]))
		piece.get_parent().remove_child(piece)
		return piece
	if what != "reed":
		return MusicStand.make(host, what)
	var reed := Node3D.new()   # lying on its side: a fat green stem, a paler cut end and a leaf
	var lie := Node3D.new()
	lie.rotation.z = PI / 2.0 - 0.12
	lie.position = Vector3(float(spec[1]) / 2.0, 0.08, 0.0)
	reed.add_child(lie)
	var green: Material = host.call("_mat", 0, Color("6fbf3c"))
	host.call("_cyl", 0.11, float(spec[1]), green, Vector3.ZERO, lie, true, 12)
	host.call("_cyl", 0.125, 0.05, host.call("_mat", 0, Color("4f9a2c")), Vector3(0.0, float(spec[1]) * 0.45, 0.0), lie, true, 12)
	host.call("_cyl", 0.08, 0.02, host.call("_mat", 0, Color("e4f0b8")), Vector3(0.0, float(spec[1]), 0.0), lie, false, 12)
	return reed


## `k` is how far into the pocket it is: 1 in it, 0 lying down (Cutscene.pocket_scale).
func _move(k: float, thing: Node3D, at: Vector3) -> void:
	if _gone:
		return
	thing.visible = true
	thing.scale = Vector3.ONE * Cutscene.pocket_scale(k, false)
	thing.global_position = at.lerp(_from, smoothstep(0.15, 1.0, k)) + Vector3(0.0, sin(k * PI) * 0.7, 0.0)


## Everything hops up and goes, and so does this node.
func gather() -> void:
	_gone = true
	if _host != null:
		_host.set("cam_scene", {})
	var tween := create_tween().set_parallel()
	tween.tween_interval(POP)
	for thing in _laid:
		tween.tween_property(thing, "scale", Vector3.ONE * 0.02, POP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(thing, "position:y", thing.position.y + 0.5, POP)
	tween.chain().tween_callback(queue_free)
