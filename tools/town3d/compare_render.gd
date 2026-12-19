extends "res://scripts/market_square_look.gd"
## THE-185 look check: renders each building through the game's own toon fill and ink hull (the same _piece the
## districts use), front and three-quarter, so a decimated model can be put beside its original.
## godot --path . res://tools/town3d/compare_render.tscn -- --dir=res://assets/town3d/ --names=shop,inn --out=/tmp/cmp_new
## (extra flags are the look scene's; the whole square is built behind it, so it is slow in software GL)

func _ready() -> void:
	super._ready()
	var dir := "res://assets/town3d/"
	var names := PackedStringArray(["house_a", "house_b", "shop", "inn", "stall", "tower"])
	var out := "/tmp/cmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="): dir = a.substr(6)
		if a.begins_with("--names="): names = a.substr(8).split(",")
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	for c in get_children():
		if c is CanvasLayer: c.visible = false
	var base := Vector3(120, 0, 120)
	for nm in names:
		var h := _piece(dir + nm + ".glb", base, 0.0, 7.0, 0.0, Color.WHITE, 0.035)
		for view in [["front", 0.0], ["three_quarter", 40.0]]:
			h.rotation_degrees.y = view[1]
			_cam.look_at_from_position(base + Vector3(0, 3.5, 11.0), base + Vector3(0, 3.0, 0), Vector3.UP)
			_cam.fov = 38.0
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, nm, view[0]])
		h.queue_free()
	get_tree().quit()
