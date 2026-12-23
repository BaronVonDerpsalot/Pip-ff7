extends SmokeTest
## The place behind the title (THE-296): the right one for each kind of save, Pip asleep or up, and nothing in it plays,
## saves or changes the run.

const FOLDER := "user://test_title_world/"

var _was := ""


func _enter_tree() -> void:
	_was = SaveGame.folder
	SaveGame.folder = FOLDER


func _exit_tree() -> void:
	SaveGame.clear_all()
	SaveGame.folder = _was
	GameState.reset()


func _save(screen: String, at: Variant, heading: Variant, ago: float) -> void:
	SaveGame.clear_all()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	GameState.reset()
	GameState.set_flag("firefly_joined")
	GameState.set_flag("lm_welcomed")
	var run := GameState.to_dict()
	var cfg := ConfigFile.new()
	cfg.set_value("save", "screen", screen)
	cfg.set_value("save", "unix", Time.get_unix_time_from_system() - ago)
	cfg.set_value("save", "run_keys", run.size())
	cfg.set_value("pip", "position", at)
	cfg.set_value("pip", "heading", heading)
	for key: String in run:
		cfg.set_value("run", key, run[key])
	cfg.save(SaveGame.path(1))


func _world() -> TitleWorld:
	var w := TitleWorld.new()
	add_child(w)
	await w.build()
	check(w.is_ready, "the place never came up")
	return w


func test_no_save_is_the_willow() -> void:
	SaveGame.clear_all()
	var w := await _world()
	check(w.kind == "willow" and w.asleep, "a first launch shows %s, asleep %s" % [w.kind, w.asleep])
	check(w._pose.lie == 1.0 and w._pose.doze == 1.0, "Pip isn't lying asleep")
	await seconds(0.3)
	check(w._leaf._leaf.visible, "no leaf in the air over him")
	check(w._pip.find_children("*", "PipFace", true, false).size() == 1 and not w._face.fidgets, "he fidgets lying down")
	w.get_up()
	await seconds(0.9)
	check(not w._leaf._leaf.visible, "the leaf stays up without him")
	check(w._pose.lie == 0.0 and w._pose.doze == 0.0, "he doesn't sit up when he is called")
	w.free()


func test_marsh_saves_show_the_marsh() -> void:
	_save("res://scenes/screens/m1_sign_morning_01.tscn", Vector2(900, 820), Vector2.DOWN, 60.0)
	var w := await _world()
	check(w.kind == "marsh" and not w.asleep, "a fresh marsh save shows %s, asleep %s" % [w.kind, w.asleep])
	w._awake_t = TitleWorld.NOD_OFF
	await frames(3)
	check(w.asleep, "left alone he never nods off")
	w.free()


func test_walk_saves_stay_where_he_stood() -> void:
	for path in TitleWorld.WALKS:
		_save(path, Vector3(2.0, 0.0, 20.0), PI, 90000.0)
		var w := await _world()
		check(w.kind == "walk" and w.asleep, "%s shows %s, asleep %s" % [path, w.kind, w.asleep])
		check(absf(w._pip.position.x - 2.0) < 0.1 and absf(w._pip.position.z - 20.0) < 0.1, "he isn't where he was saved: %s" % w._pip.position)
		w.free()


func test_a_place_with_no_3d_falls_back_to_the_willow() -> void:
	_save("res://scenes/screens/marsh.tscn", Vector2(900, 820), Vector2.DOWN, 60.0)
	var w := await _world()
	check(w.kind == "willow", "a painted-only save shows %s" % w.kind)
	w.free()


func test_wickwater_is_only_looked_at() -> void:
	_save(TitleWorld.WICKWATER, Vector3(-115.0, 0.0, 256.0), 1.9, 90000.0)
	SaveGame.restore(1)
	var before := hash(GameState.flags) + hash(GameState.npcs) + hash(GameState.inventory)
	var file := FileAccess.get_md5(SaveGame.path(1))
	var w := await _world()
	check(w.kind == "town" and w.asleep, "a Wickwater save shows %s" % w.kind)
	Input.action_press("move_up")
	Input.action_press("fart")
	var at := w._pip.position
	await seconds(1.5)
	Input.action_release("move_up")
	Input.action_release("fart")
	check(w._pip.position == at, "Pip walks about behind the menu")
	check(hash(GameState.flags) + hash(GameState.npcs) + hash(GameState.inventory) == before, "the run changed behind the menu")
	check(FileAccess.get_md5(SaveGame.path(1)) == file and not SaveGame.has_save(SaveGame.AUTOSAVE), "it saved from behind the menu")
	for layer: CanvasLayer in w._host.find_children("*", "CanvasLayer", true, false):
		check(not layer.visible or layer is TiltShift3D or layer.layer <= 5, "%s shows over the title" % layer.name)
	w.free()


func test_leaving_while_it_builds() -> void:
	_save(TitleWorld.WICKWATER, Vector3(-115.0, 0.0, 256.0), 1.9, 90000.0)
	var w := TitleWorld.new()
	add_child(w)
	w.build()
	await seconds(1.0)
	w.free()
	await seconds(0.5)
	check(not get_viewport().disable_3d, "3D stays switched off after leaving")


func seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
