extends "res://scripts/towns/the_divide.gd"
## The Divide as it stands, straight down, and where everything is, for drawing landscape over it.  xvfb-run ... -- --out=<dir>
## Writes above.png (8 pixels a metre, 10 m round the map) and stands.json.
func _ready() -> void:
	DivideQuest.path = "user://land_%d.json" % OS.get_process_id()
	super()
	var out := "/tmp/dl"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	for i in 30: await get_tree().physics_frame
	var said := {"houses": [], "blocks": [], "folk": [], "ground": []}
	for h in ground.houses: said["houses"].append([h["c"].x, h["c"].y, h["w"], h["d"], h["a"], h["name"]])
	for p in _houses.placed: said["blocks"].append([p["model"], p["c"].x, p["c"].y])
	for n: Dictionary in folk.get("people") if folk.get("people") is Array else []: said["folk"].append([str(n.get("id", "")), n["pos"].x, n["pos"].z])
	for z in range(-20, 271, 2):
		var row := []
		for x in range(-20, 251, 2): row.append(snappedf(ground.height(Vector2(x, z)), 0.01))
		said["ground"].append(row)
	FileAccess.open(out + "/stands.json", FileAccess.WRITE).store_string(JSON.stringify(said))
	print("wrote stands")
	if DisplayServer.get_name() == "headless":
		get_tree().quit()
		return
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(2000, 2160)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 270
	cam.far = 400
	add_child(cam)
	cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(115, 200, 125))
	for e: Node in find_children("*", "WorldEnvironment", true, false):
		(e as WorldEnvironment).environment.fog_enabled = false
	for e: Node in find_children("*", "CanvasLayer", true, false): (e as CanvasLayer).visible = false
	set_process(false)
	for i in 6:
		cam.make_current()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/above.png")
	get_tree().quit()
