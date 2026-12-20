extends SmokeTest
## The Prologue marsh plays through its middle in the story order (THE-214): the fairy and the frog drummer first, the
## pool's exit shut until a fart wakes him, and only then Firefly arrives and the light is spread. Pip's own presses
## are stood in for by pressing `talk` whenever a box is open. Prints a PASS or FAIL line with the numbers behind it.

const POOL := "res://scenes/screens/m1_lilypad_pool_morning_01.tscn"
const MIST := "res://scenes/screens/m1_light_in_mist_morning_01.tscn"


func _enter_tree() -> void:
	SaveGame.autosave_enabled = false
	GameState.reset()


func _exit_tree() -> void:
	SaveGame.autosave_enabled = true
	GameState.reset()


func _press_talk() -> void:
	var ev := InputEventAction.new()
	ev.action = &"talk"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(1)
	ev = InputEventAction.new()
	ev.action = &"talk"
	ev.pressed = false
	Input.parse_input_event(ev)


## Presses talk while a box is open, until `done` says so or `limit` frames pass. Returns whether it finished.
func _mash_until(done: Callable, limit := 1500) -> bool:
	for i in limit:
		if done.call():
			return true
		if DialogueBox.is_open(get_tree()) and i % 6 == 0:
			await _press_talk()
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
	return Prologue.done("pr_squirrels_run") and not Cutscene.running and mist.get_node_or_null("World/Squirrel") == null


func test_pool_order() -> void:
	GameState.set_flag(Prologue.FLAG)
	var pool := (load(POOL) as PackedScene).instantiate() as Screen
	add_child(pool)
	var drummer := pool.get_node("World/FrogDrummer") as Villager
	var exit := pool.get_node("Exits/top_85") as ScreenExit
	var ok := await _mash_until(_fairy_scene_over)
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
	ok = await _mash_until(_light_spread)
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
