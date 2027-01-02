extends SmokeTest
## Pip and Firefly's chat on the road (scripts/road_chat.gd, lines/road_chat.txt): places and checks that exist, one
## hearing each, and never over anything else.

const DISTRICT := "res://data/districts/wickwater.json"
const World := preload("res://scripts/district_3d.gd")


func _exit_tree() -> void:
	GameState.reset()


func test_every_chat_is_right() -> void:
	var names: Array[String] = []
	var kinds: Array[String] = ["lamp", "lake", "grass", "high", "still", "farted", "house", "stall",
			"running", "wet", "back", "spree"]
	for sq: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(DISTRICT)) as Dictionary)["squares"]:
		names.append(String(sq["name"]))
		for it: Dictionary in sq["place"]:
			kinds.append(World._sight_kind(it))
	var seen := {}
	var follows := {}
	for c in RoadChat.chats():
		var id: String = c["id"]
		if c["land"] == RoadChat.TIDESEND:   # tests/test_tide_chat.gd
			continue
		check(not seen.has(id), "two chats called " + id)
		seen[id] = true
		var lines: Array[Dictionary] = c["lines"]
		check(lines.size() >= 2 and (lines.size() <= 5 or id == RoadChat.CHASE), "%s has %d lines" % [id, lines.size()])
		for l in lines:
			check(RoadChat.TINT.has(l["who"]), "%s: who is '%s'?" % [id, l["who"]])
			check(String(l["text"]).length() <= 90, "%s: too long for a bubble: %s" % [id, l["text"]])
		for place: String in c["at"]:
			check(names.has(place), "%s: no square called %s" % [id, place])
		for thing: String in c["near"]:
			check(kinds.has(thing), "%s: nothing in Wickwater is a '%s'" % [id, thing])
		for light: String in c["light"]:
			check(World.LIGHTS.has(light), "%s: no light called %s" % [id, light])
		for chk: String in c["when"]:
			var parts := chk.trim_prefix("!").split(":")
			var ok := parts.size() == 2 and parts[0] in ["ch", "flag", "woken", "wake_all"]
			ok = ok or (parts.size() == 3 and parts[0] == "flag" and parts[2].is_valid_int())
			ok = ok or (parts.size() == 2 and (parts[0] in ["canon", "met"] or (parts[0] == "pebbles" and parts[1].is_valid_int())))
			if parts[0] == "flag" and parts[1].begins_with(RoadChat.HEARD):
				follows[parts[1].trim_prefix(RoadChat.HEARD)] = id
			check(ok, "%s: odd check %s" % [id, chk])
	for before: String in follows:
		check(seen.has(before), "%s follows %s, which isn't there" % [follows[before], before])


func test_each_is_heard_once() -> void:
	GameState.reset()
	GameState.set_flag("ch:wk_arrive")
	check(_id(RoadChat.pick("Washing Lane")) == "at_washing", "the place doesn't come first")
	var heard := {}
	while true:
		var c := RoadChat.pick("Washing Lane")
		if c.is_empty():
			break
		check(not heard.has(c["id"]), "heard twice: %s" % c["id"])
		heard[c["id"]] = true
		GameState.set_flag(RoadChat.HEARD + String(c["id"]))
		if heard.size() > 2000:
			break
	check(heard.has("arrive_letter") and heard.has("any_hum"), "chats missing: %s" % [heard.keys()])
	check(not heard.has("murk_near") and not heard.has("at_organ"), "a chat from somewhere else: %s" % [heard.keys()])


func test_they_notice_what_is_there() -> void:
	GameState.reset()
	check(_id(RoadChat.pick("", ["fountain"])) == "near_fountain", "nothing to say about a fountain")
	check(RoadChat.kind_of(RoadChat.pick("", ["fountain"], "day", 0.5, [], "near")) not in ["at", "near"], "two things in a row")
	check(_id(RoadChat.pick("Market Square", ["farted"], "day", 0.5, [], "near")) == "near_farted", "nobody mentioned the fart")
	check(_id(RoadChat.pick("", [], "dusk")) == "light_dusk", "nobody noticed the sunset")
	check(not _all("", [], "day").has("light_night"), "stars at noon")
	check(not _all("", [], "day").has("did_tadpoles"), "they remember something that hasn't happened")
	GameState.set_flag("tadpoles_returned")
	check(_all("", [], "day").has("did_tadpoles"), "the tadpoles are forgotten")
	GameState.set_flag("ch:wk_murk")
	for id in _all("Market Square", ["fountain"], "murk"):
		check(id.begins_with("murk_") or id.begins_with("mk_"), "small talk in the murk: " + id)


func _id(c: Dictionary) -> String:
	return String(c.get("id", ""))


func _all(place: String, near: Array[String], light: String) -> Array:
	return RoadChat.ready_now(place, near, light).map(_id)


func test_it_never_talks_over_anyone() -> void:
	GameState.reset()
	var host := Host.new()
	add_child(host)
	var chat := RoadChat.new()
	host.add_child(chat)
	chat.setup(host, host._pip)
	for i in 200:
		chat.tick(0.1, true, true, "")
	check(not chat.talking(), "it talked over a passer-by")
	for i in 20:
		chat.tick(0.1, true, false, "")
	check(chat.talking(), "it never got going")
	var id: String = chat._chat["id"]
	chat.tick(0.1, false, false, "")
	check(not chat.talking() and not chat._label.visible, "it carried on into the story")
	check(not GameState.get_flag(RoadChat.HEARD + id), "a chat cut short counts as heard")
	host.queue_free()


