class_name Story3D
extends Node
## Story scripting in a 3D square (THE-197): the same text files the painted screens use, played in the Lantern Market
## district. It adds no story of its own: conversations come from the lines files (DialogueBox), cutscenes from
## lines/cutscenes.txt (read with Cutscene.load_script, so the 2D and 3D versions share one format), quests and flags
## from QuestLog / GameState. Where things stand in the district is lines/story_3d.txt (format at the top of that file).
## How to add one: docs/recipes/story-3d.md.
##
## The host (lantern_market_3d.gd) owns Pip and the camera. It gives this node itself (`setup`), asks it for the NPCs of
## a square (`npcs_for`), and while `busy` takes Pip's stick from `drive` instead of the pad. Nothing here knows how the
## district is built, so another 3D square can use it the same way.

signal cutscene_finished(id: String)

const FILE := "res://lines/story_3d.txt"
const TALK_RANGE := 3.2   ## metres from an NPC at which Talk starts their conversation
const ARRIVE := 0.5       ## metres: close enough for a `walk` step

## True while a conversation or cutscene has Pip: the host stops reading the pad.
## Who Pip is talking to, and how much of them shows (`shows:`).
var talking_to := ""
var shows := 0.0
var busy := false
## Pip's stick (world x, z) while a cutscene walks him.
var drive := Vector2.ZERO

var _ended_frame := -1
var _said: DialogueBox      # the conversation a scene's `say ... &` left running, for `cue`
var _opening := false       # a quest giver's opening (`scene:`) or a district's moment (`moment: yes`) is playing: Cancel or Menu may skip it
var _skip := false
var _skip_hint: ButtonHints

var _host: Node3D
var _npcs: Dictionary = {}       # id -> the block's keys: square, name, talk, again, sets
var _triggers: Array[Dictionary] = []
var _carries: Array[Dictionary] = []
var _races: Array[Dictionary] = []
var _box_top := false
var _fade: ColorRect
var _fade_tw: Tween
## The two special ways to cover the picture (`fade out 2 wash`), and the colour each leaves it.
const WAYS := {"wash": Color("aab4e0"), "swirl": Color(0.1, 0.05, 0.14)}
const WASH_EDGE := Color("5660a8")
var _playing := 0           # which run of `play` this is, so a walk a skip left behind knows it is over
var _painted: TextureRect   # the painted still crossfaded in at a `mark` (route B, docs/recipes/cinematic-polish.md)
var _cs_id := ""
var _people: SubViewportContainer   # live characters drawn over the painted still (characters stay 3D, DECISIONS 2026-12-20)
var _people_cam: Camera3D
const PEOPLE_LAYER := 2
var cinema: Cinema3D   # every step this file doesn't know: planned shots, bars, beats, lanterns, the murk (THE-243)


## Reads lines/story_3d.txt. `host` is the 3D scene: it needs `_pip` (Node3D), `_cam` (Camera3D), `_cam_follow`, `_cam_focus`,
## `_cam_yaw`, `_cam_pitch_eff`, `_cam_dist`, `stand_y(x, z)`, `npc_position(id)` and `npc_stand(id)` (both Vector3.INF while that
## NPC isn't loaded).
func setup(host: Node3D, file := FILE) -> void:
	_host = host
	_npcs.clear()
	_triggers.clear()
	_carries.clear()
	_races.clear()
	var kit: Variant = host.get("town_kit")
	var town: String = (kit as TownKit).id if kit is TownKit else ""
	for block: Dictionary in read_blocks(file):
		var kind: String = block["kind"]
		# spots on the ground are one town's: a block says `town: <id>`, and without it is Wickwater's
		if town != "" and kind in ["trigger", "carry", "race"] and String(block.get("town", "wickwater")) != town:
			continue
		if kind == "npc":
			_npcs[block["id"]] = block
		elif kind == "trigger":
			_triggers.append(block)
		elif kind == "carry":
			_carries.append(block)
		elif kind == "race":
			_races.append(block)
		elif kind == "bark_swap":
			pass  # read on demand by bark_for()
		else:
			push_warning("%s: unknown block '%s %s'" % [file, kind, block["id"]])
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	cinema = Cinema3D.new()
	add_child(cinema)
	cinema.setup(host, self)


## The blocks of a story file: [{"kind": "npc", "id": "...", "<key>": "<value>", ...}]. Values keep their text.
static var _blocks_cache := {}   # file -> parsed blocks: bark_for ran this every frame near a villager, 1.4 ms on the PC (21 Dec)


static func read_blocks(file := FILE) -> Array[Dictionary]:
	if _blocks_cache.has(file):
		return _blocks_cache[file]
	var out: Array[Dictionary] = []
	var cur: Dictionary = {}
	for raw in FileAccess.get_file_as_string(file).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			var parts := line.trim_prefix("==").strip_edges().split(" ", false)
			if parts.size() < 2:
				push_warning("%s: block header needs a kind and an id: '%s'" % [file, line])
				continue
			cur = {"kind": parts[0], "id": parts[1]}
			out.append(cur)
		elif not cur.is_empty() and line.find(":") > 0:
			var key := line.get_slice(":", 0).strip_edges()
			var val := line.substr(line.find(":") + 1).strip_edges()
			if key == "on_set":
				# "on_set: <flag> | count:<counter> | item:<id>[:n] | pebbles:<n>": effects the first time a talk sets <flag>
				if not cur.has("on_sets"):
					cur["on_sets"] = []
				(cur["on_sets"] as Array).append(val)
			elif key == "case":
				# "case: <check> [+ <check>] | <conversation> [file] [| <flag>]", kept in order: the first that passes plays
				if not cur.has("cases"):
					cur["cases"] = []
				(cur["cases"] as Array).append(val)
			elif key == "then":
				# "then: <conversation> | <check> [+ <check>] | <conversation> [file]": it goes on with these lines too
				if not cur.has("thens"):
					cur["thens"] = []
				(cur["thens"] as Array).append(val)
			elif key == "lays":
				# "lays: <conversation> | <thing> <thing> ...": any number, one for each talk where he hands something over
				if not cur.has("all_lays"):
					cur["all_lays"] = []
				(cur["all_lays"] as Array).append(val)
			elif key == "music":
				if not cur.has("music_cues"):
					cur["music_cues"] = []
				(cur["music_cues"] as Array).append(val)
			else:
				cur[key] = val
	_blocks_cache[file] = out
	return out


