extends SmokeTest
## The Prologue marsh plays through its middle in the story order (THE-214): the fairy and the frog drummer first, the
## pool's exit shut until a fart wakes him, and only then Firefly arrives and the light is spread. Pip's own presses
## are stood in for by pressing `talk` whenever a box is open. Prints a PASS or FAIL line with the numbers behind it.

const POOL := "res://scenes/screens/m1_lilypad_pool_morning_01.tscn"
const ARRIVAL := "res://scenes/screens/m1_arrival_morning_01.tscn"
const SIGN := "res://scenes/screens/m1_sign_morning_01.tscn"
const MIST := "res://scenes/screens/m1_light_in_mist_morning_01.tscn"


func _enter_tree() -> void:
	SaveGame.autosave_enabled = false
	ViewPrefs.set_marsh_3d(false, false)  # the paintings; test_marsh_view_3d.gd runs the same tests in 3D
	GameState.reset()


func _exit_tree() -> void:
	SaveGame.autosave_enabled = true
	ViewPrefs._marsh = -1
	GameState.reset()


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(1)
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)


## How many times a scene has been seen waiting for the fart button.
var asked := 0


## Presses talk while a box is open, until `done` says so or `limit` frames pass. Returns whether it finished.
func _mash_until(done: Callable, limit := 1500) -> bool:
	for i in limit:
		var boxes := get_tree().get_nodes_in_group(&"dialogue_box").filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
		if boxes.size() > 1:
			check(false, "two dialogue boxes are open at once")
			return false
		if done.call():
			return true
		if DialogueBox.is_open(get_tree()) and i % 6 == 0:
			await _press(&"talk")
		elif i % 6 == 0 and get_children().any(func(c: Node) -> bool: return c is Screen and (c as Screen).pip.rooted):
			asked += 1
			await _press(&"fart")  # "Do the thing": the scene waits for the player's own fart
		else:
			await frames(1)
	return done.call()


func _fairy_scene_over() -> bool:
	return Prologue.done("pr_fairy_and_frog") and not DialogueBox.is_open(get_tree())


func _drummer_woken() -> bool:
	return GameState.get_npc_flag("frog_drummer", "woken") == true


func _light_spread() -> bool:
	return Prologue.done("pr_spread_the_light") and not DialogueBox.is_open(get_tree())


func exit_open(exit: ScreenExit) -> bool:
	return exit.open


func flight_over(mist: Screen) -> bool:
	return Prologue.done("pr_after_the_squirrel") and not Cutscene.running and mist.get_node_or_null("World/Squirrel") == null


func test_pool_order() -> void:
	GameState.set_flag(Prologue.FLAG)
	var pool := (load(POOL) as PackedScene).instantiate() as Screen
	add_child(pool)
	var drummer := pool.get_node("World/FrogDrummer") as Villager
	var exit := pool.get_node("Exits/top_85") as ScreenExit
	var ok := await _mash_until(_fairy_scene_over, 3000)
	check(ok, "the fairy and the frog scene never played")
	check(not Prologue.done("pr_firefly_arrives"), "Firefly arrived before the drummer was woken")
	check(not GameState.get_flag(FireflyFollower.FLAG), "Firefly joined before the drummer was woken")
	check(not exit.open, "the pool's exit is open before the drummer is woken")
	await frames(30)
	check(not Prologue.done("pr_firefly_arrives"), "Firefly arrived while the drummer still drums")
	# Pip stands by him and farts.
	pool.pip.position = drummer.position + Vector2(-170, 40)
	await frames(3)
	pool.pip.fart()
	ok = await _mash_until(_drummer_woken, 600)
	check(ok, "a fart beside the drummer didn't wake him")
	# The bug from the third play notes: he could leave between the wake and her scene, and met her at the sign first.
	await frames(2)
	check(pool.pip.scripted or Cutscene.running or Prologue.done("pr_firefly_arrives"),
			"Pip can walk off between the drummer waking and Firefly's scene")
	check(not GameState.get_flag(FireflyFollower.FLAG) or Prologue.done("pr_firefly_arrives"),
			"Firefly joined before she was introduced")
	asked = 0
	ok = await _mash_until(_light_spread, 3600)  # he is sick for three seconds before he says a word
	check(asked > 0, "Firefly's scene never waited for the player's fart")
	check(not pool.pip.rooted and not pool.pip.scripted, "Pip is still held after Firefly's scene")
	check(ok, "Firefly's scenes never played after the wake (arrived=%s, spread=%s)" % [
		Prologue.done("pr_firefly_arrives"), Prologue.done("pr_spread_the_light")])
	check(GameState.get_flag(FireflyFollower.FLAG), "Firefly didn't join")
	await _mash_until(exit_open.bind(exit), 600)
	check(exit.open, "the exit stayed shut after the drummer woke")
	pool.queue_free()
	await frames(2)


