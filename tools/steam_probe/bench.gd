extends Node3D
## One of each kind of steam on a plain floor, for tuning the look in seconds:
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 1280x540 --path . res://tools/steam_probe/bench.tscn -- --out=<dir>

class FakeHost:
	extends Node3D
	var _active_blockers := []
	var squares := {}
	var landmark_at := {}
	var _chunks := {}
	var _env := Environment.new()
	var _sun := DirectionalLight3D.new()
	func _defs() -> Array: return []
	func _ground_y(_x: float, _z: float) -> float: return 0.0


func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var host := FakeHost.new()
	add_child(host)
	host.add_child(host._sun)
	host._sun.rotation_degrees = Vector3(-50, 30, 0)
	host._env.fog_light_color = Color("c6dcf0")
	host._env.background_mode = Environment.BG_COLOR
	host._env.background_color = Color("a9cdf0")
	host._env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	host._env.ambient_light_color = Color(0.6, 0.6, 0.6)
	var we := WorldEnvironment.new()
	we.environment = host._env
	add_child(we)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	floor_.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.62, 0.35)
	floor_.material_override = m
	add_child(floor_)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 9, 34)
	cam.rotation_degrees.x = -4
	cam.fov = 40
	add_child(cam)
	var steam := TownSteam.attach(host)
	steam._wait = 0.0
	await get_tree().create_timer(0.3).timeout
	steam._buf.clear()
	var x := -26.0
	for kind: String in ["vent", "mist", "smoke", "roof", "eaves", "over"]:
		steam._add(kind, Vector3(x, 0.0 if kind in ["vent", "mist"] else 4.0, 0), 3.0 if kind == "mist" else -1.0)
		x += 9.0
	steam._add("bank", Vector3(60, 3, -110))
	steam._mm.instance_count = steam._buf.size() / TownSteam.FLOATS
	steam._mm.buffer = steam._buf
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/bench.jpg", 0.9)
	print("BENCH strengths ", TownSteam.KINDS["vent"], " first puff ", steam._buf.slice(0, 20))
	get_tree().quit()
