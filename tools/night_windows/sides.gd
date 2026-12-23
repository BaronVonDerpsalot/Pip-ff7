extends Node3D
## Pictures of every house model square on, one per side, for marking where its windows are (docs/recipes/night-look.md).
## A picture is SPAN shares of the house's width across, centred on the house, its bottom edge at the ground.
## `xvfb-run godot --path . res://tools/night_windows/sides.tscn -- --out=<dir>`; with `--panes` the lit panes are on them, to check.

const SPAN := 1.5
const PX := 600
const WIDE := 7.0   ## metres: how big the houses are in the village, for the panes' bars and glow


func _ready() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("406080")
	add_child(env)
	var with_panes := OS.get_cmdline_user_args().has("--panes")
	var view := SubViewport.new()
	view.size = Vector2i(PX, PX)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SPAN
	cam.far = 10.0
	view.add_child(cam)
	var models: Array = preload("res://scripts/district_3d.gd").HOUSES.duplicate()
	for l: Array in preload("res://scripts/district_3d.gd").LANDMARKS.values():
		models.append(l[0])
	for path: String in models:
		var inst := (load(path) as PackedScene).instantiate() as Node3D
		view.add_child(inst)
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var b := inst.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
			for i in mi.mesh.get_surface_count():
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color(0.3, 0.33, 0.5) if with_panes else Color.WHITE
				m.albedo_texture = (mi.mesh.surface_get_material(i) as BaseMaterial3D).albedo_texture
				mi.set_surface_override_material(i, m)
		var s := 1.0 / maxf(box.size.x, box.size.z)
		var c := box.get_center()
		inst.scale = Vector3.ONE * s
		inst.position = Vector3(-c.x, -box.position.y, -c.z) * s
		var panes := NightLook.panes_of(path, Transform3D.IDENTITY, WIDE) if with_panes else null
		if panes != null:
			panes.scale = Vector3.ONE / WIDE
			view.add_child(panes)
		var sheet := Image.create(PX * 4, PX, false, Image.FORMAT_RGB8)
		for side in 4:
			var yaw := side * PI / 2.0
			cam.position = Vector3(sin(yaw) * 4.0, SPAN / 2.0, cos(yaw) * 4.0)
			cam.rotation = Vector3(0, yaw, 0)
			for k in 3:
				await RenderingServer.frame_post_draw
			var im := view.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, PX, PX), Vector2i(PX * side, 0))
		sheet.save_png(out.path_join(path.trim_prefix("res://assets/").replace("/", "_").trim_suffix(".glb") + ".png"))
		print(path, " height ", box.size.y * s)
		inst.free()
		if panes != null:
			panes.free()
	get_tree().quit()
