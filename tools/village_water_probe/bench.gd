extends Node3D
## The water by itself, in seconds: two lamps and the moon over it, three rings from feet and one from a fart. For tuning the look.
##   xvfb-run -a godot --resolution 960x540 --path . res://tools/village_water_probe/bench.tscn -- --out=<file.jpg>


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("141b3d")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("5a6aa8")
	add_child(env)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 3.4, 9), Vector3(0, 0.5, 0))
	var mat := VillageWater.pond_water()
	var disc := MeshInstance3D.new()
	disc.mesh = PlaneMesh.new()
	(disc.mesh as PlaneMesh).size = Vector2(22, 14)
	disc.material_override = mat
	add_child(disc)
	var spots: Array[Vector4] = []
	var tints: Array[Vector4] = []
	VillageWater._add(spots, tints, Vector3(-3, 2.7, -9), VillageWater.LAMP_WIDE, Color("ffb868"), VillageWater.LAMP_STRONG)
	VillageWater._add(spots, tints, Vector3(6, 2.7, -26), VillageWater.LAMP_WIDE, Color("6fdc4e"), VillageWater.LAMP_STRONG)
	VillageWater._add(spots, tints, Vector3(100, 125, -990), 45.0, Color("fff6dc"), VillageWater.MOON_STRONG)
	print(spots, tints)
	mat.set_shader_parameter("lamps", PackedVector4Array(spots))
	mat.set_shader_parameter("lamp_tints", PackedVector4Array(tints))
	mat.set_shader_parameter("lamp_count", spots.size())
	mat.set_shader_parameter("rings", PackedVector4Array([Vector4(-5, 3, 0.5, 1), Vector4(-4.4, 3, 0.9, 1), Vector4(-3.8, 3, 1.3, 1), Vector4(4, 1, 1.2, 4)]))
	mat.set_shader_parameter("ring_count", 4)
	for i in 8:
		await get_tree().process_frame
	var out := "bench.jpg"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	get_viewport().get_texture().get_image().save_jpg(out, 0.9)
	get_tree().quit()
