extends Node
## The game critic's camera run (docs/recipes/game-critic.md). An autoload that only run.sh adds, in a throwaway copy
## of the game: it plays one leg of the gift (fakeout, Prologue, Wickwater) through the real input actions, saves small
## stills, and logs what happened with game-time stamps. It never changes the game.
## Args after `--`: --leg=opening|marsh|overworld|wickwater|sights|presses|reach, --out=<dir>, --noshots, --max=<game seconds>,
## --from=<chapter id> and --to=<chapter id> (wickwater leg; without --states= the story jumps there as the debug menu does).
## Runs under --fixed-fps 30, so game time is exact however slowly the pictures draw. Drawing is off between stills.

const STEP := 1.0 / 30.0
const READ_CPS := 18.0      ## how fast the pretend player reads
const READ_MIN := 1.2
const WALK_SHOT := 10.0     ## seconds between stills on a walk
const CELL := 0.5
const LOOK := 14.0
const GATE_GAP := 16.0
const TITLE := "res://scenes/title_screen.tscn"
const MARSH := ["m1_arrival_morning_01", "m1_sign_morning_01", "m1_lilypad_pool_morning_01", "m1_light_in_mist_morning_01"]
## What the main quest asks for, in order: [chapter, kind, id or x,z]. Kinds: go (walk to a trigger), talk, fart, crate.
const CHAIN := [
	["wk_arrive", "go", "4,8"], ["wk_arrive", "talk", "post_runner_1"], ["wk_arrive", "talk", "post_runner_2"],
	["wk_arrive", "talk", "post_runner_3"],
	["wk_tutorial", "talk", "her_moistness_bulratha"], ["wk_tutorial", "talk", "tadpole_1"], ["wk_tutorial", "talk", "tadpole_2"],
	["wk_tutorial", "talk", "tadpole_3"], ["wk_tutorial", "talk", "her_moistness_bulratha"],
	["wk_festival_prep", "talk", "fennick_glissade"], ["wk_festival_prep", "talk", "band_reed"],
	["wk_festival_prep", "talk", "band_string"], ["wk_festival_prep", "talk", "band_skin"],
	["wk_festival_prep", "talk", "hazel_pellicott"], ["wk_festival_prep", "crate", "92,321"],
	["wk_festival_prep", "talk", "hazel_pellicott"], ["wk_festival_prep", "talk", "fennick_glissade"],
	["wk_festival", "go", "262,-10"],
	["wk_visitors", "go", "-76,14"], ["wk_visitors", "fart", "visitor_1"], ["wk_visitors", "fart", "visitor_2"],
	["wk_visitors", "fart", "visitor_3"], ["wk_visitors", "fart", "visitor_4"], ["wk_visitors", "fart", "visitor_5"], ["wk_visitors", "fart", "visitor_6"], ["wk_visitors", "fart", "visitor_7"], ["wk_visitors", "fart", "visitor_8"], ["wk_visitors", "fart", "visitor_9"],
	["wk_visitors", "fart", "second_drummer"], ["wk_visitors", "talk", "mistle"],
	["wk_murk", "go", "0,172"], ["wk_murk", "fight", "300"],
	["wk_murk", "go", "0,172"], ["wk_night", "go", "262,-10"], ["wk_night", "go", "256.6,17"], ["wk_road", "talk", "fennick_glissade"],
]
const SIGHTS := ["OC.a2", "OC.c", "A", "E", "CH.c", "BG.c", "BG.a1", "BG.f2", "RR.c", "RR.a1", "RR.f2", "SB.c", "SB.c1"]

