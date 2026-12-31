extends Node
## Takes the review list's jump to the night sky for real: pictures as he arrives, looking up, walking off, and what a shooting star's timer does (THE-429).
## xvfb-run -a godot --path . --fixed-fps 60 --rendering-method gl_compatibility --rendering-driver opengl3 res://scratch/night_sky/jump.tscn -- --out=<dir>
var out := "/tmp/jump"
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	_go.call_deferred()
func _go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	reparent(get_tree().root); get_tree().current_scene = null
	var list := ReviewList.current()
	var it: Dictionary = ReviewList.items().filter(func(i: Dictionary) -> bool: return i["id"] == "night_sky")[0]
	print("CODE ", ReviewList.code(it), " no ", it["no"])
	await list.jump(it)
	var dusk: TownDusk = null
	for i in 600:
		await get_tree().process_frame
		var found := get_tree().root.find_children("TownDusk", "CanvasLayer", true, false)
		if not found.is_empty() and (found[0] as TownDusk).look == "night": dusk = found[0]; break
	print("LOOK ", dusk.look if dusk != null else "none")
	if dusk == null: get_tree().quit(1); return
	var town := dusk._town
	if OS.get_cmdline_user_args().has("bare"):
		for c in get_tree().root.find_children("*", "CanvasLayer", true, false): if c.name not in ["TownDusk", "PaperOverlay"]: (c as CanvasLayer).visible = false
	if OS.get_cmdline_user_args().has("film"):   # with --fixed-fps 15: nine seconds, the camera tilting up
		await _wait(20); RenderingServer.render_loop_enabled = true
		for f in 135:
			town._pitch = deg_to_rad(lerpf(4.0, -26.0, smoothstep(20.0, 75.0, f))); dusk._wait = 99.0
			if f in [62, 98]: dusk.shoot(); dusk._shoot_secs = 1.2
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/f%03d.jpg" % [out, f], 0.92)
		get_tree().quit(); return
	await _wait(90); await _shot("arrive"); print("PITCH ", rad_to_deg(town._pitch), " YAW ", rad_to_deg(town._yaw), " PIP ", town.pip.position)
	Input.action_press("camera_up"); await _wait(60); Input.action_release("camera_up")
	print("UP ", rad_to_deg(town._pitch)); await _shot("up")
	dusk.shoot(); await _wait(22); await _shot("shoot")
	if OS.get_cmdline_user_args().has("quick"): get_tree().quit(); return   # Forward+ on a software card takes minutes to load
	for v: Array in [["harbour_n", Vector2(39.5, 193.7), 0.0], ["harbour_e", Vector2(39.5, 193.7), -PI * 0.5], ["harbour_ne", Vector2(80, 188), -PI * 0.25], ["harbour_s", Vector2(80, 188), PI]]:
		town.put_pip(v[1]); town._yaw = v[2]; town._pitch = deg_to_rad(4.0); town._follow(1.0, true); await _wait(3); town._yaw = v[2]; await _shot(v[0])
	town.put_pip(Vector2(22, 230)); town._yaw = 0.0; town._follow(1.0, true); await _wait(3); await _shot("north")
	town._pitch = deg_to_rad(-20.0); Input.action_press("move_up"); await _wait(90); Input.action_release("move_up"); print("WALKED ", rad_to_deg(town._pitch)); await _shot("walked")
	var n := 0; var was := dusk._shoot
	for i in 60 * (120 if OS.get_cmdline_user_args().has("count") else 0):
		await get_tree().process_frame
		if dusk._shoot >= 0.0 and was < 0.0: n += 1
		was = dusk._shoot
	print("SHOOTING STARS IN 2 MINUTES ", n)
	Quality.set_tier(Quality.Tier.LOW); await _wait(5); print("LOW depth ", (dusk._sky_paints()[0]).get_shader_parameter("star_depth"), " mirror ", dusk._sky_paints()[1].get_shader_parameter("star_mirror"))
	dusk.turn("day"); await _wait(5); print("DAY pitch ", rad_to_deg(town._pitch), " stars ", dusk._sky_paints()[0].get_shader_parameter("stars")); await _shot("day")
	get_tree().quit()
func _wait(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.9)
	RenderingServer.render_loop_enabled = false
