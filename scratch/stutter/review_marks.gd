extends Node
## LPR-23 and LPR-35: sets up a review item as the list does, then goes from gold mark to gold mark, checking that somebody
## is there to talk to each time. `--item=<id>`; with `--shot=<file prefix>` it saves a picture beside the first two.
## godot --headless --path . res://scratch/stutter/review_marks.tscn -- --no-crash-log --item=bluebell_light

var _w: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var id := "bluebell_light"
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--item="):
			id = a.trim_prefix("--item=")
		if a.begins_with("--shot="):
			shot = a.trim_prefix("--shot=")
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/%s.json" % id))
	SaveGame.folder = "user://test_marks/"
	GameState.reset()
	ReviewList._set_up(item["jump"])
	_w = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(_w)
	var pip: Node3D = _w.get("_pip")
	var start: Array = item["jump"]["at"]
	pip.position = Vector3(start[0], 0, start[1])
	var guide: QuestGuide = _w.get("_map_hud").guide
	var story := _w.get("_story") as Story3D
	await get_tree().create_timer(4.0).timeout
	for n in 8:
		if not QuestNudge.following():
			break
		var goal := guide.goal
		if goal.is_empty():
			print("MARK %d FAIL: nothing to follow (quest %s)" % [n, guide.quest])
			break
		var from := Vector2(pip.position.x, pip.position.z)
		var trail := guide._trail.size()
		var who := String(goal["target"])
		print("MARK %d %s %.0f m off, trail of %d points, strip: %s | %s" % [n, who, from.distance_to(goal["pos"]), trail, guide._strip_text.text, guide._strip_where.text])
		var near := ""
		var t0 := Time.get_ticks_msec()
		while near != who and Time.get_ticks_msec() - t0 < 25000:
			if not guide.goal.is_empty():
				var at: Vector2 = guide.goal["pos"]
				who = String(guide.goal["target"])
				pip.position = Vector3(at.x + 1.5, _w.call("_ground_y", at.x + 1.5, at.y + 1.0), at.y + 1.0)
			await get_tree().create_timer(0.4).timeout
			near = String(_w.call("_story_npc_near"))
		var marks := guide._shown.filter(func(m: Dictionary) -> bool: return m["target"] == who).size()
		var npcs: Array = _w.get("_active_npcs")
		var seen := npcs.any(func(e: Dictionary) -> bool: return e.get("story", "") == who and not e.has("inside"))
		print("  %s: near '%s', marks %d, on show %s" % ["PASS" if near == who and marks == 1 and seen else "FAIL", near, marks, seen])
		if shot != "" and n < 1:
			for i in 40:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [shot, n])
			get_tree().quit()
			return
		if near != who:
			break
		story.talk(who)
		var spent := 0.0
		await get_tree().process_frame
		while story.busy and spent < 20.0:
			Input.action_press("talk")
			await get_tree().process_frame
			Input.action_release("talk")
			var ev := InputEventAction.new()
			ev.action = "talk"
			ev.pressed = true
			Input.parse_input_event(ev)
			await get_tree().create_timer(0.08).timeout
			ev = ev.duplicate()
			ev.pressed = false
			Input.parse_input_event(ev)
			spent += 0.08
		await get_tree().create_timer(1.0).timeout
	print("DONE %s: %s" % [id, "PASS, nothing left" if not QuestNudge.following() else "FAIL, still following"])
	get_tree().quit()
