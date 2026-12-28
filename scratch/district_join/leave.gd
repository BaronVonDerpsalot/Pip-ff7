extends Node
## Leaves Tidesend at every stage of the next district being built, then quits in the middle of one: no error and no hang.
func _ready() -> void:
	for wait: int in [0, 1, 3, 8, 15, 25, 40, 60, 90, 130]:
		var place: Node3D = load("res://scenes/grey/tidesend.tscn").instantiate()
		GameState.towns["tidesend"] = {"at": "stand_in" if wait % 2 == 0 else "divide"}
		add_child(place)
		var here: Node3D = place.get("here")
		here.call("put_pip", (here.get("ground") as TownGround).joins[0]["at"])
		for i in wait: await get_tree().process_frame
		print("LEFT after %d, built %s" % [wait, place.get("ready_next")])
		place.queue_free()
		for i in 20: await get_tree().process_frame
	print("NODES ", get_tree().get_node_count())
	GameState.towns["tidesend"] = {"at": "stand_in"}
	var last: Node3D = load("res://scenes/grey/tidesend.tscn").instantiate()
	add_child(last)
	(last.get("here") as Node3D).call("put_pip", Vector2(4, 52))
	for i in 12: await get_tree().process_frame
	get_tree().quit()
