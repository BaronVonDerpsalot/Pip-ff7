extends Node
## A phone tap on the Notes prompt (sweep, 10), and slow motion left on by a fight taken away mid-tap (11).
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		print("UNHANDLED ", e)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		print("INPUT ", e, " hovered ", get_viewport().gui_get_hovered_control())

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run() -> void:
	SaveGame.folder = "user://saves_sweep/"
	SaveGame.new_game()
	Combat.group = "road_lone_blob"
	Combat.on_top = true
	var fight: Node = (load(Combat.TURN_SCENE) as PackedScene).instantiate()
	add_child(fight)
	while not bool(fight.get("fit_to_see")):
		await get_tree().process_frame
	await frames(240)
	for n in 8:
		if fight.get("_waiting_for_a"):
			fight.emit_signal("_confirmed")
			await frames(60)
	var hints: Control = fight.get("_hints")
	var r := Rect2()
	for c: Control in hints.find_children("*", "Control", true, false):
		if c.is_visible_in_tree():
			r = c.get_global_rect() if r.size == Vector2.ZERO else r.merge(c.get_global_rect())
	print("HINT ", r, " menu ", fight.get("menu"), " waiting ", fight.get("_waiting_for_a"), " over ", fight.get("over"))
	var t := InputEventScreenTouch.new()
	t.position = get_viewport().get_final_transform() * r.get_center()
	t.pressed = true
	Input.parse_input_event(t)
	await frames(2)
	print("want ", fight.get("_want_notes"), " notes ", fight.get("_notes"))
	var up := t.duplicate() as InputEventScreenTouch
	up.pressed = false
	Input.parse_input_event(up)
	await frames(30)
	print("PASS notes open" if fight.get("_notes") != null or fight.get("_want_notes") else "FAIL notes did not open")
	Feel.slow(0.2, 15.0)
	fight.queue_free()
	await frames(10)
	print("PASS time back to normal" if Engine.time_scale > 0.99 else "FAIL time scale %f" % Engine.time_scale)
	get_tree().quit()
