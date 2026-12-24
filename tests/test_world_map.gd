extends SmokeTest
## The map (THE-233): Wickwater's districts, gates, places and quest markers come out of the layout, the fog opens
## when Pip stands in a district and survives a save, every cross-district street has signposts, and quest markers
## follow the run (a giver's "!" first, then the step's targets, items dropped once found).


func _map() -> WorldMapData:
	return WorldMapData.from_file("res://data/districts/wickwater.json")


func test_districts_and_gates() -> void:
	var m := _map()
	check(not m.is_empty(), "the map has no squares")
	check(m.districts.size() == 6, "expected 6 districts, got %d" % m.districts.size())
	for d: Dictionary in m.districts:
		check(String(d["blurb"]) != "", "%s has no blurb in lines/map.txt" % d["name"])
		check(not (d["links"] as Array).is_empty(), "%s opens onto no other district" % d["name"])
	var exits := 0
	var signs := 0
	for g: Dictionary in m.gates:
		if g["exit"]:
			exits += 1
		else:
			signs += 1
	check(exits == 2, "expected 2 ways out of the region, got %d" % exits)
	check(signs >= 8, "expected signposts at the district gates, got %d" % signs)
	check(not m.link_for_street("S").is_empty(), "the Lantern Market's south gate street has no signs")
	check(String(m.link_for_street("S")["at_a"]) == "Organ Courtyard", "south gate should read Organ Courtyard")


func test_fog_opens_and_saves() -> void:
	GameState.reset()
	var m := _map()
	check(m.seen_count() == 0, "a new run has seen districts")
	var oc: Dictionary = m.district("OC")
	var found := m.discover_at(oc["centre"])
	check(found == "OC", "standing in the Organ Courtyard should find it, got '%s'" % found)
	check(m.discover_at(oc["centre"]) == "", "finding a district twice reports it twice")
	check(m.is_seen("OC") and not m.is_seen("CH"), "only the Organ Courtyard should be seen")
	var saved := GameState.to_dict()
	GameState.reset()
	check(not m.is_seen("OC"), "reset kept the fog open")
	GameState.from_dict(saved)
	check(m.is_seen("OC"), "the fog didn't survive a save and load")
	GameState.reset()


func test_quest_markers_follow_the_run() -> void:
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_festival")
	var m := _map()
	var gives := 0
	for mk: Dictionary in m.quest_markers():
		if mk["kind"] == "give":
			gives += 1
	check(gives >= 2, "a new run should show quest givers, got %d" % gives)
	# the tadpole quest under way points at the three tadpoles, and drops each once found
	GameState.set_flag("tadpoles_asked", true)
	var tad := 0
	for mk: Dictionary in m.quest_markers():
		if mk["quest"] == "lost_tadpoles":
			check(mk["kind"] == "item", "tadpole markers should be items")
			var pool: Dictionary = m.story_square[mk["target"]]
			var hidden: Vector2 = m.story_pos[mk["target"]]
			check(mk["pos"] == pool["c"] and hidden.distance_to(pool["c"]) > float(pool["r"]),
					"%s should be hidden outside its square, with only the square marked" % mk["target"])
			tad += 1
	check(tad == 3, "expected 3 tadpole markers, got %d" % tad)
	GameState.set_flag("tadpole_1_found", true)
	tad = 0
	for mk: Dictionary in m.quest_markers():
		if mk["quest"] == "lost_tadpoles":
			tad += 1
	check(tad == 2, "a found tadpole should leave the map, got %d" % tad)
	GameState.reset()


func test_every_quest_target_is_placed() -> void:
	var m := _map()
	var f := FileAccess.open("res://data/districts/wickwater_map.json", FileAccess.READ)
	var targets := (JSON.parse_string(f.get_as_text()) as Dictionary)["quests"] as Dictionary
	for q: String in targets:
		check(q == "ch:" or not StorySpine.chapter(q.trim_prefix("ch:")).is_empty() or not QuestLog.quest(q).is_empty(), "map file names a quest that doesn't exist: %s" % q)
		for step: String in targets[q]:
			for raw in targets[q][step]:
				var t := String(raw).trim_prefix("item:").trim_prefix("hunt:").get_slice("?", 0)
				var known := m.story_pos.has(t)
				for sq: Dictionary in m.squares:
					if sq["id"] == t:
						known = true
				check(known, "%s/%s points at %s, which isn't placed in the layout" % [q, step, t])


func test_the_trail_follows_the_streets() -> void:
	var m := _map()
	var bulratha: Vector2 = m.story_pos["her_moistness_bulratha"]
	var near := m.route(bulratha + Vector2(4, 0), bulratha)
	check(near.size() == 2, "beside her the trail should be a straight line, got %d points" % near.size())
	for id: String in m.story_pos:
		var way := m.route(Vector2(-92, 243), m.story_pos[id])
		check(way[way.size() - 1] == m.story_pos[id], "the trail to %s ends somewhere else" % id)
		var on_streets := true
		for i in range(2, way.size() - 1):
			var joined := false
			for st: Dictionary in m.streets:
				if WorldMapData._segment_dist(way[i], st["a"], st["b"]) < 2.5 and WorldMapData._segment_dist(way[i - 1], st["a"], st["b"]) < 2.5:
					joined = true
			on_streets = on_streets and joined
		check(on_streets, "the trail to %s leaves the streets" % id)
		if Vector2(-92, 243).distance_to(m.story_pos[id]) >= 20.0:   # nearer than that a straight line is right (WorldMapData.route)
			check(way.size() > 2, "the trail to %s from the way in should follow streets" % id)


func test_the_main_chain_always_points_somewhere() -> void:
	var m := _map()
	GameState.reset()
	QuestLog.refresh(true)
	check(_points(m, "ch:"), "nothing says where to go before the first chapter")
	for c: Dictionary in StorySpine.chapters():
		GameState.reset()
		StorySpine.jump(String(c["id"]))
		if (c["main"] as Array).is_empty():
			check(_points(m, "ch:" + String(c["id"])), "chapter %s has no quest and says nowhere to go" % c["id"])
		for q: String in c["main"]:
			if not QuestLog.is_active(q):
				check(_points(m, q), "%s hasn't started and nothing marks its start" % q)
				QuestLog.start(q)
			for step: Dictionary in QuestLog.quest(q)["steps"]:
				check(_points(m, q), "%s, step %s: nothing is marked" % [q, step["id"]])
				QuestLog.complete_step(q, String(step["id"]))
	GameState.reset()


func _points(m: WorldMapData, quest: String) -> bool:
	for mk: Dictionary in m.quest_markers():
		if mk["quest"] == quest:
			return true
	return false
