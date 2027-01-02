extends Node
## Any district's buildings on a plain floor, for a contact sheet (scratch: run by hand).
##   xvfb-run -a <godot> --path . --rendering-method gl_compatibility --resolution 1600x900 res://scratch/looks/look.tscn -- --kit=reach --pics=<dir> --sets=townhouse,crescent/gate/manor [--back]
## A slash starts a new picture. A name with @ and a colour wears that one.

func _ready() -> void:
	var say := {"kit": "reach", "pics": "/tmp/look", "sets": "", "height": "0.18"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			say[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var back := OS.get_cmdline_user_args().has("--back")
	DirAccess.make_dir_recursive_absolute(say["pics"])
	var ground := TownGround.read("quay")
	ground.houses = []
	var kit := PlankHouses.new(ground, "res://assets/houses/%s/" % say["kit"], {"blocks": 0, "lamps": false, "boats": false})
	add_child(kit)
	var skins: Array = kit._skins.keys()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b9d3da")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aebfd6")
	env.environment.ambient_light_energy = 0.45
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, -0.6 if not back else 2.5, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(300, 300)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("a99c78")
	floor_.material_override = paint
	add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.far = 500.0
	add_child(cam)
	var n_ := 0
	for group: String in String(say["sets"]).split("/"):
		n_ += 1
		var stood: Array[Node3D] = []
		var x := 0.0
		var tall := 0.0
		for name_ in group.split(","):
			var model := name_.get_slice("@", 0)
			var skin: String = name_.get_slice("@", 1) if name_.contains("@") else skins[(stood.size() + n_) % skins.size()]
			var box: Array = kit._models[model]["box"]
			tall = maxf(tall, kit._models[model]["tall"])
			var wide := maxf(float(box[1]) - float(box[0]), 2.5)
			x += wide * 0.5
			var node := kit.stand(model, skin, Vector3(x, 0, 0), 0.0)
			if not kit._models[model].has("prop"):
				kit._age(node, model, skin, Vector2(x * 7.0, stood.size() * 31.0))
			stood.append(node)
			x += wide * 0.5 + 1.5
		x -= 1.5
		kit._hang_rooms()
		var far := maxf(x * 0.5 / 0.6, tall * 0.5 / 0.34) + 3.0
		cam.position = Vector3(x * 0.5 - far * 0.28, tall * 0.5 + far * float(say["height"]), far * (-1.0 if back else 1.0))
		cam.look_at(Vector3(x * 0.5, tall * 0.46, 0))
		cam.make_current()
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(String(say["pics"]).path_join("%02d%s.jpg" % [n_, "_back" if back else ""]), 0.9)
		for node in stood:
			node.free()
	get_tree().quit()
