class_name RoadChat
extends Node3D
## Pip and Firefly chatting as they walk about a 3D district (docs/recipes/npc-routines.md, "Chat on the road"): bubbles
## over whoever is talking, with their voices, that never stop him or need a button. Words: lines/road_chat.txt, then every
## file in lines/road_chat/ (the big bank). Each chat is heard once in a game, and one that is cut short counts as unheard
## unless its last line was up. Only when there is nothing new left for here and now does an old one come round again. They
## notice where they are, what is beside them, what he is up to, what light it is, what has just happened and how far the
## story has got.
## Tidesend has words of its own (lines/tide_chat/, and who asks for them is towns/tide_chat.gd): neither place ever hears the other's.

const FILE := "res://lines/road_chat.txt"
const BANK := "res://lines/road_chat/"
const TIDE := "res://lines/tide_chat/"   ## Tidesend's
const TIDESEND := "tidesend"   ## how a place in Tidesend ends: "The Causeway|reach|tidesend", the street, the district and this
const FIRST_GAP := 9.0     ## seconds of Pip being free to roam before the first chat
const GAP := Vector2(24.0, 40.0)  ## and between one and the next
const FARTED := "farted"   ## the `near:` word for him having just let one off
const NOW_WAIT := 5.0      ## which can't wait: that is all the quiet it needs
const NOW_REST := 40.0     ## but they leave the next few alone, or a windy Pip would hear of nothing else
const SPREE := 3           ## this many inside SPREE_S is a `spree`
const SPREE_S := 12.0
const NEWS_WAIT := 3.0     ## something that has only just happened is worth this little quiet
const NEWS_S := 240.0      ## and is news for this long; after that it is an ordinary story chat
const NEWS_LOOK := 2.0     ## seconds between looks for news
const RAN := 6.0           ## seconds of running before it is `running`
const BACK_S := 150.0      ## away from a square this long, and he has come `back` to it
const AGAIN_GAP := Vector2(45.0, 75.0)  ## between old ones, once there is nothing new to say here
const AGAIN_LAST := 40     ## and never one of the last this many
const CHASE := "chase"     ## the chat they shout after somebody running off, a line at a time, round and round
const SHOUT_GAP := 1.3     ## seconds between shouts
const PLACE_WAIT := 18.0  ## a chat about the square he is in only waits this long after the last one
const NEAR_WAIT := 22.0    ## and one about something right beside him this long
const LOOK := 0.5          ## seconds between looks round for something to say
const CUT_REST := 90.0     ## a chat that was cut short leaves it this long before it starts again
const GRIM := "ch:wk_murk" ## while this chapter is on, only the chats that ask for it: nobody admires a bench in the murk
const QUIET := 1.2         ## nobody else has spoken for this long
const AFTER_STORY := 3.0   ## and longer after a talk or a scene, in case the next chapter's opening words follow it
const HEARD := "chat_"     ## the flag for a chat he has heard is this and its id
const TINT := {"Pip": Color("fff6d8"), "Firefly": Color("ffdf9e")}

## Things that are everywhere, so a chat about anything rarer goes ahead of one about these.
const COMMON: Array[String] = ["bush", "fence", "lowwall", "rock", "house", "stall", "lamp", "grass", "crate", "stilt", "tree", "bin", "bench", "moss_oak", "cypress", "lamp_post"]
## What he is up to, rather than what is beside him: ahead of the rest.
const DISTRICTS: Array[String] = ["divide", "strand_road", "strand", "quay", "reach", "cypress", "sluice", "sunken", "market", "wild"]
## What can be heard. These two are true nearly all the time, so a chat that only asks for one of them takes its turn with the anytime ones.
const SONG: Array[String] = ["music", "no_music"]
const SILENT_DB := -50.0   ## the player has the music turned off
const NEW_SONG_S := 50.0   ## how long a song is a `new_song`
const DOING: Array[String] = ["running", "wet", "back", "still", "high"]

