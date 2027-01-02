extends Node
## Pictures of a dressed district, nobody in it (scratch). Shots are in scratch/looks/<id>.json: {"set": [[name, x, z, metres over the ground, to x, to z, over it, hour, tide, fov, seconds to let it run, pip?], ...]}
##   xvfb-run -a <godot> --path . --rendering-method gl_compatibility --fixed-fps 60 --resolution 1000x560 res://scratch/looks/stage.tscn -- --town=reach --pics=<dir> --set=look [--only=a,b]
## "models" for a set takes each model in turn, from the street. Prints what is drawn in each picture: triangles and draw calls.
var town: Node3D
var say := {"town": "reach", "pics": "/tmp/stage", "set": "look", "only": ""}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			say[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(say["pics"])
	get_viewport().disable_3d = true
	town = (load("res://scenes/grey/%s.tscn" % say["town"]) as PackedScene).instantiate()
	add_child(town)
	if town.get("built") == null:   # its script didn't load
		get_tree().quit(1)
		return
	while not town.built:
		await get_tree().process_frame
	get_viewport().disable_3d = false
	RenderingServer.render_loop_enabled = false
	town.set_process(false)
	town.set_physics_process(false)
	for l in town.find_children("*", "Label3D", true, false):
		l.visible = false
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scratch/looks/%s.json" % say["town"]))
	if say["set"] == "models":
		await _models()
	else:
		for s: Array in all[say["set"]]:
			if say["only"] == "" or String(say["only"]).split(",").has(s[0]):
				await _shot(s)
	get_tree().quit()


func _over(x: float, z: float, up: float) -> Vector3:
	var g: TownGround = town.ground
	return Vector3(x, maxf(g.stand(Vector2(x, z)) if Rect2(Vector2.ZERO, g.size).has_point(Vector2(x, z)) else 0.0, g.level) + up, z)


func _shot(s: Array) -> void:
	var hour: String = s[7]
	if TownDusk.of(town).look != hour:
		TownDusk.of(town).turn(hour)
	town.night = town.GLOOM[hour] if town.get("GLOOM") != null else 0.0
	if town.ground.tide != s[8]:
		town.set_tide(s[8], true)
	if s.size() > 11:   # where Pip is, for what goes by him
		town.put_pip(Vector2(s[11][0], s[11][1]))
	town.pip.look.visible = s.size() > 11
	if town.firefly != null:
		town.firefly.visible = false
	var at := _over(s[1], s[2], s[3])
	await _take(s[0], at, _over(s[4], s[5], s[6]), s[9], s[10])


func _take(named: String, at: Vector3, to: Vector3, fov: float, secs: float) -> void:
	town.cam.transform = Transform3D(Basis.IDENTITY, at).looking_at(to, Vector3.UP)
	town.cam.fov = fov
	if town.grass != null:
		town.grass.tick(Vector2(at.x, at.z), 200000)
		var near := at.lerp(to, 0.5) if at.distance_to(to) < 60.0 else at + (to - at).normalized() * 25.0
		town.grass.tick(Vector2(near.x, near.z), 200000)
	for i in int(secs * 60.0) + 2:
		await get_tree().process_frame
		if town.get("lights") != null:
			town.lights.tick(town.night)
		for w in town.get("shows") if town.get("shows") != null else []:
			w.call("tick", 1.0 / 60.0)
	for l in get_tree().root.find_children("*", "TownMapHud", true, false) + [town._hint, town._said]:
		if is_instance_valid(l):
			l.set("visible", false)
			if l is TownMapHud:
				l.queue_free()
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(String(say["pics"]).path_join(named + ".jpg"), 0.92)
	print("SHOT %s: %d triangles, %d calls" % [named, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	RenderingServer.render_loop_enabled = false


## Every model that is this district's own, from in front.
func _models() -> void:
	TownDusk.of(town).turn("day")
	town.set_tide("high", true)
	town.pip.look.visible = false
	var done := []
	for node in town._houses.get_children():
		if not node.has_meta("model") or done.has(node.get_meta("model")) or not ResourceLoader.exists("res://assets/houses/%s/%s.glb" % [say["town"], node.get_meta("model")]):
			continue
		var id := String(node.get_meta("model"))
		done.append(id)
		var b: AABB = (node as Node3D).transform * (node.get_child(0) as MeshInstance3D).mesh.get_aabb()
		var mid := b.get_center()
		var turn := (node as Node3D).rotation.y
		var best := Vector3.INF
		var most := -INF
		for far: float in [1.5, 1.15, 0.9]:
			for off: float in [0.45, -0.45, 0.0, 0.9, -0.9]:
				var p := Vector2(mid.x, mid.z) + Vector2(sin(turn + off), cos(turn + off)) * (far * maxf(b.size.y, maxf(b.size.x, b.size.z)) + 1.5)
				var at := _over(p.x, p.y, 1.7)
				var score := -absf(off) + far
				for aim: Vector3 in [mid, mid + Vector3.UP * b.size.y * 0.3]:
					var hit: Dictionary = town.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, aim))
					if not hit.is_empty() and not b.grow(0.6).has_point(hit["position"]):
						score -= 4.0
				if score > most:
					most = score
					best = at
		await _take("m_" + id, best, mid, 56.0, 0.1)
	print("MODELS ", done)
