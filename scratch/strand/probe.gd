extends Node
## One-off looks into the Strand: -- --probe runs `go()`.

func _ready() -> void:
	var t: Node = load("res://scenes/grey/strand.tscn").instantiate()
	add_child(t)
	while not t.built:
		await get_tree().process_frame
	print("barge ", t.barge, " ", t.barge.global_transform if t.barge else "")
	for c in t.barge.get_children():
		print(c.name, " ", c.get("position"), " ", c.get("visible"), " ", c.get("scale"))
	get_tree().quit()
