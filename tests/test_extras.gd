extends SmokeTest
## Photo mode, Pip's album and the stats page: photos file with a caption, the counts go into the save, the
## watcher counts real farts, ice creams and walks into water, and the menu pages open.

const FOLDER := "user://test_photos/"


class FakeTerrain:
	var ponds: Array[Dictionary] = [{"c": Vector2.ZERO, "r": 8.0}]
	var depth := 0.0

	func height(_p: Vector2) -> float:
		return depth


class FakeDistrict extends Node3D:
	var farts_let := 0
	var _terrain := FakeTerrain.new()
	var _pip := Node3D.new()

	func _init() -> void:
		add_child(_pip)


func _wipe() -> void:
	var dir := ProjectSettings.globalize_path(FOLDER)
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(dir + f)
		for f in DirAccess.get_files_at(FOLDER + PhotoAlbum.THUMBS):
			DirAccess.remove_absolute(dir + PhotoAlbum.THUMBS + f)


func test_album_keeps_photos_and_captions() -> void:
	var was := PhotoAlbum.folder
	PhotoAlbum.folder = FOLDER
	_wipe()
	var image := Image.create_empty(16, 9, false, Image.FORMAT_RGB8)
	var first := PhotoAlbum.add(image, PhotoAlbum.caption_for(["water"]), "The pond")
	var second := PhotoAlbum.add(image, PhotoAlbum.caption_for(["water"]), "The pond")
	check(not first.is_empty() and not second.is_empty(), "a photo didn't save")
	check(first.get("caption", "") != "" and first.get("caption") != second.get("caption"), "captions repeat straight away")
	check(PhotoAlbum.photos().size() == 2, "the album has %d photos, not 2" % PhotoAlbum.photos().size())
	_wipe()
	PhotoAlbum.folder = was


## Thirteen photos fill a page and start another. The one thrown away goes, small copy and all, only once he says yes.
func test_album_pages_and_throwing_away() -> void:
	var was := PhotoAlbum.folder
	PhotoAlbum.folder = FOLDER
	_wipe()
	var image := Image.create_empty(32, 18, false, Image.FORMAT_RGB8)
	for i in 13:
		PhotoAlbum.add(image, "photo %d" % (i + 1), "The pond")
	DirAccess.remove_absolute(FOLDER + PhotoAlbum.THUMBS + "photo_0013.jpg")  # as one from before there were small copies
	var album := AlbumPanel.open(get_tree())
	await frames(16)
	check(album._to_load.is_empty() and album._thumbs.size() == 12, "%d small prints on the first page" % album._thumbs.size())
	check(FileAccess.file_exists(FOLDER + PhotoAlbum.THUMBS + "photo_0013.jpg"), "an old photo gets no small copy")
	album.move(Vector2i.DOWN)
	album.move(Vector2i.DOWN)
	album.move(Vector2i.DOWN)
	check(album._at == 12 and album._page == 1, "down from the last row doesn't reach the next page (at %d)" % album._at)
	album.move(Vector2i.RIGHT)
	check(album._at == 12, "it went past the last photo")
	album.pick()
	check(album.view == AlbumPanel.View.BIG and album._caption.text == "photo 1", "the last one isn't the oldest")
	album.ask()
	album.back()
	check(album.view == AlbumPanel.View.BIG and PhotoAlbum.photos().size() == 13, "keeping it didn't keep it")
	album.ask()
	album.pick()
	check(PhotoAlbum.photos().size() == 12 and not FileAccess.file_exists(FOLDER + "photo_0001.png")
			and not FileAccess.file_exists(FOLDER + PhotoAlbum.THUMBS + "photo_0001.jpg"), "the photo is still there")
	check(PhotoAlbum.photos()[0]["caption"] == "photo 2", "the wrong photo went")
	check(PhotoAlbum.add(image, "new", "The pond")["id"] == "photo_0014", "a new photo took an old one's number")
	for i in 12:
		album.ask()
		album.pick()
	check(album.view == AlbumPanel.View.PAGE and album._photos.is_empty(), "an emptied album doesn't say so")
	album.back()
	await frames(2)
	check(not is_instance_valid(album), "back on the pages didn't close the album")
	_wipe()
	PhotoAlbum.folder = was


## Every section the code can ask for is there, and no caption is in twice.
func test_captions() -> void:
	var cfg := ConfigFile.new()
	check(cfg.load(PhotoAlbum.CAPTIONS) == OK, "the captions don't load")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater.json"))
	for d: Dictionary in layout["districts"]:
		check(cfg.has_section("district." + String(d["short"])), "no captions for %s" % d["name"])
	for pose: StringName in PhotoPose.POSES:
		check(cfg.has_section("pose." + pose), "no captions for his %s pose" % pose)
		check(PipFace.MOODS.has(PhotoPose.POSES[pose]["face"]), "%s wants a face he hasn't got" % pose)
	var seen := {}
	for section in cfg.get_sections():
		for line: String in cfg.get_value(section, "lines", []):
			check(not seen.has(line), "twice: %s" % line)
			seen[line] = true


