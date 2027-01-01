extends SmokeTest
## The third sneak test, the heist (THE-415): everywhere can be walked to, the cap, tray, butler, newt and pipes do what the card says,
## and being caught ends in the wash house. The way through and the dance are in test_sneak_heist_way.gd, apart so they run side by side.

const SCENE := "res://scenes/grey/cypress_heist.tscn"
const R := preload("res://scripts/minigames/sneak_heist_rooms.gd")

var _arena: MinigameArena
var _game: SneakHeist
var _none: Array[Dictionary] = []


func _open(place: int) -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game as SneakHeist
	await frames(2)
	_game._talk()
	_game.open_level(place)
	_game.set_process(false)


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("cypress_heist_done")


func test_layouts() -> void:
	await _open(R.LAUNDRY)
	for n in R.PLACES.size():
		_game.open_level(n)
		var from := _game.pip_at
		var spec := _game._spec
		var spots: Array = (spec.loot as Array).duplicate()
		for x: Dictionary in (spec.doors as Array) + (spec.hatches as Array) + (spec.pipes as Array):
			spots.append(x.at)
		for c: Array in spec.closets:
			spots.append([c[0], float(c[1]) + 0.8])
		for p: Array in (spec.pegs as Array) + (spec.tubs as Array):
			spots.append([p[0], float(p[1]) + 0.9])
		if spec.has("tray"):
			spots.append([spec.tray[0], float(spec.tray[1]) + 1.0])
		for g: Dictionary in spec.guards:
			spots.append_array(g.path)
		for p: Array in spots:
			var way := _game.route(from, Vector3(p[0], 0, p[1]))
			check(not way.is_empty() and way[-1].distance_to(Vector2(p[0], p[1])) < 0.75, "%s: he can walk to %s" % [spec.name, p])
		for x: Dictionary in (spec.doors as Array) + (spec.hatches as Array):
			_game.open_level(x.to)
			check(_game.can_stand(x.land[0], x.land[1]), "%s: he lands on the floor at %s" % [spec.name, x.land])
			for d: Dictionary in _game._spec.doors:
				check(Vector2(d.at[0] - x.land[0], d.at[1] - x.land[1]).length() > 0.9, "and not in a doorway: %s" % [x.land])
			_game.open_level(n)
		for c: Array in spec.closets:
			if int(c[4]) >= 0:
				check(int(spec.closets[c[4]][4]) == (spec.closets as Array).find(c), "%s: portraits are joined both ways" % spec.name)
	await _close()


## One person, and Pip `gap` metres in front of them.
func _facing(who: Dictionary, gap: float) -> Array[Dictionary]:
	who.at = Vector3(0, 0, -2.0)
	who.yaw = 0.0
	who.state = "beat"
	_game.pip_at = Vector3(0, 0, -2.0 + gap)
	return [who] as Array[Dictionary]


func test_cap_and_tray() -> void:
	await _open(R.KITCHEN)
	_game._solids.clear()
	var g := _facing(_game.guards[0], 4.0)
	check(_game.sight_of(_game.pip_at, _none, g) > 0.0, "a woodland creature in a kitchen is seen")
	_game.capped = true
	check(_game.sight_of(_game.pip_at, _none, g) == 0.0, "a maid isn't, from there")
	g = _facing(_game.guards[0], 1.6)
	check(_game.sight_of(_game.pip_at, _none, g) > 0.0, "close up she is")
	_game.cups = 1
	check(_game.sight_of(_game.pip_at, _none, g) == 0.0, "but not with a tray")
	_game._tick_tea(0.1)
	check(g[0].state == "ask" and _game.beside().get("what", "") == "tea", "they ask for their tea")
	_game._use()
	check(g[0].state == "beat" and _game.cups == 0, "and get it")
	g[0].served = false
	_game.cups = 1
	_game._tick_tea(0.1)
	_game._tick_tea(SneakHeist.PATIENCE + 0.1)
	check(_game.sight_of(_game.pip_at, _none, g) > 0.0, "kept waiting, they look properly")
	_game.guards[1].who = "butler"
	g = _facing(_game.guards[1], 4.0)
	check(_game.sight_of(_game.pip_at, _none, g) > 0.0, "the butler knows his maids")
	_game.cups = 0
	_game._fart_heard(FartMoves.Level.TOOT)
	check(not _game.capped and _game._cap_lies != null and _game.stink > 0.0, "a fart takes the cap off, and he smells")
	await _close()


func test_butler_and_nervous() -> void:
	await _open(R.GALLERY)
	var butler := _game.guards[0]
	var shaky := _game.guards[1]
	for go in 2:
		butler.state = "beat"
		_game.noise(butler.at, 5.0, _none, [butler] as Array[Dictionary], "pebble")
		check((butler.state == "hear") == (go == 0), "pebble %d: the butler goes once only" % (go + 1))
	butler.state = "beat"
	_game.noise(butler.at, 5.0, _none, [butler] as Array[Dictionary], "whistle")
	check(butler.state == "hear", "but he'd still go to a whistle")
	butler.state = "beat"
	butler.at = shaky.at + Vector3(6.0, 0, 0)
	_game.noise(shaky.at + Vector3(-3.0, 0, 0), 5.0, _none, _game.guards, "fart")
	check(shaky.state == "out" and butler.state == "hear" and butler.what == "scream", "the nervous one faints, and the scream brings the butler")
	check(_game.sight_of(shaky.at, _none, [shaky] as Array[Dictionary]) == 0.0, "nobody is seen by somebody who has fainted")
	for i in 260:
		_game._tick_guard(shaky, 0.05)
	check(shaky.state == "beat", "and gets up again")
	await _close()


