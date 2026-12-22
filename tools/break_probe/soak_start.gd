extends Node
## Puts the long run on the root, where it outlives the scene changes.


func _ready() -> void:
	var probe: Node = (load("res://tools/break_probe/soak.gd") as GDScript).new()
	probe.name = "Soak"
	get_tree().root.add_child.call_deferred(probe)