var _out := ""
var _leg := ""
var _shots := true
var _max := 3600.0
var _t := 0.0            ## game seconds, not counting waits for the world to load
var _log: FileAccess
var _n := 0
var _shooting := false
var _paused := false     ## waiting on loading: the clock stands still
var _box_id := 0
var _box_line := ""
var _box_t := 0.0
var _hold := {}
var _last_event := 0.0
var _playing := {}
var _bark := ""
var _chat := ""
var _hint := ""
var _scene := ""
var _sound_t := 0.0
var _busy_shot_t := 0.0
var _farts_wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_leg = _arg("--leg=")
	_out = _arg("--out=")
	_shots = not OS.get_cmdline_user_args().has("--noshots") and DisplayServer.get_name() != "headless"
	if _arg("--max=") != "":
		_max = float(_arg("--max="))
	DirAccess.make_dir_recursive_absolute(_out)
	_log = FileAccess.open(_out.path_join("log.tsv"), FileAccess.WRITE)
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _arg(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""


## One log line: game time, kind, detail. `event` kinds are things the player would notice; they end a dead stretch.
func _note(kind: String, detail: String, event := false) -> void:
	if event:
		if _t - _last_event >= 8.0:
			_log.store_line("%.1f\tDEAD\t%.1f s with nothing new before: %s" % [_t, _t - _last_event, detail])
		_last_event = _t
	_log.store_line("%.1f\t%s\t%s" % [_t, kind, detail.replace("\n", " / ").replace("\t", " ")])
	_log.flush()


func _physics_process(d: float) -> void:
	if _paused or _shooting:
		return
	_t += d
	if _t > _max:
		_note("END", "time cap")
		_quit()


func _process(_d: float) -> void:
	if _paused or _shooting:
		return
	_watch_scene()
	_watch_sounds()
	_watch_box()
	_watch_world()


func _quit() -> void:
	_release_all()
	_log.close()
	get_tree().quit()


# --- What the player would notice ----------------------------------------------------------------------------------

func _watch_scene() -> void:
	var s := get_tree().current_scene
	var path := s.scene_file_path.get_file() if s else ""
	if path != "" and path != _scene:
		_scene = path
		_note("SCENE", path, true)


func _watch_sounds() -> void:
	_sound_t += STEP
	if _sound_t < 0.2:
		return
	_sound_t = 0.0
	var now := {}
	for type in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for p in get_tree().root.find_children("*", type, true, false):
			if p.playing and p.stream != null:
				var nm: String = p.stream.resource_path.get_file()
				now[p.get_instance_id()] = nm if nm != "" else "(made in code) " + str(p.name)
	for k: int in now:
		if not _playing.has(k) or _playing[k] != now[k]:
			_note("SOUND", "%s" % now[k])
	if now.is_empty() and not _playing.is_empty():
		_note("SILENCE", "nothing is playing")
	_playing = now


## Reads each line at a human pace, then presses Talk.
func _watch_box() -> void:
	var box: Variant = get_tree().get_first_node_in_group(&"dialogue_box")
	if box == null or box.is_queued_for_deletion():
		if _box_id != 0:
			_box_id = 0
			_box_line = ""
			_note("TALK_END", "")
		return
	var key := "%d:%d" % [box.get_instance_id(), box.get(&"_at")]
	if key != _box_line:
		var first: bool = box.get_instance_id() != _box_id
		_box_id = box.get_instance_id()
		_box_line = key
		_box_t = 0.0
		_note("TALK" if first else "LINE", "%s: %s" % [box.get(&"_name").text, box.get(&"_text").text], true)
		if first:
			shot("talk")
	_box_t += STEP
	_last_event = _t   # reading is not a dead stretch
	if not box.call(&"_revealing") and _box_t > maxf(READ_MIN, box.get(&"_text").text.length() / READ_CPS) + 0.5:
		_box_t = -1.0
		press("talk")


func _watch_world() -> void:
	var d := get_tree().current_scene
	if d == null or not (&"_bark3d" in d) or d.get(&"_bark3d") == null:
		return
	var b: Label3D = d.get(&"_bark3d")
	var text := b.text if b.visible else ""
	if text != "" and text != _bark:
		_note("BARK", text, true)
	_bark = text
	var mate := d.get(&"_firefly") as FireflyCompanion
	var chat := mate.chat._label.text if mate != null and mate.chat.talking() else ""
	if chat != "" and chat != _chat:
		_note("CHAT", chat, true)
	_chat = chat
	var h: String = d.get(&"_hint_label").text if d.get(&"_hint_label") != null else ""
	if h != "" and h != _hint:
		_note("HINT", h, true)
	_hint = h
	# a cutscene with no box open: a frame a second, so its staging can be read as a strip
	if d.get(&"_story").busy and _box_id == 0:
		_busy_shot_t += STEP
		if _busy_shot_t >= 1.0:
			_busy_shot_t = 0.0
			shot("scene")
	else:
		_busy_shot_t = 0.0


# --- Hands ---------------------------------------------------------------------------------------------------------

func press(action: String) -> void:
	for on in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = on
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


func _stick(v: Vector2) -> void:
	for p: Array in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if p[1] > 0.05:
			Input.action_press(p[0], minf(p[1], 1.0))
		else:
			Input.action_release(p[0])


func _release_all() -> void:
	_stick(Vector2.ZERO)
	Input.action_release("talk")


## Game seconds, however slow the machine is.
func wait(s: float) -> void:
	var until := _t + s
	while _t < until:
		await get_tree().process_frame


func shot(tag: String) -> void:
	if not _shots or _shooting:
		return
	_shooting = true
	_n += 1
	var file := "%03d_%s_%05.1f.jpg" % [_n, tag, _t]
	var was := get_tree().paused
	get_tree().paused = true   # the game holds still while the slow picture draws
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	get_tree().paused = was
	img.convert(Image.FORMAT_RGB8)
	img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	img.save_jpg(_out.path_join(file), 0.85)
	_shooting = false
	_log.store_line("%.1f\tSHOT\t%s" % [_t, file])


## `n` frames `gap` seconds apart, for judging movement.
func strip(tag: String, n: int, gap: float) -> void:
	for i in n:
		await shot(tag)
		await wait(gap)


# --- Legs ----------------------------------------------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	match _leg:
		"opening": await _opening()
		"marsh": await _marsh()
		"overworld": await _overworld()
		"wickwater": await _wickwater()
		"sights": await _sights()
		"presses": await _presses()
		"reach": await _reach()
		_: _note("END", "no such leg: " + _leg)
	_note("END", "leg finished")
	_quit()


func _change(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed


## Title, Start, the fakeout with a player who presses Talk, then the 3D marsh bowl to its far glow.
func _opening() -> void:
	DirAccess.remove_absolute("user://saves")
	if get_tree().current_scene.scene_file_path != TITLE:
		await _change(TITLE)
	await wait(2.5)
	await shot("title")
	_note("PRESS", "talk on the title (%s)" % [get_tree().current_scene.get(&"_choices")])
	await press("talk")
	var next := 0.0
	var tap := 0.0
	var caption := ""
	while not get_tree().current_scene is MarshArrival3D:
		var s := get_tree().current_scene
		if s != null and s.scene_file_path.ends_with("fakeout.tscn"):
			var c: Label = s.get(&"_caption")
			var line := c.text if c != null else ""
			if line != caption:
				caption = line
				tap = 0.0
				if line != "":
					_note("LINE", line, true)
			tap += STEP
			_stick(Vector2.RIGHT)
			var blowing: bool = s.get(&"_bar") != null and s.get(&"_bar").visible
			if blowing and c.visible_ratio >= 1.0 and s.get(&"_hint").text != "":
				Input.action_press("talk")
			else:
				Input.action_release("talk")
				if tap > maxf(READ_MIN, line.length() / READ_CPS) + 0.5:
					tap = 0.0
					press("talk")
		if _t >= next:
			next = _t + 4.0
			await shot("fakeout")
		await get_tree().process_frame
	_release_all()
	await wait(0.5)
	await strip("landing", 4, 1.0)
	await _walk_land(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z - 4.0), func() -> bool: return not get_tree().current_scene is MarshArrival3D)
	await wait(2.0)


## Walks the Prologue's 3D land north along its road until `done`, with a still every 5 s.
func _walk_land(_ahead: Callable, done: Callable) -> void:
	var next := _t + 3.0
	while not done.call():
		var s := get_tree().current_scene
		if s is PrologueOverworld and s.get(&"_pip") != null and not DialogueBox.is_open(get_tree()):
			var p: Vector3 = s.get(&"_pip").position
			_stick(Vector2(s.road_x(p.z - 4.0) - p.x, -4.0).normalized())
		else:
			_stick(Vector2.ZERO)
		if _t >= next:
			next = _t + 5.0
			await shot("walk")
		await get_tree().process_frame
	_release_all()


func _prologue_flags() -> void:
	GameState.reset()
	GameState.set_flag(Prologue.FLAG)
	GameState.set_flag("beat:pr_first_land")
	Inventory.ensure_started()


## The painted marsh screens, start to the overworld: walks each to its way out, letting one off when a guard blocks it.
func _marsh() -> void:
	_prologue_flags()
	await _change("res://scenes/screens/%s.tscn" % MARSH[0])
	var shot_t := 0.0
	while get_tree().current_scene is Screen or get_tree().current_scene == null:
		await get_tree().process_frame
		var s := get_tree().current_scene as Screen
		if s == null or ScreenChanger.busy:
			continue
		var here := s.scene_file_path
		await wait(1.0)
		await shot("screen")
		var path: Array[Vector2] = []
		var stuck := 0.0
		var last := Vector2.INF
		while is_instance_valid(s) and get_tree().current_scene == s and not ScreenChanger.busy:
			await get_tree().process_frame
			if not is_instance_valid(s) or DialogueBox.is_open(get_tree()) or Cutscene.running or s.pip.talking:
				_stick(Vector2.ZERO)
				if is_instance_valid(s) and s.pip.rooted and not s.pip.farting:   # "Do the thing"
					_note("FART", "the scene asks for it")
					await press("fart")
				if _t - shot_t > 2.0 and Cutscene.running:
					shot_t = _t
					await shot("scene")
				continue
			var out: ScreenExit = null
			for e in s.exits:
				if e.name.begins_with("top"):
					out = e
			if out == null:
				_note("END", "no way on from " + here.get_file())
				return
			if not out.open:   # a hypnotised villager guards it: walk up and fart
				var guard := _guard_near(s)
				if guard != Vector2.INF and s.pip.position.distance_to(guard) < 170.0:
					_stick(Vector2.ZERO)
					_note("FART", "at the guard")
					await press("fart")   # let go before a still holds the game, or it counts as a long charge
					await wait(0.2)
					await strip("fart", 5, 0.5)
					await wait(2.0)
					path.clear()
					continue
				if path.is_empty() and guard != Vector2.INF:
					path = _screen_path(s, guard, 140.0)
			elif path.is_empty():
				path = _screen_path(s, _exit_middle(s, out), 0.0)
			if path.is_empty():
				stuck += STEP
			else:
				var to := path[0] - s.pip.position
				if to.length() < 22.0:
					path.remove_at(0)
				_stick(to.normalized())
				stuck = stuck + STEP if s.pip.position.distance_to(last) < 0.5 else 0.0
			last = s.pip.position
			if stuck > 4.0:
				if not s.get_meta("critic_retry", false):
					s.set_meta("critic_retry", true)
					path.clear()
					stuck = 0.0
				else:
					_note("STUCK", "%s at %s, next %s, way out open %s, %d steps left" % [here.get_file(), s.pip.position, path.slice(0, 3), out.open, path.size()])
					await shot("stuck")
					_stick(Vector2.ZERO)
					ScreenChanger.go(out.to_screen, out.to_entry)
		_release_all()
	await wait(2.0)


func _guard_near(s: Screen) -> Vector2:
	var best := Vector2.INF
	for v in get_tree().get_nodes_in_group(&"villagers"):
		if &"guards" in v and not String(v.guards).is_empty():
			best = s.pip.get_parent().to_local(v.global_position)
	return best


func _exit_middle(s: Screen, e: ScreenExit) -> Vector2:
	var c := Vector2.ZERO
	for p in e.polygon:
		c += p
	return s.pip.get_parent().to_local(e.to_global(c / e.polygon.size()))


## Breadth-first over an 8 px grid of the walk area, to the free cell nearest `goal` (at least `keep` px off it).
func _screen_path(s: Screen, goal: Vector2, keep: float, wide := true) -> Array[Vector2]:
	const G := 8.0
	var from := Vector2i((s.pip.position / G).round())
	var prev := {from: from}
	var queue: Array[Vector2i] = [from]
	var best := from
	var bd := INF
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		var off := absf((Vector2(c) * G).distance_to(goal) - keep)
		if off < bd:
			bd = off
			best = c
		for n: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not prev.has(c + n) and s.is_walkable(Vector2(c + n) * G) and (not wide or _clear(s, Vector2(c + n) * G)):
				prev[c + n] = c
				queue.append(c + n)
	var out: Array[Vector2] = []
	if wide and bd > 60.0:   # no roomy way: squeeze
		return _screen_path(s, goal, keep, false)
	while best != from:
		out.push_front(Vector2(best) * G)
		best = prev[best]
	return out


func _clear(s: Screen, p: Vector2) -> bool:
	for off: Vector2 in [Vector2(-16, 0), Vector2(16, 0), Vector2(0, -10), Vector2(0, 10)]:
		if not s.is_walkable(p + off):
			return false
	return true


func _overworld() -> void:
	_prologue_flags()
	GameState.set_flag(FireflyFollower.FLAG)
	await _change("res://scenes/prologue_overworld.tscn")
	await wait(1.0)
	await strip("arrive", 3, 1.0)
	await _walk_land(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z), func() -> bool: return not get_tree().current_scene is PrologueOverworld)
	await _ready_here()
	await strip("gate", 4, 1.5)


