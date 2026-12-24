extends "res://scripts/wickwater_3d.gd"
## Goes to every door that opens as a player would: can he walk there from the middle of the square, does Talk give him the
## door, is anybody or anything standing in the building, does he come out where he went in, with the town as it was.
## godot --path . res://scratch/doors/walk_in.tscn -- [--out=<dir>] [--only=Sweet]

var _wrong := 0


func _ready() -> void:
	SaveGame.autosave_enabled = false
	super._ready()
	_go_round.call_deferred()


func _go_round() -> void:
	var out := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	for i in 10:
		await get_tree().process_frame
	for id: String in squares:
		for it: Dictionary in squares[id].get("place", []):
			var door := String(it.get("text", ""))
			if it.get("t") == "door" and RoomHost.opens(door) and (only == "" or door.contains(only)):
				await _one(out, id, it, door)
	print("DOORS %s (%d wrong)" % ["PASS" if _wrong == 0 else "FAIL", _wrong])
	get_tree().quit(_wrong)


func _ok(right: bool, what: String) -> void:
	print("  %s  %s" % ["PASS" if right else "FAIL", what])
	_wrong += 0 if right else 1


func _one(out: String, id: String, it: Dictionary, door: String) -> void:
	var c: Vector2 = squares[id]["c"]
	var at := c + Vector2(float(it["at"][0]), float(it["at"][1]))
	var yaw := float(it.get("yaw", 0.0))
	var front := Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
	print("== %s, %s" % [door, id])
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	_update_stream(true)
	if not await _wait_ready([id], 100.0):
		_ok(false, "the square is built in time")
		return
	for k in 30:
		await get_tree().process_frame
	_ok(_free(at), "he can stand on the ring")
	var near := _on_foot(c, at)
	_ok(near < 1.0, "he can walk there from the middle of the square (nearest %.1f m)" % near)
	# the building's own box, and what else is in it
	var wide := float(DoorBuildings.of(door)["wide"])
	var mid := DoorBuildings.middle(DoorBuildings.of(door), at, yaw, wide)
	var box := {}
	for b: Dictionary in _active_blockers:
		if b.has("house") and (b["c"] as Vector2).distance_to(mid) < 1.5:
			box = b
	_ok(not box.is_empty(), "the building keeps him out")
	for n: Dictionary in _active_npcs:
		var p := Vector2(n["pos"].x, n["pos"].z)
		if _inside(box, p):
			_ok(false, "nobody stands in it (%s at %s)" % [n.get("story", n.get("bark", "?")), p - at])
		elif p.distance_to(at) < 1.4:
			print("    close by: %s %.1f m" % [n.get("story", n.get("bark", "?")), p.distance_to(at)])
	for b: Dictionary in _active_blockers:
		if not is_same(b, box) and _inside(box, b["c"], -0.4):
			_ok(false, "nothing else stands in it (%s at %s)" % [_say(b), (b["c"] as Vector2) - mid])
		if b.has("house") and not is_same(b, box) and (b["c"] as Vector2).distance_to(mid) < (float(b["house"]) + wide) * 0.42:
			print("    leans on the next house: %s, %.1f m off" % [String(b.get("model", "?")).get_file(), (b["c"] as Vector2).distance_to(mid)])
	# where he'd press Talk
	for d: float in [0.0, 1.0, 2.0, 3.0]:
		var p := at + front * d
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		var gets := "the door"
		var who := _story_npc_near()
		if who != "":
			gets = who
		elif _way_near().is_empty():
			gets = "a game (%s)" % _spot_near().get("title", "none")
		elif _way_near()["text"] != door:
			gets = _way_near()["text"]
		_ok(gets == "the door" or d > 1.5, "Talk at %.0f m gives him %s" % [d, gets])
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_pip.rotation.y = deg_to_rad(yaw) + PI
	_cam_yaw = deg_to_rad(yaw)
	for k in 40:
		await get_tree().process_frame
	_update_hud()
	print("    prompt: ", _hint_label.text)
	var file := door.get_slice(" ", 0).to_lower().replace("'", "")
	await _snap(out, file + "_1")
	var was := _pip.position
	var layers := find_children("*", "CanvasLayer", true, false).filter(func(l: CanvasLayer) -> bool: return l.visible).size()
	Input.action_press("talk")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("talk")
	_ok(place_game == null and not _starting, "Talk starts no game")
	for k in 400:
		await get_tree().process_frame
		if _interior_open:
			break
	_ok(_interior_open and _room != null, "the room opens")
	if _room == null:
		return
	var let := farts_let
	var stat := PlayStats.count(PlayStats.FARTS)
	await get_tree().create_timer(1.0).timeout
	await _talk_on()
	_room.room.let_fart()
	await get_tree().create_timer(0.5).timeout
	_ok(farts_let == let + 1 and PlayStats.count(PlayStats.FARTS) == stat + 1, "a fart indoors counts once (%d, %d)" % [farts_let - let, PlayStats.count(PlayStats.FARTS) - stat])
	await get_tree().create_timer(1.5).timeout
	await _talk_on()
	await _snap(out, file + "_2")
	await _pause(out, file, was)
	_room.room.leave()
	for k in 400:
		await get_tree().process_frame
		if not _interior_open and not _int_busy:
			break
	_ok(_room == null and can_process() and not get_viewport().disable_3d, "and he is back out")
	_ok(_pip.position.distance_to(was) < 0.3, "where he went in (%.1f m off)" % _pip.position.distance_to(was))
	var now := find_children("*", "CanvasLayer", true, false).filter(func(l: CanvasLayer) -> bool: return l.visible).size()
	_ok(now == layers, "with everything on the screen that was (%d, %d)" % [layers, now])
	_ok(get_viewport().get_camera_3d() == _cam, "and the town's camera")
	await _snap(out, file + "_3")