## He turns to the camera while the game is paused, goes round his poses, and is put back as he was.
func test_pip_poses_and_is_put_back() -> void:
	var pip := (load("res://assets/pip/live3d/pip_live.glb") as PackedScene).instantiate() as Node3D
	add_child(pip)
	pip.rotation.y = 0.5
	var face := PipFace.wake(pip)
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	anim.play("pip_trot")
	anim.speed_scale = 0.7
	await frames(2)
	get_tree().paused = true
	var pose := PhotoPose.on(pip)
	check(pose != null and pose.pose != PhotoPose.AS_HE_WAS, "he doesn't pose")
	var camera := Vector3(-6.0, 1.0, -2.0)
	pose._strike(&"proud")
	for i in 60:
		pose.tick(camera, 0.05)
	check(absf(angle_difference(pip.rotation.y, atan2(camera.x, camera.z))) < 0.05, "he isn't facing the camera")
	check(anim.current_animation == "pip_idle" and face.mood == &"cheeky", "he isn't standing and pleased with himself")
	var met := {}
	for i in PhotoPose.POSES.size() + 1:
		pose.next()
		pose.tick(camera, 0.05)
		met[pose.pose] = true
		if pose.pose == PhotoPose.AS_HE_WAS:
			check(is_equal_approx(pip.rotation.y, 0.5) and anim.current_animation == "pip_trot", "'as he was' isn't")
	check(met.size() == PhotoPose.POSES.size() + 1, "the button misses some poses: %s" % [met.keys()])
	pose.done()
	get_tree().paused = false
	await frames(2)
	check(is_equal_approx(pip.rotation.y, 0.5) and anim.current_animation == "pip_trot" and is_equal_approx(anim.speed_scale, 0.7)
			and face.mood == &"neutral" and face.fidgets and pip.process_mode == Node.PROCESS_MODE_INHERIT, "he wasn't put back")
	pip.queue_free()


## In the 3D marsh the scene is still the painted screen, so photo mode has to find the 3D Pip and land beside it.
func test_photo_mode_in_the_3d_marsh() -> void:
	var before := ViewPrefs.marsh_3d()
	ViewPrefs.set_marsh_3d(true, false)
	var old := get_tree().current_scene
	var screen := (load("res://scenes/screens/m1_arrival_morning_01.tscn") as PackedScene).instantiate() as Screen
	get_tree().root.add_child(screen)
	get_tree().current_scene = screen
	await frames(4)
	for box in get_tree().get_nodes_in_group(&"dialogue_box"):
		box.free()
	var mode := PhotoMode.open(get_tree())
	await frames(3)
	check(mode._cam != null and mode._pose != null, "the camera doesn't move, or Pip doesn't pose")
	check(mode._ground(mode._target.x, mode._target.z) > -100.0, "it doesn't know where the ground is")
	check(mode._tags().has("marsh"), "it doesn't know it's the marsh")
	mode.close()
	await frames(3)
	check(not get_tree().paused and get_viewport().get_camera_3d() == (screen.get_node("MarshView3D") as MarshView3D).camera,
			"the marsh didn't get its camera back")
	get_tree().current_scene = old
	screen.queue_free()
	ViewPrefs.set_marsh_3d(before, false)
	await frames(2)


func test_watcher_counts_and_the_save_keeps_it() -> void:
	var before := GameState.to_dict()
	GameState.reset()
	var old := get_tree().current_scene
	var district := FakeDistrict.new()
	get_tree().root.add_child(district)
	get_tree().current_scene = district
	await frames(3)  # the pause menu's own watcher takes it from here
	district.farts_let = 2
	district._terrain.depth = -0.8  # in
	await frames(3)
	district._terrain.depth = -0.5  # on the edge: still the same paddle
	await frames(3)
	district._terrain.depth = -0.8
	await frames(3)
	district._terrain.depth = 0.0  # out, then in again
	await frames(3)
	district._terrain.depth = -0.8
	await frames(3)
	GameState.set_npc_flag("toad", "talked", 3)
	check(PlayStats.count(PlayStats.FARTS) == 2, "farts counted %d, not 2" % PlayStats.count(PlayStats.FARTS))
	check(PlayStats.count(PlayStats.PONDS) == 2, "ponds counted %d, not 2" % PlayStats.count(PlayStats.PONDS))
	check(PlayStats.hellos() == 3, "hellos %d, not 3" % PlayStats.hellos())
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.from_dict(saved)
	check(PlayStats.count(PlayStats.PONDS) == 2 and PlayStats.hellos() == 3, "the counts didn't survive a save")
	get_tree().current_scene = old
	district.queue_free()
	GameState.from_dict(before)
	await frames(2)