# --- Wickwater ------------------------------------------------------------------------------------------------------

func _town() -> Node:
	return get_tree().current_scene


func _at() -> Vector2:
	var p: Vector3 = _town().get(&"_pip").position
	return Vector2(p.x, p.z)


## Holds the clock until everything within 60 m is built. Loading time here is this machine's, not the player's PC's.
func _ready_here() -> void:
	var d := _town()
	if d == null or not d.has_method(&"_chunk_defs"):
		return
	while d.get(&"_pip") == null:
		await get_tree().process_frame
	_paused = true
	_stick(Vector2.ZERO)
	var ids: Array[String] = []
	for def: Dictionary in d.call(&"_defs"):
		if float(d.call(&"_def_dist", def, _at())) < 60.0:
			ids.append(def["id"])
	await d.call(&"_wait_ready", ids, 90.0)
	if _shots:
		var t0 := Time.get_ticks_msec()
		while not d.ground_cover_ready(_at()) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
	_paused = false


func _enter_town() -> Node:
	GameState.reset()
	QuestLog.refresh(true)
	GameState.set_flag(FireflyFollower.FLAG)
	Inventory.ensure_started()
	await _change("res://scenes/wickwater_3d.tscn")
	await get_tree().process_frame
	await _ready_here()
	return _town()


