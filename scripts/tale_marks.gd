class_name TaleMarks
extends Node3D
## What the player's answers to Nanny Thrupp's story leave in the village (docs/recipes/her-canon.md): the King on his plinth,
## proud or toppled, and the reel or the house that shows where a whole city went. Placed by "tale" in the hand files
## (tools/district3d/). It looks at the flags as it goes, so a story told another way changes the village there and then.

const DIR := "res://assets/new_models/"
const ROUND := {"giant_reel": 2.1, "spool_house": 1.6}   ## metres that Pip walks round; the plinth has its own
const EVERY := 0.25   ## seconds between looks at the story flags
const STONE := Color("8f897b")
## what -> [flag, model, how tall, metres off the ground, the way it is turned]: the first whose flag is set stands there.
const THINGS := {
	"plinth": [["tale_king_hero", "mothrag_statue", 2.3, 0.62, 0.0], ["tale_king_villain", "mothrag_toppled", 1.7, 0.62, 0.0]],
	"folk": [["tale_folk_asleep", "giant_reel", 4.2, 0.0, 0.0], ["tale_folk_us", "spool_house", 6.4, 0.0, 0.0]],
	"nothing": [],   # a second somebody to talk to on the same spot (spool_home)
}

var _host: Node3D
var _what := ""
var _shown := ""
var _thing: Node3D
var _wait := 0.0
var _blocker := {}


static func attach(host: Node3D, what: String, at: Vector3, yaw: float) -> TaleMarks:
	var t := TaleMarks.new()
	t._host = host
	t._what = what
	t.position = at
	t.rotation_degrees.y = yaw
	host.add_child(t)
	return t


func _ready() -> void:
	if _what == "plinth":
		var base := Node3D.new()
		KitForms.tube(base, 1.35, 1.3, 0.18, KitForms.paint(STONE.darkened(0.12), 0.03), Vector3.ZERO, Vector3.ZERO, 8)
		KitForms.tube(base, 1.12, 1.08, 0.36, KitForms.paint(STONE, 0.03), Vector3(0, 0.18, 0), Vector3.ZERO, 8)
		KitForms.tube(base, 1.24, 1.24, 0.1, KitForms.paint(STONE.lightened(0.12), 0.03), Vector3(0, 0.53, 0), Vector3.ZERO, 8)
		var brass := BoxMesh.new()
		brass.size = Vector3(0.62, 0.24, 0.04)
		KitForms.add(base, brass, KitForms.paint(Color("c99a45"), 0.015), Vector3(0, 0.36, 1.03))
		var one := MeshInstance3D.new()
		one.mesh = KitForms.baked(base)
		add_child(one)
	_look(true)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_look(false)


## The flag that decides what stands here now, "" for none.
static func answer(what: String) -> Array:
	for t: Array in THINGS[what]:
		if GameState.get_flag(t[0]) == true:
			return t
	return []


## `quiet`: it was there already when Pip came, so nothing hops.
func _look(quiet: bool) -> void:
	var t := answer(_what)
	var now := "" if t.is_empty() else String(t[0])
	if now == _shown:
		return
	_shown = now
	if is_instance_valid(_thing):
		_thing.queue_free()
		_thing = null
	_unblock()
	if t.is_empty():
		return
	_thing = _host.call("_piece", DIR + String(t[1]) + ".glb", Vector3.ZERO, float(t[4]), 0.0, float(t[2]), Color.WHITE, 0.02) as Node3D
	_thing.get_parent().remove_child(_thing)
	_thing.position = Vector3(0, float(t[3]), 0)
	add_child(_thing)
	if ROUND.has(t[1]):
		_blocker = {"c": Vector2(global_position.x, global_position.z), "r": ROUND[t[1]]}
		_host.standing_blockers.append(_blocker)
		_host.call_deferred("_refresh_active")
	if not quiet:
		_thing.scale *= 0.05
		_thing.create_tween().tween_property(_thing, "scale", _thing.scale * 20.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _exit_tree() -> void:
	_unblock()


func _unblock() -> void:
	if not _blocker.is_empty():
		_host.standing_blockers.erase(_blocker)
		_blocker = {}
