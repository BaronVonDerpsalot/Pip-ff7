extends "res://scratch/divide_quest/scenes.gd"
## Tad's Day 1 played for real, a picture every so often.  --fixed-fps 60 ... res://scratch/tad_day/scenes.tscn -- --out=<dir> [flypast runway evening bed dusk garage hut shut]
## Lines are read at `read` frames each, and only once the scene lets them be.
var read := 130   # --read=<frames> a line
var every := 40   # --every=<frames> for fewer pictures and a quicker run
func flypast() -> void:
	folk._arrived = false
	put_pip(Vector2(24, 224)); _follow(1.0, true); await _wait_frames(10)   # and it starts by itself
	await _roll("fly", 999)
func runway() -> void:
	folk.heard["dv_tad_flypast"] = 1
	_have(["has_drain", "has_flood", "owned_up", "drained"])
	put_pip(DivideQuest.MUD_SPOT + Vector2(-6, 0)); _follow(1.0, true); await _wait_frames(10)
	await _roll("mud", 999)
	for i in 6:
		await _wait_frames(40); await _shot("mud_z%d" % i)
func _night() -> void:
	folk.heard["dv_tad_flypast"] = 1; folk.heard["dv_tad_measure"] = 1; folk.heard["dv_tad"] = 1
	quest.done = true; ground.freed = true; _set_gate(1.0); folk.bridge_moved(); set_tide("mid", true); quest._show()
	quest.tad._evening_falls(0.0)
func dusk() -> void:
	_night()
	for a: Array in [[Vector2(88, 203), -PI * 0.5], [Vector2(108, 206), -PI * 0.5], [Vector2(24, 226), -PI * 0.5], [Vector2(60, 200), PI]]:
		put_pip(a[0]); _yaw = a[1]; _follow(1.0, true); await _wait_frames(20); await _shot("dusk_%d" % int(a[0].x))
func evening() -> void:
	_night()
	put_pip(Vector2(112, 206)); _yaw = -PI * 0.5; _follow(1.0, true); await _wait_frames(10)
	folk.talk(folk.who("archduke"))
	await _roll("eve", 999)
	for i in 3:
		await _wait_frames(60); await _shot("eve_z%d" % i)
func bed() -> void:
	_night(); await _wait_frames(5)
	folk.talking = true
	(func() -> void: await quest.tad._bed(); folk.talking = false).call()
	await _roll("bed", 1500)
	await _wait_frames(60); await _shot("bed_z")
func _day_two() -> void:   # the barge is afloat, and it is evening
	for id in ["dv_tad_flypast", "dv_tad_measure", "dv_tad", "dv_tad_bed", "dv_tad_night_1", "dv_tad_shelf"]: folk.heard[id] = 1
	quest.done = true; quest._old = true; quest.morning = true; ground.freed = true; _set_gate(1.0); folk.bridge_moved(); set_tide("mid", true); quest._show()
	GameState.towns["divide"] = {"done": true, "heard": folk.heard}   # the same one, so that it goes along
	GameState.towns["strand"] = {"done": true}
	GameState.set_flag("room_visitor_bonked"); quest.tad._comes_home(); quest.tad.dusk.turn("dusk")
func home2() -> void:
	_day_two()
	for a: Array in [[Vector2(108, 206), -PI * 0.5], [Vector2(52, 222), -PI * 0.5], [Vector2(37, 224), -PI * 0.5], [Vector2(24, 226), 0.0]]:
		put_pip(a[0]); _yaw = a[1]; _follow(1.0, true); await _wait_frames(20); await _shot("home_%d" % int(a[0].x))
	var at: Vector3 = quest.tad.him()["pos"]
	put_pip(Vector2(at.x, at.z) + race._hut._out * 1.5); _follow(1.0, true); await _wait_frames(20); await _shot("home_near")
	print("near ", _near(), " ", guide.lines())
	folk.talk(quest.tad.him())
	await _roll("home2", 260)
func _indoors(scene: Callable, what: String) -> void:
	_day_two(); await _wait_frames(5)
	folk.talking = true
	(func() -> void: await quest.tad._indoors_with(scene); folk.talking = false).call()
	await _roll(what, 1500)
