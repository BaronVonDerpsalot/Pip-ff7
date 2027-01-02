extends Node
## The first play of Tidesend (THE-487): Start's choices, what is shut, and what is open. Run with `-- --first-play`.

var _bad := 0


func _ok(good: bool, what: String) -> void:
	print("PASS " if good else "FAIL ", what)
	_bad += 0 if good else 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_ok(Release.first_play(), "the switch is on")
	_ok(SaveGame.folder == SaveGame.FIRST_PLAY_FOLDER, "it keeps its own saves: " + SaveGame.folder)
	_ok(not DebugMenu.enabled(), "no debug or review tools")
	var title: Control = (load("res://scenes/title_screen.tscn") as PackedScene).instantiate()
	add_child(title)
	await get_tree().process_frame
	_ok(not (title.get("_choices") as Array).has("Extras"), "the title offers %s" % [title.get("_choices")])
	title.queue_free()
	var tide: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(tide)
	while tide.get("here") == null or not bool(tide.get("here").get("built")):
		await get_tree().process_frame
	tide.get("here").call("put_pip", Vector2(225, 154))   # nothing else is built until he is on his way out of town (tidesend.gd, _time_to_build)
	while not (tide.get("others") as Dictionary).has("strand_road") or tide.get("wild") == null:
		await get_tree().process_frame
	_ok(tide.get("here_id") == "divide", "it starts in The Divide")
	_ok(SaveGame.folder == SaveGame.FIRST_PLAY_FOLDER, "and does not swap to the try-out saves")
	var walker: TownWalker = tide.get("here").get("pip")
	var at := func(id: String, x: float, y: float) -> bool:
		var p := WildGround.corner(id) + Vector2(x, y) - WildGround.corner("divide")
		return bool(walker.may_stand.call(Vector3(p.x, 2.0, p.y), null))
	# well past each way out of The Divide that should be shut
	for spot: Array in [["the road in", -45.0, 244.0], ["the Reach", -45.0, 112.0], ["the Sluice Works", 84.0, -45.0], ["the Quay", 275.0, 36.0], ["the Market", 150.0, 295.0]]:
		_ok(not at.call("divide", spot[1], spot[2]), "no way out to " + spot[0])
	# from one map to the other without a gap in what may be walked
	var shut := 0
	for x in range(231, 300, 2):
		if tide.call("_shut", tide.call("_whose", Vector2(x, 154.0))):
			shut += 1
	_ok(shut == 0, "the whole way to the Strand road is open (%d shut steps)" % shut)
	for spot: Array in [["the Strand", 290.0, 50.0], ["the Quay road's end", 190.0, -45.0], ["the Market road's end", 205.0, 245.0]]:
		var p := WildGround.corner("strand_road") + Vector2(spot[1], spot[2]) - WildGround.corner("divide")
		var whose: String = tide.call("_whose", p)
		_ok(tide.call("_shut", whose), "shut past %s (%s)" % [spot[0], whose])
	print("RESULT ", "PASS" if _bad == 0 else "FAIL")
	get_tree().quit(_bad)
