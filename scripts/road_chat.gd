class_name RoadChat
extends Node3D
## Pip and Firefly chatting as they walk about a 3D district (docs/recipes/npc-routines.md, "Chat on the road"): bubbles
## over whoever is talking, with their voices, that never stop him or need a button. Words: lines/road_chat.txt. Each chat
## is heard once in a game, and one that is cut short counts as unheard unless its last line was up. They notice where they
## are, what is beside them, what light it is and how far the story has got.

const FILE := "res://lines/road_chat.txt"
const FIRST_GAP := 9.0     ## seconds of Pip being free to roam before the first chat
const GAP := Vector2(20.0, 34.0)  ## and between one and the next
const FARTED := "farted"   ## the `near:` word for him having just let one off
const NOW_WAIT := 5.0      ## which can't wait: that is all the quiet it needs
const CHASE := "chase"     ## the chat they shout after somebody running off, a line at a time, round and round
const SHOUT_GAP := 1.3     ## seconds between shouts
const PLACE_WAIT := 10.0   ## a chat about the square he is in only waits this long after the last one
const NEAR_WAIT := 15.0    ## and one about something right beside him this long
const LOOK := 0.5          ## seconds between looks round for something to say
const CUT_REST := 90.0     ## a chat that was cut short leaves it this long before it starts again
const GRIM := "ch:wk_murk" ## while this chapter is on, only the chats that ask for it: nobody admires a bench in the murk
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
var _clock := 0.0
var _last := ""         # the kind of chat the last one was
var _shouted := -1      # the last shout, by its place in the chase
var _look := 0.0        # until the next look round for something to say
var _cut := {}          # chat id -> when it was cut short


static func chats() -> Array[Dictionary]:
	if not _chats.is_empty():
		return _chats
	for raw in FileAccess.get_file_as_string(FILE).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("== "):
			_chats.append({"id": line.trim_prefix("== "), "when": [] as Array[String], "at": [] as Array[String],
					"near": [] as Array[String], "light": [] as Array[String], "first": false, "home": false, "called": false, "lines": [] as Array[Dictionary]})
		elif line.begins_with("when: "):
			for check in line.trim_prefix("when: ").split("+", false):
				(_chats[-1]["when"] as Array[String]).append(check.strip_edges())
		elif line == "first":
			_chats[-1]["first"] = true
		elif line == "home":
			_chats[-1]["home"] = true
		elif line == "called":
			_chats[-1]["called"] = true
		elif line.get_slice(": ", 0) in ["at", "near", "light"]:
			for word in line.get_slice(": ", 1).split("+", false):
				(_chats[-1][line.get_slice(": ", 0)] as Array[String]).append(word.strip_edges())
		else:
			(_chats[-1]["lines"] as Array[Dictionary]).append({"who": line.get_slice(": ", 0), "text": line.substr(line.find(": ") + 2)})
	return _chats