static var _chats: Array[Dictionary] = []
static var _by := {}                        # square, thing or "" -> the chats that need it, in order, so a look needn't read them all
static var _story: Array[Dictionary] = []   # the ones that can be news
static var _news := {}                      # chat id -> when what it is about happened (ticks)
static var _was_true := {}
static var _news_of: Variant = null         # the run (GameState.flags) that _was_true is about
static var _recent: Array[String] = []
static var _up: RoadChat                     # whoever spoke last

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
var _news_look := 0.0
var _again_gap := AGAIN_GAP.x
var _now_at := -INF     # when they last spoke of a fart
var _farts: Array[float] = []   # when he let off the last few
var _farts_seen := -1
var _place := ""
var _left_at := {}      # square -> when he was last in it
var _back := false
var _song := ""         # the last one heard, and since when
var _song_at := -INF


static func chats() -> Array[Dictionary]:
	if not _chats.is_empty():
		return _chats
	_read(FILE)
	for file in DirAccess.get_files_at(BANK):
		if file.ends_with(".txt"):
			_read(BANK + file)
	for file in DirAccess.get_files_at(TIDE):
		if file.ends_with(".txt"):
			_read(TIDE + file, TIDESEND)
	for i in _chats.size():
		var c := _chats[i]
		c["order"] = i
		var needs: Array[String] = c["at"] if not (c["at"] as Array).is_empty() else c["near"]
		for key in needs if not needs.is_empty() else ([""] as Array[String]):
			(_by.get_or_add(String(c["land"]) + key, []) as Array).append(c)
		if kind_of(c) == "story" and not c["called"] and c["id"] != CHASE and not (c["when"] as Array).all(_is_heard_check):
			_story.append(c)
	return _chats


static func _is_heard_check(check: String) -> bool:
	return check.trim_prefix("!").begins_with("flag:" + HEARD)


