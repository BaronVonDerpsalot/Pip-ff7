extends Node
## Puts the skip probe on the root, where it outlives the scene changes.


func _ready() -> void:
	var probe: Node = (load("res://tools/break_probe/skip.gd") as GDScript).new()
	probe.name = "SkipProbe"
	get_tree().root.add_child.call_deferred(probe)
