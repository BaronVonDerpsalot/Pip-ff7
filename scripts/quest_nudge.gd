class_name QuestNudge
extends RefCounted
## "What now?": one line for the quest log and one for Firefly, saying what Pip should do next in the current story
## chapter. Both come from the run, not from code: the current chapter (`StorySpine`) names its main quests, the first
## live one gives its current step, and the text comes from lines/nudges.txt, or is made from the quest's own giver,
## area and step in lines/quests.txt when the nudge file has nothing for it. So a new quest is nudged with no work, and
## a new line is a new block in the file. Format: top of lines/nudges.txt. Show it with `QuestNudge.say_firefly(tree)`
## (a bubble) or `QuestNudge.log_line()` (the quest log's header uses it).

## Where the nudges are read from. Tests point it at their own file, then call `reread()`.
static var file := "res://lines/nudges.txt"

## Quests to follow ahead of the story's own, in order, while any of them is unfinished: the review list sets the ones an
## item is about (ReviewList). Side quests count too. Empty in normal play.
static var focus: Array[String] = []

## People to meet, story id to the flag their first talk sets: the ones a review item is about. Until Pip has met them all
## they are the thing to do, each has a mark, and they stay out of doors (NpcRoutines). Empty in normal play.
static var people: Dictionary = {}
const PEOPLE := "people"   ## what `now()` gives as the quest then

## Places to go and look at, in order: what a review item is about when it has no quest and no people. Each is
## {"at": a square id, a placed person's id or [x, z], "say": the strip's words, "near": metres that count as there,
## "h": how high the thing is}. The last keeps its mark, so there is always something to point at. Empty in normal play.
static var sights: Array = []
const SIGHT := "sight"     ## what `now()` gives as the quest then
const SIGHT_NEAR := 9.0
static var _sight := 0

## The quest the player chose to follow in the quest log (QuestLogView), kept in the save. It comes ahead of the story's own
## until it is done or he lets it go; the murk doesn't wait for it.
const CHOICE := "quest_followed"

## Set by the town of Tidesend Pip is in: gives `now()` its own answer there, or {} for the story's (TownGuide).
static var here := Callable()

static var _entries := {}
static var _loaded := false


## What to do now: {"log": String, "firefly": String, "quest": String (the quest it's about, or "")}.
static func now() -> Dictionary:
	var left := unmet()
	if not left.is_empty():
		var names: Array[String] = []
		for id in left:
			names.append(id.get_slice("_", 0).capitalize())
		var text := "Say hello to %s." % ", ".join(names)
		return {"log": text, "firefly": text, "quest": PEOPLE}
	if here.is_valid():
		var there: Dictionary = here.call()
		if not there.is_empty():
			return there
	var ch := StorySpine.current()
	var quest_id := ""
	var step_id := ""  # "start" until the quest has begun
	for id: String in ch.get("main", []):
		if QuestLog.is_active(id):
			quest_id = id
			step_id = str(QuestLog.current_step(id).get("id", ""))
			break
	var looking := chosen()
	if looking == "":
		looking = focus_quest()
	if looking == "" and not sight().is_empty():
		var say := String(sight().get("say", "Look around here."))
		return {"log": say, "firefly": say, "quest": SIGHT}
	if looking != "":
		quest_id = looking
		step_id = str(QuestLog.current_step(looking).get("id", "")) if QuestLog.is_active(looking) else "start"
	if quest_id == "":
		for id: String in ch.get("main", []):
			if not QuestLog.quest(id).is_empty() and not QuestLog.is_done(id):
				quest_id = id
				step_id = "start"
				break
	if quest_id == "":
		return {"log": _pick("log", ["ch:" + str(ch.get("id", "")), "default"], ""),
				"firefly": _pick("firefly", ["ch:" + str(ch.get("id", "")), "default"], ""), "quest": ""}
	var q := QuestLog.quest(quest_id)
	var step_text := str(QuestLog.current_step(quest_id).get("text", ""))
	var giver := giver_of(quest_id)
	var where := str(_entry(quest_id).get("where", q.get("area", "")))
	var auto_log := step_text
	var auto_fire := step_text
	if step_id == "start":
		auto_log = "Find %s%s." % [giver, " in " + where if where != "" else ""]
		auto_fire = "I think %s%s could use a hand, Pip." % [giver, " in " + where if where != "" else ""]
	return {"log": _fill(_pick("log", [quest_id], step_id, auto_log), giver, where),
			"firefly": _fill(_pick("firefly", [quest_id], step_id, auto_fire), giver, where), "quest": quest_id}


