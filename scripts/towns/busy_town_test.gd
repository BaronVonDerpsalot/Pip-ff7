extends "res://scripts/towns/the_divide.gd"
## The Divide on its festival day, and what a full town costs (THE-350, THE-358): the real map, eight shared blocks, stalls on every square with
## most of the 450 villagers round them (the user, 28 Dec 2026: "400, maybe 500"), and grass and reeds. Debug only: F1, Fights and minigames, "The Divide, busy". Talk works as in the plain one. Nobody has lines.
##   godot --headless --path . res://scenes/grey/busy_town_test.tscn -- --check    PASS or FAIL
##   ... -- --shot=<dir>                                                           pictures (needs a display)

const MORE := "res://assets/houses/tenement_test/"
const TALLER: Array[String] = ["tenement_5x5", "tenement_3x10", "tenement_4x7", "tenement_5x3"]
const BLOCKS := 8
const FOLK := 450
const AT_A_STALL := 10       ## and one who keeps it. Everybody else strolls
const UPSTAIRS := 2          ## neighbours out on each block's walkways
const MOST := 600
const GRASS := {"Grass: thick": 7.0, "Grass: thin": 3.0, "Grass: none": 0.0}

var crowd: TownCrowd
var fair: FestivalStalls
var panel: StressPanel
var _grass_button: Button
var _round_stalls := 0


func _ready() -> void:
	super()
	ground.freed = true
	_after_tide()
	crowd = TownCrowd.new(ground)
	add_child(crowd)
	crowd.add_upstairs(_houses.climbs, UPSTAIRS)
	for s in fair.stalls:
		crowd.gather(s["at"], s["out"], AT_A_STALL)
	_round_stalls = crowd._due.size()
	crowd.add(FOLK - crowd._due.size())


func _housed() -> void:
	super()
	fair = FestivalStalls.new(ground, dressing)   # before anything solid is made of the plots
	add_child(fair)


func _peopled() -> bool:
	return false


func _house_rules() -> Dictionary:
	return super().merged({"folder": MORE, "models": TALLER, "blocks": BLOCKS, "apart": 20.0}, true)


func _build_words() -> void:
	super()
	_said.position = Vector2(260, 560)
	panel = StressPanel.new()
	panel.tally = func() -> String: return "%d villagers, %d thousand tufts of grass grown" % [crowd.folk.size(), roundi(grass.tufts() / 1000.0)] if grass != null else ""
	panel.unseen = func() -> int: return grass.in_view(cam) if grass != null else 0
	add_child(panel)
	panel.button("20 more villagers here", more_folk)
	_grass_button = panel.button("Grass: thick", next_grass)
	panel.button("Find the limit", find_limit)
	panel.button("Go to the tenement test", func() -> void: get_tree().change_scene_to_file("res://scenes/grey/tenement_test.tscn"))


func more_folk(n := 20) -> bool:
	if crowd.folk.size() + n > MOST:
		say("That's everybody.")
		return false
	crowd.add(n, Vector2(pip.position.x, pip.position.z))
	return true


func next_grass() -> void:
	var names := GRASS.keys()
	_grass_button.text = names[(names.find(_grass_button.text) + 1) % names.size()]
	grass.set_density(GRASS[_grass_button.text])


func _process(delta: float) -> void:
	super(delta)
	if crowd == null:
		return
	crowd.tick(delta, cam, pip.position)


## Pip stands where he is and looks where he looks, and more and more people come.
func find_limit() -> void:
	if _auto:
		return
	_auto = true
	say("More and more people are coming...")
	_said_t = 60.0
	var found: String = await panel.find_limit(func() -> bool: return more_folk(), func() -> String: return "%d villagers" % crowd.folk.size(), 1.5)
	_auto = false
	if found != "":
		say(found)
		_said_t = 600.0


# --- Checking it --------------------------------------------------------------------------------------------------------------

func _check(_only := "") -> void:
	await _settle()
	var kinds := {}
	for c in _houses.climbs:
		kinds[c["model"]] = true
	_ok(_houses.climbs.size() >= 6, "%d shared blocks found room: %s" % [_houses.climbs.size(), ", ".join(kinds.keys())])
	_check_climbs()
	crowd.hurry()
	_ok(crowd.folk.size() == FOLK, "%d of %d villagers are out" % [crowd.folk.size(), FOLK])
	_ok(fair.stalls.size() >= 16 and _round_stalls >= 220, "%d of them are round %d stalls" % [_round_stalls, fair.stalls.size()])
	var shut := 0
	for s in fair.stalls:
		shut += 1 if dressing.off_lap(s["at"]) < TownDressing.ROAD or dressing.houses._off_paths(s["at"]) < 2.0 else 0
	_ok(shut == 0, "no stall stands in a street or on the lap (%d do)" % shut)
	more_folk()
	crowd.hurry()
	_ok(crowd.folk.size() == FOLK + 20, "and 20 more come when asked")
	var t0 := Time.get_ticks_usec()
	for i in 1800:
		crowd.tick(1.0 / 60.0, cam, pip.position)
	print("the crowd costs %.2f ms a frame" % ((Time.get_ticks_usec() - t0) / 1800000.0))
	var lost := 0
	var walked := 0
	for f in crowd.folk:
		var at: Vector3 = (f["body"] as Node3D).position
		var p := Vector2(at.x, at.z)
		walked += 1 if float(f["pace"]) > 0.0 else 0
		if at.y < TownGround.LAND + 4.0 and _houses.climbs.all(func(c: Dictionary) -> bool: return (c["trail"] as PackedVector3Array)[0].distance_to(at) > 26.0):
			lost += 1 if ground.house_at(p) >= 0 or absf(at.y - ground.stand(p, -INF)) > 0.35 else 0
	_ok(lost == 0 and walked > 20, "after half a minute nobody is in a wall or off the ground: %d (%d of them walk)" % [lost, walked])
	var here := Vector2(pip.position.x, pip.position.z)
	grass.remember = true
	grass.set_density(3.0)
	t0 = Time.get_ticks_usec()
	grass.tick(here, 20000000)
	print("the grass round Pip takes %.0f ms in all" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var wrong := 0
	for g in grass.roots:
		var p := Vector2(g.x, g.z)
		wrong += 1 if ground.house_at(p) >= 0 or ground.space_at(p) >= 0 or ground.stand(p, -INF) > g.y + 0.02 else 0
	_ok(grass.grown(here) and grass.tufts() > 1000 and wrong == 0, "%d tufts, none on a path, in a square or through a floor (%d)" % [grass.tufts(), wrong])
	next_grass()
	next_grass()
	_ok(grass.tufts() == 0, "the grass can be taken away")
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	crowd.hurry()
	var views := [["arrive", _first_step(), INF], ["landing", Vector2(66, 204), 0.6], ["landing2", Vector2(50, 184), -1.8], ["drain_head", Vector2(88, 45), 0.2], ["street", Vector2(37, 125), 0.25], ["quay", Vector2(156, 176), 0.6], ["bluff", Vector2(120, 78), -0.4]]
	for v: Array in views:
		put_pip(v[1])
		if v[2] != INF:
			_yaw = v[2]
			pip.look.rotation.y = _yaw + PI
		grass.tick(v[1], 20000000)
		await _settle()
		_follow(1.0, true)
		if not await panel.wait(1.0):
			return
		print("VIEW %s: %s" % [v[0], panel.report().replace("\n", " | ")])
		await _snap(dir, v[0])
	get_tree().quit()
