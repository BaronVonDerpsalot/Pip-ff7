extends Node
## Pictures of the full map: -- --out=<dir> --scene=<res path>


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(dir: String, named: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(named + ".png"))


func _ready() -> void:
	GameSettings.ensure()
	var dir := "/tmp/map3d"
	var scene := "res://scenes/grey/the_divide.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			dir = a.get_slice("=", 1)
		if a.begins_with("--scene="):
			scene = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(dir)
	var town: Node3D = (load(scene) as PackedScene).instantiate()
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	await _frames(40)
	if OS.get_cmdline_user_args().has("--night"):
		var found := town.find_children("TownDusk", "", true, false)
		var dusk := found[0] as TownDusk if not found.is_empty() else TownDusk.new(town)
		if found.is_empty():
			town.add_child(dusk)
		dusk.turn("night")
		await _frames(40)
	await _shot(dir, "game")
	_cost(get_viewport(), "game view")
	var hud := get_tree().get_first_node_in_group(WorldMapHud.GROUP) as TownMapHud
	var mem := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var usual := await _frame_ms(8)
	var t := Time.get_ticks_usec()
	var map := WorldMapPanel.open(get_tree(), hud.data, hud.view.pip, hud.view.pip_dir, hud.view.trail)
	await RenderingServer.frame_post_draw
	var first := (Time.get_ticks_usec() - t) / 1000.0
	await _frames(20)
	print("COST frame ms: usual %.0f, opening %.0f, sat open %.0f" % [usual, first, await _frame_ms(8)])
	print("COST video memory: %+.0f MB" % ((RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) - mem) / 1048576.0))
	_cost(get_viewport(), "game behind the open map")
	await _shot(dir, "full")
	for v: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		if v.world_3d != null:
			_cost(v, "3D map, one picture")
	map._zoom_by(2)
	await _frames(30)
	await _shot(dir, "zoom")
	map.close() if map.has_method("close") else map.queue_free()
	await _frames(10)
	get_tree().paused = false
	await _shot(dir, "closed")
	print("COST after closing: 3D off = %s" % get_viewport().disable_3d)
	get_tree().quit()


func _frame_ms(n: int) -> float:
	await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec()
	for i in n:
		await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec() - t) / 1000.0 / n


func _cost(view: Viewport, named: String) -> void:
	var out := []
	for type in 2:
		for info in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
			out.append(RenderingServer.viewport_get_render_info(view.get_viewport_rid(), type, info))
	print("COST %s: seen %d draws %d tris, shadows %d draws %d tris" % [named, out[0], out[1], out[2], out[3]])
