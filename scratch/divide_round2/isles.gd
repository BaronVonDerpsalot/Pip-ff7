extends "res://scripts/towns/the_divide.gd"
## With the tide out: can the reed isles be walked to from town, and by which way?
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	set_physics_process(false)
	folk.quick = true
	set_tide("low", true)
	await _settle()
	for q in 4:
		await get_tree().physics_frame
	var line: PackedVector2Array = ground.way("w2")["line"]
	var G := 0.6
	var start := Vector3(line[line.size() / 2].x, TownGround.LAND + 0.2, line[line.size() / 2].y)
	var seen := {Vector2i(roundi(start.x / G), roundi(start.z / G)): [start, null]}
	var todo: Array = [Vector2i(roundi(start.x / G), roundi(start.z / G))]
	var i := 0
	while i < todo.size() and i < 120000:
		var k: Vector2i = todo[i]
		i += 1
		var at: Vector3 = seen[k][0]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := k + d
			if seen.has(n) or n.x < 0 or n.y * G < 120.0 or n.y * G > 250.0 or n.x * G > 70.0:
				continue
			pip.position = at
			var to := Vector3(n.x * G, at.y, n.y * G)
			if not pip._open(to, G):
				continue
			var hit := pip._floor(to)
			to.y = (hit["position"] as Vector3).y
			seen[n] = [to, k]
			todo.append(n)
	print("reached ", seen.size(), " spots")
	for isle: Array in [["isle1", Vector2(5.0, 161.0)], ["isle2", Vector2(6.0, 184.0)], ["isle3", Vector2(14.0, 208.0)]]:
		var best = null
		for k: Vector2i in seen:
			if Vector2(k.x * G, k.y * G).distance_to(isle[1]) < 2.0:
				best = k
				break
		if best == null:
			print(isle[0], " not reached; water ", ground.water_at(isle[1]), " height ", ground.height(isle[1]))
			continue
		var path: Array = []
		var k = best
		while k != null:
			path.append(seen[k][0])
			k = seen[k][1]
		path.reverse()
		var out := ""
		for p in range(0, path.size(), 6):
			var v: Vector3 = path[p]
			out += "(%.0f,%.0f %.1f%s) " % [v.x, v.z, v.y, " mud" if ground.soft(Vector2(v.x, v.z)) else ""]
		print(isle[0], " reached, ", path.size() * G, " m: ", out)
	get_tree().quit()