func test_squirrel_flight() -> void:
	GameState.reset()
	GameState.set_flag(Prologue.FLAG)
	var mist := (load(MIST) as PackedScene).instantiate() as Screen
	add_child(mist)
	var ok := await _mash_until(flight_over.bind(mist), 3000)
	check(ok, "the squirrel flight never finished (running=%s, squirrel gone=%s)" % [
		Cutscene.running, mist.get_node_or_null("World/Squirrel") == null])
	check(not mist.pip.scripted, "Pip is still under a cutscene's control")
	check((mist.get_node("Exits/top") as ScreenExit).open, "the way on is shut after the flight")
	mist.queue_free()
	await frames(2)


func _scene_over(id: String) -> bool:
	return Prologue.done(id) and not Cutscene.running


func test_puddle_and_tub_scenes_play_out() -> void:
	# THE-241: the staged scenes finish, leave Pip free, and the tub goes from the path into the bag.
	GameState.reset()
	GameState.set_flag(Prologue.FLAG)
	GameState.set_flag("beat:pr_first_land")  # played on the 3D marsh
	for pair: Array in [[ARRIVAL, "pr_first_puddle"], [SIGN, "pr_first_tub"]]:
		var screen := (load(pair[0]) as PackedScene).instantiate() as Screen
		add_child(screen)
		await frames(3)
		if pair[0] == SIGN:
			check(screen.get_node_or_null("World/tub") != null, "no tub on the path")
		var ok := await _mash_until(_scene_over.bind(pair[1]), 3000)
		check(ok, "%s never finished" % pair[1])
		check(not screen.pip.scripted, "Pip is still under a cutscene's control after %s" % pair[1])
		if pair[0] == SIGN:
			check(screen.get_node_or_null("World/tub") == null, "the tub is still on the path")
			check(GameState.item_count("ice_cream_tub") == 1, "no tub in the bag")
		screen.queue_free()
		await frames(2)


func test_a_scene_lets_go_of_a_held_fart() -> void:
	# THE-241: fart held down as a scene began stayed charging after it, so Pip could only creep.
	GameState.reset()
	var screen := (load(ARRIVAL) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(3)
	screen.pip.fart_power.press()
	await frames(3)
	check(screen.pip.fart_power.charging, "holding fart didn't charge one")
	screen.pip.scripted = true
	await frames(3)
	check(not screen.pip.fart_power.charging, "the held fart is still charging in a scene")
	screen.queue_free()
	await frames(2)


func test_a_shake_keeps_a_scenes_zoom() -> void:
	# THE-279: the camera shake set the zoom back to 1 when it settled, so every close-up snapped to wide.
	GameState.reset()
	var screen := (load(ARRIVAL) as PackedScene).instantiate() as Screen
	add_child(screen)
	var cam := Camera2D.new()
	cam.zoom = Vector2(1.6, 1.6)
	screen.add_child(cam)
	cam.make_current()
	await frames(3)
	Feel.shake(0.8)
	for i in 90:
		await frames(1)
		if cam.zoom.x < 1.55:
			break
	check(cam.zoom.x > 1.55, "the shake pulled the camera out to %.2f" % cam.zoom.x)
	screen.queue_free()
	await frames(2)


func test_the_old_firefly_is_not_on_the_marsh() -> void:
	# THE-279: a minigame host in Firefly's old body stood by the path on the way back in.
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/minigames/spots.json"))
	check(JSON.stringify(spots).contains("mist_snake"), "the mushroom snake's spot is gone")
	GameState.reset()
	GameState.set_flag(Prologue.FLAG)
	for id: String in ["pr_whos_her", "pr_squirrels_run", "pr_after_the_squirrel"]:
		GameState.set_flag("beat:" + id)
	var mist := (load(MIST) as PackedScene).instantiate() as Screen
	add_child(mist)
	await frames(10)
	for villager: Villager in get_tree().get_nodes_in_group(&"villagers"):
		check(villager.creature != "firefly", "%s wears Firefly's old body" % villager.name)
	mist.queue_free()
	await frames(2)