static func _read(path: String, land := "") -> void:
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("== "):
			_chats.append({"id": line.trim_prefix("== "), "flag": HEARD + line.trim_prefix("== "), "deep": path != FILE, "land": land, "when": [] as Array[String], "at": [] as Array[String],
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


## Every chat that would make sense now and hasn't been heard (or, with `heard`, that has been). `near` is what is beside him
## (things_near in district_3d.gd) and what he is up to (_doing). A `place` in Tidesend is several, from the smallest to the whole of it.
static func ready_now(place: String, near: Array[String], light: String, heard := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var grim := QuestLog.passes(GRIM) and not QuestLog.passes(GRIM + "_done")
	chats()
	var land := TIDESEND if place.ends_with(TIDESEND) else ""
	grim = grim and land == ""
	var could: Array = (_by.get(land, []) as Array).duplicate()
	var twice := {}
	for p in place.trim_suffix(TIDESEND).split("|", false):
		for c: Dictionary in _by.get(land + p, []):
			if not twice.has(c["id"]):
				twice[c["id"]] = true
				could.append(c)
	for thing in near:
		for c: Dictionary in _by.get(land + thing, []):
			if not twice.has(c["id"]):
				twice[c["id"]] = true
				could.append(c)
	for c: Dictionary in could:
		var by: Array[String] = c["near"]
		if not by.is_empty() and not by.any(func(thing: String) -> bool: return near.has(thing)):
			continue
		if c["called"] or (GameState.flags.has(c["flag"]) and bool(GameState.flags[c["flag"]])) != heard:
			continue
		var lights: Array[String] = c["light"]
		var checks: Array[String] = c["when"]
		if (not lights.is_empty() and not lights.has(light)) or (grim and not checks.has(GRIM)) or c["id"] == CHASE:
			continue
		var fits := true
		for check in checks:
			if not QuestLog.passes(check):
				fits = false
				break
		if fits:
			out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return out


## The chat for now: one marked `first`, then a fart, then `news` (what has just happened, _look_for_news), then one about
## this place, then one about something beside him. Failing those the story, home and the anytime ones take turns by `roll` (0 to 1). `last` is the kind the last one was: never two about a
## place or a thing in a row while there's anything else to say. {} for none left.
static func pick(place: String, near: Array[String] = [], light := "day", roll := 0.0,
		skip: Array = [], last := "", news := {}) -> Dictionary:
	var sets := {"first": [], "now": [], "news": [], "at": [], "near": [], "story": [], "home": [], "land": [], "music": [], "any": []}
	for c in ready_now(place, near, light):
		if not skip.has(c["id"]):
			(sets["news" if news.has(c["id"]) else kind_of(c)] as Array).append(c)
	for kind: String in ["first", "now", "news", "at", "near"]:
		if kind != last and not (kind == "near" and last == "at") and not (sets[kind] as Array).is_empty():
			return _choose(sets[kind])
	const TURNS := {"story": 4.0, "land": 6.0, "home": 3.0, "music": 3.0, "any": 4.0}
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
			return _choose(sets[kind])
	return {} if last == "" else pick(place, near, light, roll, skip, "", news)


## Those in lines/road_chat.txt go first, in the order they are written. The bank is dealt like a pack of cards, the ones
## about what he is up to and the rarer things first.
static func _choose(from: Array) -> Dictionary:
	if not from[0]["deep"]:
		return from[0]
	var best: Array = []
	var top := -1
	for c: Dictionary in from:
		var by: Array[String] = c["near"]
		var rank := 1 if by.is_empty() else (3 if by.any(func(t: String) -> bool: return DOING.has(t))
				else (0 if by.any(func(t: String) -> bool: return COMMON.has(t)) else 2))
		if rank > top:
			top = rank
			best.clear()
		if rank == top:
			best.append(c)
	return best.pick_random()


## Nothing new to say here: an old one, but none of the last few, and none about something that only happened once. {} for none.
static func again(place: String, near: Array[String], light: String) -> Dictionary:
	var old := ready_now(place, near, light, true).filter(func(c: Dictionary) -> bool:
		return not _recent.has(c["id"]) and kind_of(c) not in ["first", "story"] and not (c["when"] as Array).any(_is_heard_check))
	return {} if old.is_empty() else old.pick_random()


## Which story chats have come true since the last look: those are news. A run that has just been started or loaded has none.
static func _look_for_news() -> void:
	chats()
	var fresh_run := not is_same(_news_of, GameState.flags)
	if fresh_run:
		_news_of = GameState.flags
		_was_true.clear()
		_news.clear()
		_recent.clear()
	var now := Time.get_ticks_msec()
	for id: String in _news.keys():
		if now - int(_news[id]) > NEWS_S * 1000.0:
			_news.erase(id)
	for c in _story:
		var id: String = c["id"]
		var fits := true
		for check: String in c["when"]:
			if not QuestLog.passes(check):
				fits = false
				break
		if not fits:
			_was_true.erase(id)
			_news.erase(id)
		elif not _was_true.has(id):
			_was_true[id] = true
			if not fresh_run:
				_news[id] = now


static func kind_of(c: Dictionary) -> String:
	if c["first"]:
		return "first"
	if (c["near"] as Array).has(FARTED) or (c["near"] as Array).has("spree"):
		return "now"
	var wide: bool = not (c["at"] as Array).is_empty() and c["land"] != "" and (c["at"] as Array).all(func(p: String) -> bool: return DISTRICTS.has(p))
	if not (c["at"] as Array).is_empty() and not wide:
		return "at"
	if not (c["near"] as Array).is_empty() and (c["near"] as Array).all(func(t: String) -> bool: return SONG.has(t)):
		return "music"
	if not (c["near"] as Array).is_empty() or not (c["light"] as Array).is_empty():
		return "near"
	if wide:
		return "land"   # anywhere in a whole district, so it can wait for what is beside him
	if c["home"]:
		return "home"
	return "any" if (c["when"] as Array).is_empty() else "story"


## How long a line stays up: long enough to read while steering.
static func reading_time(text: String) -> float:
	return clampf(1.1 + text.length() * 0.055, 1.8, 4.6)


func setup(host: Node3D, her: Node3D) -> void:
	_host = host
	_her = her
	_babble.rank = SoundMix.Rank.CHAT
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


## Whether a chat is up anywhere, so that a stranger can wait for it.
static func anybody() -> bool:
	return is_instance_valid(_up) and _up.talking()


## `free`: Pip is walking about with Firefly beside him and nothing else has his attention. `someone`: a passer-by is
## speaking. `place`: the name of the square he is in. The host may also say what is beside him (`things_near`) and what
## light it is (`light_now`).
func tick(delta: float, free: bool, someone: bool, place: String) -> void:
	_clock += delta
	_watch(place.get_slice("|", place.get_slice_count("|") - 2) if place.ends_with(TIDESEND) else place)
	if not free or SoundMix.wanted():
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
	_news_look -= LOOK
	if _news_look <= 0.0:   # on a frame of its own
		_news_look = NEWS_LOOK
		_look_for_news()
		_look = 0.0
		return
	var near: Array[String] = []
	var light := "day"
	if _host.has_method(&"things_near"):
		near = _host.call(&"things_near")
		light = _host.call(&"light_now")
	near.append_array(_doing())
	near.append_array(_hearing())
	if _clock - _now_at < NOW_REST:
		near.erase(FARTED)
	var c := pick(place, near, light, randf(),
			_cut.keys().filter(func(id: String) -> bool: return _clock - float(_cut[id]) < CUT_REST), _last, _news)
	if c.is_empty():
		if _since < _again_gap:
			return
		c = again(place, near, light)
		if c.is_empty():
			return
		_again_gap = randf_range(AGAIN_GAP.x, AGAIN_GAP.y)
	var kind := "news" if _news.has(c["id"]) else kind_of(c)
	# somewhere new, or something beside him, is worth breaking the quiet for, but not twice running
	var waits := {"first": 0.0, "now": 0.0, "news": NEWS_WAIT} if _last in ["at", "near"] else {"first": 0.0, "now": 0.0, "news": NEWS_WAIT, "at": PLACE_WAIT, "near": NEAR_WAIT}
	if _since < minf(_gap, float(waits.get(kind, _gap))):
		return
	_chat = c
	_last = kind
	if kind == "now":
		_now_at = _clock
	_line = -1
	_next_line()
	_follow()


## Keeps an eye on what he does between chats: which squares he has been in, and how often he lets off.
func _watch(place: String) -> void:
	if place != _place:
		_place = place
		_back = _clock - float(_left_at.get(place, INF)) > BACK_S
	if place != "":
		_left_at[place] = _clock
	var let: Variant = _host.get("farts_let")
	if let == null:
		return
	if _farts_seen >= 0 and int(let) > _farts_seen:
		_farts.append(_clock)
		if _farts.size() > SPREE:
			_farts.pop_front()
	_farts_seen = int(let)


## What Pip himself is up to, as `near:` words.
func _doing() -> Array[String]:
	var out: Array[String] = []
	var ran: Variant = _host.get("_ran")
	if ran != null and float(ran) > RAN:
		out.append("running")
	if bool(_host.call(&"wading")) if _host.has_method(&"wading") else (_host.get("_pip") as Node3D).position.y < PlayStats.WATER_Y:
		out.append("wet")
	if _back and _place != "":
		out.append("back")
	if _farts.size() == SPREE and _clock - _farts[0] < SPREE_S + 10.0 and _farts[-1] - _farts[0] < SPREE_S:
		out.append("spree")
	return out


## The music, as `near:` words: is a song on, has it just come on, and is it one of The Divide's two?
func _hearing() -> Array[String]:
	var out: Array[String] = []
	var music := Music.current()
	var bus := AudioServer.get_bus_index(&"Music")
	if music == null or music.track_path in ["", "none"] or (bus >= 0 and (AudioServer.is_bus_mute(bus) or AudioServer.get_bus_volume_db(bus) < SILENT_DB)):
		return out
	if music.resting:
		_song = ""
		out.append("no_music")
		return out
	if music.track_path != _song:
		_song = music.track_path
		_song_at = _clock
	out.append("music")
	if _clock - _song_at < NEW_SONG_S:
		out.append("new_song")
	for bank: String in ["duchess", "archduke"]:
		if ScreenMusic.here("divide_" + bank).has(music.track_path):
			out.append("song_" + bank)
	return out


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
		_left = reading_time(_label.text) * 0.6 + SHOUT_GAP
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
		_recent.append(String(_chat["id"]))
		if _recent.size() > AGAIN_LAST:
			_recent.pop_front()
	var line := lines[_line]
	var text := Canon.fill(line["text"])   # {canon:age} is what she picked
	_left = reading_time(text)
	_up = self
	_label.text = Babble.shown(text)
	_label.modulate = TINT[line["who"]]
	_label.visible = true
	_babble.say(line["who"], text)
	PeachRetort.hear(_host, line["who"], text, 0.9)
	if line["who"] == "Pip":
		PipFace.say_aloud(minf(_left, 0.4 + text.length() * 0.05), &"surprised" if _chat["id"] == CHASE else &"neutral")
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
