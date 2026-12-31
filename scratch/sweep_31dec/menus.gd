extends Node
## Race starter's card takes W and S (sweep, 6). And what the quest guide costs a frame (13).
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().process_frame

func _run() -> void:
	SaveGame.folder = "user://saves_sweep/"
	SaveGame.new_game()
	var town: Node3D = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	var guide: Node = town.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is TownGuide).front()
	var spent: Array[float] = []
	for i in 20:
		var t := Time.get_ticks_usec()
		guide.refresh()
		spent.append((Time.get_ticks_usec() - t) / 1000.0)
	spent.sort()
	print("GUIDE refresh ms median ", spent[10], " worst ", spent[-1])
	var race: KartTown = town.get("race")
	race.ask()
	for i in 10:
		await get_tree().process_frame
	var first := get_viewport().gui_get_focus_owner()
	await key(KEY_S)
	var next := get_viewport().gui_get_focus_owner()
	await key(KEY_W)
	var back := get_viewport().gui_get_focus_owner()
	print("PASS W and S move" if first != next and back == first else "FAIL %s %s %s" % [first, next, back])
	await key(KEY_DOWN)
	var once := get_viewport().gui_get_focus_owner()
	print("PASS arrow moves one" if once == next else "FAIL arrow %s %s" % [once, next])
	get_tree().quit()
