extends SmokeTest
## The grey Cypress Banks sneak (THE-405): every level can be done without being caught, every shiny thing can be reached, and
## being caught carries him down a level with his hands empty.

const SCENE := "res://scenes/grey/cypress_sneak.tscn"
const STEP := 1.0 / 30.0

var _arena: MinigameArena
var _game: SneakTest


func _open() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game as SneakTest
	await frames(2)
	_game._talk()


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("cypress_sneak_done")


func test_each_level_can_be_done() -> void:
	await _open()
	_game.autopilot = true
	for n in SneakLevels.LEVELS.size():
		_game.open_level(n, false)
		_game.alert = SneakTest.ALERT_MOST   # as hard as it gets
		_game._state = "playing"
		_game.set_process(false)
		var t := 0.0
		while t < 120.0 and _game.level == n and not _game._busy and _game._state == "playing":
			_game._process(STEP)
			t += STEP
			if int(t / STEP) % 120 == 0:
				await frames(1)
		_game.set_process(true)
		check(_game.carried_down == 0 and t < 120.0, "level %d can be done uncaught: %.0f s (stop %d of %d, at %s, way %s)" % [n + 1, t, _game._bot_i, (_game._spec.bot as Array).size(), _game.pip_at, _game._bot_path])
		print("sneak: level %d, %.0f s" % [n + 1, t])
		for i in 90:
			if not _game._busy:
				break
			await get_tree().create_timer(0.05).timeout
		_game.carried_down = 0
	check(_game._state == "won", "and the stash is at the end of it")
	await _close()


func test_layouts() -> void:
	await _open()
	for n in SneakLevels.LEVELS.size():
		_game.open_level(n, false)
		var from := _game.pip_at
		for p: Array in (_game._spec.loot as Array) + [_game._spec.goal, _game._spec.drop]:
			check(_game.can_stand(p[0], p[1]) and _game.route(from, Vector3(p[0], 0, p[1])).size() > 1, "level %d: he can walk to %s" % [n + 1, p])
		for h: Array in _game._spec.houses:
			var z: float = float(SneakLevels.TIER_Z[h[0]][0]) - 0.9
			check(_game._in_house(Vector3(h[1], 0, z)) >= 0 and _game.route(from, Vector3(h[1], 0, z)).size() > 1, "level %d: the doorway at %s hides him" % [n + 1, h[1]])
	await _close()


func test_caught() -> void:
	await _open()
	check(_arena.opens_menu(), "the pause menu opens over it, as the way out")
	_game.open_level(1, false)
	_game._loot[0].held = true
	_game.pip_at = _game.guards[0].at + Vector3(-1.5, 0, 0)
	for i in 400:
		await get_tree().create_timer(0.03).timeout
		if _game.carried_down > 0 and not _game._busy:
			break
	check(_game._carrier.skin == SneakLevels.LEVELS[1].guards[0].skin, "the one who caught him is the one who carries him")
	check(_game.in_cell and _game._locked_in(_game.pip_at) and not _game._door_open, "he is locked in the wash house")
	check((_game.guards[0].body as KitCreature).skin == _game._carrier.skin, "and the same one stands outside")
	check(_game.route(_game.pip_at, _game._on_walk(_game._spec.goal))[-1].x < 1.0, "there is no way out while it's shut")
	await _break_out()
	check(not _game.in_cell and _game.carried_down == 1, "a noise in the corner gets it open, and he gets out")
	check(_game.alert == 1, "and they are on the lookout for him")
	check(_game.level == 0, "stood in front of somebody, he is carried down a level")
	check(_game.loot_got.is_empty(), "and what he had goes back")
	check(Vector2(_game.pip_at.x - _game._spec.drop[0], _game.pip_at.z - _game._spec.drop[1]).length() < 0.6, "he is put down near the top of it")
	await _close()


## Farts in the far corner, stands by the wall, and goes when they are bent over it.
func _break_out() -> void:
	_game.set_process(false)
	_game.noise(Vector3(-3.8, 0, 1.8), 10.0, _game.lights, _game.guards)
	_game.pip_at = Vector3(0.2, 0, -1.2)
	for i in 600:
		if _game._door_open and _game.guards[0].state == "look":
			break
		_game._process(STEP)
	check(_game._door_open and _game._locked_in(_game.guards[0].at), "they open up and go in to look")
	_game.autopilot = true
	_game._bot_path = _game.route(_game.pip_at, _game._on_walk(_game._spec.goal))
	for i in 200:
		if _game._busy:
			break
		_game._process(STEP)
	_game.set_process(true)
	_game.autopilot = false
	for i in 60:
		if not _game._busy:
			break
		await get_tree().create_timer(0.05).timeout


