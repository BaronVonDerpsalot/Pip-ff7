extends Node
## The Quay's buildings on a plain floor, for a contact sheet (scratch: run by hand).
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1600x900 res://scratch/quay/look.tscn -- --pics=<dir> [--only=stern,tower] [--back]
const SETS := {"a": ["stern", "keel", "lamp_house"], "b": ["rope_works", "bridge_house", "stack"], "c": ["net_hut", "net_hut_2", "net_hut_3", "twins", "wheelhouse"], "d": ["plumbs", "net_hut_high", "wheelhouse_high"], "e": ["tower"]}
const SKINS: Array[String] = ["deep", "grey", "ox", "slate", "tar", "pitch"]


func _ready() -> void:
	var dir := "/tmp/look"
	var only: PackedStringArray = []
	var back := OS.get_cmdline_user_args().has("--back")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(dir)
	var ground := TownGround.read("quay")
	ground.houses = []
	var kit := PlankHouses.new(ground, "res://assets/houses/quay/", {"blocks": 0, "lamps": false, "boats": false})
	add_child(kit)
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
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300)
	floor_.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("a99c78")
	floor_.material_override = paint
	add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var sets := SETS.duplicate()
	if not only.is_empty():
		sets = {"only": Array(only)}
	for id: String in sets:
		var stood: Array[Node3D] = []
		var x := 0.0
		var tall := 0.0
		for i in (sets[id] as Array).size():
			var model: String = sets[id][i]
			var box: Array = kit._models[model]["box"]
			tall = maxf(tall, kit._models[model]["tall"])
			var wide := maxf(float(box[1]) - float(box[0]), 5.0)
			x += wide * 0.5
			var n := kit.stand(model, SKINS[i % SKINS.size()], Vector3(x, 0, 0), 0.0)
			if kit._models[model]["model"] not in ["tower"]:
				kit._age(n, model, SKINS[i % SKINS.size()], Vector2(x * 7.0, i * 31.0))
			stood.append(n)
			x += wide * 0.5 + 2.5
		x -= 2.5
		var far := maxf(x * 0.5 / 0.6, tall * 0.5 / 0.34) + 4.0
		cam.position = Vector3(x * 0.5 - far * 0.28, tall * 0.5 + far * 0.18, far * (-1.0 if back else 1.0))
		cam.look_at(Vector3(x * 0.5, tall * 0.46, 0))
		cam.make_current()
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join(id + ("_back" if back else "") + ".jpg"), 0.9)
		for n in stood:
			n.visible = false
	get_tree().quit()
