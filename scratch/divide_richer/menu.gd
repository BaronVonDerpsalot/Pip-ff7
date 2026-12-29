extends Node
## Opens the menu in a test place with the touch button's own action, tries each Picture quality, and says what the viewport got.
## xvfb-run … res://scratch/divide_richer/menu.tscn -- --place=res://scenes/grey/busy_town_test.tscn --into=/tmp/w/menu

func _ready() -> void:
	var place := "res://scenes/grey/busy_town_test.tscn"
	var into := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = a.trim_prefix("--place=")
		elif a.begins_with("--into="):
			into = a.trim_prefix("--into=")
	var tree := get_tree()
	reparent.call_deferred(tree.root)
	await tree.process_frame
	tree.current_scene = null
	process_mode = PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps: only the frames that are kept are drawn
	tree.change_scene_to_file(place)
	for i in 150:
		await tree.process_frame
	var vp := tree.root
	var was := Quality.current()
	for t in [3, 1, 0]:
		Quality.set_tier(t)
		RenderingServer.render_loop_enabled = true
		await tree.process_frame
		await tree.process_frame
		var from := Time.get_ticks_usec()
		await tree.process_frame
		await tree.process_frame
		print("%s: edges %d, scale %.2f, %d ms a frame here" % [Quality.NAMES[t], vp.msaa_3d, vp.scaling_3d_scale, (Time.get_ticks_usec() - from) / 2000])
		if into != "":
			vp.get_texture().get_image().save_png("%s/%s.png" % [into, Quality.NAMES[t]])
	Quality.set_tier(was)
	RenderingServer.render_loop_enabled = false
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = &"menu"
		ev.pressed = down
		Input.parse_input_event(ev)
		await tree.process_frame
	for i in 20:
		await tree.process_frame
	RenderingServer.render_loop_enabled = true
	await tree.process_frame
	await tree.process_frame
	print("menu open: ", tree.paused)
	if into != "":
		vp.get_texture().get_image().save_png(into + "/menu.png")
	tree.paused = false
	tree.quit()
