extends Node
## Finds the places Pip can walk into and not out of, by walking him there with real physics: a fine grid, every step tried with
## TownWalker, then which spots can get back to where he came in. Also open ways and spaces he can't get onto.
##   godot --headless --fixed-fps 60 --path . res://scratch/stuck/probe.tscn -- --map=market --tides=low,mid,high --out=/tmp/stuck
## --box=x0,y0,x1,y1 looks at part of the map only; --cell=1.0 is the grid; --at=x,y,h,x,y,h also prints whether those spots get back.

const RUN := 6.9

var town: Node3D
var pip: TownWalker
var cell := 1.0
var box := Rect2()


func _ready() -> void:
	var arg := {"map": "market", "tides": "mid", "out": "/tmp/stuck", "box": "", "cell": "1.0", "at": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv[0] in ["map", "tides", "out", "box", "cell", "at"]:
			arg[kv[0]] = kv[1]
	cell = float(arg["cell"])
	DirAccess.make_dir_recursive_absolute(arg["out"])
	town = (load("res://scenes/grey/%s.tscn" % arg["map"]) as PackedScene).instantiate() as Node3D
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	pip = town.pip
	var ground: TownGround = town.ground
	town.held = true   # nothing of the town's own moves him
	box = Rect2(Vector2.ZERO, ground.size)
	if arg["box"] != "":
		var b: PackedFloat64Array = String(arg["box"]).split_floats(",")
		box = Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1])
	for tide: String in String(arg["tides"]).split(","):
		town.set_tide(tide, true)
		for i in 4:
			await get_tree().physics_frame
		_look(tide, arg)
	get_tree().quit()


var nodes: Array[Vector3] = []
var at_cell := {}
var fwd: Array = []
var back: Array = []


func _node(p: Vector3) -> int:
	var c := Vector2i(roundi(p.x / cell), roundi(p.z / cell))
	var list: Array = at_cell.get(c, [])
	for i: int in list:
		if absf(nodes[i].y - p.y) < 0.6:
			return i
	list.append(nodes.size())
	at_cell[c] = list
	nodes.append(p)
	fwd.append(PackedInt32Array())
	back.append(PackedInt32Array())
	return nodes.size() - 1


func _find(p: Vector3) -> int:
	for dx in [0, 1, -1]:
		for dy in [0, 1, -1]:
			for i: int in at_cell.get(Vector2i(roundi(p.x / cell) + dx, roundi(p.z / cell) + dy), []):
				if absf(nodes[i].y - p.y) < 0.6:
					return i
	return -1


func _go(from: Vector3, to: Vector2) -> Vector3:
	pip.put(from)
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	var frames := int(from.distance_to(Vector3(to.x, from.y, to.y)) / (RUN / 60.0) * 2.0) + 3
	for i in frames:
		var d := to - Vector2(pip.position.x, pip.position.z)
		if d.length() < RUN / 60.0:
			break
		pip.walk(d, RUN, 1.0 / 60.0)
	for i in 120:
		if pip.under != null:
			break
		pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	return pip.position


