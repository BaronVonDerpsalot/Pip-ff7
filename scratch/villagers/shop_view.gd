extends "res://scripts/market_square_look.gd"
## Scratch: shop front at eye height with a keeper in the window. godot ... res://scratch/villagers/shop_view.tscn -- --kx=0.5 --ky=0.6 --kz=0.0
func _ready() -> void:
	super._ready()
	var kx := 0.5; var ky := 0.6; var kz := 0.0; var kh := 1.25
	var path := "res://assets/houses/wickwater/shop.glb"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kx="): kx = float(a.substr(5))
		if a.begins_with("--ky="): ky = float(a.substr(5))
		if a.begins_with("--kz="): kz = float(a.substr(5))
		if a.begins_with("--kh="): kh = float(a.substr(5))
		if a.begins_with("--path="): path = a.substr(7)
	for c in get_children():
		if c is CanvasLayer: c.visible = false
	var base := Vector3(120, 0, 120)
	_piece(path, base, 0.0, 6.5, 0.0, Color.WHITE, 0.035)
	var tex := load("res://assets/creatures/frog/skins/%s.png" % "bulratha") as Texture2D
	var k := _creature("res://assets/creatures/frog/frog_live.glb", base + Vector3(kx, ky, 3.2 + kz), 0.0, kh, null, Color.WHITE, 0.02)
	_cam.look_at_from_position(base + Vector3(0, 1.8, 12.0), base + Vector3(0, 1.5, 0), Vector3.UP)
	_cam.fov = 30.0
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shopview_%s.png" % path.get_base_dir().get_file())
	get_tree().quit()