## Every chat that would make sense now and hasn't been heard. `near` is what is beside him (things_near in district_3d.gd).
static func ready_now(place: String, near: Array[String], light: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var grim := QuestLog.passes(GRIM) and not QuestLog.passes(GRIM + "_done")
	for c in chats():
		var at: Array[String] = c["at"]
		var by: Array[String] = c["near"]
		var lights: Array[String] = c["light"]
		var checks: Array[String] = c["when"]
		if c["id"] == CHASE or c["called"] or GameState.get_flag(HEARD + String(c["id"])) or (not at.is_empty() and not at.has(place)) \
				or (not lights.is_empty() and not lights.has(light)) \
				or not (by.is_empty() or by.any(func(thing: String) -> bool: return near.has(thing))) \
				or (grim and not checks.has(GRIM)):
			continue
		if checks.all(func(check: String) -> bool: return QuestLog.passes(check)):
			out.append(c)
	return out


## The chat for now: one marked `first`, then one about this place, then one about something beside him. Failing those the
## story, home and the anytime ones take turns by `roll` (0 to 1). `last` is the kind the last one was: never two about a
## place or a thing in a row while there's anything else to say. {} for none left.
static func pick(place: String, near: Array[String] = [], light := "day", roll := 0.0,
		skip: Array = [], last := "") -> Dictionary:
	var sets := {"first": [], "now": [], "at": [], "near": [], "story": [], "home": [], "any": []}
	for c in ready_now(place, near, light):
		if not skip.has(c["id"]):
			(sets[kind_of(c)] as Array).append(c)
	for kind: String in ["first", "now", "at", "near"]:
		if kind != last and not (kind == "near" and last == "at") and not (sets[kind] as Array).is_empty():
			return sets[kind][0]
	const TURNS := {"story": 4.0, "home": 4.0, "any": 2.0}
	var total := 0.0
	for kind: String in TURNS:
		if not (sets[kind] as Array).is_empty():
			total += TURNS[kind]
	var left := roll * total
	for kind: String in TURNS:
		if (sets[kind] as Array).is_empty():
			continue
		left -= TURNS[kind]
		if left <= 0.0:
			return sets[kind][0]
	return {} if last == "" else pick(place, near, light, roll, skip)


static func kind_of(c: Dictionary) -> String:
	if c["first"]:
		return "first"
	if (c["near"] as Array).has(FARTED):
		return "now"
	if not (c["at"] as Array).is_empty():
		return "at"
	if not (c["near"] as Array).is_empty() or not (c["light"] as Array).is_empty():
		return "near"
	if c["home"]:
		return "home"
	return "any" if (c["when"] as Array).is_empty() else "story"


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
## speaking. `place`: the name of the square he is in. The host may also say what is beside him (`things_near`) and what
## light it is (`light_now`).
func tick(delta: float, free: bool, someone: bool, place: String) -> void:
	_clock += delta
	if not free:
		if talking():
			_cut[_chat["id"]] = _clock
		stop()
		_quiet = -AFTER_STORY
		return
	if _host.has_method(&"chasing") and _host.call(&"chasing"):
		_shout(delta)
		return
	if talking() and _chat["id"] == CHASE:
		stop()
	if talking():
		_left -= delta
		if _left <= 0.0:
			_next_line()
		_follow()
		return
	_since += delta
	_quiet = 0.0 if someone else _quiet + delta
	_look -= delta
	if _quiet < QUIET or _since < minf(_gap, NOW_WAIT) or _look > 0.0:
		return
	_look = LOOK
	var near: Array[String] = []
	var light := "day"
	if _host.has_method(&"things_near"):
		near = _host.call(&"things_near")
		light = _host.call(&"light_now")
	var c := pick(place, near, light, randf(),
			_cut.keys().filter(func(id: String) -> bool: return _clock - float(_cut[id]) < CUT_REST), _last)
	if c.is_empty():
		return
	# somewhere new, or something beside him, is worth breaking the quiet for, but not twice running
	var waits := {"first": 0.0, "now": 0.0} if _last in ["at", "near"] else {"first": 0.0, "now": 0.0, "at": PLACE_WAIT, "near": NEAR_WAIT}
	if _since < minf(_gap, float(waits.get(kind_of(c), _gap))):
		return
	_chat = c
	_last = kind_of(c)
	_line = -1
	_next_line()
	_follow()


## Something has just happened that they can't not mention: the `called` chat `id`, now. False if he has heard it or there is none.
func call_chat(id: String) -> bool:
	for c in chats():
		if c["id"] == id and not GameState.get_flag(HEARD + id):
			stop()
			_chat = c
			_last = "now"
			_line = -1
			_next_line()
			_follow()
			return true
	return false


## One shout after another at whoever is running off, over any chat. They pick up where they left off next time.
func _shout(delta: float) -> void:
	if not talking() or _chat["id"] != CHASE:
		stop()
		_chat = chats().filter(func(c: Dictionary) -> bool: return c["id"] == CHASE)[0]
		_line = _shouted - 1
		_left = 0.0
	_left -= delta
	if _left <= 0.0:
		_shouted = (_shouted + 1) % (_chat["lines"] as Array).size()
		_line = _shouted - 1
		_next_line()
		_left = maxf(reading_time(_label.text) * 0.6, Spoken.seconds(_chat["lines"][_line]["who"], _chat["lines"][_line]["text"])) + SHOUT_GAP
	elif _left <= SHOUT_GAP:
		_label.visible = false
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
	if _line == lines.size() - 1 and _chat["id"] != CHASE:
		GameState.set_flag(HEARD + String(_chat["id"]))
	var line := lines[_line]
	_left = maxf(reading_time(line["text"]), Spoken.seconds(line["who"], line["text"]) + 0.35)
	_label.text = Babble.shown(line["text"])
	_label.modulate = TINT[line["who"]]
	_label.visible = true
	_babble.say(line["who"], line["text"])
	PeachRetort.hear(_host, line["who"], line["text"], 0.9)
	if line["who"] == "Pip":
		PipFace.say_aloud(minf(_left, 0.4 + String(line["text"]).length() * 0.05), &"surprised" if _chat["id"] == CHASE else &"neutral")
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
