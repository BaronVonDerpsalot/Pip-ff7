extends Node3D
## One tree at growing distances, as each mesh the kit has for it, at the level-of-detail thresholds of the quality tiers: does it ever go missing?
##   xvfb-run ... scratch/divide_richer/trees.tscn -- --out=<file.png>
const AWAY: Array[float] = [12, 25, 44, 60, 90, 140, 200]


func _ready() -> void:
	var out := "/tmp/trees.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.WHITE
	add_child(env)
	var cam := Camera3D.new()
	cam.far = 900
	cam.fov = 46
	add_child(cam)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sheet := Image.create_empty(AWAY.size() * 150, 8 * 150, false, Image.FORMAT_RGB8)
	var row := 0
	for model: String in ["cypress", "moss_oak"]:
		var scene := (load(PlankHouses.KIT + model + ".glb") as PackedScene).instantiate()
		for lod: float in [0.0, 1.0, 3.0, 6.0]:
			get_viewport().mesh_lod_threshold = lod
			var said := "%s lod %.0f:" % [model, lod]
			for i in AWAY.size():
				var mi := MeshInstance3D.new()
				mi.mesh = (scene.get_node("fill" if AWAY[i] < 45 else "far") as MeshInstance3D).mesh
				mi.material_override = black
				add_child(mi)
				cam.position = Vector3(0, 6, AWAY[i])
				for k in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var pic := get_viewport().get_texture().get_image()
				pic.convert(Image.FORMAT_RGB8)
				var half := int(720.0 / AWAY[i] * 9.0 / 0.85 * 0.5)
				var n := 0
				for y in range(maxi(0, 360 - half), mini(720, 360 + half)):
					for x in range(maxi(0, 640 - half), mini(1280, 640 + half)):
						n += 1 if pic.get_pixel(x, y).r < 0.5 else 0
				said += "  %d m %.0f" % [AWAY[i], n * AWAY[i] * AWAY[i] / 1000.0]
				var cut := pic.get_region(Rect2i(640 - mini(half, 360), 360 - mini(half, 360), mini(half, 360) * 2, mini(half, 360) * 2))
				cut.resize(148, 148)
				sheet.blit_rect(cut, Rect2i(0, 0, 148, 148), Vector2i(i * 150, row * 150))
				mi.free()
			print("VIEW " + said)
			row += 1
		scene.free()
	sheet.save_png(out)
	get_tree().quit()
