extends Node
## Puts the menu probe on the root, where it outlives the scene changes. How to run it: probe.gd.


func _ready() -> void:
	var probe: Node = (load("res://tools/ui/menu_probe/probe.gd") as GDScript).new()
	probe.name = "MenuProbe"
	get_tree().root.add_child.call_deferred(probe)
