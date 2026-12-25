extends "res://tests/test_prologue_marsh.gd"
## The Prologue's marsh screens shown in 3D (MarshView3D, THE-241). Every story test of the painted marsh runs again
## with the switch on, then: pixels and metres agree, nobody is sealed off, Pip's step goes where the pad points at the
## overworld's pace, everybody and everything has a stand-in, and a save made in 3D opens on the painting.

const PLACES: Array[String] = [ARRIVAL, SIGN, POOL, MIST]


func _enter_tree() -> void:
	super()
	ViewPrefs.set_marsh_3d(true, false)


func _exit_tree() -> void:
	super()
	ViewPrefs._marsh = -1


func _open(path: String) -> Screen:
	var screen := (load(path) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(4)
	return screen


func test_every_place_opens_in_3d() -> void:
	GameState.reset()
	for path in PLACES:
		var t := Time.get_ticks_msec()
		var screen := await _open(path)
		var view := screen.get_node_or_null("MarshView3D") as MarshView3D
		if view == null:
			fail("%s has no 3D view" % path)
			continue
		print("        %s built in %d ms" % [path.get_file(), Time.get_ticks_msec() - t])
		check(not (screen.get_node("Background") as CanvasItem).visible, "%s: the painting still shows" % path)
		check(get_viewport().get_camera_3d() == view.camera, "%s: the 3D camera isn't the one in use" % path)
		for px: Vector2 in [Vector2(960, 1000), Vector2(300, 700), Vector2(1500, 480)]:
			check(view.land.to_px(view.land.to_world(px)).distance_to(px) < 0.5, "%s: pixels and metres disagree at %s" % [path, px])
		for person in screen.pip.get_parent().get_children():
			if person is Villager or person is Pip:
				var stand := view._people.get(person) as Node3D
				check(stand != null and not stand.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s: %s isn't there" % [path, person.name])
				var at := view.land.to_world((person as Node2D).position)
				check(view.land.ground_height(at.x, at.y) > MarshLand3D.WATER_Y, "%s: %s stands in the water" % [path, person.name])
		var wet: Array[Vector2] = []
		for x in range(0, 1920, 20):
			for y in range(300, 1080, 20):
				var px := Vector2(x, y)
				var m := view.land.to_world(px)
				if screen.is_walkable(px) and view.land.ground_height(m.x, m.y) < MarshLand3D.WATER_Y - 0.2:  # wet feet at the edge are fine
					wet.append(px)
		check(wet.is_empty(), "%s: Pip can wade in at %s of the spots tried, e.g. %s" % [path, wet.size(), wet.slice(0, 6)])
		screen.queue_free()
		await frames(2)


## From each way in Pip can reach each way out, on the opened-up ground.
func test_nobody_is_sealed_off() -> void:
	var ways: SmokeTest = (load("res://tests/test_ways_through.gd") as GDScript).new()
	add_child(ways)
	GameState.reset()
	for path in PLACES:
		var screen := await _open(path)
		for villager: Villager in get_tree().get_nodes_in_group(&"villagers"):
			if villager.guards != NodePath("") and villager.aside_at != Vector2.ZERO:
				villager.position = villager.aside_at
		await frames(1)
		for entry in screen.get_node("Entries").get_children():
			var seen: Dictionary = ways.call("_reach", screen, (entry as Node2D).position)
			for way: ScreenExit in screen.exits:
				var reached := false
				for c: Vector2i in seen:
					if Geometry2D.is_point_in_polygon(Vector2(c * 4), way.polygon):
						reached = true
						break
				check(reached, "%s: no way from %s to %s" % [path, entry.name, way.name])
		screen.queue_free()
		await frames(2)
	ways.queue_free()


func test_steps_follow_the_pad() -> void:
	GameState.reset()
	var screen := await _open(ARRIVAL)
	var view := screen.get_node("MarshView3D") as MarshView3D
	await frames(20)
	for row: Array in [["move_up", Vector2(0, -1)], ["move_right", Vector2(1, 0)], ["move_left", Vector2(-1, 0)], ["move_down", Vector2(0, 1)]]:
		screen.pip.position = Vector2(948, 640)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var from := view.land.to_world(screen.pip.position)
		Input.action_press(row[0])
		for i in 12:
			await get_tree().physics_frame
		Input.action_release(row[0])
		var went := view.land.to_world(screen.pip.position) - from
		check(went.normalized().dot(row[1]) > 0.97, "%s took Pip %s" % [row[0], went])
		check(went.length() > 0.5 and went.length() < 1.3, "%s went %.2f m in 12 steps" % [row[0], went.length()])
		await frames(3)
	screen.queue_free()
	await frames(2)


func test_a_3d_save_opens_on_the_painting() -> void:
	GameState.reset()
	var screen := await _open(ARRIVAL)
	var view := screen.get_node("MarshView3D") as MarshView3D
	var off := view.land.to_px(view.land.to_world(Vector2(935, 640)) + Vector2(1.6, 0.0))
	check(screen.is_walkable(off), "Pip can't step off the path in 3D")
	screen.queue_free()
	await frames(2)
	ViewPrefs.set_marsh_3d(false, false)
	screen = (load(ARRIVAL) as PackedScene).instantiate() as Screen
	add_child(screen)
	check(screen.get_node_or_null("MarshView3D") == null, "the switch is off and the 3D view is there")
	check(not screen.in_walk_area(off), "the spot is on the painted path too, so this shows nothing")
	screen.pip.position = off
	await frames(3)
	check(screen.is_walkable(screen.pip.position), "Pip is stuck off the painted path")
	screen.queue_free()
	await frames(2)
	ViewPrefs.set_marsh_3d(true, false)


## The review list shows the 3D marsh for its own item, and his own choice comes back after it.
func test_review_item_shows_it_for_now() -> void:
	ViewPrefs.set_marsh_3d(false, false)
	ReviewList._set_up({"marsh_3d": true})
	check(ViewPrefs.marsh_3d(), "the review item doesn't show the 3D marsh")
	ReviewList._set_up({})
	check(not ViewPrefs.marsh_3d(), "the next review item is still in 3D")
	GameState.reset()
	ViewPrefs.set_marsh_3d(true, false)


## The dustbin at the pool's dead end (THE-279): he can get to it, Firefly speaks up once, it holds one map, once.
func test_the_dead_ends_bin() -> void:
	GameState.reset()
	var ways: SmokeTest = (load("res://tests/test_ways_through.gd") as GDScript).new()
	add_child(ways)
	var pool := await _open(POOL)
	var bin := pool.get_node_or_null("World/MarshBin") as MarshBin
	check(bin != null, "no dustbin at the pool")
	if bin == null:
		return
	var seen: Dictionary = ways.call("_reach", pool, (pool.get_node("Entries").get_child(0) as Node2D).position)
	var spot := Vector2.INF
	for c: Vector2i in seen:
		pool.pip.position = Vector2(c * 4)
		if bin._distance() < MarshBin.REACH * 0.8:
			spot = Vector2(c * 4)
			break
	check(spot != Vector2.INF, "Pip can't get to the dustbin")
	ways.queue_free()
	pool.pip.position = spot
	await frames(5)
	check(not DialogueBox.is_open(get_tree()), "Firefly speaks before she has joined")
	GameState.set_flag(FireflyFollower.FLAG)
	await _mash_until(func() -> bool: return GameState.get_flag(MarshBin.SAID) and not bin._busy, 900)
	check(GameState.get_flag(MarshBin.SAID), "Firefly had nothing to say about the dead end")
	check(bin.in_reach(), "the dustbin can't be searched from beside it")
	for i in 2:
		bin.search()
		await _mash_until(func() -> bool: return not bin._busy, 900)
	check(GameState.item_count(MarshBin.ITEM) == 1, "%d maps in the bag" % GameState.item_count(MarshBin.ITEM))
	pool.queue_free()
	await frames(2)
	GameState.reset()


## The mud bubble by the pool (THE-334): he can get to it, it has something new to say each time, and it leaves him free.
func test_the_mud_bubble() -> void:
	GameState.reset()
	var ways: SmokeTest = (load("res://tests/test_ways_through.gd") as GDScript).new()
	add_child(ways)
	var pool := await _open(POOL)
	var bubble := pool.get_node_or_null("World/MarshBubble") as MarshBubble
	check(bubble != null, "no mud bubble at the pool")
	if bubble == null:
		return
	var seen: Dictionary = ways.call("_reach", pool, (pool.get_node("Entries").get_child(0) as Node2D).position)
	var spot := Vector2.INF
	for c: Vector2i in seen:
		pool.pip.position = Vector2(c * 4)
		if bubble._distance() < MarshBin.REACH * 0.8:
			spot = Vector2(c * 4)
			break
	check(spot != Vector2.INF, "Pip can't get to the mud bubble")
	ways.queue_free()
	pool.pip.position = spot
	await frames(5)
	for i in MarshBubble.TALKS + MarshBubble.AFTERS + 1:
		check(bubble.in_reach(), "the bubble can't be poked from beside it")
		bubble.search()
		check(DialogueBox.is_open(get_tree()), "poke %d of the bubble has no words" % (i + 1))
		await _mash_until(func() -> bool: return not bubble._busy, 900)
	check(not pool.pip.talking, "Pip is still talking to a bubble")
	pool.queue_free()
	await frames(2)
	GameState.reset()
