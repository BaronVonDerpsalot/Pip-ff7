extends Node
## Pictures of the real pause menu, a talk and a road fight, each with its windows and without, as the ground for the menu look mock-ups.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution 1920x1080 res://scratch/ui_looks/capture.tscn -- --pics=/tmp/ui

var dir := "/tmp/ui"


func snap(named: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(named + ".png"))
	print("SNAP ", named, " ", img.get_size())
	RenderingServer.render_loop_enabled = false


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Every canvas layer hidden, or put back.
func _layers(on: bool, kept: Array) -> Array:
	if on:
		for l: CanvasLayer in kept:
			l.visible = true
		return []
	var out := []
	for l: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if l.visible:
			out.append(l)
			l.visible = false
	return out


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
	_run.call_deferred()


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(dir)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.set_flag(FireflyFollower.FLAG, true)
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/road_fights.json"))
	var j: Dictionary = item["jump"]
	load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
	SaveGame.place_at(j["scene"], Vector3(j["at"][0], 0.0, j["at"][1]), j["heading"])
	tree.change_scene_to_file(j["scene"])
	RenderingServer.render_loop_enabled = false
	var road: RoadFoes = null
	while road == null or road.foes.is_empty() or not road._on:
		await tree.process_frame
		var here: Variant = tree.current_scene.get("here") if tree.current_scene != null else null
		if here != null:
			road = (here as Node).get_node_or_null("RoadFoes") as RoadFoes
	await wait(3.0)
	await snap("walk")
	var pause := PauseMenu as GameMenu
	pause.open()
	await wait(1.5)
	await snap("pause")
	# Pip as the menu shows him, cut out.
	pause._pip._view.get_texture().get_image().save_png(dir.path_join("pip_cut.png"))
	pause._show(GameMenu.Page.ITEMS)
	await wait(1.0)
	await snap("items")
	pause.close()
	await wait(0.5)
	var box := DialogueBox.open(tree, "dv_tad_lesson", false, "res://lines/tad.txt")
	await wait(6.0)
	await snap("talk")
	if is_instance_valid(box):
		box.queue_free()
	await wait(0.3)
	var kept := _layers(false, [])
	await snap("walk_clean")
	_layers(true, kept)
	var f: Dictionary = road.foes[1]
	road.town.call("put_pip", (f["at"] as Vector2) + Vector2(1.0, 0.4))
	road.town.call("_follow", 1.0, true)
	var told := {}
	for s: Dictionary in BattleData.statuses():
		told[s["id"]] = true
	GameState.set_flag("battle_told", told)
	road._touched(f, f["at"])
	var fight: TurnFight = null
	while fight == null or ScreenChanger.busy or fight._busy:
		await tree.process_frame
		var found := tree.root.find_children("*", "TurnFight", true, false)
		fight = found[0] if not found.is_empty() else null
	while fight.menu != TurnFight.Menu.COMMANDS:
		await tree.process_frame
	await wait(0.5)
	await snap("fight")
	kept = _layers(false, [])
	await snap("fight_clean")
	tree.quit()
