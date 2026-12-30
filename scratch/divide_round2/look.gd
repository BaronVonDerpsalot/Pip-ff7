extends "res://scripts/towns/the_divide.gd"
## Two pictures: the mud between the harbour and the winch house at low tide, and Pip getting up as Tad fetches him off the bridge.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 960x540 res://scratch/divide_round2/look.tscn -- --out=<dir>
var _out := "/tmp"

func _raise() -> void:
	await super()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	_go.call_deferred()

func _keep_shot(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, what])
	RenderingServer.render_loop_enabled = false

func _go() -> void:
	await _settle()
	RenderingServer.render_loop_enabled = false
	quest.drained = true
	folk.heard["dv_tad_measure"] = 1
	set_tide("low", true)
	folk.view = [Vector3(101, 24, 158), Vector3(106, 0, 187)] as Array[Vector3]
	folk.talking = true
	put_pip(Vector2(105, 176))
	for i in 60:
		await get_tree().physics_frame
	await _keep_shot("mud")
	quest.flooded = true
	quest.held = true
	quest.done = true
	free_gate(true)
	set_tide("mid", true)
	folk.talking = false
	await get_tree().physics_frame
	folk.talking = true
	pip.put(quest.tad._deck(TadDay.LIE_AT))   # where the scene before this one leaves him
	quest.tad._turn(TadDay.LIE_AT + Vector2(0, 1))
	quest.tad._fetches.call_deferred()
	var seen := {}
	for i in 6000:
		await get_tree().physics_frame
		for box: DialogueBox in get_tree().get_nodes_in_group(&"dialogue_box"):
			var text := box.text_at(box.at_line())
			if not seen.has(text):
				seen[text] = true
				for k in 50:
					await get_tree().physics_frame
				print("LOOK sit %.2f at: %s" % [quest.tad.rest.pose.get("sit"), text])
				if text.begins_with("Is it") or text.begins_with("I'm rest"):
					await _keep_shot("fetch%d" % seen.size())
				if text.begins_with("Is it"):
					get_tree().quit()
					return
			for down in [true, false]:
				var e := InputEventAction.new()
				e.action = "talk"
				e.pressed = down
				Input.parse_input_event(e)
				await get_tree().physics_frame
				await get_tree().physics_frame
