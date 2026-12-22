extends Node
## A monkey at the keyboard in Wickwater (THE-264). It presses every button on the pad and the keyboard at random beside the
## things Pip can use, pulls the pad out, alt-tabs, resizes the window, makes the game hitch and loads saves. After each
## burst it stops and plays nicely: backs out of whatever is open, and then Pip must be free, on the ground and able to
## walk. Anything else is a FAIL, as is any script error (they are printed by Godot itself).
##   godot --headless --fixed-fps 60 --path . res://tools/break_probe/monkey.tscn -- --bot --as-gift --seed=1
##     [--bursts=20] [--chapter=wk_festival] [--no-load] [--only=person|trigger|game|door]
## Each seed is a different monkey. Run some side by side, each with its own XDG_DATA_HOME.

const WORLD := "res://scenes/wickwater_3d.tscn"
const KEYS: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_E, KEY_SPACE, KEY_ENTER, KEY_Q,
	KEY_SHIFT, KEY_C, KEY_ESCAPE, KEY_TAB, KEY_M, KEY_J, KEY_N, KEY_Y, KEY_R, KEY_X, KEY_BACKSPACE, KEY_F, KEY_V, KEY_B, KEY_Z]
const PAD: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_BACK, JOY_BUTTON_START,
	JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_UP,
	JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const BURST := 25.0      ## game seconds of mashing
const CALM := 240.0      ## game seconds a scene may take to let go of him when nobody is being silly

var _rng := RandomNumberGenerator.new()
var _bursts := 20
var _chapter := ""
var _loads := true
var _only := ""
var _fails := 0
var _did: Array[String] = []   # what was pressed lately, for a FAIL
var _t := 0.0


func _ready() -> void:
	var the_seed := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			the_seed = a.trim_prefix("--seed=").to_int()
		elif a.begins_with("--bursts="):
			_bursts = a.trim_prefix("--bursts=").to_int()
		elif a.begins_with("--chapter="):
			_chapter = a.trim_prefix("--chapter=")
		elif a == "--no-load":
			_loads = false
		elif a.begins_with("--only="):
			_only = a.trim_prefix("--only=")
	_rng.seed = the_seed
	seed(the_seed)
	SaveGame.folder = "user://monkey_%d/" % the_seed
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _process(delta: float) -> void:
	_t += delta


func _fail(what: String) -> void:
	_fails += 1
	print("MONKEY FAIL ", what, "\n    after: ", ", ".join(_did.slice(-25)), "\n    ", _state())


func _note(what: String) -> void:
	_did.append(what)
	if _did.size() > 60:
		_did = _did.slice(-30)


func _world() -> Node:
	var s := get_tree().current_scene
	return s if s != null and s.has_method("save_spot") else null


func _is_town(w: Node) -> bool:
	return w != null and w.has_method("let_fart")


func _state() -> String:
	var w: Variant = _world()
	var out := "scene %s, paused %s, changing %s, time x%.2f, box %s, menu %s, card %s, link %s" % [
			get_tree().current_scene.scene_file_path.get_file() if get_tree().current_scene != null else "none", get_tree().paused,
			ScreenChanger.busy, Engine.time_scale, DialogueBox.is_open(get_tree()), PauseMenu.is_open, MinigameAssist.is_open(), MinigameLink.active()]
	if _is_town(w):
		out += ", story busy %s (%s), room %s, int busy %s, starting %s, leaving %s, fart %.1f, greeting %s, place game %s, follow %s, Pip %s, chapter %s" % [
				w._story.busy, w._story._cs_id, w._interior_open, w._int_busy, w._starting, w._leaving, w._fart_t, w._greeting, w.place_game,
				w._cam_follow, w._pip.position if w._pip != null else Vector3.INF, StorySpine.current().get("id", "")]
	if PauseMenu.is_open:
		out += "\n    menu page %s busy %s" % [PauseMenu.page, PauseMenu._busy]
	out += "\n    on the root: " + ", ".join(get_tree().root.get_children().map(func(n: Node) -> String:
			return "%s%s" % [n.name, " (%s)" % n.get_script().resource_path.get_file() if n.get_script() != null else ""]))
	return out


# --- Pressing things ----------------------------------------------------------------------------------------------

func _wait(seconds: float) -> void:
	var until := _t + seconds
	while _t < until:
		await get_tree().process_frame


