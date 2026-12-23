extends SmokeTest
## The ending (scenes/ending.tscn): it plays from the village to the very end by itself and with a pad or keyboard, it
## leads on to the devlog, and the album only shows what the player did.

const FAST := 12.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Input.action_release("talk")
	GameState.reset()


func _ending(from: StringName) -> Ending:
	var e := (load("res://scenes/ending.tscn") as PackedScene).instantiate() as Ending
	e.after_scene = ""  # stay here instead of going to the title
	e.start_at = from
	add_child(e)
	return e


func _press(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var e := event.duplicate() as InputEvent
		e.set("pressed", down)
		Input.parse_input_event(e)
		await frames(1)


## Presses `event` every few frames until the ending reaches `part` (or gives up). Returns whether it got there.
func _press_until(e: Ending, part: StringName, event: InputEvent, most_frames := 6000) -> bool:
	for i in most_frames:
		if e.part == part:
			return true
		if i % 20 == 0:
			await _press(event)
		else:
			await frames(1)
	return false


func test_plays_through_on_the_keyboard_and_the_pad() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	for event: InputEvent in [key, pad]:
		Engine.time_scale = FAST
		var e := _ending(&"evening")
		check(e.part == &"evening", "it doesn't open on the village")
		for part: StringName in [&"road", &"credits", &"dedication", &"leaving"]:
			check(await _press_until(e, part, event), "%s: it never got to the %s" % [event.get_class(), part])
		e.queue_free()
		await frames(2)
	Engine.time_scale = 1.0


func test_plays_by_itself_to_the_end() -> void:
	Engine.time_scale = FAST
	var e := _ending(&"evening")
	for i in 20000:
		if e.part == &"dedication":
			break
		await frames(1)
	check(e.part == &"dedication", "left alone, it stops at the %s" % e.part)
	check(e.photos_shown == Ending.read_block("album").size(), "it showed %d photos" % e.photos_shown)
	await get_tree().create_timer(e.dedication_hold).timeout
	check(e.part == &"dedication", "the dedication was gone before anybody could read it")
	for i in 4000:
		if e.part == &"leaving":
			break
		await frames(1)
	check(e.part == &"leaving", "left alone, the dedication never moved on")
	check(ResourceLoader.exists(e.devlog), "the devlog it leads on to isn't there: %s" % e.devlog)
	e.queue_free()
	await frames(2)
	Engine.time_scale = 1.0


## `fart` is never out of place, and never moves the ending on.
func test_fart_everywhere() -> void:
	for part: StringName in [&"evening", &"road", &"credits", &"dedication"]:
		var e := _ending(part)
		await frames(5)
		var press := InputEventAction.new()
		press.action = "fart"
		await _press(press)
		await frames(5)
		check(e.part == part, "a fart moved the %s on" % part)
		e.queue_free()
		await frames(2)


func test_album_shows_what_pip_did() -> void:
	GameState.reset()
	var e := _ending(&"dedication")
	var everything := e._read_album().size()
	check(everything == Ending.read_block("album").size(), "run by itself, a photo is missing or broken")
	GameState.set_flag("wickwater_done", true)
	var without := e._read_album()
	check(without.size() < everything, "photos of quests nobody did are in the album")
	for photo in without:
		check(photo.name != "Mr Teeterlow", "Teeterlow's bunting is up, but Pip never found it")
	GameState.set_flag("bunting_returned", true)
	check(e._read_album().size() == without.size() + 1, "finding the bunting doesn't add Teeterlow's photo")
	GameState.reset()
	e.queue_free()
	await frames(2)


func test_every_photo_has_its_pictures() -> void:
	for line in Ending.read_block("album"):
		var bits := line.split("|")
		check(bits.size() >= 4, "a photo is missing a field: %s" % line)
		for who in bits[0].split(","):
			check(ResourceLoader.exists(Ending.PORTRAIT % who.strip_edges()), "no portrait for %s" % who)
		check(ResourceLoader.exists(Ending.ART % ("photo_" + bits[1].strip_edges())), "no place called %s" % bits[1])
