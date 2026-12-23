extends "res://scripts/wickwater_3d.gd"
## Somebody in the bins (THE-308): do all six visits come, in order, at different bins, with everything put back afterwards, and
## does Pip get his own?
##   godot --headless --fixed-fps 30 --path . res://tools/dustin_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/dustin_probe/probe.tscn -- --out=<dir>    (pictures)

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out == "":
		return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


func _open_box() -> DialogueBox:
	for b in get_tree().root.find_children("*", "DialogueBox", true, false):
		return b
	return null


## Talks to a bin as the player does, and presses on through every line. Pictures of the lines in `shots`.
func _through(id: String, label: String, shots: Array) -> int:
	var stand := npc_stand(id)
	_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.z), stand.z)
	await _secs(0.6)
	while not _story.can_talk():
		await _secs(0.1)
	_story.talk(id)
	var n := 0
	while _story.busy and n < 60:
		await _secs(0.1)
		var box := _open_box()
		if box == null:
			continue
		if n in shots:
			await _secs(1.7)
			_snap("%s_%02d" % [label, n])
		elif _out == "":
			await _secs(0.3)
		n += 1
		box._shown = 9999.0
		box._text.visible_characters = -1
		box._next()
	await _secs(0.2)
	return n


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	var c: Vector2 = squares["A"]["c"]
	_pip.position = Vector3(c.x + 4.0, 0.0, c.y + 9.0)
	_check(await _wait_ready(["A"] as Array[String], 200.0), "the market is built")
	clock.set_process(false)   # its dance has a probe of its own
	var bins: Array[String] = []
	for n: Dictionary in _active_npcs:
		if BinSearch.is_bin(n.get("story", "")) and is_instance_valid(n.get("bin")):
			bins.append(n["story"])
	_check(bins.size() >= 4, "%d bins to live in" % bins.size())
	_check(not BinDweller.is_in(bins[0]), "he isn't in the first bin of the game")
	var homes: Array[String] = []
	Inventory.ensure_started()
	var mints := GameState.item_count("bog_mint")
	for v in BinDweller.VISITS.size():
		var id := bins[v % bins.size()]
		GameState.set_flag(id, false)
		GameState.set_flag("dustin:" + id, 0)
		GameState.set_flag("bins_searched", BinDweller.VISITS[v] - 1)
		_check(not BinDweller.is_in(id), "visit %d: not before its time" % (v + 1))
		GameState.set_flag("bins_searched", BinDweller.VISITS[v])
		_check(BinDweller.is_in(id), "visit %d: he is in" % (v + 1))
		var lines := await _through(id, "v%d" % (v + 1), [[1, 3], [1], [2, 9], [1, 6], [1, 3], [1, 5, 9]][v])
		_check(lines == DialogueBox.load_conversation("dustin_%d" % (v + 1), BinDweller.FILE).size(), "visit %d: all %d lines" % [v + 1, lines])
		_check(int(GameState.get_flag("bins_searched")) == BinDweller.VISITS[v], "visit %d isn't a search" % (v + 1))
		var can: Node3D = npc_entry(id)["bin"]
		_check((can.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).visible and cam_scene.is_empty() and _pip.visible, "visit %d: the bin, the camera and Pip are put back" % (v + 1))
		homes.append(id)
		await _through(id, "a%d" % (v + 1), [])
	var home := homes[-1]
	_check(BinDweller.is_home(home) and GameState.item_count("bin_key") == 1 and GameState.item_count("bog_mint") == mints + 1, "Pip has a bin, a key and the mint")
	_check((npc_entry(home)["bin"] as Node3D).has_node("PipSign"), "and his name is on it")
	await _secs(1.5)
	_snap("home_sign")
	for t in 3:
		GameState.set_flag("bin_home_sits", t)
		var was := _pip.position
		await _through(home, "h%d" % (t + 1), [[0, 3, 4], [3], [1]][t])
		_check(_pip.visible and _pip.position.distance_to(was) < 0.1 and _story.get_child_count() >= 0, "he sits in it, turn %d, and gets out" % (t + 1))
	get_tree().quit()
