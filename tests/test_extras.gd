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


## In her copy Extras (with the film in it) waits for the ending, and a new game doesn't take it away again.
func test_extras_wait_for_the_ending_in_her_copy() -> void:
	var file := PrivateFilm.seen_file
	PrivateFilm.seen_file = "user://test_ending_seen"
	PrivateFilm.hers = true
	check(not PrivateFilm.extras_open(), "Extras gives the film away before the ending")
	PrivateFilm.ending_seen()
	GameState.reset()
	check(PrivateFilm.extras_open(), "Extras is still shut after the ending")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PrivateFilm.seen_file))
	PrivateFilm.hers = false
	check(PrivateFilm.extras_open(), "a test build hides Extras")
	PrivateFilm.hers = null
	PrivateFilm.seen_file = file