func test_menu_pages_and_photo_mode() -> void:
	var menu := get_node_or_null("/root/PauseMenu") as GameMenu
	check(menu != null and menu.has_node("PlayStats"), "no stats watcher on the pause menu")
	if menu == null:
		return
	var was := PhotoAlbum.folder
	PhotoAlbum.folder = FOLDER
	_wipe()
	var old := get_tree().current_scene
	var screen: Node = load("res://scenes/screens/marsh.tscn").instantiate()
	get_tree().root.add_child(screen)
	get_tree().current_scene = screen
	await frames(3)
	for box in get_tree().get_nodes_in_group(&"dialogue_box"):
		box.free()
	check(menu.command_names().has("Camera") and menu.command_names().has("Stats"), "the menu lacks the new commands")
	menu.open()
	menu._show(GameMenu.Page.STATS)
	await frames(2)
	menu._open_camera()
	await frames(3)
	var mode := PhotoMode.current
	check(mode != null and get_tree().paused, "photo mode didn't open")
	if mode != null:
		check(not (await mode.take()).is_empty(), "no photo taken")
		var album := AlbumPanel.open(get_tree())
		await frames(3)
		album.close()
		mode.close()
	await frames(3)
	check(not get_tree().paused and not menu.is_open, "leaving photo mode didn't hand the game back")
	get_tree().current_scene = old
	screen.queue_free()
	_wipe()
	PhotoAlbum.folder = was
	await frames(2)


## In her copy the film waits for the ending, and a new game doesn't take it away again. The present, the dev log and
## the code are there from the start.
func test_the_film_waits_for_the_ending_in_her_copy() -> void:
	var file := PrivateFilm.seen_file
	PrivateFilm.seen_file = "user://test_ending_seen"
	PrivateFilm.hers = true
	check(not PrivateFilm.ending_watched(), "Extras gives the film away before the ending")
	var early := (load("res://scenes/extras.tscn") as PackedScene).instantiate() as ExtrasMenu
	get_tree().root.add_child(early)
	check(ExtrasMenu.DEV_LOG in early.choices and not ExtrasMenu.FILM in early.choices and not ExtrasMenu.LORE in early.choices,
			"before the ending Extras should hold the dev log, and neither the film nor the lore")
	early.queue_free()
	PrivateFilm.ending_seen()
	GameState.reset()
	check(PrivateFilm.ending_watched(), "the film is still shut after the ending")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PrivateFilm.seen_file))
	PrivateFilm.hers = false
	check(PrivateFilm.ending_watched(), "a test build hides the film")
	PrivateFilm.hers = null
	PrivateFilm.seen_file = file


## Pip holds up the code and puts the film on from the menu, with neither file there (a test build), and Back leaves the
## menu as it was: usable, and with no blur left over it.
func test_pip_shows_the_code_and_the_film() -> void:
	var was := PrivateFilm.folder
	PrivateFilm.folder = "/nowhere"
	PrivateFilm.hers = false
	for block in ["film_start", "any_film_paused", "film_over", "present_over", "film_missing", "code_start", "any_code_wait"]:
		check(not DialogueBox.load_conversation(block, PipPresents.LINES).is_empty(), "nothing to say for %s" % block)
	var menu := (load("res://scenes/extras.tscn") as PackedScene).instantiate() as ExtrasMenu
	get_tree().root.add_child(menu)
	await frames(2)
	for want: StringName in [&"holding", &"missing"]:
		if want == &"holding":
			menu.show_code()
		else:
			menu.play_film()
		var show_ := menu._screen
		check(menu.is_showing_film() and not menu._page.visible, "the menu is still there behind Pip")
		var since := Time.get_ticks_msec()
		while show_.part != want and Time.get_ticks_msec() - since < 20000:
			if show_.part == &"opening":
				show_.press()   # hurry him up
			await get_tree().process_frame
			if not is_inside_tree():
				return
		check(show_.part == want, "Pip never got to %s (he is at %s)" % [want, show_.part])
		show_.close()
		await frames(3)
		check(not menu.is_showing_film() and menu._page.visible and not is_instance_valid(show_), "Back didn't bring the menu back")
		check(get_tree().get_nodes_in_group(TiltShift3D.GROUP).is_empty(), "the marsh's blur is still over the menu")
	menu.queue_free()
	PrivateFilm.folder = was
	PrivateFilm.hers = null
	await frames(2)
