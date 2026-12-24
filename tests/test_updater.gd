extends SmokeTest
## Christine's updater (scripts/updater.gd) and what the title says about it. The updating itself needs a packaged gift
## build: tools/build/test_updater.py.

const TITLE := "res://scenes/title_screen.tscn"


func _exit_tree() -> void:
	_set_updater(0, Updater.Note.NOTHING)


func test_off_outside_the_gift() -> void:
	check(Updater.version == 0 and Updater.note == Updater.Note.NOTHING, "the updater is awake outside the gift build")
	check(Updater.KEEP_RENDERER == RendererRelaunch.NO_CHOICE_ARG, "the updater's copy of the renderer argument is out of date")


func test_simple_graphics_is_still_a_player() -> void:
	check(RendererRelaunch.players_run([]), "an ordinary start isn't taken for a player's: nothing would autosave")
	check(RendererRelaunch.players_run([RendererRelaunch.NO_CHOICE_ARG]), "on simple graphics nothing would autosave")
	check(not RendererRelaunch.players_run(["--probe"]), "a probe is taken for a player")


func test_the_right_driver_for_the_card() -> void:
	var amd := "AMD Radeon(TM) Graphics"
	var intel := "Intel(R) UHD Graphics 630"
	check(RendererRelaunch.driver_for(amd, []) == "vulkan", "the game doesn't start on Vulkan")
	check(RendererRelaunch.driver_for(amd, ["vulkan"]) == "d3d12", "a card lost on Vulkan is put back on it")
	check(RendererRelaunch.driver_for(amd, ["d3d12"]) == "vulkan", "a card lost on Direct3D 12 is put back on it")
	check(RendererRelaunch.driver_for(amd, ["vulkan", "d3d12"]) == "", "with both lost it never tries simple graphics")
	check(RendererRelaunch.driver_for(intel, []) == "vulkan", "Intel can be put on Direct3D 12, where the title dies")
	check(RendererRelaunch.driver_for(intel, ["vulkan"]) == "", "Intel goes to Direct3D 12 after losing Vulkan")


func test_title_says_nothing_without_updates() -> void:
	_set_updater(0, Updater.Note.NOTHING)
	check(await _title_says() == "", "the title talks about updates in a game with none")


func test_title_tells_of_an_update_once() -> void:
	_set_updater(2612251030, Updater.Note.ARRIVED)
	var said := await _title_says()
	check("arrived" in said and "Updated 25 December" in said, "the title didn't tell of the update: %s" % said)
	said = await _title_says()
	check(not "arrived" in said and "Updated 25 December" in said, "the title told of it twice: %s" % said)


func test_title_hears_of_one_downloaded_later() -> void:
	_set_updater(0, Updater.Note.NOTHING)
	check("next time you start" in await _title_says(Updater.Note.WAITING), "the title didn't hear the download finish")


func _set_updater(version: int, note: Updater.Note) -> void:
	Updater.version = version
	Updater.note = note


func _title_says(then := Updater.Note.NOTHING) -> String:
	SaveGame.folder = "user://test_saves_updater/"
	TitleWorld.enabled = false
	var title := (load(TITLE) as PackedScene).instantiate()
	add_child(title)
	await frames(2)
	if then != Updater.Note.NOTHING:
		Updater.note = then
		Updater.changed.emit()
	var said := ""
	for child in title.get_children():
		if child is Label and (child as Label).horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			said += (child as Label).text + "\n"
	title.queue_free()
	await frames(2)
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	TitleWorld.enabled = true
	return said.strip_edges()
