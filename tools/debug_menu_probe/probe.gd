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
	for want in ["Places", "Story chapters", "Minigames and fights", "Teleport", "Pip and camera", "Light, sky and fog", "Picture and frame rate", "Sound", "Saves", "Testing tools", "Old 2D and experiments", "Options"]:
		check(names.has(want), "main page has %s" % want)
	check(main_rows.size() <= DebugMenu.ROWS_SHOWN, "main page fits without scrolling (%d rows)" % main_rows.size())
	var places := menu._build("Places")
	check(places.size() > 5, "places page lists the 3D places (%d rows)" % places.size())
	var scenes := menu._build("Test scenes")
	var bad := scenes.filter(func(r: Dictionary) -> bool: return String(r.get("hint", "")).contains("/screens/"))
	check(bad.is_empty(), "test scenes page lists no painted screens")
	var dead := scenes.filter(func(r: Dictionary) -> bool: return String(r.name) in DebugMenu.DEAD_JUMPS)
	check(dead.is_empty(), "test scenes page lists no dead jumps")
	check(menu._build("Minigames and fights").size() > 10, "minigames and fights page is filled")
	var district := menu._build("Teleport")
	check(district.size() > 10, "teleport page has squares and gates (%d rows)" % district.size())
	var look := menu._build("Light, sky and fog") + menu._build("Picture and frame rate") + menu._build("Pip and camera")
	var look_names: Array = look.map(func(r: Dictionary) -> String: return r.name)
	for want in ["Fog", "Colour grade", "Saturation", "Glow", "Shadows", "Anti-aliasing", "Field of view", "Add the atmosphere", "Time of day"]:
		check(look_names.has(want), "the look pages have %s" % want)
	# Teleport to square B, then check Pip moved there (or near, on open ground).
	var b_row: Dictionary = district.filter(func(r: Dictionary) -> bool: return String(r.name).begins_with("B:"))[0]
	(b_row.press as Callable).call()
	var pip: Node3D = scene._pip
	var dist := Vector2(pip.position.x, pip.position.z).distance_to(Vector2(78, -20))
	check(dist < 14.0, "teleport to Lantern Row puts Pip %.1f m from its centre" % dist)
	# Walk speed row.
	var speed_row: Dictionary = menu._build("Pip and camera").filter(func(r: Dictionary) -> bool: return r.name == "Walk speed (×)")[0]
	(speed_row.set as Callable).call(2.0)
	check(is_equal_approx(scene.speed_scale, 2.0), "walk speed row sets speed_scale")
	# Frozen: input doesn't move Pip.
	var before := pip.position
	scene._step_pip(Vector2(1, 0), 0.1)
	check(pip.position != before, "_step_pip moves Pip at 2x speed (%.2f m in 0.1 s)" % pip.position.distance_to(before))
	# Field of view sticks against the follow camera.
	var fov_row: Dictionary = look.filter(func(r: Dictionary) -> bool: return r.name == "Field of view")[0]
	(fov_row.set as Callable).call(60.0)
	scene.debug_frozen = false
	for i in 5:
		await get_tree().process_frame
	scene.debug_frozen = true
	check(is_equal_approx((fov_row.get as Callable).call(), 60.0), "field of view stays where the slider puts it")
	(fov_row.set as Callable).call(46.0)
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
		var lights_row: Dictionary = menu._build("Light, sky and fog").filter(func(r: Dictionary) -> bool: return r.name == "Time of day")[0]
		(lights_row.set as Callable).call(k)
		check(scene._lamp_lights.all(func(om: OmniLight3D) -> bool: return is_instance_valid(om)), "lamps all valid after light %d" % k)
	# NPC graphics: the lever reaches the NPCs on this scene (it did nothing on the 3D districts: the page listed levers
	# no 3D NPC used). Pip's own materials must stay as they were.
	var npc_mats := []
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m != null and m.shader == NpcGfx.TOON and not menu._under(mi, scene._pip) and not menu._is_pip_model(mi):
				npc_mats.append(m)
	print("NPC materials on this scene: %d" % npc_mats.size())
	if npc_mats.size() > 0:
		NpcGfx.set_value(get_tree(), "rim", 0.9)
		var unset := npc_mats.filter(func(m: ShaderMaterial) -> bool: return not (m.get_shader_parameter("rim") is float and is_equal_approx(m.get_shader_parameter("rim"), 0.9)))
		for m: ShaderMaterial in unset.slice(0, 3):
			print("  not reached: ", m.resource_name, " ", m.get_shader_parameter("rim"), " has_meta gen ", m.has_meta(&"npcgfx_gen"))
		var all_set := unset.is_empty()
		check(all_set, "NPC graphics rim lever reaches every NPC material (%d)" % npc_mats.size())
		var pip_rim := 0.0
		for mi: MeshInstance3D in scene._pip.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(i) as ShaderMaterial
				if m != null and m.shader == NpcGfx.TOON and m.get_shader_parameter("rim") is float:
					pip_rim = maxf(pip_rim, m.get_shader_parameter("rim"))
		check(pip_rim < 0.5, "NPC graphics leaves Pip's own rim alone (%.2f)" % pip_rim)
		NpcGfx.reset(get_tree())
	# Pages that do nothing here are not offered on a 3D district.
	for gone in ["Time and weather", "Look trials", "2D Pip", "Fart system", "Shader lab"]:
		check(not names.has(gone), "main page has no %s on a 3D district" % gone)
	names = menu._build("main").map(func(r: Dictionary) -> String: return r.name)
	check(npc_mats.is_empty() or names.has("Characters"), "Characters page is offered when this scene has NPCs")
	var npc_rows := menu._build("Characters").map(func(r: Dictionary) -> String: return r.name)
	check(npc_rows.has("Outline lightness") and npc_rows.has("Cel bands") and npc_rows.has("Include Pip"), "NPC graphics offers outline lightness, cel bands and Include Pip")
	check(not npc_rows.has("Models"), "NPC graphics hides the cel Models pick where nothing can swap")
	check(not npc_rows.has("Painting light") and not npc_rows.has("Screen finish: grain"), "NPC graphics hides levers only the market crowd scene has")
	# Ambient occlusion: cheap when turned on.
	var ao_row: Dictionary = look.filter(func(r: Dictionary) -> bool: return r.name == "Ambient occlusion")[0] if look_names.has("Ambient occlusion") else {}
	menu._set_ao_quality(env, 0)
	check(env.ssao_radius <= 1.0 and env.ssao_intensity > 0.0, "the cheap AO setting applies (radius %.1f)" % env.ssao_radius)
	if ao_row.is_empty():
		check(RenderingServer.get_current_rendering_method() != "forward_plus", "AO rows only hidden when not Forward+")
	else:
		(ao_row.set as Callable).call(true)
		check(env.ssao_enabled and env.ssao_radius <= 1.0, "turning AO on uses the cheap setting (radius %.1f)" % env.ssao_radius)
	# Slide out, check the scene unfreezes; Select brings it back.
	menu.set_shown(false)
	check(not scene.debug_frozen and not DebugMenu.is_showing(), "sliding out unfreezes")
	DebugMenu.unlocked = true  # as after L3 + R3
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
