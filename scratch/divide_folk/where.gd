extends "res://scripts/towns/the_divide.gd"
## Where things stand in The Divide, for placing its people: prints the blocks and named houses, and saves the town from above.
func _ready() -> void:
	super()
	_auto = true
	for p in _houses.placed:
		if p.has("node"): print("BLOCK ", p["model"], " ", (p["node"] as Node3D).position, " turn ", (p["node"] as Node3D).rotation.y)
	for h in ground.houses:
		if h["name"] != "" and h.name.length() > 1: print("HOUSE ", h)
	for h in _hinges: print("HINGE ", h["foot"], " post ", h["post"])
	print("boat ", _boat.position)
	for b in _houses._afloat: print("AFLOAT ", b.get_meta("model"), " ", b.position, " bed ", ground.height(Vector2(b.position.x,b.position.z)))
	if DisplayServer.get_name() == "headless": get_tree().quit(); return
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 250; c.far = 400
	c.position = Vector3(115, 200, 125); c.rotation_degrees = Vector3(-90, 0, 0); add_child(c); c.make_current()
	cam.get_world_3d().environment.fog_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(1380, 1500)
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/top.jpg", 0.85)
	get_tree().quit()
