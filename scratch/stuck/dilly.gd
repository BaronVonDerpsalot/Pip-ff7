extends Node
## By the rope ferry: is anybody or anything a press would be meant for turned into a ride?
func _ready() -> void:
	var town: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(town)
	while town.get("here") == null or not town.here.built or town.here.folk == null:
		await get_tree().process_frame
	var here: Node3D = town.here
	var folk: Variant = here.folk
	var line: Array = here.ground.way("ferry")["line"]
	for end: Vector2 in [line[0], line[-1]]:
		var count := {}
		for ix in range(-16, 17):
			for iz in range(-16, 17):
				var p := end + Vector2(ix, iz) * 0.5
				if not here.ground.can_walk(p):
					continue
				here.put_pip(p)
				var near: String = here._near()
				var who: Dictionary = folk.near(here.pip.position)
				var key := "%s%s" % [near, " (someone/thing here)" if not who.is_empty() or not folk.words_near(here.pip.position).is_empty() or not folk.door_near(here.pip.position).is_empty() else ""]
				count[key] = int(count.get(key, 0)) + 1
		print("landing ", end, ": ", count)
	get_tree().quit()
