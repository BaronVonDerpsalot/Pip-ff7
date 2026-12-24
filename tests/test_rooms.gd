extends SmokeTest
## The walk-in rooms behind doors (RoomHost, docs/recipes/rooms.md): every door in the list exists in the town, every
## conversation a room asks for is written, and going in and out leaves the town as it was.


class FakeTown:
	extends Node3D
	var farts_let := 3


func _exit_tree() -> void:
	GameState.reset()


func test_every_room_has_a_door_in_the_town() -> void:
	var layout := FileAccess.get_file_as_string("res://data/districts/wickwater.json")
	for door: String in RoomHost.ROOMS:
		check(layout.contains("\"" + door + "\""), "no door in Wickwater says '%s'" % door)
		check(load(RoomHost.ROOMS[door]) is GDScript, "%s has no script" % door)
	check(not RoomHost.opens("A door nobody built"), "a door with no room behind it opens")


func test_every_conversation_is_written() -> void:
	var asks := RegEx.create_from_string("\"((?:visitor|boiler|tent|moth|sweets|store|heap|box|minutes|count|lantern|door|cabin)_[a-z_]*[a-z])\"")
	for path: String in RoomHost.ROOMS.values():
		for m in asks.search_all(FileAccess.get_file_as_string(path)):
			check(not DialogueBox.load_conversation(m.get_string(1), Room3D.LINES).is_empty(), "%s asks for '%s'" % [path.get_file(), m.get_string(1)])
	for n in 4:
		check(not DialogueBox.load_conversation("moth_end_%d" % n, Room3D.LINES).is_empty(), "moth_end_%d isn't written" % n)
	for n in [1, 2, 3]:
		check(not DialogueBox.load_conversation("boiler_%d" % n, Room3D.LINES).is_empty(), "boiler_%d isn't written" % n)


func test_every_lost_thing_has_a_room_and_its_words() -> void:
	var rooms := RoomHost.ROOMS.values().map(func(path: String) -> String: return path.get_file().get_basename())
	for id: String in LostThings.THINGS:
		var room: String = LostThings.THINGS[id]["room"]
		check(room in rooms, "the lost %s is in a room no door opens (%s)" % [id, room])
		check(FileAccess.get_file_as_string("res://scripts/rooms/%s.gd" % room).contains("hide_lost("), "%s never hides its %s" % [room, id])
		for says: String in ["lost_", "store_in_", "store_hint_"]:
			check(not DialogueBox.load_conversation(says + id, Room3D.LINES).is_empty(), says + id + " isn't written")
		var thing := LostThings.make(id)
		check(thing.get_child_count() > 0, "the lost %s can't be seen" % id)
		thing.free()


func test_the_moth_only_says_what_happened() -> void:
	GameState.reset()
	var nook := load("res://scripts/rooms/moth_nook.gd") as GDScript
	check((nook.fortunes() as Array).filter(func(f: Array) -> bool: return f[0] != "moth_pebbles").is_empty(), "she sees things in an empty save")
	GameState.set_flag(PlayStats.FARTS, 12)
	check((nook.fortunes() as Array).any(func(f: Array) -> bool: return f == ["moth_farts", 12]), "she misses twelve farts")


func test_a_crooked_tower_leans() -> void:
	var shop := load("res://scripts/rooms/sweet_shop.gd") as GDScript
	check(is_equal_approx(shop.lean([0.1, 0.3] as Array[float]), 0.2), "the lean isn't the middle of the scoops")


func test_in_and_out_again() -> void:
	var town := FakeTown.new()
	add_child(town)
	var hud := CanvasLayer.new()
	town.add_child(hud)
	var host := RoomHost.new()
	town.add_child(host)
	host.open(town, "Sweet shop door")
	await frames(3)
	check(town.process_mode == Node.PROCESS_MODE_DISABLED and not hud.visible and get_viewport().disable_3d, "the town stays on behind the room")
	check(host.room.can_process(), "the room stands still")
	check(host.room.at_ease(), "the pause menu can't open in a room where nothing is going on")
	host.room.busy = true
	check(not host.room.at_ease(), "a save could land in the middle of a talk indoors")
	host.room.busy = false
	host.room.farts += 2
	host.room.leave()
	await host.closed
	check(town.farts_let == 5, "his farts indoors aren't counted (%d)" % town.farts_let)
	check(town.process_mode != Node.PROCESS_MODE_DISABLED and hud.visible and not get_viewport().disable_3d, "the town doesn't come back")
	town.queue_free()
	await frames(2)


## A press just after he lands counts at once, and must not use up the press for the landing after it.
func test_a_late_press_on_the_bed_leaves_the_next_one() -> void:
	var room := (load("res://scripts/rooms/visitors_room.gd") as GDScript).new() as Room3D
	add_child(room)
	room.set_process(false)
	room.set_physics_process(false)
	room.clock = 10.0
	room.call("_start_bouncing")
	room.set("_landed", 9.95)
	room.call("_ask")
	check(room.get("_power") == 1, "a press just after he lands doesn't count")
	room.clock = 10.9
	room.call("_ask")
	room.clock = 11.0
	room.call("_land")
	check(room.get("_power") == 2, "the late press ate the next one (power %d)" % room.get("_power"))
	room.queue_free()
	await frames(2)
