extends Node
## Puts the monkey on the root, where it outlives the scene changes.


func _ready() -> void:
	var probe: Node = (load("res://tools/break_probe/monkey.gd") as GDScript).new()
	probe.name = "Monkey"
	get_tree().root.add_child.call_deferred(probe)
