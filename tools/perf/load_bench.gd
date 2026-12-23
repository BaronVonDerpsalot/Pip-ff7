extends Node
## Times the waits a player sits through: into Wickwater, out to a minigame and back. How-to: docs/recipes/loading.md.
##   godot --headless --max-fps 60 --path . res://tools/perf/load_bench.tscn
## No arguments after `--`: with any, the district skips its cover and there is nothing to time.

const TOWN := "res://scenes/wickwater_3d.tscn"
const GAMES: Array[String] = ["mushroom_snake", "stone_skimming"]
const LIMIT_S := 60.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# This node outlives the scene changes; the tree gets a plain scene of its own to leave.
	var tree := get_tree()
	tree.current_scene = null
	var hall := Node.new()
	tree.root.add_child(hall)
	tree.current_scene = hall
	GameState.reset()
	GameState.set_flag("lm_welcomed")
	await _timed("into Wickwater, first time", func() -> void: ScreenChanger.go(TOWN, &""))
	for id in GAMES:
		await _timed("into " + id, func() -> void: MinigameLink.start_game(tree, id, TOWN, Vector3(-115, 0, 256), 0.0))
		await get_tree().create_timer(0.5).timeout
		await _timed("back to Wickwater", func() -> void: MinigameLink.leave())
		await get_tree().create_timer(0.5).timeout
	print("LOAD BENCH done, %.0f MB static memory" % (OS.get_static_memory_usage() / 1048576.0))
	tree.quit()


## Runs `start`, then waits until the new scene is in and any cover over it has begun to lift.
func _timed(what: String, start: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	start.call()
	await get_tree().process_frame
	while Time.get_ticks_msec() - t0 < LIMIT_S * 1000.0:
		await get_tree().process_frame
		var here := get_tree().current_scene
		if ScreenChanger.busy or here == null:
			continue
		var cover := here.get_node_or_null("FirstSight")
		if cover == null:
			break
	print("LOAD %-28s %5.2f s" % [what, (Time.get_ticks_msec() - t0) / 1000.0])
