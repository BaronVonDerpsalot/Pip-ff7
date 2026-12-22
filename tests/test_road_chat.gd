extends SmokeTest
## Pip and Firefly's chat on the road (scripts/road_chat.gd, lines/road_chat.txt): places and checks that exist, one
## hearing each, and never over anything else.

const DISTRICT := "res://data/districts/wickwater.json"


func _exit_tree() -> void:
	GameState.reset()


func test_every_chat_is_right() -> void:
	var names: Array[String] = []
	for sq: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(DISTRICT)) as Dictionary)["squares"]:
		names.append(String(sq["name"]))
	var seen := {}
	for c in RoadChat.chats():
		var id: String = c["id"]
		check(not seen.has(id), "two chats called " + id)
		seen[id] = true
		var lines: Array[Dictionary] = c["lines"]
		check(lines.size() >= 2 and lines.size() <= 4, "%s has %d lines" % [id, lines.size()])
		for l in lines:
			check(RoadChat.TINT.has(l["who"]), "%s: who is '%s'?" % [id, l["who"]])
			check(String(l["text"]).length() <= 90, "%s: too long for a bubble: %s" % [id, l["text"]])
		for place: String in c["at"]:
			check(names.has(place), "%s: no square called %s" % [id, place])
		for chk: String in c["when"]:
			var parts := chk.trim_prefix("!").split(":")
			check(parts.size() == 2 and parts[0] in ["ch", "flag"], "%s: odd check %s" % [id, chk])


func test_each_is_heard_once() -> void:
	GameState.reset()
	GameState.set_flag("ch:wk_arrive")
	check(String(RoadChat.pick("Washing Lane").get("id", "")) == "at_washing", "the place doesn't come first")
	var heard := {}
	while true:
		var c := RoadChat.pick("Washing Lane")
		if c.is_empty():
			break
		check(not heard.has(c["id"]), "heard twice: %s" % c["id"])
		heard[c["id"]] = true
		GameState.set_flag(RoadChat.HEARD + String(c["id"]))
		if heard.size() > 100:
			break
	check(heard.has("arrive_letter") and heard.has("any_hum"), "chats missing: %s" % [heard.keys()])
	check(not heard.has("murk_near") and not heard.has("at_organ"), "a chat from somewhere else: %s" % [heard.keys()])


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


class Host extends Node3D:
	var _pip := Node3D.new()

	func _init() -> void:
		add_child(_pip)