func test_they_shout_after_the_letter() -> void:
	GameState.reset()
	var host := Host.new()
	add_child(host)
	var chat := RoadChat.new()
	host.add_child(chat)
	chat.setup(host, host._pip)
	host.running = true
	var shouts := {}
	for i in 2000:
		chat.tick(0.05, true, false, "")
		shouts[chat._label.text] = true
	check(shouts.size() == (chat._chat["lines"] as Array).size(), "only %d shouts" % shouts.size())
	host.running = false
	chat.tick(0.05, true, false, "")
	check(not chat.talking() and not chat._label.visible, "still shouting at nobody")
	check(RoadChat.ready_now("", [], "day").all(func(c: Dictionary) -> bool: return c["id"] != RoadChat.CHASE), "the chase is small talk")
	host.queue_free()


class Host extends Node3D:
	var _pip := Node3D.new()
	var running := false

	func _init() -> void:
		add_child(_pip)

	func chasing() -> bool:
		return running


## A quest under way is talked about as it goes: one tadpole, then two, and nothing left over once she has them back.
func test_they_keep_up_with_the_quest() -> void:
	GameState.reset()
	GameState.set_flag("ch:wk_arrive")
	GameState.set_flag("tadpoles_asked")
	check(_id(RoadChat.pick("Washing Lane")) == "just_tadpoles", "the quest that has just begun doesn't come first")
	GameState.set_flag("tadpoles_found", 1)
	check(_id(RoadChat.pick("Washing Lane")) == "just_tadpole_one", "one tadpole found, and they talk of something else")
	GameState.set_flag("tadpoles_found", 2)
	check(_id(RoadChat.pick("Washing Lane")) == "just_tadpole_two", "two tadpoles found, and they talk of something else")
	GameState.set_flag("tadpoles_found", 3)
	GameState.set_flag("tadpoles_returned")
	check(not _id(RoadChat.pick("Washing Lane")).begins_with("just_tadpole"), "still on about the tadpoles after they are home")
	GameState.reset()


## The bank in lines/road_chat/ is read too, and the build takes it along.
func test_there_is_a_bank() -> void:
	var deep := RoadChat.chats().filter(func(c: Dictionary) -> bool: return c["deep"])
	check(deep.size() > 500, "only %d chats in the bank" % deep.size())
	var export := FileAccess.get_file_as_string("res://export_presets.cfg")
	for f in DirAccess.get_files_at(RoadChat.BANK):
		check("res://lines/road_chat/".path_join(f).trim_prefix("res://").match("lines/*.txt"), "the build leaves out " + f)
	check(export.count("lines/*.txt") >= 3, "a build that leaves the lines out")


## What has only just come true is said ahead of where he is, and a run that has just been loaded has no news.
func test_news_comes_first() -> void:
	GameState.reset()
	GameState.set_flag("played_zorbing")
	RoadChat._look_for_news()
	check(RoadChat._news.is_empty(), "old news in a loaded run: %s" % [RoadChat._news.keys()])
	GameState.set_flag("played_dance_off")
	RoadChat._look_for_news()
	check(RoadChat._news.keys() == ["gm_dance"], "news: %s" % [RoadChat._news.keys()])
	check(_id(RoadChat.pick("Washing Lane", [], "day", 0.5, [], "", RoadChat._news)) == "gm_dance", "the news can wait")
	GameState.reset()


## An old one only comes round once there is nothing new, never one of the last few, and never a story one.
func test_old_ones_come_round_last() -> void:
	GameState.reset()
	RoadChat._look_for_news()
	check(RoadChat.again("Washing Lane", [], "day").is_empty(), "an old one before there are any")
	while true:
		var c := RoadChat.pick("Washing Lane")
		if c.is_empty():
			break
		GameState.set_flag(RoadChat.HEARD + String(c["id"]))
	for i in 50:
		var c := RoadChat.again("Washing Lane", [], "day")
		check(not c.is_empty() and RoadChat.kind_of(c) != "story", "nothing left to say, or old news: %s" % c.get("id", ""))
	RoadChat._recent.assign(RoadChat.chats().map(_id))
	check(RoadChat.again("Washing Lane", [], "day").is_empty(), "the same one straight away")
	RoadChat._recent.clear()
	GameState.reset()


## Running, a string of farts and coming back to a square are things to talk about.
func test_they_notice_what_he_is_up_to() -> void:
	var host := Busy.new()
	add_child(host)
	var chat := RoadChat.new()
	host.add_child(chat)
	chat.setup(host, host._pip)
	chat._watch("Market Square")
	check(chat._doing().is_empty(), "he is up to something: %s" % [chat._doing()])
	host._ran = 7.0
	host._pip.position.y = -1.0
	for i in 3:
		host.farts_let += 1
		chat._watch("")
	chat._clock += RoadChat.BACK_S + 1.0
	chat._farts.assign([chat._clock, chat._clock, chat._clock])
	chat._watch("Market Square")
	check(chat._doing() == ["running", "wet", "back", "spree"], "he is up to %s" % [chat._doing()])
	chat._watch("Lantern Row")
	check(not chat._doing().has("back"), "back somewhere he has never been")
	host.queue_free()


class Busy extends Host:
	var _ran := 0.0
	var farts_let := 0