func _key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


func _button(b: JoyButton, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	ev.pressed = down
	ev.pressure = 1.0 if down else 0.0
	Input.parse_input_event(ev)


func _stick(axis: JoyAxis, to: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = to
	Input.parse_input_event(ev)


func _tap(code: Key, held := 0.06) -> void:
	_key(code, true)
	await _wait(held)
	_key(code, false)
	await _wait(0.04)


func _mischief() -> void:
	var roll := _rng.randf()
	var held := _rng.randf_range(0.02, 0.35)
	if roll < 0.55:
		var code := KEYS[_rng.randi() % KEYS.size()]
		_note(OS.get_keycode_string(code))
		await _tap(code, held)
	elif roll < 0.8:
		var b := PAD[_rng.randi() % PAD.size()]
		_note("pad %d" % b)
		_button(b, true)
		await _wait(held)
		_button(b, false)
	elif roll < 0.88:
		var axis := (_rng.randi() % 4) as JoyAxis
		_note("stick %d" % axis)
		_stick(axis, _rng.randf_range(-1.0, 1.0))
		await _wait(held * 3.0)
		_stick(axis, 0.0)
	elif roll < 0.91:
		_note("pad out")
		ButtonHints.on_pad = true
		ButtonHints._known = true
		Input.joy_connection_changed.emit(0, false)
		await _wait(0.1)
		Input.joy_connection_changed.emit(0, true)
	elif roll < 0.94:
		_note("alt-tab")
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		await _wait(held * 3.0)
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	elif roll < 0.96:
		_note("resize")
		get_window().size = [Vector2i(640, 360), Vector2i(1280, 1024), Vector2i(2560, 1080), Vector2i(1920, 1080)][_rng.randi() % 4]
	elif roll < 0.975:
		_note("hold Esc")
		await _tap(KEY_ESCAPE, 1.0)
	elif roll < 0.985 and _loads:
		var ok := SaveGame.load_slot(SaveGame.latest()) if SaveGame.has_any() else false
		_note("load %s" % ok)
	else:
		_note("several at once")
		for i in 6:
			_key(KEYS[(_rng.randi() + i) % KEYS.size()], true)
		await _wait(held)
		for code in KEYS:
			_key(code, false)


## Lets go of everything.
func _hands_off() -> void:
	for code in KEYS:
		_key(code, false)
	for b in PAD:
		_button(b, false)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		_stick(axis, 0.0)


# --- Playing nicely -----------------------------------------------------------------------------------------------

## Backs out of whatever is open the way a player would. True once Pip is free.
func _settle() -> bool:
	_hands_off()
	var until := _t + CALM
	var turn := 0
	while _t < until:
		await _wait(0.3)
		var w: Variant = _world()
		if w != null and not (w.save_spot() as Dictionary).is_empty() and not get_tree().paused and not ScreenChanger.busy \
				and not DialogueBox.is_open(get_tree()):
			await _wait(1.6)   # a link talk opens after a moment
			w = _world()
			if w != null and not (w.save_spot() as Dictionary).is_empty() and not get_tree().paused and not ScreenChanger.busy:
				return true
			continue
		if w == null and not ScreenChanger.busy and not MinigameLink.active() and get_tree().current_scene != null:
			print("MONKEY left the town for ", get_tree().current_scene.scene_file_path)   # the road out, or the credits
			return true
		turn += 1
		if MinigameLink.active() and not get_tree().paused:
			await _tap(KEY_ESCAPE, 1.0)
		elif get_tree().paused:
			await _tap(KEY_ESCAPE)
		else:
			await _tap(KEY_E if turn % 3 != 0 else KEY_ESCAPE)
	return false


## Pip must be able to walk somewhere, and stand on walkable ground.
func _check_free() -> void:
	var w: Variant = _world()
	if not _is_town(w):
		return
	if absf(Engine.time_scale - 1.0) > 0.01:
		await _wait(0.5)
		if absf(Engine.time_scale - 1.0) > 0.01:
			_fail("time runs at %.2f" % Engine.time_scale)
	var from: Vector3 = w._pip.position
	if not from.is_finite():
		_fail("Pip is nowhere")
		return
	if absf(from.y - w._ground_y(from.x, from.z)) > 0.6:
		_fail("Pip is %.1f m off the ground" % (from.y - w._ground_y(from.x, from.z)))
	var best := 0.0
	for code: Key in [KEY_W, KEY_D, KEY_S, KEY_A]:
		var at: Vector3 = w._pip.position
		await _tap(code, 0.8)
		if _world() != w:
			return
		best = maxf(best, Vector2(w._pip.position.x - at.x, w._pip.position.z - at.z).length())
		if best > 0.8 or w.save_spot().is_empty():   # he can walk, or has walked into something
			await _settle()
			return
	var here := Vector2(w._pip.position.x, w._pip.position.z)
	var near: Array = w._active_blockers.filter(func(b: Dictionary) -> bool: return b.has("c") and here.distance_to(b["c"]) < 3.0)
	_fail("Pip can't walk away (%.2f m). Up is on W: %s. Free here: %s. Near: %s" % [best,
			InputMap.action_get_events("move_up").any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_W),
			w._free(here, here), near])


# --- The run ------------------------------------------------------------------------------------------------------

## Somewhere with something to press: a person, a door, a game, a trigger, or a gate.
func _go_somewhere() -> void:
	var w: Variant = _world()
	if not _is_town(w) or w.save_spot().is_empty():
		return
	var spots: Array = []
	for id: String in w._map_hud.data.story_pos:
		spots.append(["person " + id, w._map_hud.data.story_pos[id]])
	for t: Dictionary in w._story.read_triggers():
		var at := String(t.get("at", "0,0")).split(",")
		spots.append(["trigger " + String(t.get("cutscene", "")), Vector2(float(at[0]), float(at[1]))])
	for ch: Dictionary in (w._chunks as Dictionary).values():
		for m: Dictionary in ch.get("markers", []):
			spots.append(["door " + String(m.get("text", "")), Vector2(m["pos"].x, m["pos"].z)])
		for sp: Dictionary in ch.get("spots", []):
			spots.append(["game " + String(sp.get("title", "")), Vector2(sp["pos"].x, sp["pos"].z)])
			spots.append(["game " + String(sp.get("title", "")), Vector2(sp["pos"].x, sp["pos"].z)])
	for sp: Dictionary in MinigameSpots.spots():
		if sp.has("lantern_market"):
			spots.append(["game " + String(sp["id"]), Vector2(sp["lantern_market"][0], sp["lantern_market"][1])])
	if _only != "" and spots.any(func(s: Array) -> bool: return String(s[0]).begins_with(_only)):
		spots = spots.filter(func(s: Array) -> bool: return String(s[0]).begins_with(_only))
	var pick: Array = spots[_rng.randi() % spots.size()]
	var to: Vector2 = pick[1]
	for i in 40:   # beside it, on ground he could have walked to
		var q := to + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 2.6)
		if w._walkable_ground(q) and w._free(q, q):
			to = q
			break
	print("MONKEY goes to ", pick[0], " ", to)
	_did.clear()
	_note("at " + pick[0])
	w._pip.position = Vector3(to.x, w._ground_y(to.x, to.y), to.y)
	await _wait(2.5)
	if _town() and not get_tree().current_scene._free(to, to):   # the square was built round him: that is the monkey's doing
		for i in 200:
			var q := to + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 6.0)
			if get_tree().current_scene._walkable_ground(q) and get_tree().current_scene._free(q, q):
				get_tree().current_scene._pip.position = Vector3(q.x, get_tree().current_scene._ground_y(q.x, q.y), q.y)
				break


func _town() -> bool:
	return _is_town(_world())


func _run() -> void:
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.set_flag(FireflyFollower.FLAG)
	if _chapter != "":
		StorySpine.jump(_chapter)
	ScreenChanger.go(WORLD, &"")
	await _wait(3.0)
	for burst in _bursts:
		if not await _settle():
			_fail("Pip never gets free")
			break
		if not _is_town(_world()):
			ScreenChanger.go(WORLD, &"")
			await _wait(3.0)
			await _settle()
		await _go_somewhere()
		var until := _t + BURST
		while _t < until:
			await _mischief()
		if not await _settle():
			_fail("Pip never gets free")
			break
		await _check_free()
	SaveGame.clear_all()
	print("MONKEY RESULT %s, %d bursts, %d fails" % ["PASS" if _fails == 0 else "FAIL", _bursts, _fails])
	get_tree().quit(0 if _fails == 0 else 1)
