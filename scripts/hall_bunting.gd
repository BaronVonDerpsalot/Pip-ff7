class_name HallBunting
extends Node
## Mr Teeterlow's bunting (THE-318): Hall Square and the streets out of it are bare until Pip brings all six pieces back,
## and then it goes up in a short scene (`bunting_up`, lines/cutscenes.txt). District3D hangs it with the rest and calls `watch`; this only keeps it down, and raises it. An
## instance goes in the same chunk as the strings it keeps, and leaves once they are up.

const DROP := 3.2        ## it comes up from the grass
const RAISE_S := 1.8

var _strings: Array[Node3D] = []


## Once the scene has raised it. The murk has no time for the scene, so by then it is simply up.
static func up() -> bool:
	return GameState.get_flag("bunting_up") == true \
			or GameState.get_flag("bunting_returned") == true and QuestLog.passes("ch:wk_murk")


## Whether square or street `id` wears his bunting.
static func is_his(id: String, square: String) -> bool:
	return square != "" and (id == square or id.begins_with(square + "-"))


## `id` is the square or street just hung: what `_bunting_ring` added to `host` last is its flags and their line.
static func watch(host: Node3D, id: String, square: String) -> void:
	if not is_his(id, square) or up():
		return
	var b := HallBunting.new()
	for i in range(maxi(host.get_child_count() - 2, 0), host.get_child_count()):
		var s := host.get_child(i) as Node3D
		if s != null and s.is_in_group(&"strings"):
			s.visible = false
			b._strings.append(s)
	if b._strings.is_empty():
		b.free()
		return
	host.add_child(b)


func _process(_delta: float) -> void:
	if not up():
		for s in _strings:
			s.visible = false   # a minigame's stage hides and shows every string over its square
		return
	set_process(false)
	var tw := create_tween().set_parallel()
	for s in _strings:
		var up := s.position.y
		s.position.y = up - DROP
		s.visible = true
		tw.tween_property(s, "position:y", up, RAISE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(queue_free)