func test_newt() -> void:
	await _open(R.GALLERY)
	_game.guards[2].at = Vector3(9.0, 0, 3.0)
	var newt := _game.newts[0]
	_game.pip_at = Vector3(5.0, 0, 3.8)
	for i in 40:
		_game._tick_newt(newt, 0.05)
	check(newt.state == "roam", "it takes no notice of him clean")
	newt.at = Vector3(0.0, 0, 3.8)
	_game.stink = 9.0
	for i in 60:
		_game._tick_newt(newt, 0.05)
	check(newt.state == "track" and newt.at.distance_to(_game.pip_at) < 1.6, "smelling, it comes right up to him")
	check(_game.guards[2].what == "newt" and _game.guards[2].state == "hear", "and honks, and they come")
	_game.pip_at = Vector3(-20.6, 0, -3.0)
	check(_game.beside().get("what", "") == "wash", "soapy water is somewhere to go")
	_game._use()
	check(_game.stink == 0.0 and _game._smells_best(newt.at) == Vector3.INF, "and then it has nothing to follow")
	await _close()


func test_pipes_and_portraits() -> void:
	await _open(R.GALLERY)
	_game.capped = true
	_game.pip_at = Vector3(-19.0, 0, 3.4)
	_game.guards[1].at = Vector3(4.0, 0, 2.0)
	_game._fart_heard(FartMoves.Level.BLAST)
	check(_game.capped and _game.stink == 0.0, "down a pipe it costs him nothing")
	check(_game.guards[1].state == "out", "and is smelt at the other end")
	_game.open_level(R.KITCHEN)
	_game.pip_at = Vector3(9.6, 0, -5.2)
	_game._fart_heard(FartMoves.Level.BLAST)
	_game.wise.clear()
	_game.open_level(R.GALLERY)
	var round_it := _game.guards.filter(func(g: Dictionary) -> bool: return g.state == "look" and g.what == "pipe")
	check(round_it.size() > 0, "from the next room, they're stood round it when he comes in: %d" % round_it.size())
	_game.pip_at = Vector3(-17.0, 0, -4.0)
	_game._use()
	check(_game.closet == 0 and not _game.slip(-1.0), "in a portrait, there's only one way along")
	check(_game.slip(1.0), "and he goes that way")
	await get_tree().create_timer(1.9).timeout
	check(_game.closet == 1 and absf(_game.pip_at.x + 6.0) < 0.1, "out of the other one")
	await _close()


func test_caught() -> void:
	await _open(R.GALLERY)
	_game.set_process(true)
	_game.capped = true
	_game.opened[R.LAUNDRY] = true
	_game._caught()
	for i in 400:
		await get_tree().create_timer(0.03).timeout
		if not _game._busy:
			break
	check(_game.in_cell and not _game.capped and _game.level == R.GALLERY, "he is locked in the wash house, without the cap")
	check(_game.beside().is_empty() and _game.sight_of(_game.pip_at, _game.lights, _game.guards) == 0.0, "nobody minds him in there")
	_game._up()
	for i in 100:
		await get_tree().create_timer(0.03).timeout
		if not _game._busy:
			break
	check(not _game.in_cell and _game.level == R.GALLERY and _game.capped, "out, he is back in the gallery, and he has his cap")
	check(_game.opened.has(R.LAUNDRY), "and the dumbwaiter still works")
	await _close()


func test_caught_mid_slide() -> void:
	await _open(R.GALLERY)
	_game.set_process(true)
	_game.closet = 0
	_game.pip_at = Vector3(_game._spec.closets[0][0], 0, float(_game._spec.closets[0][1]) + 0.8)
	var way := signf(float(_game._spec.closets[int(_game._spec.closets[0][4])][0]) - _game.pip_at.x)
	check(_game.slip(way), "he sets off behind the wall")
	_game._caught()
	for i in 400:
		await get_tree().create_timer(0.03).timeout
		if not _game._busy:
			break
	check(_game.in_cell and _game.closet == -1 and _game._can_move(), "in the wash house he is out in the room and can walk")
	await _close()


func test_the_fainted_arrest_nobody() -> void:
	await _open(R.GALLERY)
	for g in _game.guards:
		g.state = "out"
	check(_game._catcher().is_empty(), "somebody out cold came to get him")
	await _close()


## What the review items set to go straight to one bit.
func test_beginning_elsewhere() -> void:
	for at: String in ["room:3", "cell:3", "dance"]:
		GameState.set_flag(SneakTest.BEGIN, at)
		await _open_idle()
		_game._talk()
		for i in 200:
			if not _game._busy:
				break
			await get_tree().create_timer(0.03).timeout
		check(_game.level == (R.STUDY if at == "dance" else R.GALLERY) and _game.in_cell == (at == "cell:3"), "%s begins in %s" % [at, _game._spec.name])
		check(_game.capped != _game.in_cell, "%s: with a cap on, unless he is locked up" % at)
		if at == "dance":
			await get_tree().create_timer(0.2).timeout
			check(_game.dance != null and _game.dance.learning(), "and is asked to dance, lesson first")
		GameState.clear_flag(SneakTest.BEGIN)
		await _close()


func _open_idle() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game as SneakHeist
	await frames(2)
