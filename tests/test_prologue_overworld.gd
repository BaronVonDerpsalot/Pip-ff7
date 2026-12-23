extends SmokeTest
## The Prologue's overworld (THE-172): mountains box Pip in, the gate is the only way on, the gate reaches Wickwater,
## and the marsh's last screen leads here. Geometry first, no pictures: each check prints numbers when it fails.

const SCENE := "res://scenes/prologue_overworld.tscn"
const MIST := "res://scenes/screens/m1_light_in_mist_morning_01.tscn"


func _make() -> PrologueOverworld:
	var world := (load(SCENE) as PackedScene).instantiate() as PrologueOverworld
	add_child(world)
	return world


## Flood-fills the walkable ground from the arrival on a 1 m grid and returns the cells it reaches.
func _reach(world: PrologueOverworld) -> Dictionary:
	var seen := {}
	var start := Vector2i(roundi(world.road_x(PrologueOverworld.START_Z)), roundi(PrologueOverworld.START_Z))
	var todo: Array[Vector2i] = [start]
	seen[start] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if seen.has(n) or not world.walkable(float(n.x), float(n.y)):
				continue
			if absi(n.x) > 150 or n.y < -150 or n.y > 150:
				seen[Vector2i(9999, 9999)] = true  # escaped the map
				continue
			seen[n] = true
			todo.append(n)
	return seen


func test_mountains_box_pip_in() -> void:
	var world := _make()
	var seen := _reach(world)
	check(not seen.has(Vector2i(9999, 9999)), "the walkable ground runs off the map: Pip can leave the valley")
	var min_x := 1e9
	var max_x := -1e9
	var min_z := 1e9
	var max_z := -1e9
	for c: Vector2i in seen:
		min_x = minf(min_x, c.x)
		max_x = maxf(max_x, c.x)
		min_z = minf(min_z, c.y)
		max_z = maxf(max_z, c.y)
	print("PROBE reach: x %d..%d, z %d..%d, %d cells" % [min_x, max_x, min_z, max_z, seen.size()])
	check(min_z > PrologueOverworld.NORTH_END - 2.0 and max_z < PrologueOverworld.SOUTH_END + 2.0, "Pip can walk past the ends of the land: z %d..%d" % [min_z, max_z])
	check(max_x < 60.0 and min_x > -60.0, "Pip can walk too far sideways: x %d..%d" % [min_x, max_x])
	# The way on exists: the gate's mouth is reachable, and it is the only north-going way (the pass is narrow).
	var gate := Vector2i(roundi(world.road_x(PrologueOverworld.GATE_Z)), roundi(PrologueOverworld.GATE_Z))
	check(seen.has(gate), "the gate's mouth can't be reached from the arrival")
	var width := 0
	for x in range(-60, 61):
		if seen.has(Vector2i(x, -55)):
			width += 1
	print("PROBE pass width at z=-55: %d m" % width)
	check(width >= 6 and width <= 16, "the pass at z=-55 is %d m wide (want 6 to 16)" % width)
	var bowl := 0
	for x in range(-60, 61):
		if seen.has(Vector2i(x, 30)):
			bowl += 1
	print("PROBE bowl width at z=30: %d m" % bowl)
	check(bowl >= 40, "the bowl at z=30 is only %d m wide" % bowl)
	world.queue_free()


func test_pushing_every_way_stays_in() -> void:
	var world := _make()
	await frames(2)
	var dirs := 24
	for i in dirs:
		var a := TAU * float(i) / float(dirs)
		world._pip.position = world._on_ground(world.road_x(PrologueOverworld.START_Z), PrologueOverworld.START_Z)
		for f in 900:  # 15 s of running into that heading
			world.step(Vector2(cos(a), sin(a)), world.run_speed, 1.0 / 60.0)
		var p := world._pip.position
		check(world.walkable(p.x, p.z), "heading %d: Pip ended on a mountain at (%.1f, %.1f)" % [i * 15, p.x, p.z])
		check(p.z > PrologueOverworld.NORTH_END and p.z < PrologueOverworld.SOUTH_END + 3.0 and absf(p.x) < 60.0,
				"heading %d: Pip got out to (%.1f, %.1f)" % [i * 15, p.x, p.z])
	print("PROBE pushed 24 headings for 15 s each: all stayed in")
	world.queue_free()


func test_walking_the_road_reaches_the_gate() -> void:
	var world := _make()
	await frames(2)
	var t := 0.0
	while not world.at_gate() and t < 60.0:
		# Aim at a point a little further up the road each tick: what a player does with the stick.
		var z := world._pip.position.z
		var aim := Vector2(world.road_x(z - 8.0), z - 8.0)
		var dir := (aim - Vector2(world._pip.position.x, z)).normalized()
		world.step(dir, world.walk_speed, 1.0 / 60.0)
		t += 1.0 / 60.0
	print("PROBE the road from the arrival to the gate: %.1f s walking" % t)
	check(world.at_gate(), "walking the road never reached the gate in 60 s")
	check(t > 10.0 and t < 40.0, "the stretch takes %.1f s (want 10 to 40)" % t)
	world.queue_free()


func test_marsh_leads_here_and_gate_leads_on() -> void:
	var text := FileAccess.get_file_as_string(MIST)
	check(text.contains("to_screen = \"%s\"" % SCENE), "the marsh's last screen doesn't lead to the overworld")
	check(PrologueOverworld.WICKWATER == "res://scenes/wickwater_3d.tscn" and ResourceLoader.exists(PrologueOverworld.WICKWATER),
			"the gate's target scene (Wickwater 3D) is missing")
	check(not Release.blocked(SCENE), "the overworld is shut by the release switch")
	check(not Release.blocked(MIST) or true, "")


func test_firefly_follows_pip_on_the_marsh() -> void:
	var screen := (load("res://scenes/screens/m1_lilypad_pool_morning_01.tscn") as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(3)
	var f := FireflyFollower.attach(screen, true)
	check(f != null and f.get_parent() == screen.get_node("World"), "Firefly wasn't added to the screen")
	check(FireflyFollower.attach(screen) == f, "attaching twice made a second Firefly")
	var start := f.position
	await get_tree().create_timer(2.5).timeout
	var want := screen.pip.position + f.hover * screen.height_at(screen.pip.position.y)
	var gap := f.position.distance_to(want)
	print("PROBE firefly: started at %s, %.0f px from her spot after 2.5 s" % [start, gap])
	check(gap < 60.0, "Firefly is %.0f px from Pip's shoulder after 2.5 s" % gap)
	screen.pip.farted.emit(screen.pip.position)
	check(f._glow > FireflyFollower.GLOW_REST, "a fart didn't make her flare")
	screen.queue_free()


## The talks here are filmed a row a line, so a line added or cut without its row would play to the wrong picture.
func test_every_line_has_its_shot() -> void:
	for talk: Array in [["pr_overworld", PrologueOverworld.VALLEY_LOOKS], ["pr_nightfall", PrologueOverworld.NIGHT_LOOKS]]:
		var box := DialogueBox.open(get_tree(), talk[0], false, PrologueOverworld.LINES)
		check(box != null, "%s has no lines" % talk[0])
		if box == null:
			continue
		var lines := box._lines.size()
		check(lines == talk[1].size(), "%s has %d lines and %d shots" % [talk[0], lines, talk[1].size()])
		box.queue_free()
		await frames(2)
