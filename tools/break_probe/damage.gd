extends Node
## Damaged and half-written saves and settings (THE-264): every cut of a real save, and some hand-made rubbish, must either
## read as a whole save or as empty, and log no script error. Its own save folder.
##   godot --headless --path . res://tools/break_probe/damage.tscn

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL  ", what)
		_fails += 1


func _write(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _run() -> void:
	SaveGame.folder = "user://break_probe/"
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.set_flag("a_flag")
	GameState.set_npc_flag("mole", "met")
	GameState.add_item("acorn", 3)
	GameState.pebbles = 12
	var fake := Node.new()
	fake.scene_file_path = "res://scenes/wickwater_3d.tscn"
	fake.set_script(load("res://tools/break_probe/spot.gd"))
	add_child(fake)
	_check(SaveGame.save(1, fake), "a save writes")
	var whole := FileAccess.get_file_as_bytes(SaveGame.path(1))
	var want := SaveGame.read(1)
	_check(not want.is_empty(), "and reads back")
	print("save is %d bytes" % whole.size())
	var partial := 0
	for n in whole.size() - 1:
		_write(SaveGame.path(1), whole.slice(0, n))
		var got := SaveGame.read(1)
		if not got.is_empty() and str(got["run"].keys()) != str(want["run"].keys()):
			partial += 1
	_check(partial == 0, "%d cuts of the save load as a run with parts missing" % partial)
	var text := whole.get_string_from_utf8()
	var cases := {
		"empty": PackedByteArray(),
		"zeros": _zeros(whole.size()),
		"rubbish": "not a save at all {{{".to_utf8_buffer(),
		"other section": "[hello]\nworld=1\n".to_utf8_buffer(),
		"flags not a dictionary": text.replace("flags={", "flags=3\nold={").to_utf8_buffer(),
		"position a string": text.replace("position=", "position=\"here\"\nwas=").to_utf8_buffer(),
		"screen a number": text.replace("screen=", "screen=7\nwas=").to_utf8_buffer(),
		"no run": text.get_slice("[run]", 0).to_utf8_buffer(),
	}
	for name: String in cases:
		print("-- ", name)
		_write(SaveGame.path(1), cases[name])
		var info := SaveGame.info(1)
		SaveGame.latest()
		GameState.reset()
		var screen := SaveGame.restore(1)
		_check(info["empty"] == (screen == ""), "%s: the slot list and loading agree" % name)
	_write(SaveGame.path(1), whole)
	_write(SaveGame.thumb_path(1), "not a png".to_utf8_buffer())
	_check(not SaveGame.info(1)["empty"], "a broken picture still leaves the save")
	for file in ["user://settings.cfg", "user://view.cfg", "user://quality.cfg", "user://look.cfg"]:
		_write(file, _zeros(200))
	GameSettings.ensure()
	ViewPrefs.camera_distance()
	SaveGame.clear_all()
	print("DAMAGE PROBE ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _zeros(n: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(n)
	return b
