extends Node
## Runs Pip from one place on Tidesend's map to another as a player would, and lists every frame that held the game up and what was going on
## (docs/recipes/district-joins.md). Places are in the world's metres, with The Divide's corner at 0, 0.
##   godot --headless --path . res://scratch/district_loading/walk.tscn -- --in=wild --from=300,-60 --to=120,-60,120,20 --secs=40
## --still builds nothing but the wild, for what a place costs by itself; --work prints the milliseconds of script and physics a frame, each second.
## Under xvfb-run with --rendering-method forward_plus it also counts the pipelines made on the way; --pics=<dir> takes a picture every 3 s.

const Town := preload("res://scripts/towns/grey_town.gd")

var whole: Node3D
var _args := {}


func _ready() -> void:
	var tree := get_tree()
	tree.current_scene = null
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			_args[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var over := float(_args.get("over", "25"))
	SaveGame.folder = "user://saves_loading_probe/"
	var scene := load("res://scenes/grey/tidesend.tscn") as PackedScene
	whole = scene.instantiate()
	(whole.get_script() as GDScript).set("start_district", _args.get("in", "divide"))
	tree.root.add_child.call_deferred(whole)
	await tree.process_frame
	await tree.process_frame
	tree.current_scene = whole
	whole.set("_probe", false)
	(whole.get("here") as Node3D).set("_auto", false)
	if _args.has("from"):
		_put(_points(_args["from"])[0])
	if _args.has("pieces"):   # --pieces=1: and which steps of the building were the longest
		Town.time_pieces = true
	Music.ensure(self)   # in the game something is always on already
	var path := _points(_args.get("to", ""))
	var t0 := Time.get_ticks_usec()
	var last := t0
	var secs := float(_args.get("secs", "30"))
	var next_pic := 0.0
	var all := PackedFloat32Array()
	var stood := ""
	var made := 0
	var work := [0.0, 0.0, 0.0, 0]   # process, the most of it, physics, frames
	while last - t0 < secs * 1e6:
		await tree.physics_frame
		var now := Time.get_ticks_usec()
		var took := (now - last) / 1000.0
		last = now
		all.append(took)
		var at := (now - t0) / 1e6
		if _args.has("still") and whole.get("wild") != null and whole.get("_coming") == "":
			whole.set("_coming", "quay")
		if _args.has("work"):
			var busy := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			work = [work[0] + busy, maxf(work[1], busy), work[2] + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, work[3] + 1]
			if work[3] == 60:
				print("%5.1f s  script %.1f ms a frame (most %.1f), physics %.1f, at %s, building %s" % [at, work[0] / 60.0, work[1], work[2] / 60.0, _where().round(), whole.get("_coming")])
				work = [0.0, 0.0, 0.0, 0]
		var here_id := String(whole.get("here_id"))
		var seen := PackedStringArray()
		for id: String in whole.get("others"):
			if (whole.get("others")[id] as Node3D).visible:
				seen.append(id)
		var standing := "%s | stand %s | see %s" % [here_id, ", ".join((whole.get("others") as Dictionary).keys()), ", ".join(seen)]
		if standing != stood:
			stood = standing
			print("%5.1f s  in %s, at %s" % [at, standing, _where().round()])
		var info := ""
		if DisplayServer.get_name() != "headless":
			var n := 0
			for k: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
				n += RenderingServer.get_rendering_info(k)
			if n != made:
				info = ", %d pipelines" % (n - made)
			made = n
		if took > over:
			print("%5.1f s  a frame of %3.0f ms at %s, building %s%s" % [at, took, _where().round(), whole.get("_coming"), info])
		if _args.has("pics") and at > next_pic:
			next_pic = at + 3.0
			DirAccess.make_dir_recursive_absolute(_args["pics"])
			get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [_args["pics"], int(at)], 0.9)
		while not path.is_empty() and path[0].distance_to(_where()) < 1.5:
			path.remove_at(0)
		var here := whole.get("here") as Node3D
		if here != null and bool(here.get("built")) and not path.is_empty():
			var cam_way := path[0] - _where()
			here.set("_yaw", lerp_angle(float(here.get("_yaw")), atan2(cam_way.x, cam_way.y) + PI, 0.1))
			here.call("step", cam_way, 1.0 / 60.0)
	all.sort()
	print("%d frames: middle %.1f ms, 99th %.1f, longest %.1f; ended at %s in %s; %d MB, %d nodes" % [all.size(), all[all.size() / 2], all[int(all.size() * 0.99)], all[-1],
			_where().round(), whole.get("here_id"), OS.get_static_memory_usage() / 1000000, tree.get_node_count()])
	var rows := Town.pieces.keys().map(func(k: String) -> Array: return [Town.pieces[k][0], k])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in rows.slice(0, 24):
		print("  %6.1f ms  %s" % r)
	tree.quit()


func _points(of: String) -> Array[Vector2]:
	var n := of.split_floats(",", false)
	var out: Array[Vector2] = []
	for i in range(0, n.size() - 1, 2):
		out.append(Vector2(n[i], n[i + 1]))
	return out


func _where() -> Vector2:
	var p := ((whole.get("here") as Node3D).get("pip") as Node3D).position
	return Vector2(p.x, p.z) + WildGround.corner(whole.get("here_id"))


func _put(at: Vector2) -> void:
	(whole.get("here") as Node3D).call("put_pip", at - WildGround.corner(whole.get("here_id")))