func _look(tide: String, arg: Dictionary) -> void:
	var ground: TownGround = town.ground
	nodes.clear()
	at_cell.clear()
	fwd.clear()
	back.clear()
	var starts := PackedInt32Array()
	var froms: Array[Vector2] = [town._first_step()]
	for p in ground.pins:
		if p["kind"] == "exit":
			froms.append(Vector2(p["x"], p["y"]).move_toward(ground.size * 0.5, 14.0))
	for f in froms:
		if box.has_point(f) and ground.can_walk(f):
			starts.append(_node(Vector3(f.x, ground.stand(f), f.y)))
	if starts.is_empty():
		var f := box.get_center()
		starts.append(_node(Vector3(f.x, ground.stand(f), f.y)))
	var done := 0
	while done < nodes.size():
		var a := nodes[done]
		var c := Vector2i(roundi(a.x / cell), roundi(a.z / cell))
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var to := Vector2(c + d) * cell
			if not box.has_point(to):
				continue
			var end := _go(a, to)
			if pip.under == null or Vector2(end.x - a.x, end.z - a.z).length() < cell * 0.4:
				continue
			var j := _node(end)
			if j != done and not fwd[done].has(j):
				fwd[done].append(j)
				back[j].append(done)
		done += 1
	var reached := _spread(starts, fwd)
	var home := _spread(starts, back)
	# a player tries harder than one step: from each spot thought a trap, three seconds each way at 32 angles
	var again := true
	while again:
		again = false
		for i in nodes.size():
			if not reached[i] or home[i]:
				continue
			for k in 32:
				var end := _go(nodes[i], Vector2(nodes[i].x, nodes[i].z) + Vector2.from_angle(TAU * k / 32.0) * 14.0)
				var j := _find(end)
				if j >= 0 and home[j]:
					fwd[i].append(j)
					back[j].append(i)
					again = true
					break
		if again:
			home = _spread(starts, back)
	var img := Image.create(int(box.size.x / cell) + 1, int(box.size.y / cell) + 1, false, Image.FORMAT_RGB8)
	img.fill(Color(0.35, 0.5, 0.55))
	for x in img.get_width():
		for y in img.get_height():
			var p := box.position + Vector2(x, y) * cell
			if ground.water_at(p) < 0.0:
				img.set_pixel(x, y, Color(0.72, 0.68, 0.6))
			for w in ground.ways:
				if ground.deck(w, p) > -INF:
					img.set_pixel(x, y, Color(0.9, 0.9, 0.9) if ground.is_open(w) else Color(0.55, 0.62, 0.66))
	var trapped: Array[Vector3] = []
	for i in nodes.size():
		if not reached[i]:
			continue
		var px := Vector2i(((Vector2(nodes[i].x, nodes[i].z) - box.position) / cell).round())
		if not Rect2i(Vector2i.ZERO, img.get_size()).has_point(px):
			continue
		img.set_pixelv(px, Color(0.2, 0.7, 0.2) if home[i] else Color(0.9, 0.1, 0.1))
		if not home[i]:
			trapped.append(nodes[i])
	var missed := PackedStringArray()
	for w in ground.ways:
		if not ground.is_open(w):
			continue
		var line: PackedVector2Array = w["line"]
		var lost := PackedInt32Array()
		for k in line.size():
			if not box.has_point(line[k]):
				continue
			var near := false
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					for i: int in at_cell.get(Vector2i(roundi(line[k].x / cell) + dx, roundi(line[k].y / cell) + dy), []):
						near = near or (reached[i] == 1 and home[i] == 1 and absf(nodes[i].y - ground.stand(line[k], nodes[i].y + 0.5)) < 0.7)
			if not near:
				lost.append(k)
				img.set_pixelv(Vector2i(((line[k] - box.position) / cell).round()).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE), Color(0.1, 0.1, 0.9))
		if lost.size() > 0:
			missed.append("%s %s: %d of %d points, first %s, last %s" % [w["id"], w["name"], lost.size(), line.size(), line[lost[0]].round(), line[lost[-1]].round()])
	img.save_png("%s/%s_%s.png" % [arg["out"], arg["map"], tide])
	print("== %s %s: %d spots reached, %d he can't get back from" % [arg["map"], tide, reached.count(1), trapped.size()])
	var seen: Array[Vector3] = []
	for t in trapped:
		if not seen.any(func(s: Vector3) -> bool: return s.distance_to(t) < 12.0):
			seen.append(t)
			var n := trapped.filter(func(s: Vector3) -> bool: return s.distance_to(t) < 12.0).size()
			print("   trap near (%.0f, %.0f) h %.1f: %d spots" % [t.x, t.z, t.y, n])
	for m in missed:
		print("   can't get onto: " + m)
	var at: PackedFloat64Array = String(arg["at"]).split_floats(",", false)
	for k in at.size() / 3:
		var p := Vector3(at[k * 3], at[k * 3 + 2], at[k * 3 + 1])
		var best := -1
		for i in nodes.size():
			if best < 0 or nodes[i].distance_to(p) < nodes[best].distance_to(p):
				best = i
		print("   at (%.0f, %.0f, h %.1f): nearest walked spot %.1f m off, %s" % [p.x, p.z, p.y, nodes[best].distance_to(p), "gets home" if home[best] else "TRAPPED"])


func _spread(starts: PackedInt32Array, edges: Array) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(nodes.size())
	var q := Array(starts)
	for s in starts:
		seen[s] = 1
	var i := 0
	while i < q.size():
		for j: int in edges[q[i]]:
			if not seen[j]:
				seen[j] = 1
				q.append(j)
		i += 1
	return seen
