extends Node
## The long run (THE-264): goes round the game's scenes again and again, mashing buttons in each, and prints what the
## engine holds each time it is back on the title. A number that climbs round after round is a leak.
##   godot --headless --fixed-fps 60 --path . res://tools/break_probe/soak.tscn -- --bot [--rounds=8] [--stay=wickwater_3d]
## --stay=<scene name> sits on one scene instead, printing every game minute.

const TITLE := "res://scenes/title_screen.tscn"
const SCENES: Array[String] = [
	"res://scenes/prologue_overworld.tscn", "res://scenes/screens/m1_lilypad_pool_morning_01.tscn",
	"res://scenes/marsh_arrival_3d.tscn", "res://scenes/wickwater_3d.tscn", "res://scenes/screens/marsh.tscn",
	"res://scenes/minigames/frog_duet.tscn", "res://scenes/minigames/mushroom_snake.tscn",
	"res://scenes/minigames/pip_platformer.tscn", "res://scenes/minigames/band_awake.tscn",
	"res://scenes/minigames/fart_flight.tscn", "res://scenes/minigames/symbol_sudoku.tscn",
	"res://scenes/minigames/tune_choir.tscn", "res://scenes/minigames/stone_skimming.tscn",
	"res://scenes/rhythm/frog_choir.tscn", "res://scenes/rhythm/dance_off.tscn", "res://scenes/rhythm/lullaby.tscn",
	"res://scenes/rhythm/mushroom_stack.tscn", "res://scenes/credits.tscn", "res://scenes/ending.tscn", "res://scenes/devlog_credits.tscn", "res://scenes/extras.tscn",
	"res://scenes/minigames/zorbing.tscn",
]
const BUTTONS: Array[String] = ["move_up", "move_down", "move_left", "move_right", "talk", "fart", "run_toggle", "cancel"]

var _rounds := 8
var _stay := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rounds="):
			_rounds = a.trim_prefix("--rounds=").to_int()
		elif a.begins_with("--stay="):
			_stay = a.trim_prefix("--stay=")
	_rng.seed = 7
	SaveGame.folder = "user://soak_probe%s/" % _stay
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _press(action: String, held := 0.05) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(held)
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame


## Mashes for `seconds`, with the pause menu opened and shut now and then.
func _mash(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		if _rng.randf() < 0.03:
			await _press("menu")
			for i in 4:
				await _press("move_down")
			await _press("cancel")
			await _press("cancel")
		var held := _rng.randf_range(0.05, 0.6)
		await _press(BUTTONS[_rng.randi() % BUTTONS.size()], held)
		t += held + 0.02


func _report(label: String) -> void:
	var rss := 0
	var status := FileAccess.open("/proc/self/status", FileAccess.READ)  # it says it is 0 bytes long: read by lines
	while status != null and not status.eof_reached():
		var line := status.get_line()
		if line.begins_with("VmRSS"):
			rss = line.to_int() / 1024
	print("SOAK %s | rss %d MB | static %d MB | objects %d | nodes %d | orphans %d | resources %d | root %d | video %d MB" % [label, rss,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576, Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), get_tree().root.get_child_count(),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])


func _go(path: String) -> void:
	PauseMenu.close()
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await _wait(0.5)


func _run() -> void:
	SaveGame.clear_all()
	await _wait(0.2)
	if _stay != "":
		await _go("res://scenes/%s.tscn" % _stay)
		for minute in _rounds:
			await _mash(60.0)
			_report("minute %d" % (minute + 1))
	else:
		for round in _rounds:
			for path in SCENES:
				print("SOAK at ", path.get_file())
				SaveGame.new_game()
				GameState.set_flag(Prologue.FLAG)
				await _go(path)
				await _mash(8.0)
			await _go(TITLE)
			await _wait(1.0)
			_report("round %d" % (round + 1))
	SaveGame.clear_all()
	print("SOAK DONE")
	get_tree().quit()
