extends Node
## NPC graphics lever probe (needs a display: xvfb-run godot --path . res://tools/npc_gfx_probe/probe.tscn -- --scene=wickwater|lantern [--out=<dir>]).
## For each lever the debug menu's NPC graphics page offers on this scene, renders an NPC close up before and after
## moving the lever to a test value, and counts the pixels that changed. A lever that changes nothing fails. Prints
## PASS or FAIL per lever and the list of levers that work.

## A lever that only shows once another is set: set these first (key -> value).
const NEEDS := {"rim_power": {"rim": 0.8}, "tint_mix": {"tint_b": 0.4}, "wobble": {"outline": 3.0}, "tint_r": {"tint_mix": 1.0},
		"tint_g": {"tint_mix": 1.0}, "tint_b": {"tint_mix": 1.0}}
## Real, but too faint to see on some NPC textures (a blurrier mip of a flat-coloured texture looks the same).
const OPTIONAL := ["Texture softness"]
const SCENES := {"wickwater": "res://scenes/wickwater_3d.tscn", "lantern": "res://scenes/lantern_market_3d.tscn"}
var fails := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


func _changed(a: Image, b: Image) -> int:
	var n := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var c := a.get_pixel(x, y)
			var d := b.get_pixel(x, y)
			if absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b) > 0.06:
				n += 1
	return n


func _shot(frames := 4) -> Image:
	for i in frames:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.resize(480, 270)
	return img


func _ready() -> void:
	var which := "wickwater"
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			which = a.trim_prefix("--scene=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var scene := (load(SCENES[which]) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(scene)
	for i in 4:
		await get_tree().process_frame
	get_tree().current_scene = scene
	for i in 60:
		await get_tree().process_frame
	var menu := DebugMenu.open(get_tree())
	menu.set_shown(false)
	# stand in the busiest square (streaming loads its people)
	var sq_id := "LM:A" if which == "wickwater" else "A"
	var sq: Dictionary = scene.get("squares")
	if sq.has(sq_id):
		menu._teleport3d(sq[sq_id]["c"])
		for i in 150:
			await get_tree().process_frame
	# the nearest toon-shaded NPC (not Pip) to Pip
	var pip := scene.get("_pip") as Node3D
	var best: MeshInstance3D = null
	var best_d := INF
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or menu._is_pip_model(mi) or menu._under(mi, pip):
			continue
		var m := mi.get_surface_override_material(0) as ShaderMaterial
		if m == null or m.shader != NpcGfx.TOON or not (m.next_pass is ShaderMaterial) or m.get_shader_parameter("use_texture") == false:
			continue
		var d := mi.global_position.distance_to(pip.global_position)
		if d < best_d:
			best_d = d
			best = mi
	check(best != null, "%s: found an NPC to look at (%.1f m from Pip)" % [which, best_d])
	if best == null:
		get_tree().quit(1)
		return
	scene.set("_cam_follow", false)
	var cam := scene.get("_cam") as Camera3D
	var aim := best.global_position + Vector3(0, 0.6, 0)
	cam.fov = 40.0
	cam.position = aim + Vector3(0.0, 1.2, 3.2)
	cam.look_at(aim, Vector3.UP)
	for i in 10:
		await get_tree().process_frame
	Engine.time_scale = 0.0  # freeze the NPCs' idle animation so only the lever can change the picture
	var base := await _shot(8)
	var control := await _shot(4)
	var noise := _changed(base, control)
	check(noise < 60, "%s: two renders with nothing changed agree (%d px differ)" % [which, noise])
	if out != "":
		base.save_png("%s/%s_base.png" % [out, which])
	var rows := menu._build("NPC graphics")
	var worked: Array[String] = []
	var dead: Array[String] = []
	for row: Dictionary in rows:
		if not (row.kind == "slider" or row.kind == "pick"):
			continue
		var name_: String = row.name
		var key := ""
		for l in NpcGfx.LEVERS:
			if l.label == name_:
				key = l.key
		if key == "" and name_ != "Models":
			continue
		var before: Image = base
		if key != "":
			var lv := NpcGfx.lever(key)
			var test_v: float = lv.max if float(lv.def) <= (float(lv.min) + float(lv.max)) * 0.5 else lv.min
			var pre: Dictionary = NEEDS.get(key, {})
			for k in pre:
				NpcGfx.set_value(get_tree(), k, pre[k])
			if not pre.is_empty():
				before = await _shot()
			if key == "tint_mix":
				test_v = 1.0
			NpcGfx.set_value(get_tree(), key, test_v)
		else:
			NpcGfx.set_model(get_tree(), 1)
		var after := await _shot()
		var n := _changed(before, after)
		if out != "":
			after.save_png("%s/%s_%s.png" % [out, which, key if key != "" else "models"])
		if name_ == "Models":
			print("INFO  models swap changed %d pixels here (only general, fitchwell, squirrel have cel versions)" % n)
		else:
			check(n >= noise + 20 or name_ in OPTIONAL, "%s: lever '%s' changes the picture (%d px)" % [which, name_, n])
			(worked if n >= noise + 20 else dead).append(name_)
		NpcGfx.reset(get_tree())
		await _shot(2)
	# Pip himself: untouched by default, takes a lever when included, and goes back when left out again
	var pip_mat: ShaderMaterial = null
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m != null and m.shader == NpcGfx.TOON and pip_mat == null:
				pip_mat = m
	check(pip_mat != null, "%s: Pip has a toon material" % which)
	if pip_mat != null:
		NpcGfx.set_value(get_tree(), "rim", 0.8)
		check(not (pip_mat.get_shader_parameter("rim") is float and is_equal_approx(pip_mat.get_shader_parameter("rim"), 0.8)), "%s: Pip is left alone by default" % which)
		NpcGfx.include_pip = true
		NpcGfx.refresh(get_tree())
		check(pip_mat.get_shader_parameter("rim") is float and is_equal_approx(pip_mat.get_shader_parameter("rim"), 0.8), "%s: Include Pip gives him the lever" % which)
		NpcGfx.include_pip = false
		NpcGfx.refresh(get_tree())
		var back = pip_mat.get_shader_parameter("rim")
		check(back == null or is_zero_approx(float(back)), "%s: leaving Pip out again restores his own look" % which)
		NpcGfx.reset(get_tree())
	print("WORKS on %s: %s" % [which, ", ".join(worked)])
	print("DEAD on %s: %s" % [which, ", ".join(dead)])
	print("PROBE RESULT ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)
