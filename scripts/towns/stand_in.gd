extends "res://scripts/towns/tidesend_town.gd"
## A plain grey district to walk into from The Divide (THE-378), until Spawnbury's Strand is drawn. Throw it away then: this file, its scene, its
## two maps, and its lines in data/town_maps/joins.json. It has Tidesend's light and water, so that only the ground and the houses are plain.


func _town() -> TownGround:
	return TownGround.read("stand_in", joins)


func _stand_houses() -> PlankHouses:
	_boards = PlankWays.new(ground, {})
	return PlankHouses.new(ground, PlankHouses.KIT, {"blocks": 0})


func _raise() -> void:
	ground = await _apart(_town)
	_light()
	await _breath()
	await _build()
	_build_pip()
	_build_words()
	_build_sounds()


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


func _hint_words() -> String:
	return "A plain stand-in for the next district    ·    " + TIDE_WORDS[ground.tide]


func _check(_only := "") -> void:
	print("PASS nothing of its own to check")
	get_tree().quit()
