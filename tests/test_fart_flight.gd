extends SmokeTest
## Fart flight (THE-272) from the first card to the last: a bot flies to the win and into the encore, bumps are
## forgiven up to a point, a splash can be retried, and herons always leave a way past.

const SCENE := "res://scenes/minigames/fart_flight.tscn"

var _flight: Node


func _open(bot := false) -> void:
	_flight = (load(SCENE) as PackedScene).instantiate()
	_flight.set("autopilot", bot)
	add_child(_flight)
	await frames(3)
	_flight.set_process(false)  # stepped by hand, so the machine's speed doesn't matter
	(_flight.get("_rng") as RandomNumberGenerator).seed = 7


func _close() -> void:
	GameState.clear_flag("fart_flight_best")
	GameState.clear_flag("fart_flight_done")
	_flight.queue_free()
	await frames(2)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		e.strength = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await frames(2)


func _fly(seconds: float, until := "") -> void:
	for i in int(seconds * 60.0):
		_flight.call("_process", 1.0 / 60.0)
		if _flight.get("_state") == until:
			return
		if i % 60 == 0:
			await frames(1)  # lets finished sounds and puffs go


func test_win_then_encore() -> void:
	await _open(true)
	await _fly(2.0)
	check(_flight.get("_state") == "ready" and _flight.get("_score") == 0, "nothing starts before he does")
	await _press(&"fart")
	check(_flight.get("_state") == "flying", "a fart starts it")
	await _fly(90.0, "won")
	check(_flight.get("_state") == "won", "the bot wins, got %s with %d" % [_flight.get("_state"), _flight.get("_score")])
	check(GameState.get_flag("fart_flight_done"), "the win is flagged")
	check(GameState.get_flag("fart_flight_best") == 20, "the best is kept")
	await _press(&"fart")
	check(_flight.get("_state") == "won", "mashing doesn't skip the card")
	await _fly(5.0)
	check(_flight.get("_state") == "won" and _flight.get("_score") == 20, "he dances on, safe, until asked")
	await _press(&"talk")
	check(_flight.get("_state") == "flying" and _flight.get("_encore"), "talk carries on")
	await _fly(6.0)
	check(_flight.get("_score") > 20, "and the reeds keep counting")
	await _close()


func test_bumps_then_splash_then_retry() -> void:
	await _open()
	await _press(&"talk")
	await _fly(0.2)
	await _fly(20.0, "down")
	check(_flight.get("_state") == "down", "left alone, he ends in the water")
	check(_flight.get("_bumps") == 0, "after using up his bumps")
	await _press(&"fart")
	check(_flight.get("_state") == "down", "mashing doesn't skip the splash")
	await _fly(1.0)
	await _press(&"fart")
	check(_flight.get("_state") == "flying" and _flight.get("_score") == 0 and _flight.get("_bumps") == 2, "then one press flies again")
	await _close()


func test_herons_leave_a_way_past() -> void:
	await _open(true)
	await _press(&"talk")
	_flight.set("_score", 8)
	_flight.set("_encore", true)
	var met := 0
	var tight := 0
	for i in 60 * 60:
		_flight.set("_bumps", 2)
		_flight.call("_process", 1.0 / 60.0)
		if i % 60 == 0:
			await frames(1)
		for h: Dictionary in _flight.get("_herons"):
			if h.has("met") or (h["pos"] as Vector2).x > 520.0:
				continue
			h["met"] = true
			met += 1
			for p: Dictionary in _flight.get("_pairs"):
				if absf(p["x"] - 520.0) < 55.0 + 52.0 + 40.0:
					tight += 1
	check(met >= 5, "herons come, got %d" % met)
	check(tight == 0, "none meets him among the reeds, got %d" % tight)
	await _close()
