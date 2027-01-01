extends Node
## Only The Divide's stairs: up and down every shared block, and pushed every way from every step.
func _ready() -> void:
	var town: Node3D = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.get("built"):
		await get_tree().process_frame
	for i in 60:
		await get_tree().physics_frame
	town.call("_check_climbs")
	get_tree().quit()
