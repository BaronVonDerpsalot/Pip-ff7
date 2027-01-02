extends "res://scratch/quay/stage.gd"
## The wide picture set (THE-484's list): every new building from the street, everybody close up, the whole place at each time of day, before and after.
##   xvfb-run godot --rendering-method gl_compatibility --fixed-fps 60 --path . res://scratch/quay/wide.tscn -- --pics=<dir> --only=builds,faces,times,change,hello
func _bare() -> void:
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false): l.visible = false
func p_builds() -> void:
	_bare(); set_tide("high", true); await _frames(20)
	var done := []
	for node in _houses.get_children():
		if not node.has_meta("model") or done.has(node.get_meta("model")): continue
		if not ResourceLoader.exists("res://assets/houses/quay/%s.glb" % node.get_meta("model")): continue   # only what is new here
		var id := String(node.get_meta("model"))
		done.append(id)
		await _front(node, "w_" + id)
	print("MODELS ", done)
func _bounds(node: Node3D) -> AABB:
	var out := AABB(); var any := false
	for m in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		if (m as MeshInstance3D).mesh == null or not m.is_visible_in_tree(): continue
		var b: AABB = m.global_transform * m.mesh.get_aabb()
		out = out.merge(b) if any else b
		any = true
	return out if any else AABB(node.global_position - Vector3(4, 0, 4), Vector3(8, 9, 8))
func _front(node: Node3D, n: String) -> void:
	var b := _bounds(node)
	var mid := b.get_center()
	var way := Vector2(0, 1)
	for d in _houses.doors:
		if d["house"] == node:
			way = (d["out"] as Vector2).normalized()
			break
	var best := Vector3.INF; var most := -INF
	for far: float in [1.5, 1.15, 0.9]:
		for turn: float in [0.45, -0.45, 0.0, 0.9, -0.9, 1.6, -1.6, 2.4, 3.14]:
			var at2 := Vector2(mid.x, mid.z) + way.rotated(turn) * (far * maxf(b.size.y, maxf(b.size.x, b.size.z)) + 2.0)
			var at := Vector3(at2.x, maxf(ground.stand(at2), ground.level) + 1.5, at2.y)
			var score := -absf(turn) + far
			for aim: Vector3 in [mid, mid + Vector3.UP * b.size.y * 0.3, mid - Vector3.UP * b.size.y * 0.25]:
				var q := PhysicsRayQueryParameters3D.create(at, aim)
				var hit := get_world_3d().direct_space_state.intersect_ray(q)
				if not hit.is_empty() and not b.grow(0.6).has_point(hit["position"]): score -= 4.0
			if score > most: most = score; best = at
	_look(best, mid, 58); await _snapshot(n, 6)
func p_faces() -> void:
	_bare(); set_tide("mid", true); quest.rung = 5; quest._show(); await _frames(20)
	while not folk._due.is_empty(): (folk._due.pop_front() as Callable).call()   # bodies are made one a frame, and only in play
	var strangers := 0
	for n in folk.folk:
		if n.has("gone"): continue
		var named := n.has("story")
		if not named:
			strangers += 1
			if strangers % 3 != 1: continue
		var body: Node3D = n["body"]
		body.visible = true
		var tall := NpcReact._tall(body)
		var f := Vector3(sin(body.rotation.y + .35), 0, cos(body.rotation.y + .35))
		_look(body.global_position + f * tall * 2.4 + Vector3.UP * tall * .9, body.global_position + Vector3.UP * tall * .55, 42)
		await _snapshot("p_%s" % (String(n["story"]) if named else "stranger_%d" % strangers), 6)
func _whole(n: String) -> void:
	_look(Vector3(262, 34, 212), Vector3(190, 0, 128), 60); await _snapshot(n, 6)
func p_times() -> void:
	_bare()
	for h: String in TownDusk.LOOKS.keys():
		hour = h; TownDusk.of(self).turn(h); glow.night = 1.0 if h == "night" else 0.0
		set_tide("mid", true); await _frames(30); await _whole("t_" + h)
func p_change() -> void:
	_bare()
	set_tide("high", true); await _frames(20); await _whole("c_high")
	set_tide("low", true); await _frames(20); await _whole("c_low")
	var street := func(n: String) -> void:
		_look(Vector3(230, 6, 188.3), Vector3(196, 3.6, 168), 54); await _snapshot(n, 6)
	await street.call("c_leaning")
	quest.rung = 3; quest.freed = [0, 1, 2, 3]; quest.done = true; quest._show()
	straighten(0.0); await _frames(30); await street.call("c_straight")
func p_hello() -> void:
	_auto = false
	put_pip(ground.pin(ground.data["start"])); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0); _follow(1.0, true); await _frames(10); await _snapshot("h0", 4)
