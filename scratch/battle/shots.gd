extends Node
## Pictures of a fight's cards, lines and notes, and checks that foes wait for the player.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 res://scratch/battle/shots.tscn -- --pics=/tmp/fight

var dir := ""
var bad := 0


func ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	bad += 0 if good else 1


func snap(named: String) -> void:
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(dir.path_join(named + ".png"))


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func press(action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func until(what: Callable, frames := 1500) -> bool:
	for i in frames:
		if what.call():
			return true
		await get_tree().process_frame
	return false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
			DirAccess.make_dir_recursive_absolute(dir)
	GameState.flags.clear()
	Combat.forget_cards()
	GameState.set_flag(Combat.FIREFLY_FLAG, true)
	Combat.group = "road_blob_and_pups"
	Combat.lab = false
	GameSettings.set_value("battle_pace", 0)
	var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
	add_child(fight)
	ok(await until(func() -> bool: return fight._waiting_for_a), "the first fight explains the TIME bar")
	await snap("1_card_time")
	await press("talk")
	ok(await until(func() -> bool: return fight.menu == TurnFight.Menu.COMMANDS or fight.menu == TurnFight.Menu.FIREFLY), "a window opens")
	while fight._waiting_for_a or fight._busy:
		await press("talk") if fight._waiting_for_a else await get_tree().process_frame
	# Foes wait while a window is open, even ones already queued.
	var was := fight.pip_hp
	var gauges := fight.foes.map(func(f: BattleFoe) -> float: return f.atb)
	fight.foes[0].queued = true
	fight._queue.append(fight._foe_turn.bind(fight.foes[0]))
	await snap("2_choosing")
	await wait(12.0)
	ok(fight.pip_hp == was and fight.foes.map(func(f: BattleFoe) -> float: return f.atb) == gauges and not fight._queue.is_empty(),
			"12 seconds of thinking: nobody has moved")
	GameSettings.set_value("battle_pace", 2)
	ok(await until(func() -> bool: return fight.foes[0].atb < gauges[0] or fight._busy, 60), "on 'Never wait' the same foe comes")
	while fight._busy:   # a hit may bring a card of its own
		if fight._waiting_for_a:
			await press("talk")
		else:
			await get_tree().process_frame
	GameSettings.set_value("battle_pace", 0)
	# Blind: the card the first time, a line the next.
	fight._busy = true
	fight.murky = 0.0
	Combat.forget_cards()
	GameState.set_flag("battle_told", {"time": true})
	fight._apply_to_pip("murky")
	ok(await until(func() -> bool: return fight._waiting_for_a), "Blind stops the fight for its card")
	await snap("3_card_murky")
	await press("talk")
	await wait(0.3)
	fight.murky = 0.0
	fight._apply_to_pip("murky")
	await wait(1.0)
	ok(fight._banner.visible and "Blind" in fight._banner_text.text, "and says itself in a line after that")
	await snap("4_line_murky")
	await wait(1.5)
	fight._end_announce()
	fight._busy = false
	# The notes, with what is on Pip first.
	await press("what_now")
	ok(await until(func() -> bool: return fight._notes != null), "Y opens the notes")
	await snap("5_notes_murky")
	await press("move_up")
	await snap("6_notes_pace")
	await press("cancel")
	await get_tree().process_frame
	ok(fight._notes == null, "B shuts them")
	# While reviewing, A on a row makes it happen, card and all.
	DebugMenu.unlocked = true
	fight.murky = 0.0
	Combat.first_time("murky")
	await press("what_now")
	ok(await until(func() -> bool: return fight._notes != null), "Y opens the notes again")
	while fight._notes._entries[fight._notes._at]["id"] != "murky":
		await press("move_down")
	await snap("6b_make_it_happen")
	await press("talk")
	ok(await until(func() -> bool: return fight._waiting_for_a and fight.murky > 0.0), "A on Blind makes it happen, with its card")
	await press("talk")
	for id: String in fight._can_happen():
		fight.pip_sleepy = 0.0
		fight.pip_hypno = 0.0
		await until(func() -> bool: return not fight._busy)
		fight._busy = true
		fight._make_happen(id)
		await until(func() -> bool:
			if fight._waiting_for_a:
				fight._confirmed.emit()
			return not fight._show_card, 900)
		ok(not fight._show_card and (fight._on_now().has(id) or id == "foe_sleepy" and fight.foes[0].sleepy > 0.0), "made to happen: " + id)
		fight._busy = false
	fight.pip_sleepy = 0.0
	fight.pip_hypno = 0.0
	DebugMenu.unlocked = false
	# Firefly with too little Light for anything must not hold the fight up.
	# Everything has been told, or a hit that dims her would hold the fight on its own card.
	var told := {}
	for s: Dictionary in BattleData.statuses():
		told[s["id"]] = true
	GameState.set_flag("battle_told", told)
	fight.menu = TurnFight.Menu.NONE
	fight._queue.clear()
	fight.light = 2
	fight.ff_atb = 1.0
	fight.pip_atb = 0.5
	ok(await until(func() -> bool: return fight.menu == TurnFight.Menu.COMMANDS, 1200), "with 2 Light left Pip still gets his turn (menu %s, busy %s, card %s, queue %d, down %s, over %s, gauge %.2f, notes %s, foes %s)" % [
			fight.menu, fight._busy, fight._waiting_for_a, fight._queue.size(), fight.pip_down, fight.over, fight.pip_atb, fight._notes, fight.foes.map(func(f: BattleFoe) -> float: return f.atb)])
	# Win it.
	for f in fight.foes:
		f.hp = 1
		f.sleepy = 0.0
		fight._hurt_foe(f, 5)
	fight.menu = TurnFight.Menu.NONE
	ok(await until(func() -> bool: return fight._tune != null and fight._tune.playing), "the victory tune plays")
	await until(func() -> bool: return fight._waiting_for_a)
	await snap("7_victory")
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(bad)
