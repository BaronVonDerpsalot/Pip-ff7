extends Node
## The Prologue's "press the fart button" hint over a marsh screen, on the pad and on the keyboard (THE-283). Run marsh.tscn
## the way probe.gd says.


func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var id := ""
	for line in FileAccess.get_file_as_string(Prologue.LINES).split("\n"):
		if line.begins_with("=="):
			id = line.trim_prefix("==").strip_edges()
		elif line.begins_with("Stand close to the frog"):
			break
	var screen := (load("res://scenes/screens/m1_lilypad_pool_morning_01.tscn") as PackedScene).instantiate() as Screen
	add_child(screen)
	Cutscene.prompt(screen, id, Prologue.LINES)
	for on_pad: bool in [true, false]:
		ButtonHints._known = true
		ButtonHints.on_pad = on_pad
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/marsh_%s.jpg" % [out, "pad" if on_pad else "keys"], 0.92)
	get_tree().quit()
