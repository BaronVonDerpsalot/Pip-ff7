extends Node3D
## The wildlife on a bare stage, no marsh or town to load: a quick look at it in the normal renderer (Forward+), which takes minutes
## to draw a whole place in the cloud.
##   xvfb-run -a godot --rendering-method forward_plus --fixed-fps 15 --resolution 960x540 --path . res://tools/wildlife_probe/stage.tscn -- out=<dir>

var _light := "day"


func _ready() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	Quality.ensure()
	Quality.tier = Quality.Tier.MAX
	for half: Array in [[Color(0.45, 0.6, 0.25), -10.0, 0.0], [Color(0.12, 0.35, 0.55), 10.0, -0.3]]:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(20.0, 40.0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = half[0]
		mesh.material = mat
		var floor_ := MeshInstance3D.new()
		floor_.mesh = mesh
		floor_.position = Vector3(half[1], half[2], 0.0)
		add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 46.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 3.2, 8.0), Vector3(0.0, 0.4, 0.0))
	var life := SmallWildlife.new()
	life.pip_at = func() -> Vector3: return Vector3(0.0, 0.0, 12.0)
	life.running = func() -> bool: return false
	life.light = func() -> String: return _light
	life.on_show = func() -> bool: return true
	life.ground = func(x: float, _z: float) -> float: return 0.0 if x < 0.0 else -1.0
	life.open = func(p: Vector2) -> bool: return p.x < -0.3
	life.others = func() -> PackedVector2Array: return PackedVector2Array()
	life.perch = func(_by: Vector2, rng: RandomNumberGenerator) -> Vector2: return Vector2(rng.randf_range(-5.0, -1.0), rng.randf_range(-4.0, 3.0))
	life.waters = [Vector3(5.0, 0.0, 5.0)]
	life.water_y = -0.3
	add_child(life)
	await get_tree().create_timer(5.0).timeout
	life.ring(Vector3(2.0, -0.3, 2.0), 1.8, 0.75)
	await get_tree().create_timer(0.8).timeout
	await _snap(out + "/stage_day.jpg")
	_light = "night"
	await get_tree().create_timer(6.0).timeout
	await _snap(out + "/stage_night.jpg")
	get_tree().quit()


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.9)