## The pause menu, indoors: it opens over the room, the room waits, the save is on the doorstep, and it all carries on.
func _pause(out: String, file: String, step: Vector3) -> void:
	var room := _room.room
	_ok(save_spot().get("position", Vector3.INF).distance_to(step) < 0.3, "a save made indoors is on the doorstep")
	_ok(not QuestKeys.free_to_walk(get_tree()), "and no quest talk starts in there")
	await _press_key(&"menu")
	var at := room.clock
	for k in 20:
		await get_tree().process_frame
	_ok(PauseMenu.is_open and get_tree().paused and is_equal_approx(room.clock, at), "the pause menu opens and the room waits")
	await _snap(out, file + "_menu")
	await _press_key(&"menu")
	for k in 20:
		await get_tree().process_frame
	_ok(not PauseMenu.is_open and not get_tree().paused and room.clock > at and room_in() == room, "and it closes and the room carries on")
	room.captive = true
	await _press_key(&"cancel")
	_ok(not PauseMenu.is_open, "Esc is left to the room when it has his controls")
	room.captive = false


func _press_key(action: StringName) -> void:
	for down: bool in [true, false]:
		var e: InputEvent = InputMap.action_get_events(action)[0].duplicate()
		e.set("pressed", down)
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _talk_on() -> void:
	for i in 40:
		var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
		if box == null:
			return
		var e := InputEventAction.new()
		e.action = &"talk"
		e.pressed = true
		box._unhandled_input(e)
		await get_tree().create_timer(0.12).timeout


## How near he gets to `to` on foot, in 40 cm steps.
func _on_foot(from: Vector2, to: Vector2) -> float:
	var least := INF
	var seen := {}
	var todo: Array[Vector2i] = []
	for x in range(-12, 13):   # something may stand in the very middle
		for y in range(-12, 13):
			if todo.is_empty() and _free(from + Vector2(x, y) * 0.4):
				todo.append(Vector2i(x, y))
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		var p := from + Vector2(q) * 0.4
		if seen.has(q) or p.distance_to(from) > 34.0 or not _free(p):
			continue
		seen[q] = true
		least = minf(least, p.distance_to(to))
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append(q + d)
	return least


func _inside(box: Dictionary, p: Vector2, grow := 0.0) -> bool:
	if box.is_empty():
		return false
	var local := (p - (box["c"] as Vector2)).rotated(deg_to_rad(float(box["yaw"])))
	return absf(local.x) < float(box["hx"]) + grow and absf(local.y) < float(box["hz"]) + grow


func _say(b: Dictionary) -> String:
	return str(b).left(150)


func _snap(out: String, called: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(800, 450)
	img.save_jpg("%s/%s.jpg" % [out, called], 0.85)
