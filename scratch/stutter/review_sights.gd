extends Node
## LPR-41: sets up a review item as the list does and goes from place to place along its `see` list, printing what the
## strip says and how long the trail is. `--item=<id>`; `--pic=<file.png>` saves a picture of the last place, seen from
## `--from=x,z` (not `--shot`, which the town itself reads), with `--wait=<s>` to let the town stream in.
## godot --headless --path . res://scratch/stutter/review_sights.tscn -- --no-crash-log --item=gates_and_pool


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {"item": "gates_and_pool", "pic": "", "from": "", "wait": "2"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/%s.json" % args["item"]))
	SaveGame.folder = "user://test_marks/"
	GameState.reset()
	ReviewList._set_up(item["jump"])
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	var pip: Node3D = w.get("_pip")
	var guide: QuestGuide = w.get("_map_hud").guide
	var start: Array = item["jump"]["at"]
	pip.position = Vector3(start[0], 0, start[1])
	await get_tree().create_timer(3.0).timeout
	for i in QuestNudge.sights.size():
		var goal := guide.goal
		var ok: bool = not goal.is_empty() and guide.quest == QuestNudge.SIGHT and QuestNudge.sight() == QuestNudge.sights[i]
		print("%s %s %d: %s | %s | trail of %d points" % ["PASS" if ok else "FAIL", args["item"], i, guide._strip_text.text,
				guide._strip_where.text, guide._trail.size()])
		if not ok:
			break
		var to: Vector2 = goal["pos"]
		if i == QuestNudge.sights.size() - 1 and args["from"] != "":
			to = Vector2(float(args["from"].get_slice(",", 0)), float(args["from"].get_slice(",", 1)))
		pip.position = Vector3(to.x, w.call("_ground_y", to.x, to.y), to.y)
		await get_tree().create_timer(1.2).timeout
	await get_tree().create_timer(float(args["wait"])).timeout
	print("%s %s: still marked at the end" % ["PASS" if not guide.goal.is_empty() and not guide._shown.is_empty() else "FAIL", args["item"]])
	if args["pic"] != "":
		get_viewport().get_texture().get_image().save_png(args["pic"])
	get_tree().quit()