## A bark id after the story's swaps (`== bark_swap <id>` blocks in lines/story_3d.txt: `when: <checks>`, `to: <bark id>`),
## so the band can sing a new tune once it is tuned. The first swap whose checks pass wins; else the id itself.
static func bark_for(id: String, file := FILE) -> String:
	for block: Dictionary in read_blocks(file):
		if block["kind"] != "bark_swap" or block["id"] != id:
			continue
		var ok := true
		for chk in String(block.get("when", "")).split("+", false):
			if not QuestLog.passes(chk.strip_edges()):
				ok = false
		if ok and String(block.get("to", "")) != "":
			return String(block["to"])
	return id


## The `== carry` blocks (THE-202): things Pip carries for a quest, with their noise zones and goals.
func carries() -> Array[Dictionary]:
	return _carries


## The `== race` blocks (THE-204): timed runs round checkpoints.
func races() -> Array[Dictionary]:
	return _races


## Plays one conversation ("name [res://lines/file.txt]") with Pip held still. Does nothing while something else plays.
func say(spec: String) -> void:
	if busy or spec == "":
		return
	busy = true
	var box := DialogueBox.open(get_tree(), spec.get_slice(" ", 0), _box_top,
			spec.get_slice(" ", 1) if spec.find(" ") > 0 else DialogueBox.LINES_FILE)
	if box != null:
		await box.finished
	_end()


func npc_def(id: String) -> Dictionary:
	if BinSearch.is_bin(id):
		return {"name": BinSearch.prompt(id)}
	var talker := _talker(id)
	if talker != null:
		return {"name": talker.call("prompt")}
	return _npcs.get(id, {})


## Whoever runs their own talk (a well, the snail with the parcel): their entry's `talker`, with `prompt()` and `talk(box_top)`.
func _talker(id: String) -> Node:
	return (_host.call("npc_entry", id) as Dictionary).get("talker") if _host.has_method("npc_entry") else null


