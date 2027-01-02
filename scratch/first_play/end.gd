extends Node
## The end of the first play (THE-487): the morning's last scene, "to be continued", and Continue afterwards.
## Run with `-- --first-play --bot` (--bot so that it saves as a player would).

var _bad := 0
var _farted := false


func _ok(good: bool, what: String) -> void:
	print("PASS " if good else "FAIL ", what)
	_bad += 0 if good else 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	SaveGame.new_game()
	var tide := await _open()
	var town: Node3D = tide.get("here")
	var quest: Object = town.get("quest")
	var folk: Object = quest.get("folk")
	folk.set("quick", true)
	folk.set("remembers", true)   # or quick talk keeps nothing
	for id: String in ["dv_arrive_sight", "dv_arrive", "dv_arrive_quarrel", "dv_arrive_after", "dv_tolliver_gate", "dv_gate_down", "dv_gate_cousins", "dv_tad", "dv_tad_flypast", "dv_tad_runway", "dv_tad_measure", "dv_tad_bed"]:
		folk.heard[id] = 1
	for k: String in ["has_drain", "has_flood", "has_hold", "drained", "flooded", "held", "done", "_old"]:
		quest.set(k, true)
	var foot: Vector2 = town.get("_hinges")[0]["foot"]
	_ok(String(quest.call("next_step")) == "See how the big gate is doing this morning.", "the strip says where to go: " + String(quest.call("next_step")))
	town.call("place_pip", Vector3(foot.x - 7.0, 1.5, foot.y - 4.0), 0.0)
	var waited := 0
	var last_said: Array = []
	while not (tree.current_scene is EndCard) and waited < 2400:
		waited += 1
		if is_instance_valid(quest) and bool(quest.get("morning")) and not bool(folk.get("talking")):   # she presses everything in the last second and a half
			for action: String in ["talk", "fart"]:
				var e := InputEventAction.new()
				e.action = action
				e.pressed = waited % 4 < 2
				Input.parse_input_event(e)
		if is_instance_valid(folk):
			last_said = (folk.get("said") as Array).duplicate()
			_farted = _farted or bool(folk.get("_farting"))
		await tree.process_frame
	_ok(last_said.back() == "dv_morning_after" and not _farted, "nothing else starts after the last scene: %s, a fart %s" % [last_said.slice(-2), _farted])
	var card := tree.current_scene as EndCard
	_ok(card != null and card.conversation == "first_play_end", "to be continued comes up")
	_ok(SaveGame.has_any(), "with a save behind it")
	while ScreenChanger.busy:
		await tree.process_frame
	_ok(SaveGame.load_slot(SaveGame.latest()), "the save loads")
	for i in 1200:
		await tree.process_frame
	tide = tree.current_scene as Node3D
	_ok(tide != null and tide.scene_file_path.ends_with("tidesend.tscn"), "Continue goes back to Tidesend")
	if tide != null and tide.get("here") != null:
		var after: Object = tide.get("here").get("quest")
		_ok(bool(after.get("morning")) and bool(after.get("done")), "with the morning already had")
	print("RESULT ", "PASS" if _bad == 0 else "FAIL")
	tree.quit(_bad)


func _open() -> Node3D:
	get_tree().change_scene_to_file("res://scenes/grey/tidesend.tscn")
	await get_tree().scene_changed
	var tide := get_tree().current_scene as Node3D
	while tide.get("here") == null or not bool(tide.get("here").get("built")):
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	return tide
