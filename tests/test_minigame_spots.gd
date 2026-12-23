extends SmokeTest
## The minigame spot list (data/minigames/spots.json, THE-192) is sound: every minigame's scene exists, every
## minigame in scenes/minigames and scenes/rhythm that's meant to be played has a spot, every spot's screen and
## creature exist, ids are unique, and each creature stands inside its screen's walk area, clear of the exits.


## Not games, and the choir prototype nobody hosts any more (THE-322).
const PARKED: Array[String] = ["rhythm_menu.tscn", "calibrate.tscn", "frog_choir.tscn"]


func test_minigames_have_scenes() -> void:
	check(not MinigameSpots.minigames().is_empty(), "no minigames listed in spots.json")
	for id: String in MinigameSpots.minigames():
		var scene: String = MinigameSpots.minigames()[id].get("scene", "")
		check(ResourceLoader.exists(scene), "minigame %s: no scene %s" % [id, scene])


func test_every_minigame_has_a_spot() -> void:
	var used := {}
	for spot: Dictionary in MinigameSpots.spots():
		used[spot.get("minigame", "")] = true
	for id: String in MinigameSpots.minigames():
		check(used.has(id), "minigame %s has no spot on any screen" % id)
	# Nothing new dropped into scenes/minigames without being listed (calibrate is a setting, not a game).
	var listed := {}
	for id: String in MinigameSpots.minigames():
		listed[MinigameSpots.minigames()[id].get("scene", "")] = true
	for dir in ["res://scenes/minigames/", "res://scenes/rhythm/"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".tscn") and file not in PARKED:
				check(listed.has(dir + file), "%s isn't in data/minigames/spots.json" % (dir + file))


func test_spots_are_placed_sensibly() -> void:
	var ids := {}
	for spot: Dictionary in MinigameSpots.spots():
		var id: String = spot.get("id", "")
		check(id != "" and not ids.has(id), "spot id %s is empty or repeated" % id)
		ids[id] = true
		check(MinigameSpots.minigames().has(spot.get("minigame", "")), "spot %s: unknown minigame" % id)
		var path := MinigameSpots.screen_path(spot.get("screen", ""))
		check(ResourceLoader.exists(path), "spot %s: no screen %s" % [id, path])
		check(ResourceLoader.exists("res://assets/creatures/%s/%s_live.glb" % [spot.get("creature", ""), spot.get("creature", "")]),
				"spot %s: no kit creature %s" % [id, spot.get("creature", "")])
		if spot.get("skin", "") != "":
			check(ResourceLoader.exists("res://assets/creatures/%s/skins/%s" % [spot["creature"], spot["skin"]]), "spot %s: no skin" % id)
		if not ResourceLoader.exists(path):
			continue
		var screen := (load(path) as PackedScene).instantiate() as Screen
		var at := Vector2(spot["at"][0], spot["at"][1])
		check(Geometry2D.is_point_in_polygon(at, screen.get_node("WalkArea").polygon), "spot %s stands outside %s's walk area" % [id, spot["screen"]])
		for exit_node in screen.get_node("Exits").get_children():
			if exit_node is Polygon2D:
				check(not Geometry2D.is_point_in_polygon(at, exit_node.polygon), "spot %s stands in an exit of %s" % [id, spot["screen"]])
		screen.free()


## A host says what the game is before it starts: `talk` the first time, `again` after that. Everyone who speaks there
## has a face and, but for Pip, a voice.
func test_hosts_introduce_their_games() -> void:
	for spot: Dictionary in MinigameSpots.spots():
		var id: String = spot["id"]
		for key: String in ["talk", "again", "won_talk", "again_won", "closed"]:
			var spec := String(spot.get(key, ""))
			if spec == "" and (key in ["again_won", "closed"] or key == "won_talk" and spot.has("sets")):
				continue
			check(spec.contains(" res://"), "spot %s: no `%s`" % [id, key])
			if not spec.contains(" res://"):
				continue
			var lines := DialogueBox.load_conversation(spec.get_slice(" ", 0), spec.get_slice(" ", 1))
			check(not lines.is_empty(), "spot %s: no conversation %s" % [id, spec])
			for line: Dictionary in lines:
				var who := String(line["speaker"])
				if who != "":
					check(DialogueBox.portrait_for(who) != null, "%s: %s has no portrait" % [spec, who])
					check(who == "Pip" or Babble.has_voice(who), "%s: %s has no voice" % [spec, who])


## Every game says when it is won, and winning it is worth a word and some pebbles, once.
func test_a_first_win_is_noticed() -> void:
	for id: String in MinigameSpots.minigames():
		check(String(MinigameSpots.minigames()[id].get("done", "")) != "", "minigame %s has no `done` flag" % id)
	GameState.reset()
	Inventory.ensure_started()
	var had := GameState.pebbles
	for spot: Dictionary in MinigameSpots.spots():
		if spot.has("sets"):
			continue
		var id: String = spot["id"]
		check(MinigameSpots.thanks_due(spot) == "", "%s thanks him before he has won" % id)
		check(MinigameSpots.intro(spot) == spot["talk"], "%s starts with `talk`" % id)
		GameState.set_flag(MinigameSpots.TALKED + id)
		check(MinigameSpots.intro(spot) == spot["again"], "%s goes on to `again`" % id)
		GameState.set_flag(MinigameSpots.minigames()[spot["minigame"]]["done"])
		check(MinigameSpots.thanks_due(spot) == spot["won_talk"], "%s has something to say about a win" % id)
		MinigameSpots.thanked(spot)
		MinigameSpots.thanked(spot)
		had += MinigameSpots.WIN_PEBBLES
		check(GameState.pebbles == had, "%s pays once" % id)
		check(MinigameSpots.thanks_due(spot) == "", "%s says it once" % id)
	GameState.reset()


func test_the_band_plays_once_it_is_tuned() -> void:
	GameState.reset()
	var band: Dictionary = MinigameSpots.spots().filter(func(s: Dictionary) -> bool: return s["minigame"] == "band_awake")[0]
	check(not MinigameSpots.is_open(band) and band.has("closed"), "the band can't play yet, and somebody says so")
	GameState.set_flag("band_tuned")
	check(MinigameSpots.is_open(band), "tuned, it can")
	GameState.reset()
