extends SmokeTest
## Tidesend lies on one map (THE-439, docs/recipes/one-map.md): every district's ground meets the wild country's all round its edge, and the ways
## between them are found by the roads. If the first fails, a district's map has changed since the wild was baked: run tools/town_map/world.py.


func test_the_ground_meets() -> void:
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	for id: String in maps["districts"]:
		check(WildGround.corner(id) != Vector2.INF, "%s has no place on the one map (data/town_maps/world.json)" % id)
		if id == "wild":
			continue
		var exits: Array = []
		for j: Dictionary in maps["joins"]:
			for end: Array in [j["a"], j["b"]]:
				if end[0] == id:
					exits.append({"exit": end[1]})
		var alone := TownGround.read(id)
		var joined := TownGround.read(id, exits, WildGround.corner(id))
		var steep := 0.0
		for j in joined.joins:   # a road leaves its map level with itself
			var at: Vector2 = j["at"]
			var out: Vector2 = j["out"]
			for k in TownGround.MARGIN:
				steep = maxf(steep, absf(joined.stand(at + out * (k + 1.0)) - joined.stand(at + out * k)))
		check(steep < TownWalker.STEP + 0.3, "%s: a road out has a step of %.2f m in it" % [id, steep])
		var worst := 0.0
		var m := TownGround.MARGIN
		for x in range(-m, int(joined.size.x) + m + 1, 4):
			for y: float in [-m, joined.size.y + m]:
				worst = maxf(worst, absf(joined.height(Vector2(x, y)) - WildGround.world_height(joined.lies_at + Vector2(x, y))))
		check(worst < 0.05, "%s: its ground is %.2f m off the wild's at the edge" % [id, worst])
		check(is_equal_approx(alone.height(alone.size * 0.5), joined.height(joined.size * 0.5)), "%s: the map itself changed" % id)


func test_the_way_by_road() -> void:
	check(WildRoads.exits_towards("divide", "quay")[0] == "xQuay", "the Quay road isn't the way from The Divide to the Quay")
	check(not WildRoads.exits_towards("divide", "sluice", TownGround.LEVELS["high"]).has("xSluice"), "the drain is a way with the tide in")
	check(WildRoads.exits_towards("divide", "sluice", TownGround.LEVELS["low"])[0] == "xSluice", "the drain is no way with the tide out")
	check(WildRoads.order_from("divide").size() == 9, "somewhere can't be reached by road")
	var way := WildRoads.trail(Vector2(300, -150), "quay", 0.0)
	check(way.size() > 10 and Rect2(WildGround.corner("quay"), Vector2(320, 280)).grow(4.0).has_point(way[-1]), "no trail over the wild to the Quay")
