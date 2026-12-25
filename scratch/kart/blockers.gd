extends Node
## Lists what stands in the way on Wickwater's kart loop: godot --headless --path . res://scratch/kart/blockers.tscn -- <out.json>
func _ready() -> void:
	GameState.reset()
	StorySpine.jump("wk_arrive")
	GameState.set_flag("lm_welcomed")
	GameState.set_flag("firefly_joined")
	var w: Node3D = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	w.stream_at = Vector2(-42, -20)
	w._update_stream(true)
	var t := 0
	while w._building or not w._queue.is_empty() or t < 60:
		await get_tree().process_frame
		t += 1
	print("frames ", t, " chunks ", w._chunks.size())
	var out := []
	for b: Dictionary in w._active_blockers:
		var d := {}
		for k: String in b:
			var v: Variant = b[k]
			if v is Vector2: d[k] = [v.x, v.y]
			elif v is float or v is int or v is String or v is bool: d[k] = v
			else: d[k] = str(v).left(60)
		out.append(d)
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	# what's drawn near the places given as x,z after the file name
	for a in OS.get_cmdline_user_args().slice(1):
		var at := Vector2(float(a.get_slice(",", 0)), float(a.get_slice(",", 1)))
		for mi: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
			var box := mi.global_transform * mi.get_aabb()
			var c := box.get_center()
			if mi is MultiMeshInstance3D:
				var mm := (mi as MultiMeshInstance3D).multimesh
				for i in mm.instance_count:
					var o := mi.global_transform * mm.get_instance_transform(i).origin
					if Vector2(o.x, o.z).distance_to(at) < 6.0 and (mi.global_transform * mm.get_instance_transform(i) * mm.mesh.get_aabb()).size.y > 1.2:
						print("near ", a, ": many ", mi.get_path(), " #", i, " ", o, " ", mm.mesh.get_aabb().size)
			elif Vector2(c.x, c.z).distance_to(at) < 6.0 and box.size.y > 0.8 and box.size.y < 12.0:
				print("near ", a, ": ", mi.get_path(), " ", c, " ", box.size)
	get_tree().quit()
