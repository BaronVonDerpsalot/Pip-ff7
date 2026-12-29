extends Node
## The Divide's minimap and full map (review 153): PASS or FAIL lines, and pictures with a display.
##   godot --headless --path . res://tools/map_probe/probe.tscn
##   xvfb-run -a godot --path . res://tools/map_probe/probe.tscn -- --maps=<dir>

var _fails := 0


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s  %s" % ["PASS" if good else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(dir: String, named: String) -> void:
	if dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join(named + ".png"))


func _ready() -> void:
	GameSettings.ensure()
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			dir = a.get_slice("=", 1)
	var town: Node3D = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	await _frames(90)
	var hud := get_tree().get_first_node_in_group(WorldMapHud.GROUP) as TownMapHud
	_ok(hud != null and hud.visible and hud.view.visible, "the minimap is up")
	if hud == null:
		get_tree().quit(1)
		return
	await _shot(dir, "mini")
	town.call("put_pip", Vector2(60, 120))
	await _frames(90)
	await _shot(dir, "mini_moved")
	var at: Vector3 = town.get("pip").position
	_ok(hud.view.pip.distance_to(Vector2(at.x, at.z)) < 0.2, "it follows him, at %s" % hud.view.pip)
	var was: bool = GameSettings.value("minimap_turns")
	GameSettings.set_value("minimap_turns", true)
	town.set("_yaw", float(town.get("_yaw")) + PI * 0.5)
	await _frames(120)
	var ahead := -(town.get("cam") as Camera3D).global_basis.z
	var up := Vector2(ahead.x, ahead.z).normalized().rotated(hud.view.turn)
	_ok(up.distance_to(Vector2.UP) < 0.05, "turning, the camera's way is up, at %s" % up)
	var turned: float = hud.view.turn
	(town.get("pip").get("look") as Node3D).rotate_y(PI * 0.5)
	await _frames(30)
	_ok(absf(angle_difference(turned, hud.view.turn)) < 0.02, "and Pip turning on the spot leaves the map still")
	await _shot(dir, "turned")
	GameSettings.set_value("minimap_turns", was)
	var started := Time.get_ticks_msec()
	(hud.data as TownMapData)._picture = null
	(hud.data as TownMapData)._painted = null
	(hud.data as TownMapData).picture()
	print("      the ground's picture takes %d ms" % (Time.get_ticks_msec() - started))
	var panel := hud.open_full()
	await _frames(10)
	_ok(panel.view is TownMapView and get_tree().paused, "the full map opens and holds the game")
	await _shot(dir, "full")
	panel._zoom_by(2)
	await _frames(10)
	await _shot(dir, "full_zoomed")
	panel.close()
	_ok(not get_tree().paused, "and lets it go again")
	town.set("held", true)
	await _frames(3)
	_ok(not hud.visible and get_tree().get_first_node_in_group(WorldMapHud.GROUP) == null, "it stands down while a game has the screen")
	print("%d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
