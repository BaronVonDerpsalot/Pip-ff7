extends Node
## The debug menu's "Fight the murk blob" in The Divide: a fight where Pip is standing (RoadFight.here), and one picture of it. `--uneven` starts by the boardwalk, where it has to be the painting.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/road_fights/debug_here.tscn -- /tmp/here.png


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	RenderingServer.render_loop_enabled = false   # it needs --fixed-fps
	var flat := not OS.get_cmdline_user_args().has("--uneven")
	if flat:
		load("res://scripts/towns/tidesend.gd").set("start_district", "strand_road")
		SaveGame.place_at("res://scenes/grey/tidesend.tscn", Vector3(60, 0, 36), 1.9)
	tree.change_scene_to_file("res://scenes/grey/tidesend.tscn")
	while tree.current_scene == null or not (tree.current_scene.get("here") is Node3D) or not bool((tree.current_scene.get("here") as Node).get("built")):
		await tree.process_frame
	for i in 120:
		await tree.process_frame
	RoadFight.open(tree, "murk_blob", "", RoadFight.here(tree.current_scene))
	await tree.create_timer(5.0).timeout
	var fight := tree.root.find_children("*", "TurnFight", true, false)[0] as TurnFight
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	var fine := (fight._stage != null) == flat
	print(("PASS all" if fine else "FAIL") + (": in the world" if fight._stage != null else ": over the painting"))
	SaveGame.clear_all()
	tree.quit()
