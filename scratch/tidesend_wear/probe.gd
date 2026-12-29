extends Node
## Is what Pip wears, and Firefly, still there after he walks out of The Divide? Crosses to the Strand road and back and counts.
##   godot --headless --path . res://scratch/tidesend_wear/probe.tscn

func _ready() -> void:
	GameState.set_flag(FireflyFollower.FLAG)
	var t: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(t)
	await _built(t.get("here"))
	GameState.add_item(PipHat.ITEM)
	await get_tree().create_timer(0.3).timeout
	_say(t, "start")
	for i in 2:
		var w: Dictionary = t.call("_ways_out", t.get("here_id"))[0]
		t.call("_begin", w)
		while not t.get("ready_next"):
			await get_tree().process_frame
		t.call("_cross")
		await get_tree().create_timer(0.5).timeout
		_say(t, "crossed")
	get_tree().quit()


func _built(town: Node) -> void:
	while not town.get("built"):
		await get_tree().process_frame


func _say(t: Node, what: String) -> void:
	var town: Node3D = t.get("here")
	var pip: Node = town.get("pip")
	var folk: Variant = town.get("folk")
	var hats := pip.find_children("*", "PipHat", true, false)
	print(what, " in ", t.get("here_id"), ": hats ", hats.size(), " shown ", hats.map(func(h: Node3D) -> bool: return h.visible), " wear ", pip.find_children("*", "PipWear", true, false).size(),
			" firefly ", (folk.firefly if folk != null else town.get("firefly")).is_visible_in_tree())
