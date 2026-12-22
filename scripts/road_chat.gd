class_name RoadChat
extends Node3D
## Pip and Firefly chatting as they walk about a 3D district (docs/recipes/npc-routines.md, "Chat on the road"): bubbles
## over whoever is talking, with their voices, that never stop him or need a button. Words: lines/road_chat.txt. Each chat
## is heard once in a game, and one that is cut short counts as unheard unless its last line was up.

const FILE := "res://lines/road_chat.txt"
const FIRST_GAP := 9.0     ## seconds of Pip being free to roam before the first chat
const GAP := Vector2(26.0, 42.0)  ## and between one and the next
const PLACE_WAIT := 8.0    ## a chat about the square he is in only waits this long after the last one
const QUIET := 1.2         ## nobody else has spoken for this long
const AFTER_STORY := 3.0   ## and longer after a talk or a scene, in case the next chapter's opening words follow it
const HEARD := "chat_"     ## the flag for a chat he has heard is this and its id
const TINT := {"Pip": Color("fff6d8"), "Firefly": Color("ffdf9e")}

static var _chats: Array[Dictionary] = []

var _host: Node3D
var _her: Node3D
var _label := Label3D.new()
var _babble := Babble.new()
var _chat: Dictionary = {}
var _line := -1
var _left := 0.0        # of the line that is up
var _since := 0.0       # free seconds since the last chat
var _gap := FIRST_GAP
var _quiet := 0.0


static func chats() -> Array[Dictionary]:
	if not _chats.is_empty():
		return _chats
	for raw in FileAccess.get_file_as_string(FILE).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("== "):
			_chats.append({"id": line.trim_prefix("== "), "when": [] as Array[String], "at": [] as Array[String], "first": false, "lines": [] as Array[Dictionary]})
		elif line.begins_with("when: "):
			for check in line.trim_prefix("when: ").split("+", false):
				(_chats[-1]["when"] as Array[String]).append(check.strip_edges())
		elif line == "first":
			_chats[-1]["first"] = true
		elif line.begins_with("at: "):
			for place in line.trim_prefix("at: ").split("+", false):
				(_chats[-1]["at"] as Array[String]).append(place.strip_edges())
		else:
			(_chats[-1]["lines"] as Array[Dictionary]).append({"who": line.get_slice(": ", 0), "text": line.substr(line.find(": ") + 2)})
	return _chats


## The chat for a square (its name, or "" between squares): one marked `first`, then one about this place, then the story,
## then any. {} for none left.
static func pick(place: String) -> Dictionary:
	var best: Dictionary = {}
	var best_rank := 0
	for c in chats():
		var at: Array[String] = c["at"]
		var checks: Array[String] = c["when"]
		var rank := 4 if c["first"] else 3 if not at.is_empty() else (2 if not checks.is_empty() else 1)
		if rank <= best_rank or (not at.is_empty() and not at.has(place)) or GameState.get_flag(HEARD + String(c["id"])):
			continue
		if checks.all(func(check: String) -> bool: return QuestLog.passes(check)):
			best = c
			best_rank = rank
	return best


## How long a line stays up: long enough to read while steering.
static func reading_time(text: String) -> float:
	return clampf(1.1 + text.length() * 0.055, 1.8, 4.6)


func setup(host: Node3D, her: Node3D) -> void:
	_host = host
	_her = her
	add_child(_babble)
	_label.font_size = 40
	_label.pixel_size = 0.0068
	_label.width = 480.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.outline_size = 18
	_label.outline_modulate = Color("2a1a10")
	_label.top_level = true
	_label.visible = false
	_label.add_to_group(&"speech")
	add_child(_label)


func talking() -> bool:
	return not _chat.is_empty()


## `free`: Pip is walking about with Firefly beside him and nothing else has his attention. `someone`: a passer-by is
## speaking. `place`: the name of the square he is in.
func tick(delta: float, free: bool, someone: bool, place: String) -> void:
	if not free:
		stop()
		_quiet = -AFTER_STORY
		return
	if talking():
		_left -= delta
		if _left <= 0.0:
			_next_line()
		_follow()
		return
	_since += delta
	_quiet = 0.0 if someone else _quiet + delta
	if _quiet < QUIET or _since < minf(_gap, PLACE_WAIT):
		return
	var c := pick(place)
	if c.is_empty() or (_since < _gap and (c["at"] as Array).is_empty() and not c["first"]):
		return
	_chat = c
	_line = -1
	_next_line()
	_follow()


func stop() -> void:
	if not talking():
		return
	_chat = {}
	_label.visible = false
	_babble.stop()
	_since = 0.0
	_gap = randf_range(GAP.x, GAP.y)


func _next_line() -> void:
	_line += 1
	var lines: Array[Dictionary] = _chat["lines"]
	if _line >= lines.size():
		stop()
		return
	if _line == lines.size() - 1:
		GameState.set_flag(HEARD + String(_chat["id"]))
	var line := lines[_line]
	_left = reading_time(line["text"])
	_label.text = Babble.shown(line["text"])
	_label.modulate = TINT[line["who"]]
	_label.visible = true
	_babble.say(line["who"], line["text"])
	_label.scale = Vector3.ONE * 0.5
	var tw := _label.create_tween()
	tw.tween_property(_label, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The bubble sits over whoever is talking: Firefly's over her light at his shoulder, Pip's over his head.
func _follow() -> void:
	if not talking():
		return
	var pip := _host.get("_pip") as Node3D
	if String(_chat["lines"][_line]["who"]) == "Firefly":
		_label.global_position = _her.global_position + Vector3(0, 0.5, 0)
	else:
		_label.global_position = pip.global_position + Vector3(0, 1.95, 0)
