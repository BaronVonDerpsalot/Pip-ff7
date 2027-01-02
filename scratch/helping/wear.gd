extends Node
## Every head thing on Pip, three ways round, to see that none lets his head through: run tools/wear/sheet.tscn with
## `-- --out=<folder>`. One row a thing: front, side, back and above.

const SIDE := 320
const VIEWS := [[0.0, 5.0], [90.0, 5.0], [180.0, 5.0], [35.0, 50.0]]   ## turn, down


func _ready() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var ids: Array[String] = []
	for s in Inventory.data().get_sections():
		var id := s.trim_prefix("item.")
		if s.begins_with("item.") and PipMade.has(id):
			ids.append(id)
	var view := SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.4, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	view.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.5
	view.add_child(cam)
	var model := PipLive3D.MODEL.instantiate() as Node3D
	view.add_child(model)
	PipHat.dress(model)
	var sheet := Image.create(SIDE * VIEWS.size(), SIDE * ids.size(), false, Image.FORMAT_RGBA8)
	for row in ids.size():
		PipWear.trying = {PipWear.place_of(ids[row]): ids[row]}
		for col in VIEWS.size():
			var from := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(VIEWS[col][1])).rotated(Vector3.UP, deg_to_rad(VIEWS[col][0]))
			cam.look_at_from_position(Vector3(0, 3.0, 0) + from * 20.0, Vector3(0, 3.0, 0))
			for i in 4:
				await RenderingServer.frame_post_draw
			var shot := view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(shot, Rect2i(0, 0, SIDE, SIDE), Vector2i(col * SIDE, row * SIDE))
		print(ids[row])
	sheet.save_png(out + "/made.png")
	get_tree().quit()