## The streets from here to there, as the points where each meets a square's rim (as the playthrough bot does it).
func _route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var graph := AStar2D.new()
	var at_square := {}  # square id -> the points on its rim
	var gates: Array[int] = []
	for st: Dictionary in _town().get(&"streets"):
		var ends: Array[int] = []
		for side: String in ["a", "b"]:
			var i := graph.get_point_count()
			graph.add_point(i, st[side])
			ends.append(i)
			var sq: String = st[side + "_sq"]
			if sq == "":
				gates.append(i)
				continue
			for j: int in at_square.get(sq, []):
				graph.connect_points(i, j)
			at_square[sq] = at_square.get(sq, []) + [i]
		graph.connect_points(ends[0], ends[1])
	for i in gates:
		for j in gates:
			if i < j and graph.get_point_position(i).distance_to(graph.get_point_position(j)) < GATE_GAP:
				graph.connect_points(i, j)
	var path := graph.get_point_path(graph.get_closest_point(from), graph.get_closest_point(to))
	if path.is_empty():
		_note("ROUTE", "no street joins %s and %s" % [from, to])
	var out: Array[Vector2] = []
	out.assign(path)
	out.append(to)
	return out


## Walks there at running pace with the stick, as a player who knows the way would. Stills every `WALK_SHOT` s.
## `up_to` stops it as soon as Talk would reach that villager.
func _walk_to(to: Vector2, reach: float, label: String, up_to := "") -> void:
	var d := _town()
	if not d.get(&"_run"):
		await press("run_toggle")
	var t0 := _t
	var from := _at()
	var next := _t + 6.0
	var far := 0.0
	var route: Array[Vector2] = [to]
	if from.distance_to(to) > 30.0:
		route = _route(from, to)
	var give_up := _t + 40.0 + from.distance_to(to) / 1.0
	var leg := 0
	var path: Array[Vector2] = []
	var age := 0.0
	var since := 0.0
	var mark := from
	var last := from
	var stuck := 0
	while _at().distance_to(to) > reach:
		if up_to != "" and d.call(&"_story_npc_near") == up_to:
			break
		while d.get(&"_story").busy or DialogueBox.is_open(get_tree()):
			_stick(Vector2.ZERO)
			since = 0.0
			await get_tree().process_frame
		var ids: Array[String] = []
		for def: Dictionary in d.call(&"_defs"):
			if float(d.call(&"_def_dist", def, _at())) < 12.0 and not (d.get(&"_chunks") as Dictionary).get(def["id"], {}).get("state", "") == "ready":
				ids.append(def["id"])
		if not ids.is_empty():
			await _ready_here()
		var here := _at()
		while leg < route.size() - 1 and (here.distance_to(route[leg]) < 3.5 or here.distance_to(route[leg + 1]) < route[leg].distance_to(route[leg + 1])):
			leg += 1
			path.clear()
		if here.distance_to(mark) > 1.0:
			mark = here
			since = 0.0
		if path.is_empty() or age > 1.5:
			path = _local_path(here, route[leg], LOOK * (1.0 + stuck))
			age = 0.0
			if path.is_empty():
				path = [route[leg]]
		while path.size() > 1 and here.distance_to(path[0]) < 0.45:
			path.remove_at(0)
		_stick((path[0] - here).normalized().rotated(float(d.get(&"_cam_yaw"))))
		await get_tree().physics_frame
		var now := _at()
		far += now.distance_to(last)
		last = now
		age += 1.0 / 60.0
		since += 1.0 / 60.0
		if since > 2.5:
			since = 0.0
			stuck += 1
			path.clear()
		if stuck > 5 or _t > give_up:
			_note("STUCK", "%s: at %.0f,%.0f wanting %.0f,%.0f; moved on by hand" % [label, now.x, now.y, to.x, to.y])
			await shot("stuck")
			d.get(&"_pip").position = Vector3(to.x, d.call(&"_ground_y", to.x, to.y), to.y)
			await _ready_here()
			break
		if _t >= next:
			next = _t + WALK_SHOT
			await shot("walk")
	_stick(Vector2.ZERO)
	_note("WALK", "%s: %.0f m in %.0f s, running" % [label, far, _t - t0])


