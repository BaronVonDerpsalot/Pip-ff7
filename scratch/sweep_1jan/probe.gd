extends Node
## The smaller soft locks from the 31 Dec sweep (THE-467). `godot --headless --path . res://scratch/sweep_1jan/probe.tscn`
var failed := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	failed += 0 if good else 1


func _run() -> void:
	SaveGame.folder = "user://saves_sweep/"
	SaveGame.new_game()

	# A Leave tap while a screen is still fading in.
	var link := MinigameLink.new()
	get_tree().root.add_child(link)
	MinigameLink._current = link
	ScreenChanger.busy = true
	MinigameLink.leave()
	await get_tree().process_frame
	_ok(MinigameLink.active(), "Leave during a fade is ignored, and the game can still be left after")
	ScreenChanger.busy = false
	MinigameLink.drop()

	# A save on a scene that has gone, newer than a good one.
	DirAccess.make_dir_recursive_absolute(SaveGame.folder)
	for slot in [1, 2]:
		var cfg := ConfigFile.new()
		cfg.set_value("save", "unix", 100.0 * slot)
		cfg.set_value("save", "screen", "res://scenes/grey/the_divide.tscn" if slot == 1 else "res://scenes/gone.tscn")
		cfg.set_value("run", "play_seconds", 1.0)
		cfg.save(SaveGame.path(slot))
	_ok(not SaveGame.read(2).is_empty(), "the made-up save reads")
	_ok(SaveGame.latest() == 1, "Continue passes over a save whose scene has gone (got %d)" % SaveGame.latest())
	SaveGame.delete(1)
	SaveGame.delete(2)

	var town: Node3D = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	var folk: DivideFolk = town.get("folk")
	var quest: DivideQuest = town.get("quest")
	var pip: Node3D = town.get("pip")
	folk.quick = true

	# At the winch house before Mr Tolliver has said what's wrong.
	folk.heard = {"dv_arrive": 1, "dv_arrive_after": 1, "dv_winch_empty": 1}
	_ok(quest.next_step().begins_with("Ask at the toll hut"), "the strip sends him to Tolliver: " + quest.next_step())
	var marks := quest.targets().map(func(t: Dictionary) -> String: return t["id"])
	_ok(marks.has("tolliver"), "the mark is on Tolliver: " + str(marks))
	folk.heard["dv_tolliver_gate"] = 1
	_ok(quest.next_step().begins_with("Find three handles"), "and once he has, on the handles: " + quest.next_step())

	# Talk pressed on the step that brings Tad down.
	folk.quick = false
	quest.drained = true
	folk.heard.erase("dv_tad_measure")
	var at := DivideQuest.MUD_SPOT
	town.set("held", false)
	town.call("put_pip", at)
	town.ground.level = -1.0
	pip.position.y = town.ground.height(at)
	var who := folk.who("dilly")
	who.erase("gone")
	who.erase("aboard")
	who["pos"] = pip.position + Vector3(0.8, 0, 0)
	(who["body"] as Node3D).position = who["pos"]
	_ok(quest.tad.due(pip.position), "Tad is due (y %.2f)" % pip.position.y)
	var near: String = town.call("_near")
	Input.action_press("talk")
	town._physics_process(0.016)
	Input.action_release("talk")
	_ok(folk.talking and quest.tad.plane == null, "he doesn't start over the talk Pip has just opened (near: %s, talking %s, plane %s)" % [near, folk.talking, quest.tad.plane != null])

	print("%d failed" % failed)
	get_tree().quit()