## The story ids in `people` Pip hasn't talked to yet.
static func unmet() -> Array[String]:
	var out: Array[String] = []
	for id: String in people:
		if not GameState.get_flag(people[id], false):
			out.append(id)
	return out


## Whether a review item's quests or people still want something.
static func following() -> bool:
	return focus_quest() != "" or not unmet().is_empty()


## Starts on a new list of places to look at ([] for none).
static func look_at(places: Array) -> void:
	sights = places
	_sight = 0


## The place to look at now, or {}.
static func sight() -> Dictionary:
	return sights[_sight] if _sight < sights.size() else {}


## Pip is `d` metres from the place to look at: once he is there, the next one is the thing to do.
static func at_sight(d: float) -> void:
	if _sight < sights.size() - 1 and d < float(sight().get("near", SIGHT_NEAR)):
		_sight += 1


## The first unfinished quest in `focus`, or "".
static func focus_quest() -> String:
	for id in focus:
		if not QuestLog.quest(id).is_empty() and not QuestLog.is_done(id):
			return id
	return ""


## The quest the player is following by choice, or "".
static func chosen() -> String:
	var id := str(GameState.get_flag(CHOICE, ""))
	if id == "" or not QuestLog.is_active(id) or QuestLog.passes("ch:wk_murk") and not QuestLog.passes("ch:wk_murk_done"):
		return ""
	return id


## Follows quest `id`, or goes back to the story if he already is. Only one under way can be followed.
static func choose(id: String) -> void:
	if QuestLog.is_active(id):
		GameState.set_flag(CHOICE, "" if chosen() == id else id)


## The quest-log line for now.
static func log_line() -> String:
	return str(now()["log"])


## Firefly's line for now.
static func firefly_line() -> String:
	return str(now()["firefly"])


## Firefly says it: a bubble over the screen for a few seconds. Does nothing before she has joined Pip.
static func say_firefly(tree: SceneTree) -> void:
	if not GameState.get_flag(FireflyFollower.FLAG):
		return
	var text := firefly_line()
	if text == "":
		return
	for old in tree.get_nodes_in_group(&"firefly_speaks"):
		old.queue_free()  # asked twice: one bubble, started again
	var layer := CanvasLayer.new()
	layer.layer = 119
	layer.name = "FireflyNudge"
	layer.add_to_group(&"firefly_speaks")  # she shows herself while it's up (Firefly3D)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.position.y -= 80
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.1, 0.09, 0.07, 0.85)
	box.set_corner_radius_all(18)
	box.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = "Firefly: " + text
	label.custom_minimum_size.x = 900
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.6))
	panel.add_child(label)
	layer.add_child(panel)
	tree.root.add_child(layer)
	layer.create_tween().tween_callback(layer.queue_free).set_delay(5.0)


## Reads the file again (tests).
static func reread() -> void:
	_loaded = false
	_load()


static func _entry(id: String) -> Dictionary:
	_load()
	return _entries.get(id, {})


## `field` ("log" or "firefly"): a step's own line from any of `ids`, else a general line from them, else `auto`, else
## the default. "" when nothing has a line.
static func _pick(field: String, ids: Array, step: String, auto := "") -> String:
	for id: String in ids:
		var e := _entry(id)
		if step != "" and e.has("%s.%s" % [field, step]):
			return e["%s.%s" % [field, step]]
	for id: String in ids:
		var e := _entry(id)
		if e.has(field):
			return e[field]
	if auto != "":
		return auto
	return str(_entry("default").get(field, ""))


## Who gave quest `quest_id`, as it is said aloud: "the drifting light" (lines/nudges.txt), else the villager's name.
static func giver_of(quest_id: String) -> String:
	var g := str(_entry(quest_id).get("giver", ""))
	if g != "":
		return g
	var npc := str(QuestLog.quest(quest_id).get("from", ""))
	for v in QuestLog.villager_roster():
		if v["npc"] == npc:
			return str(v["name"])
	return npc.capitalize() if npc != "" else "someone"


static func _fill(text: String, giver: String, where: String) -> String:
	return text.replace("{giver}", giver).replace("{where}", where)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_entries = {}
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return  # the file is optional: every nudge can be made from the quests
	var current := ""
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			current = line.trim_prefix("==").strip_edges()
			_entries[current] = {}
			continue
		var at := line.find(":")
		if current != "" and at > 0:
			(_entries[current] as Dictionary)[line.left(at).strip_edges()] = line.substr(at + 1).strip_edges()