func morn1() -> void: await _indoors(TadSecondNight.first_morning, "morn1")
func morn2() -> void: await _indoors(TadSecondNight.second_morning, "morn2")
func night2() -> void: await _indoors(TadSecondNight.second_night, "night2")
func night3() -> void: await _indoors(TadSecondNight.later_night.bind("dv_tad_race_supper"), "night3")
func night() -> void:   # the last picture of the day, and the sky over the harbour
	_night()
	quest.tad._outside()
	await _wait_frames(100); await _shot("night_boat")
	quest.tad.dusk.turn("night")
	for a: Array in [["water", Vector3(88, 6, 203), Vector3(60, 12, 190)], ["up", Vector3(24, 4, 226), Vector3(40, 16, 200)]]:
		for box in get_tree().get_nodes_in_group("dialogue_box"): (box as Node).queue_free()
		var c := Camera3D.new(); add_child(c); c.fov = 55; c.look_at_from_position(a[1], a[2]); c.make_current()
		await _wait_frames(3); await _shot("night_" + String(a[0])); c.queue_free()
func gardusk() -> void:   # Tad's garage by day, and once the light has gone
	folk.heard["dv_tad"] = 1; folk.heard["dv_tad_measure"] = 1; folk.heard["dv_tad_bed"] = 1
	for f in ["tad_met", "tad_garage", "tad_measured", KartGarage.SHOWN_ROUND, KartGarage.SEAT, KartGarage.DRIFT]: GameState.set_flag(f, true)
	quest.done = true; quest.tad._comes_home(); quest.tad._had_one = true
	for l in ["day", "dusk"]:
		quest.tad.dusk.turn(l); race.open_garage(); await _wait_frames(40); await _shot("gar_" + l)
		race.building.closed.emit(); await _wait_frames(5)
func garage() -> void:
	folk.heard["dv_tad"] = 1; folk.heard["dv_tad_measure"] = 1; quest.done = true; folk.heard["dv_tad_bed"] = 1; quest.tad._comes_home()
	for f in ["tad_met", "tad_garage", "tad_measured"]: GameState.set_flag(f, true)
	for i in 3:
		quest.tad._had_one = false; race.open_garage(); await _wait_frames(30); await _shot("gar_%d_talk" % i)
		for k in 9:
			var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
			if box != null: box._shown = 9999; box._next()
			await _wait_frames(8)
		await _wait_frames(30); await _shot("gar_%d" % i)
		race.building.closed.emit(); await _wait_frames(5)
var from := 0
func _roll(what: String, most: int) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--read="): read = a.trim_prefix("--read=").to_int()
		if a.begins_with("--every="): every = a.trim_prefix("--every=").to_int()
		if a.begins_with("--from="): from = a.trim_prefix("--from=").to_int()   # no pictures before this frame
	var k := 0
	var on := 0
	var last := -1
	var which := 0
	var idle := 0
	for f in most * 20:
		await get_tree().process_frame
		if f % every == every - 1 and f >= from:
			await _shot("%s_%03d" % [what, k]); k += 1
		var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
		if box == null or not box.is_inside_tree() or box.is_queued_for_deletion():
			idle += 1
			if not folk.talking and idle > 30: return
			continue
		idle = 0
		if box.get_instance_id() != which or box.at_line() != last:
			which = box.get_instance_id(); last = box.at_line(); on = 0
		if box.visible: on += 1
		if on > read + (260 if box.text_at(last).begins_with("(Pip walks") else 0) and box.is_processing_unhandled_input():
			box._shown = 9999; box._text.visible_characters = -1
			box._next()
func hut() -> void:
	_night(); quest.tad._morning(); await _wait_frames(30); await _shot("hut_0")
	var b := folk.who("tad"); print("TAD ", b["pos"], " vis ", b["body"].visible, " pip ", pip.position, " yaw ", _yaw)
	for i in 6: _yaw = i * PI / 3.0; _follow(1.0, true); await _wait_frames(10); await _shot("hut_%d" % (i + 1))
	folk.talk(b); await _wait_frames(60); await _shot("hut_9")
func shut() -> void:
	folk.heard["dv_tad_flypast"] = 1
	put_pip(Vector2(37, 224)); _yaw = 2 * PI / 3.0 + PI; _follow(1.0, true); await _wait_frames(30); await _shot("shut_0")
	_use(); await _wait_frames(20); await _shot("shut_1")
	race.ask(); await _wait_frames(10); await _shot("shut_2"); race._close(); held = false
	folk.heard["dv_tad"] = 1; folk.heard["dv_tad_measure"] = 1; quest.drained = true; quest.tad._comes_home(); await _wait_frames(20); await _shot("shut_3")
	race.ask(); await _wait_frames(10); await _shot("shut_4")
func touch() -> void:   # the phone's buttons over the town, the race starter's list and the garage
	for t in get_tree().root.find_children("*", "TouchControls", true, false): t.visible = true
	put_pip(Vector2(37, 224)); _follow(1.0, true); await _wait_frames(20); await _shot("touch_0")
	race.ask(); await _wait_frames(10); await _shot("touch_1"); race._close(); held = false
	await garage()
