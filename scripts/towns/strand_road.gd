extends "res://scripts/towns/tidesend_town.gd"
## The Strand road between The Divide and the next district (THE-276, docs/recipes/district-joins.md): a map of its own, joined at both ends, long
## enough for foes. Drawn plain until its shape is agreed. The clearings are the spaces on its map, so moving one there moves what stands in it.

## Where foes may stand, nearest The Divide first: [{name, at, radius}], in the road's own metres.
func clearings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in ground.spaces:
		var mid := Vector2.ZERO
		for p: Vector2 in s["line"]:
			mid += p / (s["line"] as PackedVector2Array).size()
		var r := INF
		for p: Vector2 in s["line"]:
			r = minf(r, mid.distance_to(p))
		out.append({"name": s["name"], "at": mid, "radius": r})
	return out


func _map_id() -> String:
	return "strand_road"


func _town() -> TownGround:
	return TownGround.read(_map_id(), joins)


func _stand_houses() -> PlankHouses:
	_boards = PlankWays.new(ground, {})
	return PlankHouses.new(ground, PlankHouses.KIT, {"blocks": 0, "lamps": false})   # nobody looks after a road


func _raise() -> void:
	ground = await _apart(_town)
	_light()
	await _breath()
	await _build()
	_build_pip()
	_build_words()
	_build_sounds()
	await _build_map()
	# The foes (road-fights.md). Not in the stand-in, and not under `-- --check`, which walks every clearing and would stop in a fight.
	if _map_id() == "strand_road" and not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--check")):
		add_child(RoadFoes.new(self, clearings()))


func _housed() -> void:
	pass


func _land_mesh() -> ArrayMesh:
	return ground.ground_mesh()


func _dress_land(_mi: MeshInstance3D) -> void:
	_paint_ground = ShaderMaterial.new()   # nothing wears it


func _dress_space(_mi: MeshInstance3D, _s: Dictionary) -> void:
	pass


func _dress_way(_mi: MeshInstance3D, _w: Dictionary) -> void:
	pass


## Nothing here to talk to, and the water is The Divide's business.
func _near() -> String:
	return ""


func _use() -> void:
	pass


func _called() -> String:
	return "The Strand road, drawn plain"


func _hint_words() -> String:
	return _called() + "    ·    " + TIDE_WORDS[ground.tide]


func _check(_only := "") -> void:
	print("PASS nothing of its own to check")
	get_tree().quit()
