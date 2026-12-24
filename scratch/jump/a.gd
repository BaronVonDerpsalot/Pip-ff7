extends Node
# Every town review item's jump spot: is Pip's spot open ground once the town round it is built?
func _ready() -> void:
	SaveGame.autosave_enabled = false
	var world := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(world)
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(3.0).timeout
	var pip := world.get("_pip") as Node3D
	var n := 0
	for it: Dictionary in ReviewList.items():
		var j: Dictionary = it.get("jump", {})
		var at: Array = j.get("at", [])
		if at.size() != 2 or String(j.get("scene", "res://scenes/wickwater_3d.tscn")) != "res://scenes/wickwater_3d.tscn":
			continue
		var p := Vector2(at[0], at[1])
		pip.position = Vector3(p.x, float(world.call("_ground_y", p.x, p.y)), p.y)
		await get_tree().create_timer(1.2).timeout
		n += 1
		if not world.call("_free", p):
			print("BLOCKED ", it.get("no"), " ", it["id"], " ", p, " blocked=", world.call("_blocked", p), " walkable=", world.call("_walkable_ground", p), " nearest=", ReviewList._nearest_free(world, p))
	print("CHECKED ", n)
	get_tree().quit()