## A path over the ground Pip can stand on, on a 0.5 m grid round him, towards `to` (or the nearest point he can get to).
func _local_path(from: Vector2, to: Vector2, reach: float) -> Array[Vector2]:
	var w := _town()
	var n := int(reach / CELL)
	var o := from - Vector2(n, n) * CELL
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, n * 2 + 1, n * 2 + 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in n * 2 + 1:
		for x in n * 2 + 1:
			if not w._walkable_ground(o + Vector2(x, y) * CELL):
				grid.set_point_solid(Vector2i(x, y))
	for b: Dictionary in w._active_blockers:
		var c: Vector2 = b["c"]
		var ext := float(b["r"]) if b.has("r") else Vector2(float(b["hx"]), float(b["hz"])).length()
		if absf(c.x - from.x) > reach + ext or absf(c.y - from.y) > reach + ext:
			continue
		var lo := Vector2i(((c - Vector2(ext, ext) - o) / CELL).floor()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)
		var hi := Vector2i(((c + Vector2(ext, ext) - o) / CELL).ceil()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var p := o + Vector2(x, y) * CELL
				if b.has("r"):
					if p.distance_to(c) < float(b["r"]) + 0.1:
						grid.set_point_solid(Vector2i(x, y))
				else:
					var q := (p - c).rotated(deg_to_rad(float(b["yaw"])))
					if absf(q.x) < float(b["hx"]) + 0.1 and absf(q.y) < float(b["hz"]) + 0.1:
						grid.set_point_solid(Vector2i(x, y))
	var me := Vector2i(n, n)
	grid.set_point_solid(me, false)
	var aim := to if from.distance_to(to) < reach - 1.0 else from + (to - from).normalized() * (reach - 1.0)
	var cells := grid.get_id_path(me, Vector2i(((aim - o) / CELL).round()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE), true)
	var out: Array[Vector2] = []
	for i in range(1, cells.size()):
		out.append(o + Vector2(cells[i]) * CELL)
	return out


func _idle_until_free() -> void:
	var d := _town()
	var quiet := 0.0
	while quiet < 1.0:
		await get_tree().process_frame
		quiet = 0.0 if d.get(&"_story").busy or DialogueBox.is_open(get_tree()) or float(d.get(&"_fart_t")) > 0.0 else quiet + STEP


func _where_is(id: String) -> Vector2:
	var d := _town()
	var here: Vector3 = d.npc_position(id)
	if absf(here.x) < 50000.0:   # further than that: put away until it's their turn
		return Vector2(here.x, here.z)
	var sq: String = (d.call(&"_story_squares") as Dictionary).get(id, "")
	return (d.get(&"squares") as Dictionary)[sq]["c"] if sq != "" else Vector2.INF


func _wickwater() -> void:
	var d := await _enter_town()
	var from := _arg("--from=")
	var to := _arg("--to=")
	if from == "" or from == "wk_arrive":
		await strip("arrive", 6, 1.0)
	elif _arg("--states=") == "":   # the debug menu's jump: every chapter before it done
		StorySpine.jump(from)
	else:   # start mid-story from the notes an earlier `--noshots` run left beside this one
		var f := FileAccess.get_file_as_string(_arg("--states=").path_join(from + ".var"))
		var state: Dictionary = str_to_var(f)
		GameState.reset()
		GameState.from_dict(state["game"])
		QuestLog.refresh(true)
		StorySpine.refresh()
		var p: Vector2 = state["at"]
		d.get(&"_pip").position = Vector3(p.x, d.call(&"_ground_y", p.x, p.y), p.y)
		await _ready_here()
	var chapter := ""
	var on := from == ""
	for step: Array in CHAIN:
		if step[0] == from:
			on = true
		if not on:
			continue
		if step[0] != chapter:
			if to != "" and chapter == to:
				break
			chapter = step[0]
			await _idle_until_free()
			_note("CHAPTER", chapter)
			var f := FileAccess.open(_out.path_join(chapter + ".var"), FileAccess.WRITE)
			f.store_string(var_to_str({"game": GameState.to_dict(), "at": _at()}))
			f.close()
		var label := "%s %s" % [step[1], step[2]]
		if step[1] == "go" or step[1] == "crate":
			var xy := String(step[2]).split(",")
			await _walk_to(Vector2(float(xy[0]), float(xy[1])), 2.0, label)
			await wait(0.6)
			await _idle_until_free()
			continue
		if step[1] == "fight":
			await _fight(float(step[2]))
			await _idle_until_free()
			continue
		var id: String = step[2]
		await _walk_to(_where_is(id), 14.0, label)
		await _ready_here()
		var tries := 0
		while d.call(&"_story_npc_near") != id and tries < 5:   # they may be strolling, or indoors for a while
			tries += 1
			var at := _where_is(id)
			if absf((d.npc_position(id) as Vector3).x) > 50000.0:
				await wait(5.0)
				continue
			await _walk_to(at, 1.8, "up to " + id, id)
			await wait(0.3)
		if d.call(&"_story_npc_near") != id:
			_note("STUCK", "couldn't get beside " + id + "; put there by hand")
			await d.call(&"_go_to_npc", id, (d.call(&"_story_squares") as Dictionary)[id])
		await shot("meet")
		if step[1] == "talk":
			await press("talk")
			await wait(1.0)   # they are greeted first
			if not d.get(&"_story").busy:
				_note("NO_ANSWER", "Talk beside %s did nothing" % id)
		else:
			_note("FART", "beside " + id)
			await press("fart")
			await strip("fart", 4, 0.5)
		await _idle_until_free()
		_note("STATE", "chapter %s, what now: %s" % [StorySpine.current().get("id", ""), QuestNudge.log_line()])


## The nine at the Organ: run to whoever is nearest nodding off and let one off, until it is won or `limit` seconds are up.
func _fight(limit: float) -> void:
	var fight: MurkFight = _town().get(&"murk_fight")
	var until := _t + limit
	var began := _t
	var said := -10.0
	while _t < until and (fight.rules == null or not fight.rules.won):
		if not fight.fighting:
			await wait(0.5)
			continue
		var rules := fight.rules
		var who := 0
		var best := INF
		for i in rules.spots.size():
			var cost: float = rules.energy[i] * 40.0 + (rules.spots[i] + Cinema3D.MURK_AT).distance_to(_at())
			if cost < best:
				best = cost
				who = i
		if _t - said > 8.0:
			said = _t
			_note("FIGHT", "verse %.2f, %d of %d awake, %d surges" % [rules.song, rules.awake(), rules.spots.size(), rules.surges])
			await shot("fight")
		if rules.energy[who] > 0.5:
			await wait(0.3)
			continue
		await _walk_to(rules.spots[who] + Cinema3D.MURK_AT, 4.0, "fight %d" % who)
		await press("fart")
		await wait(0.7)
	_note("FIGHT", "over after %d s, won: %s" % [_t - began, fight.rules != null and fight.rules.won])


## What each main place looks like as Pip comes into it: a wide still, then a second one 1.5 s later to see what moves.
func _sights() -> void:
	var d := await _enter_town()
	for id: String in SIGHTS:
		if not (d.get(&"squares") as Dictionary).has(id):
			continue
		var c: Vector2 = d.get(&"squares")[id]["c"]
		var r := float(d.get(&"squares")[id]["r"])
		var p := c
		for k in 24:
			var q := c + Vector2(0, r * 0.6).rotated(TAU * k / 24.0)
			if d.call(&"_free", q):
				p = q
				break
		d.get(&"_pip").position = Vector3(p.x, d.call(&"_ground_y", p.x, p.y), p.y)
		d.set(&"_cam_yaw", atan2(p.x - c.x, p.y - c.y))
		await _ready_here()
		d.get(&"_cam").position = Vector3.ZERO
		d.set(&"_cam_focus", Vector3.INF)
		await wait(2.0)
		_note("PLACE", "%s %s" % [id, d.get(&"squares")[id].get("name", "")])
		await shot("sight_" + id.replace(".", ""))
		await wait(1.5)
		await shot("sight_" + id.replace(".", "") + "b")


## Each button in the town: what changes on screen and what sounds start within a second. The control row is no press.
func _presses() -> void:
	var d := await _enter_town()
	d.get(&"_pip").position = Vector3(4, d.call(&"_ground_y", 4.0, 20.0), 20)
	await _ready_here()
	await wait(2.0)
	await _idle_until_free()
	for act: String in ["nothing", "talk", "fart", "run_toggle", "creep", "cancel", "move_up", "camera_left", "menu"]:
		await wait(1.5)
		var before := _playing.duplicate()
		_note("PRESS", act)
		await shot("press_%s_0" % act)
		if act == "move_up" or act == "camera_left":
			Input.action_press(act)
			await wait(0.6)
			await shot("press_%s_1" % act)
			await wait(0.4)
			Input.action_release(act)
		elif act != "nothing":
			await press(act)
			await wait(0.25)
			await shot("press_%s_1" % act)
			await wait(0.75)
		else:
			await wait(1.0)
		await shot("press_%s_2" % act)
		var fresh: Array = []
		for k: int in _playing:
			if not before.has(k):
				fresh.append(_playing[k])
		_note("ANSWER", "%s: sounds %s" % [act, fresh if not fresh.is_empty() else "none"])
	await press("cancel")


## Can Pip get within Talk of each villager and thing in the story? Floods the open ground out from the middle of their
## square, with the game's own walking test. No pictures needed (`fast`).
func _reach() -> void:
	var d := await _enter_town()
	const G := 0.4
	for id: String in (d.call(&"_story_squares") as Dictionary):
		var sq: Dictionary = (d.get(&"squares") as Dictionary)[d.call(&"_story_squares")[id]]
		var c: Vector2 = sq["c"]
		d.get(&"_pip").position = Vector3(c.x, d.call(&"_ground_y", c.x, c.y), c.y)
		await _ready_here()
		await wait(0.3)
		var target: Vector3 = d.npc_position(id)
		if target == Vector3.INF:
			_note("REACH", "%s: NOT THERE" % id)
			continue
		if absf(target.x) > 50000.0:
			_note("REACH", "%s: away until their turn" % id)
			continue
		var to := Vector2(target.x, target.z)
		var from := c
		for k in 400:   # the nearest open ground to the middle
			var q := c + Vector2(0.25 * sqrt(k), 0).rotated(k * 2.4)
			if d.call(&"_free", q):
				from = q
				break
		var seen := {Vector2i.ZERO: true}
		var queue: Array[Vector2i] = [Vector2i.ZERO]
		var near := INF
		var i := 0
		while i < queue.size() and i < 30000:
			var cell := queue[i]
			i += 1
			near = minf(near, (from + Vector2(cell) * G).distance_to(to))
			for n: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not seen.has(cell + n) and d.call(&"_free", from + Vector2(cell + n) * G):
					seen[cell + n] = true
					queue.append(cell + n)
		_note("REACH", "%s: %s, nearest %.1f m (%d cells)" % [id, "ok" if near < Story3D.TALK_RANGE else "BLOCKED", near, seen.size()])
