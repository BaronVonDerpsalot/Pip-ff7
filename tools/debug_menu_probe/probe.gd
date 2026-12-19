extends Node
## Probe for the debug menu on a 3D district (run: godot --headless --path . res://tools/debug_menu_probe/probe.tscn).
## Prints PASS or FAIL lines and quits with a non-zero code on any FAIL.

var fails := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


func _teleport(_scene: Node, menu: DebugMenu, at: Vector2) -> void:
	menu._teleport3d(at)


func _ready() -> void:
	var packed := load("res://scenes/lantern_market_3d.tscn") as PackedScene
	var scene := packed.instantiate()
	get_tree().root.add_child.call_deferred(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = scene
	for i in 5:
		await get_tree().process_frame
	var menu := DebugMenu.open(get_tree())
	check(menu != null and DebugMenu.is_open(), "menu opens")
	check(scene.debug_frozen, "district frozen while the menu is open")
	var main_rows := menu._build("main")
	var names: Array = main_rows.map(func(r: Dictionary) -> String: return r.name)
	for want in ["Places", "District", "3D look", "Scenes", "Walk speed (×)", "Options"]:
		check(names.has(want), "main page has %s" % want)
	check(not names.has("Screens"), "main page has no Screens page")
	var places := menu._build("Places")
	check(places.size() > 5, "places page lists the 3D places (%d rows)" % places.size())
	var scenes := menu._build("Scenes")
	var bad := scenes.filter(func(r: Dictionary) -> bool: return String(r.get("hint", "")).contains("/screens/"))
	check(bad.is_empty(), "scenes page lists no painted screens")
	var district := menu._build("District")
	check(district.size() > 10, "district page has teleports and settings (%d rows)" % district.size())
	var look := menu._build("3D look")
	var look_names: Array = look.map(func(r: Dictionary) -> String: return r.name)
	for want in ["Fog", "Colour grade", "Saturation", "Glow", "Shadows", "Anti-aliasing", "Field of view", "Add the atmosphere", "Light preset"]:
		check(look_names.has(want), "3D look has %s" % want)
	# Teleport to square B, then check Pip moved there (or near, on open ground).
	var b_row: Dictionary = district.filter(func(r: Dictionary) -> bool: return String(r.name).begins_with("B:"))[0]
	(b_row.press as Callable).call()
	var pip: Node3D = scene._pip
	var dist := Vector2(pip.position.x, pip.position.z).distance_to(Vector2(78, -20))
	check(dist < 14.0, "teleport to Lantern Row puts Pip %.1f m from its centre" % dist)
	# Walk speed row.
	var speed_row: Dictionary = main_rows.filter(func(r: Dictionary) -> bool: return r.name == "Walk speed (×)")[0]
	(speed_row.set as Callable).call(2.0)
	check(is_equal_approx(scene.speed_scale, 2.0), "walk speed row sets speed_scale")
	# Frozen: input doesn't move Pip.
	var before := pip.position
	scene._step_pip(Vector2(1, 0), 0.1)
	check(pip.position != before, "_step_pip moves Pip at 2x speed (%.2f m in 0.1 s)" % pip.position.distance_to(before))
	# Look rows change the environment.
	var env := menu._world_env()
	var fog_row: Dictionary = look.filter(func(r: Dictionary) -> bool: return r.name == "Fog" and r.kind == "toggle")[0]
	var was := env.fog_enabled
	(fog_row.set as Callable).call(not was)
	check(env.fog_enabled != was, "fog row flips the environment")
	var add_row: Dictionary = look.filter(func(r: Dictionary) -> bool: return r.name == "Add the atmosphere")[0]
	(add_row.press as Callable).call()
	await get_tree().process_frame
	var found := false
	for n in scene.get_children():
		found = found or n is Look3DAtmosphere
	check(found, "Add the atmosphere adds the node")
	# Time of day after the streamer has freed chunks (a stale lamp used to error): go far, then change the light.
	for k in 3:
		_teleport(scene, menu, Vector2(0, 85) if k % 2 == 0 else Vector2(0, -150))
		for i in 90:
			await get_tree().process_frame
		var lights_row: Dictionary = menu._build("District").filter(func(r: Dictionary) -> bool: return r.name == "Light")[0]
		(lights_row.set as Callable).call(k)
		check(scene._lamp_lights.all(func(om: OmniLight3D) -> bool: return is_instance_valid(om)), "lamps all valid after light %d" % k)
	# Slide out, check the scene unfreezes; Select brings it back.
	menu.set_shown(false)
	check(not scene.debug_frozen and not DebugMenu.is_showing(), "sliding out unfreezes")
	var sel := InputEventJoypadButton.new()
	sel.button_index = JOY_BUTTON_BACK
	sel.pressed = true
	ScreenChanger._input(sel)
	check(DebugMenu.is_showing() and scene.debug_frozen, "Select brings the menu back")
	menu.close()
	check(not scene.debug_frozen, "closing unfreezes")
	# Select opens it from nothing.
	ScreenChanger._input(sel)
	check(DebugMenu.is_open(), "Select opens the menu")
	print("FAILS: %d" % fails)
	get_tree().quit(1 if fails else 0)
