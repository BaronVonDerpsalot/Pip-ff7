extends Node
## Prints what stands where in a town, to diff before and after a change (scratch: run by hand).
##   godot --headless --path . res://scratch/strand/placed.tscn -- --town=the_divide


func _ready() -> void:
	var town_name := "the_divide"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--town="):
			town_name = a.trim_prefix("--town=")
	GameState.set_flag("firefly_joined", true)
	var town: Node3D = (load("res://scenes/grey/%s.tscn" % town_name) as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	var kit: PlankHouses = town.find_children("*", "PlankHouses", true, false)[0]
	for p in kit.placed:
		print("PLOT %s %s (%.2f, %.2f) %s %s %s" % [p["model"], p["skin"], p["c"].x, p["c"].y, p.get("wear", "-"), p.get("trim", "-"), p.get("roof", "-")])
	print("COUNT ", kit.placed.size())
	print("DOORS ", kit.doors.filter(func(d: Dictionary) -> bool: return (d["at"] as Vector3).y < TownGround.LAND + 1.0).size())
	_clashes(town.ground)
	get_tree().quit()


## Houses that run into one another, and houses with a corner or a side on a street.
func _clashes(ground: TownGround) -> void:
	var boxes: Array[Dictionary] = ground.houses.filter(func(h: Dictionary) -> bool: return float(h["w"]) > 1.5)
	var shape := func(h: Dictionary) -> PackedVector2Array:
		var out: PackedVector2Array = []
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			out.append((h["c"] as Vector2) + Vector2(k.x * float(h["w"]) * 0.5, k.y * float(h["d"]) * 0.5).rotated(h["a"]))
		return out
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var both := Geometry2D.intersect_polygons(shape.call(boxes[i]), shape.call(boxes[j]))
			if not both.is_empty():
				print("OVERLAP ", boxes[i]["c"], " ", boxes[j]["c"])
		for w: Dictionary in ground.ways:
			var h := boxes[i]
			for x in 9:
				for y in 9:
					var p := (h["c"] as Vector2) + Vector2((x / 8.0 - 0.5) * float(h["w"]), (y / 8.0 - 0.5) * float(h["d"])).rotated(h["a"])
					if ground.deck(w, p, 0.0) > -INF and not h.has("_on_" + String(w["id"])):
						h["_on_" + String(w["id"])] = true
						print("IN STREET ", w["name"], " ", w["id"], " ", h["c"], " ", h["name"])
	var fixed := {"twill_1": Vector2(146, 108.5), "twill_2": Vector2(112, 101), "twill_3": Vector2(186, 100), "swan": Vector2(189.5, 99.5), "bix_teapot": Vector2(184.5, 104.5)}
	fixed.merge(StrandQuest.LOOKING_ON)
	var benches: Array = (load("res://scripts/towns/strand.gd") as Script).get_script_constant_map()["BENCHES"]
	for i in benches.size():
		fixed["bench_%d" % i] = benches[i]
	for id: String in fixed:
		var at := ground.house_at(fixed[id], 0.7)
		if at >= 0:
			print("IN HOUSE ", id, " ", ground.houses[at]["c"])
	print("CHECKED ", boxes.size())
