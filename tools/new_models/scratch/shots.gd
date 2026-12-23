extends Node
## Opens a scene and takes a picture every so many frames: `-- --scene=res://... --out=/tmp/x --every=40 --count=4 [--press=talk]`.


func _ready() -> void:
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file(_arg("--scene=", ""))
	await get_tree().scene_changed
	for i in int(_arg("--count=", "4")):
		for f in int(_arg("--every=", "40")):
			await get_tree().process_frame
			if _arg("--press=", "") != "" and f % 12 < 2:
				var ev := InputEventAction.new()
				ev.action = _arg("--press=", "")
				ev.pressed = f % 12 == 0
				Input.parse_input_event(ev)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%d.jpg" % [_arg("--out=", "/tmp/shot"), i], 0.85)
	get_tree().quit()
