extends Node
## The Prologue's reeds and a fart (THE-323): Pip stands where the most reeds are in reach, with his back to them. Before and after pictures.
##   xvfb-run -a godot --resolution 960x540 --path . res://tools/grass_probe/marsh.tscn -- --out=<dir> [--screen=m1_arrival_morning_01]


func _arg(name_: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return other


func _snap(path: String) -> void:
	for i in 2:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(path, 0.9)
	print("SNAP %s, draws %d" % [path, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _go(view: MarshView3D, seconds: float) -> void:
	for i in int(seconds * 30.0):
		view._grass._process(1.0 / 30.0)


func _ready() -> void:
	var out := _arg("--out=", "/tmp")
	GameState.reset()
	GameState.set_flag("prologue")
	ViewPrefs.set_marsh_3d(true, false)
	var screen := (load("res://scenes/screens/%s.tscn" % _arg("--screen=", "m1_arrival_morning_01")) as PackedScene).instantiate() as Screen
	add_child(screen)
	for i in 4:
		await get_tree().process_frame
	screen.process_mode = Node.PROCESS_MODE_DISABLED   # no story: only the view is moved along, by hand
	var view := screen.get_node("MarshView3D") as MarshView3D
	var plants: Array[Vector2] = []
	for mmi: MultiMeshInstance3D in view.land.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.multimesh.mesh is QuadMesh and view.land.bending_cards().has((mmi.multimesh.mesh as QuadMesh).material):
			for i in mmi.multimesh.instance_count:
				var o := mmi.multimesh.get_instance_transform(i).origin
				plants.append(Vector2(o.x, o.z))
	var best := Vector2.ZERO
	var most := -1
	var way := Vector2.RIGHT
	for x in range(0, 1920, 40):
		for y in range(400, 1060, 20):
			if not screen.is_walkable(Vector2(x, y)):
				continue
			var m := view.land.to_world(Vector2(x, y))
			for w: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
				var n := plants.filter(func(p: Vector2) -> bool: return p.distance_to(m) < 4.0 and (p - m).normalized().dot(w) > 0.7).size()
				if n > most:
					most = n
					best = Vector2(x, y)
					way = w
	print("REEDS %d in all, %d behind him at %s, facing %s" % [plants.size(), most, best, -way])
	screen.pip.position = best
	screen.pip.heading = -way
	for i in 40:
		view._process(0.1)
	await _snap(out + "/marsh_before.jpg")
	view._puff()
	_go(view, 0.7)
	await _snap(out + "/marsh_fart.jpg")
	_go(view, 4.0)
	await _snap(out + "/marsh_after.jpg")
	print("MARSH %s" % ("PASS" if most > 0 and view._grass.blasts.is_empty() else "FAIL"))
	get_tree().quit()
