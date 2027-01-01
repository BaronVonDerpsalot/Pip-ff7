extends Node
## The full map in Tidesend itself, in The Divide or in the wild: -- --in=<district> [--out=<dir>], under xvfb-run with --fixed-fps 60


func _ready() -> void:
	GameSettings.ensure()
	var dir := "/tmp/map3d"
	var id := "divide"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			id = a.get_slice("=", 1)
		if a.begins_with("--out="):
			dir = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(dir)
	load("res://scripts/towns/tidesend.gd").set("start_district", id)
	RenderingServer.render_loop_enabled = false   # quick while it builds; needs --fixed-fps 60
	var game: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(game)
	while game.get("here") == null or not bool((game.get("here") as Node).get("built")) or (id != "wild" and game.get("wild") == null):
		await get_tree().process_frame
	var town: Node3D = game.get("here")
	while (game.get("others") as Dictionary).size() < 8 - (0 if id == "wild" else 1):   # the districts next door stand too
		await get_tree().process_frame
	if id == "wild":
		town.call("put_pip", Vector2(1180, 560))
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await get_tree().process_frame
	var hud := get_tree().get_first_node_in_group(WorldMapHud.GROUP) as TownMapHud
	var map := WorldMapPanel.open(get_tree(), hud.data, hud.view.pip, hud.view.pip_dir, hud.view.trail)
	for k in 2:
		await get_tree().create_timer(0.6).timeout   # the zoom eases in
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("%s_%d.jpg" % [id, k]))
		map._zoom_by(-3 if id == "divide" else 3)
	get_tree().quit()
