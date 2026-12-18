extends Node
## Drives TurnFight through its windows and saves screenshots.

var fight: TurnFight
var out := "/tmp/shots/"
var tag := ""


func _ready() -> void:
	var group := "murk_mix"
	var ff := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("group="):
			group = a.trim_prefix("group=")
		if a == "solo":
			ff = false
		if a.begins_with("tag="):
			tag = a.trim_prefix("tag=")
	Combat.lab = true
	Combat.lab_firefly = ff
	Combat.reset_lab()
	Combat.group = group
	Combat.return_to = ""
	fight = (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
	add_child(fight)
	await _sequence()
	get_tree().quit()


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + tag + name + ".png")
	print("shot ", name)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func until(cond: Callable, limit := 30.0) -> bool:
	var t := 0.0
	while not cond.call() and t < limit:
		await get_tree().process_frame
		t += get_process_delta_time()
	return cond.call()


func _sequence() -> void:
	await wait(0.6)
	await shot("01_intro")
	await until(func() -> bool: return not fight._busy)
	await wait(0.5)
	await shot("02_idle")
	fight.pip_atb = 1.0
	fight.ff_atb = 0.0
	await until(func() -> bool: return fight.menu == TurnFight.Menu.COMMANDS)
	await wait(0.4)
	await shot("03_commands")
	fight._choose_command("Fart")
	await wait(0.4)
	await shot("04_farts")
	fight._back()
	fight.cursor = 0
	fight._choose_command("Bonk")
	await wait(0.4)
	await shot("05_target")
	if fight.menu == TurnFight.Menu.TARGET:
		fight._step_cursor(1)
		await wait(0.3)
		await shot("06_target_second")
		fight._choose()
	await wait(0.55)
	await shot("07_bonk")
	await until(func() -> bool: return not fight._busy and fight._queue.is_empty())
	if fight.firefly:
		fight.ff_atb = 1.0
		fight.pip_atb = 0.0
		await until(func() -> bool: return fight.menu == TurnFight.Menu.FIREFLY)
		await wait(0.4)
		await shot("08_firefly_menu")
		fight.sub_cursor = 0
		fight._choose()
		await wait(0.9)
		await shot("09_glow")
		await until(func() -> bool: return not fight._busy and fight._queue.is_empty())
	fight.pip_atb = 1.0
	await until(func() -> bool: return fight.menu == TurnFight.Menu.COMMANDS)
	fight._choose_command("Item")
	await wait(0.4)
	await shot("10_items")
	fight._back()
	if fight.firefly:
		fight.light = 6
		fight._choose_command("Feed")
		await wait(1.1)
		await shot("11_feed")
		await until(func() -> bool: return not fight._busy and fight._queue.is_empty())
		fight.ff_atb = 0.0
		fight._hurt_pip(fight.pip_hp)
		await wait(1.0)
		await shot("12_pip_down")
		fight.ff_atb = 1.0
		await until(func() -> bool: return fight.menu == TurnFight.Menu.FIREFLY)
		await wait(0.4)
		await shot("13_pong_salts")
		fight.light = 0
		fight.menu = TurnFight.Menu.NONE
		fight._show_menus()
	else:
		fight._hurt_pip(fight.pip_hp)
	await until(func() -> bool: return fight.over, 20.0)
	await wait(4.0)
	await shot("14_game_over")
