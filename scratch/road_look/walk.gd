extends "res://scripts/towns/strand_road.gd"
## Pictures of the Strand road as Pip sees it, every few metres along both ways (docs/recipes/road-dressing.md).
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/road_look/walk.tscn -- --shot=<dir> [--every=24] [--way=w0] [--back] [--from=0] [--to=999] [--at=x,z,facing x,facing z;...]

func _shots(dir: String) -> void:
	var o := {"every": "24", "way": "", "from": "0", "to": "999"}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		o[q[0]] = q[1] if q.size() > 1 else "yes"
	var list: Array[Array] = []
	for spot: String in String(o.get("at", "")).split(";", false):   # --at=x,z,facing x,facing z;...
		var n := spot.split_floats(",")
		list.append(["at_%03d_%03d" % [n[0], n[1]], Vector2(n[0], n[1]), Vector2(n[2], n[3]), "mid"])
	for id: String in ["w0", "w1"] if list.is_empty() else []:
		if o["way"] != "" and o["way"] != id:
			continue
		var w := ground.way(id)
		var d := dressing as RoadDressing
		var s := float(o["from"])
		while s < minf(float(o["to"]), float(w["at"][-1]) - d._edge_of(w) - 26.0):
			var here := d.ways._along(w, s + d._edge_of(w))
			list.append(["%s_%03d" % [id, int(s)], here["p"], (here["dir"] as Vector2) * (-1.0 if o.has("back") else 1.0), "mid"])
			s += float(o["every"])
	print("PLACED ", dressing.placed, " trees ", dressing.trees.size())
	(_hint.get_parent() as CanvasLayer).visible = false
	await _pictures(dir, list, Vector3(130, 230, 230), Vector3(130, 0, 100))


func _look_at(dir: String, named: String, way: Vector2) -> void:
	grass.tick(Vector2(pip.position.x, pip.position.z), 250000)
	await super(dir, named, way)
	print("SHOT %s prims %d draws %d" % [named, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


## Two frames a picture: more only costs time in the cloud.
func _snap(dir: String, named: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir.path_join(named + ".jpg"), 0.9)
