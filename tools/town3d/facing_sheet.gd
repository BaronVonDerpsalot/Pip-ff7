extends Node
## THE-184 probe: each Meshy building seen from its +Z, +X, -Z and -X sides (columns), one row per model, so the side
## with the door can be read off. godot --path . tools/town3d/facing_sheet.tscn -- --dir=res://assets/town3d/ --out=/tmp/sheet.png [--names=a,b]
var names: PackedStringArray = ["house_a", "house_b", "shop", "inn", "stall", "tower"]


func _ready() -> void:
	var dir := "res://assets/town3d/"
	var out := "/tmp/facing_sheet.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="): dir = a.substr(6)
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--names="): names = a.substr(8).split(",")
	var cw := 200
	var vps: Array[SubViewport] = []
	for r in names.size():
		var scene := load(dir + names[r] + ".glb") as PackedScene
		for c in 4:
			var vp := SubViewport.new()
			vp.size = Vector2i(cw, cw)
			vp.own_world_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(vp)
			var env := WorldEnvironment.new()
			env.environment = Environment.new()
			env.environment.background_mode = Environment.BG_COLOR
			env.environment.background_color = Color(0.8, 0.85, 0.9)
			vp.add_child(env)
			var inst := scene.instantiate() as Node3D
			vp.add_child(inst)
			for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
				for s in mi.mesh.get_surface_count():
					var m := StandardMaterial3D.new()
					var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
					if src: m.albedo_texture = src.albedo_texture
					m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mi.set_surface_override_material(s, m)
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 2.1
			vp.add_child(cam)
			var yaw := deg_to_rad(c * 90.0)
			cam.position = Vector3(sin(yaw), 0.15, cos(yaw)) * 5.0
			cam.look_at(Vector3.ZERO)
			vps.append(vp)
	for i in 6:
		await get_tree().process_frame
	var img := Image.create(cw * 4, cw * names.size(), false, Image.FORMAT_RGB8)
	for i in vps.size():
		var cell := vps[i].get_texture().get_image()
		cell.convert(Image.FORMAT_RGB8)
		img.blit_rect(cell, Rect2i(0, 0, cw, cw), Vector2i((i % 4) * cw, (i / 4) * cw))
	img.save_png(out)
	print("wrote ", out)
	get_tree().quit()
