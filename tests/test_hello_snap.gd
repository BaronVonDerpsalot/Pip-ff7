extends SmokeTest
## Hello snap: answering hellos wins, answering too soon or a near miss costs a lolly, missing one gets the bellow.

const SCENE := "res://scenes/minigames/hello_snap.tscn"

var _game: Node


func _open() -> void:
	_game = (load(SCENE) as PackedScene).instantiate()
	for quick: String in ["letter_time", "hang_time"]:
		_game.set(quick, 0.02)
	_game.set("answer_time", 0.6)
	_game.set("rest_time", 0.3)
	add_child(_game)
	Engine.time_scale = 6.0
	await frames(3)


func _close() -> void:
	Engine.time_scale = 1.0
	GameState.clear_flag("hello_snap_done")
	_game.queue_free()
	await frames(2)


## Waits for the game to reach one of `states`; false if it never does.
func _until(states: Array) -> bool:
	for i in 2000:
		if _game.get("_state") in states:
			return true
		await frames(1)
	return false


func test_answering_every_hello_wins() -> void:
	await _open()
	_game.answer()
	for i in 200:
		if not await _until(["open", "won", "over"]) or _game.get("_state") != "open":
			break
		check(_game.get("_word") in _game.HELLOS, "answerable word %s isn't a hello" % _game.get("_word"))
		_game.answer()
	check(_game.get("_state") == "won", "answering every hello should win, got %s" % _game.get("_state"))
	check(_game.get("_lollies") == _game.LOLLIES, "no lolly should be lost")
	await _close()


func test_jumping_the_gun_and_missing_cost_lollies() -> void:
	await _open()
	_game.answer()
	check(await _until(["typing"]), "no card dealt")
	_game.answer()
	check(_game.get("_lollies") == _game.LOLLIES - 1, "answering too soon should cost a lolly")
	_game.answer()
	check(_game.get("_lollies") == _game.LOLLIES - 1, "a press while he grumbles should be ignored")
	for i in 100:
		if not await _until(["open", "showing", "over"]) or _game.get("_state") == "over":
			break
		if _game.get("_state") == "showing":
			check(_game.get("_word") not in _game.HELLOS, "a hello was shown as a near miss")
		# Let hellos go by: each one should bellow and cost a lolly.
		await _until(["judging", "typing", "over"])
		await _until(["typing", "over"])
	check(_game.get("_state") == "over", "running out of lollies should end it")
	await _close()


func test_answering_a_near_miss_costs_a_lolly() -> void:
	await _open()
	_game.answer()
	check(await _until(["open"]), "the first card should be a hello")
	_game.answer()
	for i in 100:
		var dealt := await _until(["open", "showing"])
		check(dealt, "no next card")
		if not dealt or _game.get("_state") == "showing":
			break
		_game.set("_score", 0)   # else one time in 126 it deals nothing but hellos, and he wins before a near miss
		_game.answer()
	_game.answer()
	check(_game.get("_lollies") == _game.LOLLIES - 1, "answering a near miss should cost a lolly")
	await _close()
