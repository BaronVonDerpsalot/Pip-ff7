extends SmokeTest
## Pip and Firefly's chats about Tidesend (scripts/towns/tide_chat.gd, lines/tide_chat/): places and things that exist, none of Wickwater's, and
## the story setting them off.

const KITS: Array[String] = ["tidesend", "strand", "quay", "reach", "cypress", "sluice", "sunken", "market", "road"]


func _exit_tree() -> void:
	GameState.reset()


func test_every_chat_is_right() -> void:
	var places: Array[String] = RoadChat.DISTRICTS.duplicate()
	for file in DirAccess.get_files_at("res://data/town_maps/"):
		if file.ends_with(".json") and file not in ["joins.json", "world.json", "world_ground.json"]:
			var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/" + file))
			for s: Dictionary in map["ways"] + map["shapes"]:
				if String(s.get("name", "")) != "":
					places.append(s["name"])
	var kinds: Array[String] = ["tide_low", "tide_mid", "tide_high", "high", "still", "farted", "spree", "running", "wet", "back", "meadow", "moor", "flats", "music", "no_music", "new_song", "song_duchess", "song_archduke"]
	for d in RoadChat.DISTRICTS:
		kinds.append("by_" + d)
	for kit in KITS:
		for model: String in (JSON.parse_string(FileAccess.get_file_as_string("res://assets/houses/%s/kit.json" % kit)) as Dictionary)["models"]:
			kinds.append(TideChat.kind_of(model))
	for kind: String in WildGrowth.KINDS:
		kinds.append(TideChat.grown(kind))
	kinds.append("tower")   # the bell tower is in another folder (quay.gd)
	var seen := {}
	for c in RoadChat.chats():
		var id: String = c["id"]
		check(not seen.has(id), "two chats called " + id)
		seen[id] = true
	for c in _ours():
		var id: String = c["id"]
		var lines: Array[Dictionary] = c["lines"]
		check(lines.size() >= 2 and lines.size() <= 5, "%s has %d lines" % [id, lines.size()])
		for l in lines:
			check(RoadChat.TINT.has(l["who"]), "%s: who is '%s'?" % [id, l["who"]])
			check(String(l["text"]).length() <= 90, "%s: too long for a bubble: %s" % [id, l["text"]])
		for place: String in c["at"]:
			check(places.has(place), "%s: nowhere in Tidesend is called %s" % [id, place])
		for thing: String in c["near"]:
			check(kinds.has(thing), "%s: nothing in Tidesend is a '%s'" % [id, thing])
		for light: String in c["light"]:
			check(TownDusk.LOOKS.has(light), "%s: no light called %s" % [id, light])
		for chk: String in c["when"]:
			if chk.begins_with("flag:" + RoadChat.HEARD):
				check(seen.has(chk.trim_prefix("flag:" + RoadChat.HEARD)), "%s follows %s, which isn't there" % [id, chk])


func test_neither_town_hears_the_others() -> void:
	GameState.reset()
	for c in RoadChat.ready_now("", ["bench", "farted", "still"], "day"):
		check(c["land"] == "", "Tidesend's in Wickwater: " + c["id"])
	for c in RoadChat.ready_now("Quay Steps|divide|tidesend", ["bench", "farted", "still"], "day"):
		check(c["land"] == RoadChat.TIDESEND, "Wickwater's in Tidesend: " + c["id"])
	GameState.set_flag("ch:wk_murk")
	check(not RoadChat.ready_now("quay|tidesend", [], "day").is_empty(), "Wickwater's murk has them quiet in Tidesend")
	GameState.reset()


## The street first, then what is beside him, and what is true of the whole district can wait.
func test_where_he_is_comes_first() -> void:
	GameState.reset()
	var place := "The Causeway|reach|tidesend"
	check(RoadChat.pick(place, ["townhouse"])["id"] == "trc_causeway", "the street he is in doesn't come first")
	check(RoadChat.pick("reach|tidesend", ["townhouse"])["near"] == ["townhouse"], "the houses beside him are ignored")
	check(RoadChat.ready_now(place, [], "day").any(func(c: Dictionary) -> bool: return c["id"] == "trc_posh_walk"), "nothing about the district")
	check(RoadChat.ready_now(place, [], "day").all(func(c: Dictionary) -> bool: return c["at"] != ["cypress"]), "a chat from another district")


## A talk he has just had, or a thing he has just done, is news: it comes ahead of where he is.
func test_the_story_sets_them_off() -> void:
	GameState.reset()
	RoadChat._look_for_news()
	GameState.towns["divide"] = {"heard": {"dv_tolliver_soup": 1}}
	RoadChat._look_for_news()
	check(RoadChat._news.keys() == ["tev_soup"], "news: %s" % [RoadChat._news.keys()])
	check(RoadChat.pick("Quay Steps|divide|tidesend", ["bench"], "day", 0.5, [], "", RoadChat._news)["id"] == "tev_soup", "the news can wait")
	GameState.towns["divide"]["done"] = true
	RoadChat._look_for_news()
	check(not RoadChat._news.has("tev_soup") and RoadChat._news.has("tan_gate_bridge"), "still on about the soup: %s" % [RoadChat._news.keys()])
	GameState.towns.erase("divide")
	GameState.reset()


class Town extends Node3D:
	const WALK := 3.45
	var built := true
	var pip := Node3D.new()

class Place extends Node3D:
	var here: Town


## On a screen quicker than the 60 steps a second he walks by, most pictures show him where he was: he is running all the same.
func test_he_is_running_on_a_quick_screen() -> void:
	var place := Place.new()
	place.here = Town.new()
	var tide := TideChat.new(place)
	for i in 60:
		place.here.pip.position.x += 6.9 / 60.0
		tide._physics_process(1.0 / 60.0)
		for k in 2:
			tide._process(1.0 / 120.0)
	check(tide._ran > 0.9, "a second's run is %.2f s of running" % tide._ran)
	place.here.pip.free()
	place.here.free()
	place.free()
	tide.free()


func _ours() -> Array[Dictionary]:
	return RoadChat.chats().filter(func(c: Dictionary) -> bool: return c["land"] == RoadChat.TIDESEND)
