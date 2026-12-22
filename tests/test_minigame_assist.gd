extends SmokeTest
## Easy mode and skip (THE-271): a game's numbers ease and come back, rhythm windows widen, the card opens on `menu`
## in a game started from the world and pauses it, and skipping is remembered.

const SNAKE := "res://scenes/minigames/mushroom_snake.tscn"
const BAND := "res://scenes/minigames/band_awake.tscn"


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		e.strength = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await frames(2)


func test_easy_mode_eases_and_comes_back() -> void:
	var was := MinigameAssist.easy()
	MinigameAssist.set_easy(false, get_tree())
	var snake := (load(SNAKE) as PackedScene).instantiate()
	var arena := (load(BAND) as PackedScene).instantiate() as MinigameArena
	add_child(arena)
	var band := arena.game
	var step: float = snake.get("step_time")
	var loss: Array = (band.get("crowd_loss") as Array).duplicate()
	add_child(snake)
	MinigameAssist.apply(snake)
	MinigameAssist.apply(band)
	check(is_equal_approx(snake.get("step_time"), step), "normal mode leaves the numbers alone")
	MinigameAssist.set_easy(true, get_tree())
	check(snake.get("step_time") > step, "easy mode slows the snake")
	check(band.get("crowd_loss")[0] < loss[0], "and the crowd leaves more slowly")
	check(BeatClock.good_window() > BeatClock.GOOD, "and the beat windows are wider")
	MinigameAssist.apply(snake)
	MinigameAssist.set_easy(false, get_tree())
	check(is_equal_approx(snake.get("step_time"), step), "turning it off puts the snake's own number back")
	check(band.get("crowd_loss") == loss, "and the band's")
	MinigameAssist.set_easy(was, get_tree())
	snake.queue_free()
	arena.queue_free()
	await frames(2)


## Every property EASY names is really on the game, so a renamed export can't quietly stop easing.
func test_every_eased_number_exists() -> void:
	for path: String in MinigameAssist.EASY:
		var game: Node = (load(path) as GDScript).new()
		for property: String in MinigameAssist.EASY[path]:
			check(property in game, "%s has %s" % [path.get_file(), property])
		game.free()


func test_card_skips_the_game() -> void:
	var left := [false]
	MinigameLink.start_here(get_tree(), "stone_skimming", func() -> void: left[0] = true)
	await frames(3)
	await _press(&"menu")
	check(MinigameAssist.is_open(), "menu opens the card")
	check(get_tree().paused, "which pauses the game")
	await _press(&"menu")
	check(not MinigameAssist.is_open() and not get_tree().paused, "menu closes it again")
	await _press(&"menu")
	await _press(&"move_down")
	await _press(&"move_down")
	await _press(&"talk")
	check(left[0] and not MinigameLink.active(), "the third row skips the game")
	check(not get_tree().paused, "and the world runs again")
	check(GameState.get_flag("skipped_stone_skimming"), "the skip is remembered")
	GameState.clear_flag("skipped_stone_skimming")
	GameState.clear_flag("played_stone_skimming")
	await frames(2)


## Skipping the tiptoe or the race sets what finishing would have, and pays what it pays.
func test_skip_set_piece() -> void:
	var district: Node = (load("res://scripts/district_3d.gd") as GDScript).new()
	var pebbles := GameState.pebbles
	GameState.set_flag("barrow_race_on")
	district.skip_set_piece({"begin": "barrow_race_on", "sets": "barrow_raced", "on_sets": ["barrow_raced | pebbles:40"]})
	check(GameState.get_flag("barrow_raced"), "the race counts as run")
	check(not GameState.get_flag("barrow_race_on"), "and the clock is off")
	check(GameState.pebbles == pebbles + 40, "and it pays")
	district.free()
	GameState.clear_flag("barrow_raced")
	GameState.clear_flag("barrow_race_on")
	GameState.pebbles = pebbles