## The NPCs the district should place in `square` (the host adds a creature for each and lists it as a story NPC).
func npcs_for(square: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in _npcs:
		if _npcs[id].get("square", "") == square:
			out.append(_npcs[id])
	return out


## True when Talk may start something: nothing is playing, and nothing ended this frame. The press that closes the last
## box would otherwise open the conversation again.
func can_talk() -> bool:
	return not busy and Engine.get_process_frames() != _ended_frame


func _end() -> void:
	busy = false
	_ended_frame = Engine.get_process_frames()


# --- Conversations ----------------------------------------------------------------------------------------------

## Pip talks to a story NPC: the conversation from their lines file (their `again` one once `sets` is flagged),
## then the npc flags (`met`, `talked`) and the story flag the talk sets.
func talk(id: String) -> void:
	if busy:
		return
	if BinSearch.is_bin(id):
		await _search_bin(id)
		return
	var talker := _talker(id)
	if talker != null:
		busy = true
		_look_pip_at(_where(id))
		await talker.call("talk", _box_top)
		_end()
		return
	if not _npcs.has(id):
		return
	# A scene that `needs:` this person and hasn't played yet comes first: Pip can reach them without crossing its spot
	# (from another square, say), and their everyday lines are written for after it.
	for t: Dictionary in _triggers:
		if t.get("needs", "") == id and _due(t):
			await _start_trigger(t)
			return
	var def: Dictionary = _npcs[id]
	var pick := pick_talk(def)
	var spec: String = pick[0]
	var flag: String = pick[1]
	if spec == "":
		return
	# "conversation [res://lines/file.txt]": the slice's file unless one is named
	var conv := spec.get_slice(" ", 0)
	var file := spec.get_slice(" ", 1) if spec.find(" ") > 0 else DialogueBox.LINES_FILE
	var chat := next_chat(def, conv)
	if chat != "":
		conv = chat
		file = CHATS_FILE
	var scene := opening_of(def, conv)
	var picked: Array[String] = []   # the talks chosen on the way through this one
	busy = true
	if GameState.get_npc_flag(id, "met") != true:   # Pip greets someone new (his "Hoiiii!")
		PipVoice.now(_host, ["hoi_classic", "hoi_short", "hoi_then"], 1.0, 5.0)
	GameState.set_npc_flag(id, "met", true)
	var at := _where(id)
	if at != Vector3.INF:
		_look_pip_at(at)
	talking_to = id
	shows = 0.0
	if scene != "":
		await _play_opening(scene)
		if not is_inside_tree():
			return
		busy = true   # until the flags below are set
	else:
		var box := DialogueBox.open(get_tree(), conv, _box_top, file)
		if box != null and def.has("voice"):
			box.line_shown.connect(_on_voice_line.bind(box, def))
			_on_voice_line(0, box, def)
		else:
			_play_talk_sound(def)
		if box != null:
			box.chose.connect(func(_index: int, to: String) -> void: picked.append(to))
			box.add_lines(more_lines(def, conv))
		var laid := _lay_out(def, conv, at) if box != null else null
		if box != null:
			_follow_music(def, conv, box)
			await box.finished
		if laid != null:
			laid.gather()
	talking_to = ""
	GameState.set_npc_flag(id, HEARD + conv, true)
	GameState.set_npc_flag(id, "talked", int(GameState.get_npc_flag(id, "talked", 0)) + 1)
	if flag != "":
		var first: bool = not GameState.get_flag(flag)
		GameState.set_flag(flag)
		if first:
			apply_on_set(def, flag)
	# `replay: <conversation> | <cutscene>`: choosing that talk plays the scene again, however often it's asked for
	var again := String(def.get("replay", "")).split("|", false)
	if again.size() == 2 and picked.has(again[0].strip_edges()):
		await _play_skippable(again[1].strip_edges())
		if not is_inside_tree():
			return
	# what they would say straight after is only the tail of this talk, so it doesn't count as news
	GameState.set_npc_flag(id, "last", String(pick_talk(def)[0]).get_slice(" ", 0))
	_end()


## `then: <conversation> | <checks> | <conversation> [file]` (any number): what the giver adds once the job is done, usually who
## needs Pip next. The first whose checks pass as the talk opens is said, in the same box.
static func more_lines(def: Dictionary, conv: String) -> Array[Dictionary]:
	for t: String in def.get("thens", []):
		var parts := t.split("|")
		if parts.size() < 3 or parts[0].strip_edges() != conv:
			continue
		var ok := true
		for chk in parts[1].split("+", false):
			ok = ok and QuestLog.passes(chk.strip_edges())
		if ok:
			var spec := parts[2].strip_edges()
			return DialogueBox.load_conversation(spec.get_slice(" ", 0), spec.get_slice(" ", 1) if spec.contains(" ") else DialogueBox.LINES_FILE)
	return []


const CHATS_FILE := "res://lines/chats.txt"


## The small talk that `def` has instead of the standing talk `conv`, or "" for `conv` itself (THE-330). Only the talks named in
## their `chats:` lead to one, and only once heard. Then <id>_1, <id>_2 ... of lines/chats.txt come in order, one a visit;
## when all have been heard, the standing talk takes its turn and they go round again. None while the murk is in the village.
static func next_chat(def: Dictionary, conv: String) -> String:
	var id := String(def.get("id", ""))
	if not String(def.get("chats", "")).split(" ", false).has(conv) or GameState.get_npc_flag(id, HEARD + conv) != true \
			or (QuestLog.passes("ch:wk_murk") and not QuestLog.passes("flag:wickwater_done")):
		return ""
	var turn := int(GameState.get_npc_flag(id, "chats", 0))
	GameState.set_npc_flag(id, "chats", turn + 1)
	var chat := "%s_%d" % [id, turn % (chat_count(id) + 1) + 1]
	return "" if DialogueBox.load_conversation(chat, CHATS_FILE).is_empty() else chat


## How many small talks `id` has in lines/chats.txt, numbered from 1.
static func chat_count(id: String) -> int:
	var n := 0
	while not DialogueBox.load_conversation("%s_%d" % [id, n + 1], CHATS_FILE).is_empty():
		n += 1
	return n


## Npc flag for a conversation Pip has heard, before its name.
const HEARD := "heard:"


## Whether `id` is somebody with something to say that Pip hasn't heard (QuestGuide's small speech bubble): new since he last
## spoke to them, and not a line somebody else has given him already. Bins and things he picks up never count.
func has_news(id: String) -> bool:
	var def: Dictionary = _npcs.get(id, {})
	if def.is_empty() or String(def.get("sets", "")).ends_with("_found"):
		return false
	var conv := String(pick_talk(def)[0]).get_slice(" ", 0)
	if conv == "" or conv == String(GameState.get_npc_flag(id, "last", "")):
		return false
	return not GameState.npcs.values().any(func(flags: Dictionary) -> bool: return flags.has(HEARD + conv))


## `scene: <conversation> | <cutscene>`: that conversation plays as a directed scene, the first time only. "" for a plain talk.
static func opening_of(def: Dictionary, conv: String) -> String:
	var parts := String(def.get("scene", "")).split("|", false)
	if parts.size() < 2 or parts[0].strip_edges() != conv:
		return ""
	var id := parts[1].strip_edges()
	return "" if GameState.get_flag("cutscene:" + id) else id


## A quest giver's opening (THE-292): the cutscene `id`, which `say`s their conversation itself. Cancel or Menu skips it: the
## quest starts all the same. The light it found comes back, whatever the scene did with it.
func _play_opening(id: String) -> void:
	GameState.set_flag("cutscene:" + id)
	var light: String = _host.get("_light_name")
	await _play_skippable(id)
	if String(_host.get("_light_name")) != light:
		_host.call("_apply_light", light)


## Plays a cutscene that Cancel or Menu may skip, with the hint that says so.
func _play_skippable(id: String) -> void:
	_opening = true
	_skip = false
	_skip_hint = ButtonHints.new()
	cinema.add_hint(_skip_hint)
	_skip_hint.show_hints([[ButtonHints.BACK, "Skip"]])
	_skip_hint.create_tween().tween_property(_skip_hint, "modulate:a", 0.0, 1.5).set_delay(6.0)
	await play(id)
	_opening = false
	_skip = false
	if is_instance_valid(_skip_hint):
		_skip_hint.queue_free()


func _input(event: InputEvent) -> void:
	if not _opening or event.is_echo() \
			or not (event.is_action_pressed("cancel") or event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel")):
		return
	get_viewport().set_input_as_handled()
	if _skip:
		return
	_skip = true
	var box := _said   # whoever waits for it lets go of it as it finishes
	if box != null and is_instance_valid(box):
		box.finished.emit()
		box.queue_free()


## `cue <words>`: waits for the line with those words in it, in the conversation `say ... &` left running. Goes straight on
## if it has been and gone, or the talk is over. `cue end` waits for the last line to be closed.
func _cue(words: String) -> void:
	var at := -1
	if _said != null and is_instance_valid(_said) and words != "end":
		at = _said.line_with(words)
		if at < 0:
			push_warning("Cutscene %s: nobody says '%s'" % [_cs_id, words])
			return
	while not _skip and _said != null and is_instance_valid(_said) and not _said.is_queued_for_deletion() and (at < 0 or _said.at_line() < at):
		await get_tree().process_frame
		if not is_inside_tree():
			return


## `lays: <conversation> | <thing> <thing> ...` (any number): as that conversation starts, Pip takes what he collected out of his pocket and
## lays it out one by one (LaidOut, LPR-14). It is gathered up when the talk ends.
func _lay_out(def: Dictionary, conv: String, to: Vector3) -> LaidOut:
	for line: String in def.get("all_lays", []):
		var lays := line.split("|", false)
		if lays.size() < 2 or lays[0].strip_edges() != conv or to == Vector3.INF:
			continue
		var out := LaidOut.new()
		_host.add_child(out)
		out.lay(_host, lays[1].strip_edges().split(" ", false), _host.get("_pip"), to)
		return out
	return null


## `music: <conversation> | <words> | <mood>` (any number): the band's music takes up `mood` (Cinema3D, `music`) with the line
## that has those words in it, and plays on after the talk until Pip walks away.
func _follow_music(def: Dictionary, conv: String, box: DialogueBox) -> void:
	for cue: String in def.get("music_cues", []):
		var parts := cue.split("|")
		if parts.size() < 3 or parts[0].strip_edges() != conv:
			continue
		var play := func(index: int) -> void:
			if box.text_at(index).contains(parts[1].strip_edges()):
				cinema.run("music", PackedStringArray([parts[2].strip_edges()]))
		box.line_shown.connect(play)
		play.call(0)


const SOUND_DB := -4.0


## `sound: res://a.ogg | res://b.ogg ...` on an npc block plays one of them, once, as Pip starts the talk (the woman in
## the bluebells, THE-245: an ethereal babble phrase, no words). Quietly ignored when the file is missing.
func _play_talk_sound(def: Dictionary) -> void:
	var opts: PackedStringArray = String(def.get("sound", "")).split("|", false)
	if opts.is_empty():
		return
	var path := opts[randi() % opts.size()].strip_edges()
	if not ResourceLoader.exists(path):
		return
	var pl := AudioStreamPlayer.new()
	pl.bus = _dream_bus()
	pl.stream = load(path) as AudioStream
	pl.volume_db = SOUND_DB
	pl.finished.connect(pl.queue_free)
	_host.add_child(pl)
	pl.play()


## `voice: <speaker>` with `sound:`: a phrase for each line of theirs instead of one for the whole talk, and `shows:` a
## number for each of those lines, how much of them Pip sees by then (BluebellGlade).
func _on_voice_line(index: int, box: DialogueBox, def: Dictionary) -> void:
	var who := String(def["voice"])
	if box.speaker_at(index) != who:
		return
	var nth := 0
	for i in index:
		nth += int(box.speaker_at(i) == who)
	var steps := String(def.get("shows", "")).split_floats("|", false)
	if not steps.is_empty():
		shows = steps[mini(nth, steps.size() - 1)]
	_play_talk_sound(def)


## The bus for voices from somewhere else: a long hall and two late echoes on top of what the recordings have.
static func _dream_bus() -> StringName:
	const NAME := &"Dream"
	if AudioServer.get_bus_index(NAME) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, NAME)
		AudioServer.set_bus_send(i, GameSettings.bus("Voice"))
		var echo := AudioEffectDelay.new()
		echo.tap1_delay_ms = 340.0
		echo.tap1_level_db = -9.0
		echo.tap2_delay_ms = 710.0
		echo.tap2_level_db = -15.0
		AudioServer.add_bus_effect(i, echo)
		var hall := AudioEffectReverb.new()
		hall.room_size = 0.92
		hall.damping = 0.35
		hall.spread = 1.0
		hall.wet = 0.38
		hall.dry = 0.8
		AudioServer.add_bus_effect(i, hall)
	return NAME


## A swirl-eyed villager wakes (Pip's fart reached them): the npc flag `woken` (the tracker and quest checks read it), their
## swirls go, and their `wake:` conversation plays once. False if they were awake already. THE-203.
func wake(id: String) -> bool:
	if GameState.get_npc_flag(id, "woken") == true:
		return false
	GameState.set_npc_flag(id, "woken", true)
	if _host.has_method("wake_visual"):
		_host.call("wake_visual", id)
	var spec: String = _npcs.get(id, {}).get("wake", "")
	if spec != "" and not busy:
		busy = true
		var at := _where(id)
		if at != Vector3.INF:
			_look_pip_at(at)
		var box := DialogueBox.open(get_tree(), spec.get_slice(" ", 0), _box_top,
				spec.get_slice(" ", 1) if spec.find(" ") > 0 else DialogueBox.LINES_FILE)
		if box != null:
			await box.finished
		_end()
	return true


## The `on_set` effects of an npc block for `flag`, run the first time a talk sets it: `count:<counter>` adds 1 to an
## int flag (a quest step checks `flag:<counter>:3`), `item:<id>[:n]` and `pebbles:<n>` are rewards,
## `take:<id>[:n]` takes a carried thing back.
static func apply_on_set(def: Dictionary, flag: String) -> void:
	for line: String in def.get("on_sets", []):
		var parts := line.split("|")
		if parts[0].strip_edges() != flag:
			continue
		for i in range(1, parts.size()):
			var eff := parts[i].strip_edges().split(":")
			match eff[0]:
				"count":
					GameState.set_flag(eff[1], int(GameState.get_flag(eff[1], 0)) + 1)
				"item":
					Inventory.ensure_started()
					GameState.add_item(eff[1], int(eff[2]) if eff.size() > 2 else 1)
				"take":
					GameState.remove_item(eff[1], int(eff[2]) if eff.size() > 2 else 1)
				"pebbles":
					GameState.pebbles += int(eff[1])
				_:
					push_warning("story npc %s: unknown on_set effect '%s'" % [def.get("id", "?"), parts[i]])


## Pip searches a rubbish bin (BinSearch): his grumble when one is due, then what he found. Words: lines/bins.txt.
func _search_bin(id: String) -> void:
	busy = true
	var at := _where(id)
	if at != Vector3.INF:
		_look_pip_at(at)
	if BinDweller.has_scene(id):
		var visit := BinDweller.new()
		add_child(visit)
		await visit.run(_host, _host.call("npc_entry", id), id, _box_top)
		visit.queue_free()
		_end()
		return
	for conv: String in BinSearch.search(id)["convs"]:
		var box := DialogueBox.open(get_tree(), conv, _box_top, BinSearch.FILE)
		if box != null:
			await box.finished
	_end()


## Which conversation Talk plays for an npc block, and the flag it sets: [spec, flag]. The first `case` whose checks
## all pass (QuestLog checks joined with +), else `again` once `sets` is flagged, else `talk` (which sets `sets`).
static func pick_talk(def: Dictionary) -> PackedStringArray:
	for c: String in def.get("cases", []):
		var parts := c.split("|")
		if parts.size() < 2:
			push_warning("story npc %s: case needs '<check> | <conversation>': '%s'" % [def.get("id", "?"), c])
			continue
		var ok := true
		for chk in parts[0].split("+", false):
			if not QuestLog.passes(chk.strip_edges()):
				ok = false
				break
		if ok:
			return PackedStringArray([parts[1].strip_edges(), parts[2].strip_edges() if parts.size() > 2 else ""])
	var flag: String = def.get("sets", "")
	if flag != "" and GameState.get_flag(flag) and def.get("again", "") != "":
		return PackedStringArray([def["again"], flag])
	return PackedStringArray([def.get("talk", ""), flag])


# --- Chapter links ----------------------------------------------------------------------------------------------

## A chapter's link talk has opened.
signal link_opened(chapter: String)

const LINK_PAUSE := 1.2   # seconds Pip is free before a link opens, so it doesn't land on the press that closed the last talk
var _free_s := 0.0

## Off in the probes that jump about the story, so a link talk doesn't open in the middle of them.
var links_on := true


## Called by the host every so often, before the triggers (which wait while this returns true): a chapter that has just opened says why it follows from the
## last one (its `link:` in lines/story.txt), once per save, as soon as Pip is free. An older save hears the link of the
## chapter it is in, and no others.
func check_link() -> bool:
	if not links_on:
		return false
	var spec := StorySpine.pending_link()
	if spec == "":
		return false
	if not busy and _free_s >= LINK_PAUSE:
		link_opened.emit(String(StorySpine.current()["id"]))
		StorySpine.mark_linked()
		say(spec)
	return true


# --- Triggers and cutscenes -------------------------------------------------------------------------------------

## Called by the host every so often with Pip's ground position: starts the first trigger Pip stands in whose cutscene
## hasn't played yet (once per save: the flag `cutscene:<name>`, as on the painted screens).
func check_triggers(pip: Vector2) -> void:
	if busy:
		return
	for t: Dictionary in read_triggers():
		if not _due(t):
			continue
		var at: PackedStringArray = String(t.get("at", "0,0")).split(",")
		if pip.distance_to(Vector2(float(at[0]), float(at[1]))) > float(t.get("radius", 6.0)):
			continue
		_start_trigger(t)
		return


## Whether a trigger's cutscene is still to play and may play now, leaving aside where Pip is.
func _due(t: Dictionary) -> bool:
	var cs: String = t.get("cutscene", "")
	if cs == "" or GameState.get_flag("cutscene:" + cs):
		return false
	for chk in String(t.get("when", "")).split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return false  # its story chapter hasn't opened (lines/story.txt)
	var quiet := float(t.get("quiet", 0.0))
	if quiet > 0.0 and not (links_on and _free_s >= quiet and _host.call("free_to_chat") and not _host.call("road_chatting")):
		return false  # it waits for a lull
	var need: String = t.get("needs", "")
	return need == "" or _where(need) != Vector3.INF   # that NPC's chunk has to be built


func _start_trigger(t: Dictionary) -> void:
	var cs: String = t["cutscene"]
	GameState.set_flag("cutscene:" + cs)
	if t.get("moment", "") == "yes":
		await _play_skippable(cs)
	else:
		await play(cs)


func read_triggers() -> Array[Dictionary]:
	return _triggers


## Runs cutscene `id` from lines/cutscenes.txt. Steps: camera, walk Pip, face Pip, say, box, wait, fade, flag, quest and
## spoken lines; the rest go to Cinema3D. `zoom` is 2D only and skipped, so a cutscene can be shared with a painted screen.
func play(id: String, path := Cutscene.FILE) -> void:
	var steps := Cutscene.load_script(id, path)
	if steps.is_empty():
		push_warning("No cutscene '%s' in %s" % [id, path])
		return
	busy = true
	_playing += 1
	_cs_id = id
	_host.set("_cam_follow", false)
	_said = null
	var at := 0
	while at < steps.size() and not _skip:
		var step := steps[at]
		if step.verb == "line":
			var lines: Array[Dictionary] = []
			while at < steps.size() and steps[at].verb == "line":
				var said := steps[at]
				var answers: Array[Dictionary] = []
				for one: Dictionary in said.get("choices", []):
					answers.append({"text": one.text, "goto": ""})   # the flag is ours: the box would look for a talk by that name
				lines.append({"speaker": said.speaker, "expression": said.expression, "mood": said.mood, "text": said.text,
					"choices": answers})
				at += 1
			var box := Cutscene.make_box(lines, _box_top)
			box.chose.connect(_answered.bind(box, steps.slice(at - lines.size(), at)))
			get_tree().current_scene.add_child(box)
			if cinema.dream != null:
				var her := npc_def(BluebellGlade.WOMAN)
				box.line_shown.connect(_on_voice_line.bind(box, her))
				_on_voice_line(0, box, her)
			_said = box
			await box.finished
			if not is_inside_tree():
				return
			_said = null
			continue
		if step.verb == "if":
			at = at + 1 if _holds(step.args) else _past_end(steps, at)
			continue
		if step.together:
			_run(step)
		elif _opening:
			await _run_or_skip(step)
		else:
			await _run(step)
		if not is_inside_tree():  # the place was left in the middle of it (a load)
			return
		if not _skip:
			at += 1
	if not _skip:
		await _cue("end")   # a `say ... &` still being read
	_said = null
	if not is_inside_tree():
		return
	if _skip:
		_playing += 1
		drive = Vector2.ZERO
		await _fade_to(1.0, 0.25)
		if not is_inside_tree():
			return
		_settle(steps.slice(at))
		cinema.drop_music(1.0)
	await _clear_painted(0.6 if not _skip else 0.0)
	cinema.end()
	await _camera_follow(0.8 if not _skip else 0.0)
	if _fade.color.a > 0.0:
		await _fade_to(0.0, 0.5)
	drive = Vector2.ZERO
	_end()
	cutscene_finished.emit(id)


## An answer picked in a scene (`> words -> flag` under a line): its flag goes up and the other answers' come down, so telling
## the story again can change it.
func _answered(index: int, _conversation: String, box: DialogueBox, said: Array[Dictionary]) -> void:
	var answers: Array = said[box.at_line()].get("choices", [])
	for i in answers.size():
		var flag := String(answers[i].goto)
		if flag != "":
			GameState.set_flag(flag, i == index)
			if i == index:
				var line := said[box.at_line()]
				Canon.note(flag, line.speaker, line.text, answers[i].text)


## `if <check> [<check> ...]`: every check passes (QuestLog's; a plain word is a flag, and "!" turns it round).
static func _holds(checks: PackedStringArray) -> bool:
	for c in checks:
		var no := c.begins_with("!")
		var bare := c.trim_prefix("!")
		if QuestLog.passes(bare if bare.contains(":") else "flag:" + bare) == no:
			return false
	return true


## The step after the `end` that closes the `if` at `at`.
static func _past_end(steps: Array[Dictionary], at: int) -> int:
	var deep := 0
	for i in range(at, steps.size()):
		if steps[i].verb == "if":
			deep += 1
		elif steps[i].verb == "end":
			deep -= 1
			if deep == 0:
				return i + 1
	push_warning("Cutscene: an `if` with no `end`")
	return steps.size()


## Waits for a step, or for the press that skips the rest.
func _run_or_skip(step: Dictionary) -> void:
	var over := [false]
	(func() -> void:
		await _run(step)
		over[0] = true).call()
	while not over[0] and not _skip:
		await get_tree().process_frame
		if not is_inside_tree():
			return


## What a skipped scene would still have changed in the story, and the light it would have left.
func _settle(rest: Array[Dictionary]) -> void:
	var light := PackedStringArray()
	for step in rest:
		if step.verb in ["flag", "quest", "item", "behind"]:
			_run(step)
		elif step.verb == "light" and not (step.args as PackedStringArray).is_empty():
			light = PackedStringArray([step.args[0]])
	if not light.is_empty():
		cinema.run("light", light)


func _run(step: Dictionary) -> void:
	var args: PackedStringArray = step.args
	match step.verb:
		"camera":
			await _clear_painted(0.6)
			cinema.stop_camera()
			if args.size() > 0 and args[0] == "follow":
				await _camera_follow(_num(args, 1, 1.0))
			elif args.size() > 0:
				var p := _point(args[0])
				if p != Vector3.INF:
					await _camera_to(p, _num(args, 1, 1.5))
		"walk":
			await _walk(args)
		"face":
			if args.size() >= 2 and args[0].to_lower() == "pip":
				var to := _point(args[1])
				if to != Vector3.INF:
					_look_pip_at(to)
			elif args.size() >= 2:
				await cinema.turn(args[0], _point(args[1]), _num(args, 2, 0.5))
		"cue":
			await _cue(" ".join(args))
		"say":
			if args.size() > 0:
				var box := DialogueBox.open(get_tree(), args[0], _box_top, args[1] if args.size() > 1 else DialogueBox.LINES_FILE)
				if box != null:
					_said = box
					await box.finished
		"box":
			_box_top = args.size() > 0 and args[0] == "top"
		"wait":
			await get_tree().create_timer(_num(args, 0, 1.0)).timeout
		"fade":
			await _fade_to(1.0 if args.size() > 0 and args[0] == "out" else 0.0, _num(args, 1, 0.6), args[2] if args.size() > 2 else "")
		"flag":
			if args.size() > 0:
				GameState.set_flag(args[0])
		"quest":
			if args.size() > 0:
				QuestLog.start(args[0])
		"fart":
			if _host.has_method("let_fart"):
				_host.call("let_fart")
				await get_tree().create_timer(1.2).timeout
		"mark":
			# A named camera mark (docs/recipes/cinematic-polish.md). Does nothing in play; the capture runner saves the view.
			# `mark <name> <point> <dist> <yaw> <pitch>` first glides the camera to that exact view (degrees), the view a painter is given.
			if args.size() >= 5:
				var mp := _point(args[1])
				if mp != Vector3.INF:
					var yaw := deg_to_rad(float(args[3]))
					var pitch := deg_to_rad(float(args[4]))
					var focus := mp + Vector3(0, 1.0, 0)
					await _glide(focus, focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(args[2]), 1.0)
			if args.size() > 0 and _host.has_method("cutscene_mark"):
				await _host.call("cutscene_mark", args[0])
			if args.size() > 0:
				await _show_painted(args[0], 1.2)
		"wake":
			for who in args:
				await wake(who)
		"zoom", "end":
			pass  # 2D only, and the end of an `if` that held
		_:
			await cinema.run(step.verb, args)


## A point in the world: "x,z" metres, "Pip", the id of a story NPC, or metres from one ("mistle+1.5,-2"). Vector3.INF if it
## can't be found.
func _point(text: String) -> Vector3:
	if text.find("+") > 0:
		var from := _point(text.get_slice("+", 0))
		var by := text.get_slice("+", 1).split(",")
		if from == Vector3.INF or by.size() < 2:
			return Vector3.INF
		var to := Vector2(from.x + float(by[0]), from.z + float(by[1]))
		return Vector3(to.x, float(_host.call("stand_y", to.x, to.y)), to.y)
	if text.to_lower() == "pip":
		return (_host.get("_pip") as Node3D).position
	if text.find(",") > 0:
		var xy := text.split(",")
		var x := float(xy[0])
		var z := float(xy[1])
		return Vector3(x, float(_host.call("stand_y", x, z)), z)
	return _where(text)


func _where(id: String) -> Vector3:
	var cast := cinema.cast_position(id)
	if cast != Vector3.INF:
		return cast
	return _host.call("npc_position", id)


func _look_pip_at(to: Vector3) -> void:
	var pip: Node3D = _host.get("_pip")
	var d := to - pip.position
	if Vector2(d.x, d.z).length() > 0.01:
		pip.rotation.y = atan2(d.x, d.z)


## walk Pip <point>: Pip steps there through the host's own movement (so blockers and slopes apply). Towards a character
## he stops beside them. Gives up after a few seconds, so a villager in the way can't hang a cutscene.
func _walk(args: PackedStringArray) -> void:
	if args.size() < 2 or args[0].to_lower() != "pip":
		return
	var to := _point(args[1])
	if to == Vector3.INF:
		return
	if args[1].find(",") < 0 and args[1].to_lower() != "pip":
		var stand: Vector3 = _host.call("npc_stand", args[1])  # a person's talking spot (not behind their stall)
		if stand != Vector3.INF:
			to = stand
	var pip: Node3D = _host.get("_pip")
	var stop := ARRIVE if args[1].find(",") > 0 else 0.4
	var waited := 0.0
	var mine := _playing
	while waited < 8.0:
		var d := Vector2(to.x - pip.position.x, to.z - pip.position.z)
		if d.length() <= stop:
			break
		drive = d.normalized()
		await get_tree().physics_frame
		if not is_inside_tree() or mine != _playing:
			return
		waited += get_physics_process_delta_time()
	drive = Vector2.ZERO
	_look_pip_at(to)


# --- Camera and fade --------------------------------------------------------------------------------------------

## Glides the camera to look at `point`, from the side the player's camera is on.
func _camera_to(point: Vector3, secs: float) -> void:
	var yaw: float = _host.get("_cam_yaw")
	var pitch: float = _host.get("_cam_pitch_eff")
	var focus := point + Vector3(0, 1.0, 0)
	await _glide(focus, focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 9.0, secs)


## Hands the camera back to the host: glides to where it would be behind Pip, then the follow camera goes on.
func _camera_follow(secs: float) -> void:
	var pip: Node3D = _host.get("_pip")
	var yaw: float = _host.get("_cam_yaw")
	var pitch: float = _host.get("_cam_pitch_eff")
	var focus := pip.position + Vector3(0, 1.0, 0)
	var unit := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	# the follow camera lets go first (a scene may already have handed back with `camera follow`), or the two fight over it,
	# and the glide ends where that camera will stand: pulled in if there is a wall behind him
	_host.set("_cam_follow", false)
	var dist: float = _host.call("_camera_reach", focus, unit, float(_host.get("_cam_dist")))
	await _glide(focus, focus + unit * dist, secs)
	_host.set("_cam_dist", dist)
	_host.set("_cam_follow", true)


func _glide(focus: Vector3, goal: Vector3, secs: float) -> void:
	var cam: Camera3D = _host.get("_cam")
	var from_pos := cam.position
	var from_fov := cam.fov
	var from_look: Vector3 = _host.get("_cam_focus")
	if from_look == Vector3.INF:
		from_look = focus
	if secs > 0.0:
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_method(func(t: float) -> void:
			cam.position = from_pos.lerp(goal, t)
			cam.fov = lerpf(from_fov, 46.0, t)
			cam.look_at(from_look.lerp(focus, t), Vector3.UP), 0.0, 1.0, secs)
		await tw.finished
	cam.position = goal
	cam.look_at(focus, Vector3.UP)
	_host.set("_cam_focus", focus)


## Route B: if a painted still exists for this mark (assets/cinematics/<cutscene>/<mark>.jpg, painted from the screenshot taken
## at exactly this camera pose), it crossfades over the low-poly view. Without one, a mark does nothing.
func _show_painted(mark_name: String, secs: float) -> void:
	var path := "res://assets/cinematics/%s/%s.jpg" % [_cs_id, mark_name]
	if _host.get("_capture") == true:
		return  # re-shooting the reference views must never see the painted ones
	if not ResourceLoader.exists(path):
		return
	await _clear_painted(0.0)
	_painted = TextureRect.new()
	_painted.texture = load(path)
	_painted.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_painted.stretch_mode = TextureRect.STRETCH_SCALE
	_painted.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painted.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painted.modulate.a = 0.0
	_fade.get_parent().add_child(_painted)
	_fade.get_parent().move_child(_painted, _fade.get_index())  # under the black fade
	_show_people()
	var tw := create_tween()
	tw.tween_property(_painted, "modulate:a", 1.0, secs)
	await tw.finished


## A second camera in a transparent SubViewport sees only the characters (render layer 2) and is drawn over the painted still,
## so Pip and the villagers keep moving in front of it. No depth mask yet: they are never hidden behind painted objects.
func _show_people() -> void:
	_set_people_layer(true)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.transparent_bg = true
	sv.handle_input_locally = false
	svc.add_child(sv)
	_people_cam = Camera3D.new()
	_people_cam.cull_mask = 1 << (PEOPLE_LAYER - 1)
	sv.add_child(_people_cam)
	_fade.get_parent().add_child(svc)
	_fade.get_parent().move_child(svc, _fade.get_index())
	_people = svc
	_sync_people_cam()


func _sync_people_cam() -> void:
	var cam: Camera3D = _host.get("_cam")
	if _people_cam != null and is_instance_valid(_people_cam) and cam != null:
		_people_cam.global_transform = cam.global_transform
		_people_cam.fov = cam.fov
		_people_cam.near = cam.near
		_people_cam.far = cam.far
		_people_cam.current = true


func _process(delta: float) -> void:
	_free_s = 0.0 if busy else _free_s + delta
	if _people != null:
		_sync_people_cam()


func _set_people_layer(on: bool) -> void:
	var roots: Array[Node] = [_host.get("_pip")]
	for n: Dictionary in _host.get("_active_npcs"):
		for key in ["node", "swirl_node"]:
			if n.has(key) and is_instance_valid(n[key]):
				roots.append(n[key])
	for r in roots:
		if r == null:
			continue
		var all: Array[Node] = r.find_children("*", "VisualInstance3D", true, false)
		if r is VisualInstance3D:
			all.append(r)
		for v in all:
			var vi := v as VisualInstance3D
			if on:
				vi.layers |= 1 << (PEOPLE_LAYER - 1)
			else:
				vi.layers &= ~(1 << (PEOPLE_LAYER - 1))


func _clear_painted(secs: float) -> void:
	if _painted == null or not is_instance_valid(_painted):
		return
	if secs > 0.0:
		var tw := create_tween()
		tw.tween_property(_painted, "modulate:a", 0.0, secs)
		await tw.finished
	_painted.queue_free()
	_painted = null
	if _people != null:
		_people.queue_free()
		_people = null
		_people_cam = null
		_set_people_layer(false)


## `how`: "" the black fade, or a way out and in kept for the odd big moment: "wash" (watercolour soaks in, the blue of
## bluebells) or "swirl" (the picture twists and drowns in murk). Whatever covers the picture, a plain fade can lift it.
func _fade_to(alpha: float, secs: float, how := "") -> void:
	if _fade_tw != null:
		_fade_tw.kill()
	_fade_tw = create_tween()
	if how in WAYS and DisplayServer.get_name() != "headless":
		var mat := _fade.material as ShaderMaterial
		if mat == null:
			mat = ShaderMaterial.new()
			mat.shader = ScreenChanger.TRANSITION
			mat.set_shader_parameter("progress", 1.0 if _fade.color.a > 0.5 else 0.0)
			_fade.material = mat
		mat.set_shader_parameter("mode", 1 if how == "wash" else 2)
		mat.set_shader_parameter("view", _fade.size)
		mat.set_shader_parameter("paper", WAYS["wash"])
		mat.set_shader_parameter("pigment", WASH_EDGE)
		mat.set_shader_parameter("murk_colour", WAYS["swirl"])
		_fade.color = Color(WAYS[how], 1.0)   # the shader paints over it; this is for a plain fade after it
		_fade_tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v),
				float(mat.get_shader_parameter("progress")), alpha, maxf(secs, 0.01))
		await _fade_tw.finished
		if alpha <= 0.0:
			_fade.material = null
			_fade.color = Color(0, 0, 0, 0)
		return
	if _fade.material != null:
		_fade.color.a = float((_fade.material as ShaderMaterial).get_shader_parameter("progress"))
		_fade.material = null
	elif _fade.color.a <= 0.0:
		_fade.color = Color(0, 0, 0, 0)
	_fade_tw.tween_property(_fade, "color:a", alpha, maxf(secs, 0.01))
	await _fade_tw.finished


static func _num(args: PackedStringArray, i: int, fallback: float) -> float:
	return float(args[i]) if args.size() > i and args[i].is_valid_float() else fallback
