extends "res://scripts/town_3d.gd"
## The smallest town the builder takes: a map and nothing else of its own, not even a kit's remarks or houses. It shows that
## a new town needs no line of Wickwater's (docs/recipes/town-builder.md).
##   godot --headless --fixed-fps 60 --path . res://tools/town_probe/second_town.tscn -- --check


func _setup() -> void:
	layout_path = "res://tools/town_probe/second_town.json"
	open_walk = true
	town_kit.id = "second_town"
