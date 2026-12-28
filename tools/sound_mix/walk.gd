extends "res://scripts/wickwater_3d.gd"
## Measures the mix: Pip wanders Wickwater's squares, going from one villager to the next, while every bus is recorded and
## what is being said is counted. docs/recipes/sound-mix.md says how to run it (measure.sh) and read it.
##   godot --headless --path . res://tools/sound_mix/walk.tscn -- --out=<dir> --squares=A,E [--secs=25] [--call] [--talk]

const BUSES: Array[String] = ["Master", "Music", "Ambience", "Effects", "Chatter", "Voice"]
const PACE := 3.2       ## metres a second
const LOOK := 0.1

var _out := ""
var _tapes := {}
var _ticks := 0
var _voiced := {}       ## who -> ticks they were heard
var _any := 0
var _over := 0          ## ticks with two voices or more at once
var _words := 0         ## ticks with words over a head in the picture
var _words_sum := 0
var _words_most := 0
var _whose := {}        ## what kind of words -> ticks
var _met := {}
var _marks := {}        ## what happened when, in seconds of tape


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _go() -> void:
	seed(int(_arg_value("--seed=")))
	_out = _arg_value("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	for flag: String in ["lm_welcomed", "firefly_joined", "ch:wk_arrive"]:
		GameState.set_flag(flag)
	var secs := float(_arg_value("--secs=")) if _arg_value("--secs=") != "" else 25.0
	var where := _arg_value("--squares=").split(",", false)
	await _stand_in(where[0])
	district_music.held = true   # one song all the way, so two walks can be set side by side
	Music.ensure(self).play_track_once("res://assets/music/estuary/track.json", 0.5)
	await get_tree().create_timer(4.0).timeout
	for bus in BUSES:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			_tapes[bus] = AudioEffectRecord.new()
			AudioServer.add_bus_effect(i, _tapes[bus])
			(_tapes[bus] as AudioEffectRecord).set_recording_active(true)
	for id in where:
		if id != where[0]:
			await _stand_in(id)
		await _wander(id, secs)
	if "--call" in OS.get_cmdline_user_args():
		await _a_call()
	if "--talk" in OS.get_cmdline_user_args():
		await _a_talk()
	for bus: String in _tapes:
		(_tapes[bus] as AudioEffectRecord).set_recording_active(false)
		(_tapes[bus] as AudioEffectRecord).get_recording().save_to_wav("%s/%s.wav" % [_out, bus])
	var said := {}
	for who: String in _voiced:
		said[who] = _voiced[who] * LOOK
	print("MIX ", JSON.stringify({"squares": where, "secs": _ticks * LOOK, "voice_secs": _any * LOOK, "two_at_once_secs": _over * LOOK, "by": said,
			"words_secs": _words * LOOK, "words_mean": float(_words_sum) / maxi(_ticks, 1), "words_most": _words_most, "words_by": _whose, "marks": _marks}))
	get_tree().quit()


func _stand_in(id: String) -> void:
	var c: Vector2 = squares[id]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	_cam_focus = Vector3.INF
	await _wait_ready([id] as Array[String], 60.0)


## From one villager of the square to the next, stopping a moment by each, and a hello to every third.
func _wander(id: String, secs: float) -> void:
	var c: Vector2 = squares[id]["c"]
	var left := secs
	var turn := 0
	while left > 0.0:
		var to := c + Vector2.from_angle(randf() * TAU) * float(squares[id]["r"]) * 0.6
		var best := INF
		for n: Dictionary in _active_npcs:
			var at := Vector2(n["pos"].x, n["pos"].z)
			if at.distance_to(c) < float(squares[id]["r"]) + 6.0 and not _met.has(n.get("node", n)) and at.distance_to(_at()) < best:
				best = at.distance_to(_at())
				to = at
		for n: Dictionary in _active_npcs:
			if Vector2(n["pos"].x, n["pos"].z) == to:
				_met[n.get("node", n)] = true
		while left > 0.0 and _at().distance_to(to) > 1.6:
			var step := _at().move_toward(to, PACE * LOOK)
			_pip.position = Vector3(step.x, _ground_y(step.x, step.y), step.y)
			await _listen()
			left -= LOOK
		turn += 1
		if turn % 3 == 0:
			_react.hello_near(_at())
		for i in 25:
			await _listen()
			left -= LOOK


func _at() -> Vector2:
	return Vector2(_pip.position.x, _pip.position.z)


## Pip and Firefly are chatting when somebody shouts for him, twice.
func _a_call() -> void:
	_marks["call"] = _ticks * LOOK
	var caller := Babble.new()
	caller.set(&"rank", 3)   # SoundMix.Rank.CALL; by number, so the walk also runs on a copy of the game from before there was one
	add_child(caller)
	_firefly.chat._babble.say("Firefly", "Look at that. Somebody has polished the cobbles, and only the ones they stand on themselves.")
	for i in 15:
		await _listen()
	for shout in 2:
		caller.say("villager", "Help! Over here! Help! I'm stuck!", "scared")
		for i in 35:
			await _listen()
	caller.queue_free()


## A talk with two voices, each line read at a player's pace.
func _a_talk() -> void:
	_marks["talk"] = _ticks * LOOK
	var box := DialogueBox.open(get_tree(), "dv_arrive", false, "res://lines/divide.txt")
	while is_instance_valid(box) and box.is_inside_tree():
		for i in 45:
			await _listen()
		if is_instance_valid(box):
			box._next()


func _listen() -> void:
	await get_tree().create_timer(LOOK).timeout
	_ticks += 1
	var now := {}
	for p: Node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		var a := p as AudioStreamPlayer
		if a.playing and a.bus in [&"Voice", &"Chatter", &"Call"] and a.volume_db > -40.0:
			var of := a.get_parent()
			now["%s/%s" % [of.get_parent().get_script().get_global_name() if of is Babble and of.get_parent().get_script() != null else "pip", of.get_class()]] = true
	for who: String in now:
		_voiced[who] = int(_voiced.get(who, 0)) + 1
	_any += int(not now.is_empty())
	_over += int(now.size() > 1)
	var words := 0
	for l: Node in get_tree().get_nodes_in_group(&"speech"):
		if l is Label3D and (l as Label3D).is_visible_in_tree() and (l as Label3D).text != "" and _cam.is_position_in_frustum((l as Label3D).global_position):
			words += 1
			var kind := _kind_of(l as Label3D)
			_whose[kind] = int(_whose.get(kind, 0)) + 1
	_words += int(words > 0)
	_words_sum += words
	_words_most = maxi(_words_most, words)


func _kind_of(l: Label3D) -> String:
	if l == _bark3d:
		return "passer-by to Pip"
	if l.get_parent() is RoadChat:
		return "Pip and Firefly"
	if _routines._bubbles.has(l):
		return "villagers to each other"
	if _react._labels.has(l) or l == _react._pip_label:
		return "hellos"
	return "other: " + l.text.left(30)
