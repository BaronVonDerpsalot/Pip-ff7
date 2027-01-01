extends Node
## Pip sprints along, up a steep hill and down again in the wild country: which loop he is in, and how far off the hill his lower foot is.
##   godot --headless --path . --fixed-fps 60 res://scratch/pip_hills/walk.tscn
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 res://scratch/pip_hills/walk.tscn -- --film=<dir>

var town: Node3D
var dir := ""
var n := 0
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--film="):
			dir = a.trim_prefix("--film=")
	RenderingServer.render_loop_enabled = false
	town = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	town.set("_auto", true)
	var at := Vector2(588, 196)   # flat, then steeper and steeper, then flat again (the spot of review item 340)
	var up := Vector2(sin(2.62), cos(2.62))
	town.put_pip(at)
	for i in 30:
		await get_tree().physics_frame
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		cam = Camera3D.new()
		cam.fov = 30.0
		add_child(cam)
		cam.make_current()
		RenderingServer.render_loop_enabled = true
	Sprint.wanted = false
	town.set("_run", true)
	await _leg("run up", up, 720)
	await _leg("run down", -up, 440)
	Sprint.wanted = true
	await _leg("sprint up", up, 720)
	await _leg("sprint down", -up, 440)
	get_tree().quit()


func _leg(called: String, way: Vector2, frames: int) -> void:
	var pip: TownWalker = town.pip
	var sk := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var lows := {}
	var clips := ""
	var was := ""
	for i in frames:
		await get_tree().physics_frame
		var from := pip.position
		town.step(way, 1.0 / 60.0)
		var clip := String(town.get("_gait"))
		if clip != was:
			clips += " %d:%s(%.2f)" % [i, clip.trim_prefix("pip_"), town.get("_grade")]
			was = clip
		var low := 9.0
		for side in ["foot.L", "foot.R"]:
			var foot := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side)).origin
			var on := pip._floor(Vector3(foot.x, pip.position.y + 0.6, foot.z))
			if not on.is_empty():
				low = minf(low, foot.y - (on["position"] as Vector3).y)
		(lows.get_or_add(clip, []) as Array).append(low)
		if cam != null and i % 3 == 0:
			var out := Vector3(-up_side(way).x, 0.12, -up_side(way).y)
			cam.position = pip.position + out * 6.0 + Vector3.UP * 0.6
			cam.look_at(pip.position + Vector3.UP * 0.6)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.resize(480, 270)
			im.save_jpg(dir.path_join("%04d_%s_%03d.jpg" % [n, called.replace(" ", "_"), i]))
			n += 1
		if i > 40 and pip.position.distance_to(from) < 0.005:
			clips += " stopped at %d" % i
			break
	print(called, ":", clips)
	for clip: String in lows:
		var l: Array = lows[clip]
		l.sort()
		print("   %-18s %3d steps, lower ankle over the ground: least %.2f  middle %.2f  most %.2f m" % [clip, l.size(), l[0], l[l.size() / 2], l[-1]])


func up_side(way: Vector2) -> Vector2:
	return way.orthogonal() * (1.0 if way.y > 0.0 else -1.0)   # the same side going and coming
