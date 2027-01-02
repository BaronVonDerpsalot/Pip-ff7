extends SmokeTest
## The rooms behind Tidesend's windows (WindowRooms): every pane has one, whoever is stood in one turns to look and never goes while watched,
## and the kit's list of panes fits its models.


func _three_houses() -> PlankHouses:
	var none := TownGround.new()
	none._take({"id": "windows", "size": [100, 100], "shapes": [], "ways": [], "pins": [], "houses": [], "start": ""})
	var kit := PlankHouses.new(none, PlankHouses.KIT, {"blocks": 0, "lamps": false, "boats": false})
	add_child(kit)
	for i in 3:
		kit.stand("two_storey", "grey", Vector3(i * 8.0, 0, 0))
	kit._hang_rooms()
	kit._windows.set_process(false)
	return kit


func test_every_pane_has_a_room() -> void:
	var kit := _three_houses()
	var rooms := kit._windows
	check(rooms.panes.size() == 24 and rooms.multimesh.instance_count == 24, "three two-storey houses have %d rooms, not 24" % rooms.panes.size())
	check(rooms.folk.size() >= 1, "nobody is in")
	for i in rooms.panes.size():
		var t := rooms._place(i)
		check(t.basis.x.length() > 0.3 and t.basis.y.length() > 0.3 and absf(t.basis.z.normalized().y) < 0.4, "pane %d is no window: %s" % [i, t])
	kit.stand("shack", "grey", Vector3(30, 0, 0))
	await frames(2)
	check(kit._windows.panes.size() == 27, "a house stood up later has no rooms")
	kit.free()


func test_somebody_looks_and_only_goes_unseen() -> void:
	var kit := _three_houses()
	var rooms := kit._windows
	var one := rooms.folk[0]
	var pane: int = one["pane"]
	var t := rooms.global_transform * rooms._place(pane)
	var eye := t.origin + t.basis.z * 4.0
	for i in 40:
		rooms.tick(0.1, eye, func(_at: Vector3) -> bool: return true)
	check(one["turn"] == 1.0, "they never turned to look")
	check(rooms._custom[pane].a > 1.0 + one["who"] + 0.9, "the glass wasn't told")
	for i in 2000:
		rooms.tick(0.1, eye, func(_at: Vector3) -> bool: return true)
	check(one["pane"] == pane, "they went while he was watching")
	for i in 2000:
		rooms.tick(0.1, eye, func(_at: Vector3) -> bool: return false)
	check(one["pane"] != pane, "they stayed in one window for ever")
	check(rooms._custom[pane].a == 0.0, "and left somebody behind")
	kit.free()


func test_the_panes_belong_to_models_that_exist() -> void:
	for folder: String in ["tidesend", "strand", "quay"]:
		var at := "res://assets/houses/%s/" % folder
		var kit := JSON.parse_string(FileAccess.get_file_as_string(at + "kit.json")) as Dictionary
		var panes := JSON.parse_string(FileAccess.get_file_as_string(at + "panes.json")) as Dictionary
		for model: String in panes:
			check((kit["models"] as Dictionary).has(model), "%s has panes and isn't in the kit" % model)
			var tall := float(kit["models"][model]["tall"])
			for p: Array in panes[model]:
				check(float(p[0][1]) > 0.0 and float(p[0][1]) < tall, "%s has a window %s m up, of %s" % [model, p[0][1], tall])
