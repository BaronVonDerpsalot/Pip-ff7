extends Node
## Probe (THE-70): Start on the title opens the 3D overworld, its gate opens Wickwater 3D, and a gated build keeps
## Wickwater 3D shut. Run: godot --headless --path . res://scratch/start_flow/start_flow_probe.tscn

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _ready() -> void:
	_run.call_deferred()


func _scene_path() -> String:
	var cs := get_tree().current_scene
	return cs.scene_file_path if cs != null else ""


func _run() -> void:
	var dummy := Node.new()  # the probe stays alive: the scene change frees this stand-in instead
	get_tree().root.add_child(dummy)
	get_tree().current_scene = dummy
	SaveGame.new_game()
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
	for i in 30:
		await get_tree().process_frame
	_check(_scene_path() == "res://scenes/title_screen.tscn", "title screen up")
	var title := get_tree().current_scene
	title.set("_choice", (title.get("_choices") as Array).find("Start"))
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	var tw := Time.get_ticks_msec()
	while bool(title.get("_busy")) and Time.get_ticks_msec() - tw < 10000:
		await get_tree().process_frame
	title.call("_unhandled_input", ev)
	var t0 := Time.get_ticks_msec()
	while _scene_path() != "res://scenes/prologue_overworld.tscn" and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	_check(_scene_path() == "res://scenes/prologue_overworld.tscn", "Start opens the 3D overworld (got %s)" % _scene_path())
	await get_tree().create_timer(1.0).timeout
	get_tree().current_scene.call("_enter_wickwater")
	t0 = Time.get_ticks_msec()
	while _scene_path() != "res://scenes/wickwater_3d.tscn" and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	_check(_scene_path() == "res://scenes/wickwater_3d.tscn", "the overworld gate opens Wickwater 3D (got %s)" % _scene_path())
	Release.gate_override = true
	_check(Release.region_of("res://scenes/wickwater_3d.tscn") == "wickwater", "Wickwater 3D belongs to the wickwater region")
	_check(Release.blocked("res://scenes/wickwater_3d.tscn") == not Release.is_open("wickwater"), "a gated build shuts it exactly when Wickwater is shut")
	Release.gate_override = null
	print("PROBE RESULT ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	get_tree().quit()
