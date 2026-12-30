extends Node
## Walks the pause menu's Map row in Wickwater 3D and pictures the round minimap and the full map (THE-273).
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 res://tools/ui/map_probe/probe.tscn -- --shots=<folder>

const WICKWATER := "res://scenes/wickwater_3d.tscn"

var _fails := 0
var _shots := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=").trim_suffix("/") + "/"
			DirAccess.make_dir_recursive_absolute(_shots)
	SaveGame.folder = "user://map_probe/"
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	_fails += 0 if ok else 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(code: Key) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = code
		k.keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await _frames(3)


func _shot(what: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots + what + ".png")


## The Turning minimap option: off keeps north up; on, the way Pip faces is at the top. The setting is put back after.
func _turning(hud: WorldMapHud) -> void:
	var was: bool = GameSettings.value("minimap_turns")
	var pip := hud._pip
	for on: bool in [false, true]:
		GameSettings.set_value("minimap_turns", on)
		for heading: float in [PI * 0.5, PI]:
			pip.rotation.y = heading
			await _frames(30)
			var view := hud.view
			var ahead := view.centre + Vector2(sin(heading), cos(heading)) * 5.0
			var at := (view.to_screen(ahead) - view.size * 0.5).normalized()
			if on:
				_check(at.dot(Vector2.UP) > 0.99, "turning: what's ahead of Pip is at the top (%s)" % at)
				await _shot("turning_%d" % roundi(rad_to_deg(heading)))
			else:
				_check(is_zero_approx(view.turn) and not view.heading_up, "off: north stays up")
	GameSettings.set_value("minimap_turns", was)
	await _frames(3)


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child.call_deferred(self)
	tree.root.add_child.call_deferred(self)
	await _frames(2)
	SaveGame.new_game()
	tree.change_scene_to_file(WICKWATER)
	await _frames(40)
	for i in 60:
		if DialogueBox.is_open(tree):
			await _tap(KEY_SPACE)
	await _frames(20)
	var hud := tree.get_first_node_in_group(WorldMapHud.GROUP) as WorldMapHud
	_check(hud != null and hud.view.material is ShaderMaterial, "the minimap is there and cut round")
	await _shot("minimap")
	await _turning(hud)
	var pause := PauseMenu as GameMenu
	await _tap(KEY_TAB)
	await _frames(12)
	_check(pause.is_open, "Tab opens the pause menu")
	pause._sel = pause.command_names().find("Map")
	pause._point(true)
	await _frames(6)
	await _shot("pause")
	await _tap(KEY_ENTER)
	await _frames(12)
	var panel := WorldMapPanel.current
	_check(panel != null and panel.view.material == null, "Map opens the full map, square as before")
	await _shot("full_map")
	var card := panel.view.get_parent() as Control
	_check(Rect2(0, 0, 1920, 1080).encloses(card.get_global_rect()), "the full map fits the screen: %s" % card.get_global_rect())
	await _tap(KEY_ESCAPE)
	await _frames(12)
	_check(WorldMapPanel.current == null and pause.is_open and tree.paused and pause.page == GameMenu.Page.PARTY, "Back returns to the pause menu")
	await _tap(KEY_ESCAPE)
	await _frames(8)
	_check(not pause.is_open and not tree.paused, "and Back again to the game")
	print("MAP PROBE ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	tree.quit(0 if _fails == 0 else 1)
