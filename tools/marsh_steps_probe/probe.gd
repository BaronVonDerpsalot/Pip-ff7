extends Node
## Pip's footprints and splashes in the 3D marsh (MarshSteps): he is walked along the path, then to the wettest ground he can reach.
##   xvfb-run -a godot --resolution 960x540 --path . res://tools/marsh_steps_probe/probe.tscn -- --out=<dir> [--screen=m1_arrival_morning_01]


func _arg(name_: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return other


func _snap(path: String) -> void:
	if path.begins_with("/marsh"):   # no --out
		return
	for i in 2:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(path, 0.9)
	print("SNAP %s, draws %d" % [path, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _walk(view: MarshView3D, from: Vector2, to: Vector2) -> void:
	var pip := view.screen.pip
	var steps := maxi(1, int(from.distance_to(to) / 0.14))
	for i in steps + 1:
		pip.position = view.land.to_px(from.lerp(to, float(i) / steps))
		pip.heading = (view.land.to_px(to) - view.land.to_px(from)).normalized()
		view._process(1.0 / 30.0)
		view.get_node("MarshSteps")._process(1.0 / 30.0)


func _ready() -> void:
	var out := _arg("--out=", "")
	GameState.reset()
	GameState.set_flag("prologue")
	ViewPrefs.set_marsh_3d(true, false)
	Quality.set_tier(Quality.Tier.MAX)
	var screen := (load("res://scenes/screens/%s.tscn" % _arg("--screen=", "m1_arrival_morning_01")) as PackedScene).instantiate() as Screen
	add_child(screen)
	for i in 4:
		await get_tree().process_frame
	screen.process_mode = Node.PROCESS_MODE_DISABLED   # no story: only the view is moved along, by hand
	var view := screen.get_node("MarshView3D") as MarshView3D
	var steps := view.get_node("MarshSteps") as MarshSteps
	var land := view.land
	var pip0 := land.to_world(screen.pip.position)
	# away from the camera, along the path
	var path_end := pip0
	for i in 30:
		var z := pip0.y - i * 0.2
		var p := Vector2(land.road_x(z) if land.road_x(z) != 0.0 else pip0.x, z)
		if screen.is_walkable(land.to_px(p)):
			path_end = p
	_walk(view, pip0, path_end)
	for i in 20:
		view._process(0.1)
	await _snap(out + "/marsh_prints.jpg")
	var wettest := pip0
	for x in range(0, 1920, 24):
		for y in range(300, 1080, 12):
			if screen.is_walkable(Vector2(x, y)):
				var m := land.to_world(Vector2(x, y))
				if land.ground_height(m.x, m.y) < land.ground_height(wettest.x, wettest.y):
					wettest = m
	print("WETTEST ground %.2f, water %.2f" % [land.ground_height(wettest.x, wettest.y), PrologueOverworld.WATER_Y])
	screen.pip.position = land.to_px(wettest + Vector2(1.5, 0.0))
	for i in 20:
		view._process(0.1)
	_walk(view, wettest + Vector2(1.5, 0.0), wettest)
	for i in 8:
		steps._process(0.02)
	await get_tree().create_timer(0.12).timeout
	await _snap(out + "/marsh_splash.jpg")
	print("STEPS %d prints, %d splashes" % [steps.prints, steps.splashes])
	print("MARSH STEPS %s" % ("PASS" if steps.prints > 1 and steps.splashes > 0 else "FAIL"))
	get_tree().quit()
