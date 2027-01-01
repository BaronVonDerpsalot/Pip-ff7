extends Node3D
## The Strand's houses beside The Divide's, and the things bought for its beach, as the game draws them (THE-449).
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1600x900 res://scratch/strand/style.tscn -- --to=<dir>

const STRAND := "res://assets/houses/strand/"


func _ready() -> void:
	var dir := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="):
			dir = a.trim_prefix("--to=")
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.62
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.68, 0.82, 0.88)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.44
	add_child(env)
	var sand := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300)
	sand.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.77, 0.58)
	sand.material_override = m
	add_child(sand)
	var none := TownGround.new()
	none._take({"id": "strand", "size": [100, 100], "shapes": [], "ways": [], "pins": [], "houses": [], "start": ""})
	var bare := {"blocks": 0, "lamps": false, "boats": false}
	var names := ["shack", "two_storey", "shop", "lampshade", "grand", "corner", "lookout", "row", "hut"]
	for which in 2:
		var kit := PlankHouses.new(none, STRAND if which == 0 else PlankHouses.KIT, bare)
		add_child(kit)
		var skins: Array = kit._skins.keys()
		var x := 0.0
		for i in names.size():
			if not kit._models.has(names[i]):
				continue
			var box: Array = kit._models[names[i]]["box"]
			x += -float(box[0])
			kit.stand(names[i], skins[i % skins.size()], Vector3(x, 0, -60.0 * which))
			x += float(box[1]) + 1.6
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	for shot: Array in [["a", Vector3(13, 5, 24), Vector3(13, 2.6, 0)], ["b", Vector3(38, 5, 24), Vector3(38, 2.6, 0)], ["divide", Vector3(13, 5, -36), Vector3(13, 2.6, -60)], ["close", Vector3(18, 2.4, 10.5), Vector3(20, 3.0, 0)]]:
		cam.look_at_from_position(shot[1], shot[2])
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("style_%s.png" % shot[0]))
	get_tree().quit()