## Doing nothing much in there never leaves him stuck: they lock up again, and it opens again.
func test_the_wash_house_again() -> void:
	await _open()
	_game.open_level(2, false)
	_game._carrier.visible = true
	_game._busy = true
	await _game._lock_in(1, true)
	_game.set_process(false)
	for go in 2:
		_game.noise(_game.pip_at, 10.0, _game.lights, _game.guards)
		var opened := false
		for i in 900:
			_game._process(STEP)
			opened = opened or _game._door_open
			if opened and not _game._door_open:
				break
		check(opened and not _game._door_open and _game._locked_in(_game.pip_at), "go %d: opened, looked, locked up again" % (go + 1))
	_game.set_process(true)
	await _break_out()
	check(_game.level == 1 and not _game.in_cell, "then he gets out, one level down")
	await _close()


## A toot too small to carry still reaches whoever is outside, and stood in the doorway he can't hold it open.
func test_the_wash_house_door() -> void:
	await _open()
	_game.open_level(2, false)
	_game._carrier.visible = true
	_game._busy = true
	await _game._lock_in(1, true)
	_game.set_process(false)
	var far := Vector3(-4.6, 0, 2.6)
	_game.noise(far, SneakTest.HEAR[FartMoves.Level.TOOT], _game.lights, _game.guards)
	check(far.distance_to(_game.guards[0].at) > SneakTest.HEAR[FartMoves.Level.TOOT] and _game.guards[0].state == "hear", "a toot in the far corner is heard outside")
	for i in 900:
		_game._process(STEP)
		if _game._door_open:
			break
	_game.pip_at = Vector3(0.8, 0, 0.0)   # in the doorway
	for i in 900:
		_game._process(STEP)
		if not _game._door_open:
			break
	check(not _game._door_open and _game._locked_in(_game.pip_at), "stood in the doorway, he is nudged in and it shuts")
	_game.set_process(true)
	await _close()


## In a doorway he is gone from sight; right beside somebody he isn't, even behind their back.
func test_hidden_and_beside() -> void:
	await _open()
	_game.open_level(1, false)
	var h: Array = _game._spec.houses[0]
	_game.pip_at = Vector3(h[1], 0, float(SneakLevels.TIER_Z[h[0]][0]) - 0.8)
	await frames(3)
	check(_game.hidden and not _game.pip.visible and _game._doors[0].visible, "the door shuts and he can't be seen")
	var g: Dictionary = _game.guards[0]
	var behind := Vector3(sin(g.yaw), 0, cos(g.yaw)) * -1.0
	var none: Array[Dictionary] = []
	var him: Array[Dictionary] = [g]
	check(_game.sight_of(g.at + behind * 1.3, none, him) > 0.0, "stood right behind somebody he is noticed")
	check(_game.sight_of(g.at + behind * 2.4, none, him) == 0.0, "further back he isn't")
	check(_game.pip.get_parent() != null and _game._catcher() == g, "whoever is on his walk is the one who gets him")
	await _close()


func test_noise() -> void:
	await _open()
	_game.open_level(1, false)
	var who: Dictionary = _game.guards[0]
	_game.noise(_game.pip_at, 5.0, _game.lights, _game.guards)
	check(who.state == "beat", "a toot is too quiet from the far end")
	_game.noise(Vector3(-7.5, 0, 6.2), SneakTest.HEAR[FartMoves.Level.BLAST], _game.lights, _game.guards)
	check(who.state == "hear", "a blast isn't")
	for i in 300:
		_game._tick_guard(who, STEP)
		if who.state == "look":
			break
	check(who.state == "look" and (who.at as Vector3).distance_to(Vector3(-7.5, 0, 6.2)) < 0.8, "and he goes to look where it was made")
	await _close()


## Somebody who stands guard has to be drawn off: running for it along either edge gets him caught.
func test_no_running_past() -> void:
	await _open()
	for n: int in [1, 2]:
		_game.open_level(n, false)
		var who: Dictionary = _game.guards[0 if n == 1 else 2]
		var walk: Array = SneakLevels.TIER_Z[0 if n == 1 else 2]
		for z: float in [walk[0] + 0.02, (walk[0] + walk[1]) * 0.5, walk[1] - 0.02]:
			_game.lights.clear()
			_game.guards.assign([who])
			_game.pip_at = Vector3(who.at.x - 7.0, who.at.y, z)
			check(not _game.dash_works(PackedVector2Array([Vector2(who.at.x + 2.0, z)]), 1.0), "level %d: he can't run past at z %.1f" % [n + 1, z])
	await _close()


## The player's own hands: walking, and a fart held and let go.
func test_controls() -> void:
	await _open()
	var from := _game.pip_at.x
	Input.action_press(&"move_right")
	await get_tree().create_timer(0.4).timeout
	Input.action_release(&"move_right")
	check(_game.pip_at.x > from + 0.5, "move_right walks him right: %.1f m" % (_game.pip_at.x - from))
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"fart"
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(0.6).timeout
	check(_game._meter.share() < 0.95 and not _game._charging, "a held fart goes off when it's let go (gas %.2f)" % _game._meter.share())
	await _close()
