extends Node


func _ready() -> void:
	var probe: Node = (load("res://tools/break_probe/games.gd") as GDScript).new()
	get_tree().root.add_child.call_deferred(probe)
