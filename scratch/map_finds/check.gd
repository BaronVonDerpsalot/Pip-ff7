extends Node
## The "?"s on a town's map, and the pad's Select and Start: PASS or FAIL lines, and pictures with --out=<dir>.
##   xvfb-run -a godot --fixed-fps 60 --path . res://scratch/map_finds/check.tscn -- --out=<dir>
## Frames are only drawn for the pictures (software rendering takes an age): it needs --fixed-fps.

var _fails := 0
var _dir := ""


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s  %s" % ["PASS" if good else "FAIL", what])


## So that the pause menu opens over this scene, as it does over Tidesend (which has a save spot).
func opens_menu() -> bool:
	return true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(named: String) -> void:
	if _dir == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 8:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1280, 720)
	img.save_png(_dir.path_join(named + ".png"))
	RenderingServer.render_loop_enabled = false


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(4)
	await _frames(30)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_dir = a.get_slice("=", 1)
	GameSettings.ensure()
	var town: Node3D = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	await _frames(90)
	var hud := get_tree().get_first_node_in_group(WorldMapHud.GROUP) as TownMapHud
	var data := hud.data as TownMapData
	var all := data.finds().size()
	_ok(all > 20, "%d question marks to start with" % all)
	town.call("put_pip", Vector2(60, 120))
	await _frames(60)
	await _shot("mini")
	await _pad(JOY_BUTTON_BACK)
	_ok(WorldMapPanel.current != null and not PauseMenu.is_open, "Select opens the map")
	await _frames(40)
	await _shot("full")
	var panel := WorldMapPanel.current as TownMapPanel
	if panel != null:
		panel.call("_zoom_by", -1)
		await _frames(60)
		await _shot("full_wide")
	await _pad(JOY_BUTTON_BACK)
	_ok(WorldMapPanel.current == null and not get_tree().paused, "Select again closes it")
	await _pad(JOY_BUTTON_START)
	_ok(PauseMenu.is_open and WorldMapPanel.current == null, "Start opens the menu straight away")
	await _pad(JOY_BUTTON_START)
	_ok(not PauseMenu.is_open, "and closes it")
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_START)
	_ok(PauseMenu.is_open and WorldMapPanel.current == null, "Start from the map goes on to the menu")
	await _pad(JOY_BUTTON_START)
	var before := data.finds().size()
	var place: Dictionary = TownWaypoint.places("divide")[0]
	town.call("put_pip", Vector2(place["at"][0], place["at"][1]))
	await _frames(60)
	_ok(data.finds().size() < before and MapFinds.been("divide_%s" % place["name"]), "walking up to %s takes its mark away (%d, then %d)" % [place["name"], before, data.finds().size()])
	var saved := GameState.to_dict()
	GameState.flags.clear()
	GameState.from_dict(saved)
	_ok(MapFinds.been("divide_%s" % place["name"]), "and a save remembers it")
	print("%d failed" % _fails)
	get_tree().quit(_fails)
