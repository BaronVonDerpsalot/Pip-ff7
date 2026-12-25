extends Node
## A player made of button presses (THE-239). It starts at the title and plays the Christmas story to the end card with
## the same input actions a person uses: it walks every metre, talks, farts, carries the pots, saves and loads. It never
## moves Pip itself, never sets a flag and never calls a story function. How to run it and read it: docs/recipes/playthrough-bot.md.
##
## Flags after `--`: --bot (required: lets the 3D district autosave into the bot's own folder), --from=marsh (skip the fakeout; stops at
## Wickwater's gate, as --from=prologue does), --from=wickwater (skip the Prologue), --route=road|direct (follow the streets, or head straight for each goal), --chapter=<id> (start at a story
## chapter from a save an earlier run left), --jump=<id> (start at a chapter with the earlier ones marked done, no save needed), --side (Wickwater's side quests as well: ice cream, bunting, treaty), --until=<chapter>.
## --nasty: Wickwater played badly on purpose. Random buttons and the menu in the middle of every talk and cutscene, and the
## newest save loaded at odd moments, as if she quit and came back. A step lost to a load is simply done again.

const FOLDER := "user://bot_saves/"
const WICKWATER := "res://scenes/wickwater_3d.tscn"
const CELL := 0.5            ## metres in the local path grid
const LOOK := 15.0           ## metres ahead the bot plans
const GATE_GAP := 16.0       ## metres between two districts' street ends that still count as one gate
const STUCK_S := 4.0         ## seconds without a metre of progress that counts as stuck

var fails: Array[String] = []
var notes: Array[String] = []
var metres := 0.0
var _route := "road"
var _t0 := 0
var _loads := 0            ## saves loaded by --nasty
var _loads_left := 2       ## and how many more it may this chapter, or a long scene would never end


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveGame.folder = FOLDER
	_route = _arg("--route=", "road")
	seed(int(_arg("--seed=", "7")))
	_t0 = Time.get_ticks_msec()
	_play.call_deferred()


func _arg(prefix: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _has(flag: String) -> bool:
	return OS.get_cmdline_user_args().has(flag)


func _scene() -> Node:
	return get_tree().current_scene


func _say(text: String) -> void:
	print("BOT %5.0fs  %s" % [Engine.get_process_frames() / 60.0, text])


## Something odd that may be the bot: printed as it happens, so a run cut short still shows it, and again at the end.
func _note(text: String) -> void:
	_say("NOTE  " + text)
	notes.append(text)


func _check(ok: bool, what: String) -> void:
	_say(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)


func _finish() -> void:
	_stick(Vector2.ZERO)
	for n in notes:
		print("BOT NOTE ", n)
	print("BOT walked %.0f m in %.0f s of play (%.0f s real)" % [metres, Engine.get_process_frames() / 60.0, (Time.get_ticks_msec() - _t0) / 1000.0])
	print("BOT RESULT ", "PASS" if fails.is_empty() else "FAIL (%d): %s" % [fails.size(), "; ".join(fails)])
	get_tree().quit(0 if fails.is_empty() else 1)


# --- Hands ----------------------------------------------------------------------------------------------------

func _press(action: String, hold := 0.0) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await get_tree().process_frame
		if down and hold > 0.0:
			await _wait(hold)


func _stick(v: Vector2) -> void:
	for pair: Array in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if float(pair[1]) > 0.001:
			Input.action_press(pair[0], minf(float(pair[1]), 1.0))
		elif Input.is_action_pressed(pair[0]):
			Input.action_release(pair[0])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_scene(path: String, timeout := 60.0) -> bool:
	var t := 0.0
	while t < timeout:
		if _scene() != null and _scene().scene_file_path == path and not ScreenChanger.busy:
			await _wait(0.3)
			return true
		await _wait(0.1)
		t += 0.1
	_check(false, "expected %s, still on %s" % [path.get_file(), _scene().scene_file_path.get_file() if _scene() != null else "nothing"])
	return false


## Presses Talk through every box until nothing has been open for `quiet` seconds.
func _click_through(quiet := 1.0, timeout := 240.0) -> void:
	_stick(Vector2.ZERO)
	var idle := 0.0
	var t := 0.0
	while idle < quiet and t < timeout:
		if DialogueBox.is_open(get_tree()):
			idle = 0.0
			await _press("talk")
			await _fidget()
		elif _asked_for_a_fart():
			idle = 0.0
			await _press("fart", 0.05)
		elif _occupied():
			idle = 0.0
			await _fidget()
		else:
			idle += 0.15
		await _wait(0.15)
		t += 0.15
	if t >= timeout:
		_check(false, "a talk or cutscene never ended on %s" % _scene().name)


## A scene is waiting for the player's own fart ("Do the thing").
func _asked_for_a_fart() -> bool:
	var s := _scene() as Screen
	return s != null and s.pip != null and s.pip.rooted and not s.pip.farting


## `--nasty`: some button that has no business being pressed just now, and now and then the newest save instead.
func _fidget() -> void:
	if not _has("--nasty") or _scene().scene_file_path != WICKWATER or ScreenChanger.busy:
		return
	if randf() < 0.012 and _loads_left > 0 and SaveGame.latest() >= 0:
		_say("loads in the middle of it, chapter %s" % StorySpine.current().get("id", ""))
		_loads += 1
		_loads_left -= 1
		SaveGame.load_slot(SaveGame.latest())
		await _wait(0.6)
		await _wait_scene(WICKWATER, 120.0)
		await _world_ready()
		return
	await _press(["fart", "menu", "cancel", "run_toggle", "move_up", "move_left", "fart", "creep"][randi() % 8])
	if PauseMenu.is_open:
		await _wait(0.2)
		await _press(["cancel", "menu"][randi() % 2])
		await _wait(0.2)
		if PauseMenu.is_open:
			await _press("menu")
	if get_tree().paused and not PauseMenu.is_open:
		await _wait(0.3)
		_check(not get_tree().paused, "the menu closed but the game is still paused")


func _occupied() -> bool:
	var s := _scene()
	if ScreenChanger.busy or Cutscene.running:
		return true
	if s.get("_greeting") == true:   # Pip says hello first, then the talk opens
		return true
	var story: Variant = s.get("_story")
	return story is Story3D and (story as Story3D).busy


# --- The run --------------------------------------------------------------------------------------------------

func _play() -> void:
	if _arg("--chapter=") != "":
		get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
		await _wait(3.0)
		var from := FOLDER + "chapter_%s.cfg" % _arg("--chapter=")
		SaveGame.clear_all()  # a later chapter's autosave would be the newest, and load instead
		DirAccess.copy_absolute(from, SaveGame.path(1))
		if not SaveGame.load_slot(1):
			_check(false, "no save for chapter " + _arg("--chapter="))
			_finish()
			return
		await _wait_scene(WICKWATER)
	elif _arg("--from=") == "wickwater" or _arg("--jump=") != "":
		SaveGame.clear_all()
		SaveGame.new_game()
		GameState.set_flag(Prologue.FLAG)
		GameState.set_flag(FireflyFollower.FLAG)
		if _arg("--jump=") != "":
			GameState.flags["lm_welcomed"] = true
			ReviewList._finish_earlier(_arg("--jump="))
			StorySpine.jump(_arg("--jump="))
		Inventory.ensure_started()
		get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
		await _wait(0.5)
		ScreenChanger.go(WICKWATER, &"")
		await _wait_scene(WICKWATER)
	else:
		SaveGame.clear_all()
		if not await _prologue(_arg("--from=") == "marsh"):
			_finish()
			return
	if not _arg("--from=") in ["prologue", "marsh"]:
		await _wickwater()
	_finish()


## `marsh`: past the fakeout, onto the 3D marsh, as Start would once it is over.
func _prologue(marsh := false) -> bool:
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
	await _wait(3.0)
	if marsh:
		SaveGame.new_game()
		GameState.set_flag(Prologue.FLAG)
		ScreenChanger.go("res://scenes/marsh_arrival_3d.tscn", &"")
	elif not await _fakeout():
		return false
	if not await _wait_scene("res://scenes/marsh_arrival_3d.tscn"):
		return false
	await _click_through(2.0)
	await _walk_valley()
	for step: Array in [["m1_arrival_morning_01", "m1_sign_morning_01"], ["m1_sign_morning_01", "m1_lilypad_pool_morning_01"],
			["m1_lilypad_pool_morning_01", "m1_light_in_mist_morning_01"], ["m1_light_in_mist_morning_01", ""]]:
		if not await _wait_scene("res://scenes/screens/%s.tscn" % step[0]):
			return false
		await _click_through(2.5)
		if String(step[0]).contains("lilypad"):
			await _wake_drummer()
		await _reload_check()
		if String(step[1]) == "":
			break
		await _walk_screen("res://scenes/screens/%s.tscn" % step[1])
	await _walk_screen("res://scenes/prologue_overworld.tscn")
	if not await _wait_scene("res://scenes/prologue_overworld.tscn"):
		return false
	await _click_through(2.0)
	await _reload_check()
	await _click_through(1.0)
	await _walk_valley()
	return await _wait_scene(WICKWATER, 120.0)


func _fakeout() -> bool:
	_check(not SaveGame.has_any(), "title: no save yet, so it offers Start")
	await _press("talk")
	if not await _wait_scene("res://scenes/fakeout.tscn"):
		return false
	var t := 0.0
	while _scene() != null and _scene().scene_file_path.ends_with("fakeout.tscn") and t < 400.0:
		_stick(Vector2.RIGHT)
		await _press("talk", 0.6)  # held a while, which also blows the cartridge
		await _wait(0.05)
		t += 0.7
	_stick(Vector2.ZERO)
	_say("the fakeout took %.0f s" % t)
	return true


## The Prologue's 3D land: keep to the road until the gate takes Pip.
func _walk_valley() -> void:
	var land := _scene() as PrologueOverworld
	var from := land.scene_file_path
	var t := 0.0
	while _scene() == land and not ScreenChanger.busy and t < 120.0:
		var p := land._pip.position
		var ahead := p.z - 4.0
		_stick(Vector2(land.road_x(ahead) - p.x, -4.0).normalized())
		if DialogueBox.is_open(get_tree()):
			await _click_through(0.5)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_stick(Vector2.ZERO)
	_check(t < 120.0, "%s: walked to its way out (%.0f s)" % [from.get_file(), t])


func _wake_drummer() -> void:
	var screen := _scene() as Screen
	var frog := screen.get_node("World/FrogDrummer") as Villager
	await _walk_screen_to(frog.position + Vector2(-90, 30), 60.0)
	await _press("fart", 0.05)
	await _wait(2.5)
	await _click_through(4.0)
	_check(GameState.get_npc_flag("frog_drummer", "woken") == true, "the frog drummer wakes from a fart beside him")
	_check(GameState.get_flag(FireflyFollower.FLAG) == true, "Firefly has joined")


# --- Painted screens ------------------------------------------------------------------------------------------

func _walk_screen(to: String) -> void:
	var screen := _scene() as Screen
	for exit in screen.exits:
		if exit.to_screen != to:
			continue
		if not exit.open:
			_check(false, "%s: the way to %s is shut" % [screen.name, to.get_file()])
		var c := Vector2.ZERO
		for p in exit.polygon:
			c += p / exit.polygon.size()
		var at := screen.pip.get_parent() as Node2D
		if not await _walk_screen_to(at.to_local(exit.to_global(c)), 1.0, screen):
			_check(false, "%s: can't walk to %s" % [screen.name, to.get_file()])
		return
	_check(false, "%s has no exit to %s" % [screen.name, to.get_file()])


## Walks the painted screen on a 12 px grid of its walk area. True when Pip gets within `near` px or the screen changes.
func _walk_screen_to(goal: Vector2, near: float, leaving: Screen = null) -> bool:
	var screen := _scene() as Screen
	var grid := AStarGrid2D.new()
	const PX := 12
	grid.region = Rect2i(0, 0, int(screen.painting_size().x) / PX, int(screen.painting_size().y) / PX)
	grid.cell_size = Vector2(PX, PX)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			if not screen.is_walkable(Vector2(x, y) * PX):
				grid.set_point_solid(Vector2i(x, y))
	var t := 0.0
	while t < 90.0 and _scene() == screen and not ScreenChanger.busy:
		var from := _open_cell(grid, screen.pip.position / PX)
		var path := grid.get_point_path(from, _open_cell(grid, goal / PX), true)
		if path.is_empty():
			break
		for wp in path:
			var leg := 0.0
			while _scene() == screen and not ScreenChanger.busy and screen.pip.position.distance_to(wp) > 9.0 and leg < 3.0:
				if DialogueBox.is_open(get_tree()):
					await _click_through(0.5)
				var d := wp - screen.pip.position
				_stick(Vector2(d.x, d.y / maxf(screen.pip.vertical_factor, 0.1)).normalized())
				await get_tree().physics_frame
				leg += 1.0 / 60.0
				t += 1.0 / 60.0
			if _scene() != screen or ScreenChanger.busy or (leaving == null and screen.pip.position.distance_to(goal) < near):
				_stick(Vector2.ZERO)
				return true
			if leg >= 3.0:
				_note("%s: held up at %s" % [screen.name, screen.pip.position])
				break
	_stick(Vector2.ZERO)
	return _scene() != screen or ScreenChanger.busy


func _open_cell(grid: AStarGrid2D, at: Vector2) -> Vector2i:
	var c := Vector2i(at.round())
	for r in 40:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and grid.is_in_boundsv(q) and not grid.is_point_solid(q):
					return q
	return c.clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)


# --- Saving and loading ---------------------------------------------------------------------------------------

## The autosave must hold this very moment: load it as Continue does, and compare the run and Pip's place.
func _reload_check() -> void:
	for i in 4:   # the district leaves ten seconds between autosaves; a scene that starts meanwhile is saved after it
		var before := GameState.flags.duplicate(true)
		await _click_through(2.0)
		await _wait(12.0)
		if GameState.flags == before:
			break
	var scene := _scene().scene_file_path
	var flags := GameState.flags.duplicate(true)
	var npcs := GameState.npcs.duplicate(true)
	var items := GameState.inventory.duplicate()
	var chapter := String(StorySpine.current().get("id", ""))
	var spot := SaveGame.spot_of(_scene())
	if SaveGame.latest() < 0:
		_check(false, "%s: nothing has been saved" % scene.get_file())
		return
	var saved := SaveGame.read(SaveGame.latest())
	if saved["save"]["screen"] != scene:
		_check(false, "%s: the newest save is still on %s" % [scene.get_file(), String(saved["save"]["screen"]).get_file()])
		return
	SaveGame.load_slot(SaveGame.latest())
	await _wait(1.0)
	if not await _wait_scene(scene, 120.0):
		return
	var diff: Array[String] = []
	for k: String in flags:
		if GameState.flags.get(k) != flags[k]:
			if k.begins_with(RoadChat.HEARD):  # a chat on the road, heard since the save: it may just come up again
				_say("NOTE  %s: heard after the last save" % k)
				continue
			diff.append(k)
	# Which side is wrong: "save" is what the file held, so a save older than the run shows there, and a bad load doesn't.
	# Villagers met since loading aren't a fault: a minigame's host stands on a Prologue screen only once its scenes are over.
	var held: Dictionary = saved["run"]
	var kept := true
	for pair: Array in [["npcs", npcs, held.get("npcs", {}), GameState.npcs], ["inventory", items, held.get("inventory", {}), GameState.inventory]]:
		for k: String in pair[1]:
			if pair[3].get(k) != pair[1][k]:
				kept = false
				_say("NOTE  %s.%s: was %s, save %s, loaded %s" % [pair[0], k, pair[1][k], pair[2].get(k), pair[3].get(k)])
		for k: String in pair[3]:
			if not pair[1].has(k):
				_say("NOTE  %s.%s: new after loading: %s" % [pair[0], k, pair[3][k]])
	var now := SaveGame.spot_of(_scene())
	_check(diff.is_empty() and kept, "%s: save and load keeps the run %s" % [chapter if chapter != "" else scene.get_file(), " ".join(diff)])
	if not now.is_empty() and not spot.is_empty() and typeof(now["position"]) == typeof(spot["position"]):
		var far: float = now["position"].distance_to(spot["position"])
		if far > (400.0 if spot["position"] is Vector2 else 40.0):
			_note("%s: loading puts Pip %.0f from where he was" % [scene.get_file(), far])
	if scene == WICKWATER:
		await _world_ready()


# --- Wickwater ------------------------------------------------------------------------------------------------

func _wickwater() -> void:
	await _world_ready()
	await _wait(2.0)
	await _click_through()
	if _arg("--from=") == "" and _arg("--chapter=") == "":
		await _pause_menu_check()
	var plan := _plan()
	var ids: Array[String] = []
	for c: Dictionary in StorySpine.chapters():
		ids.append(String(c["id"]))
	var first := maxi(ids.find(_arg("--chapter=", _arg("--jump="))), 0)
	for i in range(first, ids.size()):
		var id := ids[i]
		if not plan.has(id):
			continue
		if i > 0 or _arg("--chapter=") != "":
			_check(String(StorySpine.current().get("id", "")) == id, "chapter %s is open (%s)" % [id, StorySpine.current().get("id", "none")])
			await _click_through(2.0)
			DirAccess.copy_absolute(SaveGame.path(SaveGame.AUTOSAVE), FOLDER + "chapter_%s.cfg" % id)
			await _reload_check()
			await _click_through(2.0)
			DirAccess.copy_absolute(SaveGame.path(SaveGame.AUTOSAVE), FOLDER + "chapter_%s.cfg" % id)
		if id == _arg("--until="):
			return
		var steps: Array = plan[id]
		var at := _first_open(steps) if i == first and _arg("--chapter=") != "" else 0   # a save from partway through one
		_loads_left = 2
		while at < steps.size():
			var step: Array = steps[at]
			var loads := _loads
			var ok := await _do(step)
			if loads != _loads:
				# The save may be older than several steps: back to the first one it doesn't hold.
				at = _first_open(steps)
				_say("again from %s %s, as a load undid it" % [steps[at][0], steps[at][1]])
				continue
			at += 1
			_check(ok, "%s %s%s" % [step[0], step[1], "" if ok or String(step[2]) == "" else ": %s isn't so" % step[2]])
			if _scene() == null or _scene().scene_file_path != WICKWATER:
				break
	_check(await _wait_scene(Release.ENDING, 20.0), "the far road ends on the ending")
	for i in 200:
		if _scene() == null or _scene().scene_file_path != Release.ENDING:
			break
		await _press("talk")
		await _wait(1.5)
	_check(await _wait_scene("res://scenes/devlog_credits.tscn", 20.0), "Talk goes through the ending to the devlog")
	await _wait(3.0)
	await _press("ui_cancel")
	_check(await _wait_scene("res://scenes/title_screen.tscn", 20.0), "leaving the devlog goes to the title")


## The first of a chapter's steps that the run doesn't already hold.
func _first_open(steps: Array) -> int:
	var at := 0
	while at < steps.size() - 1 and String(steps[at][2]) != "" and QuestLog.passes(steps[at][2]):
		at += 1
	return at


## What a player does in each chapter: [verb, target, the check that must hold afterwards].
func _plan() -> Dictionary:
	var out := {
		"wk_arrive": [["go", Vector2(4, 8), "flag:lm_welcomed"], ["talk", "post_runner_1", ""], ["talk", "post_runner_2", ""],
				["talk", "post_runner_3", "quest:owls_letter"]],
		"wk_tutorial": [["talk", "her_moistness_bulratha", ""], ["talk", "tadpole_1", "flag:tadpoles_found:1"], ["talk", "tadpole_2", "flag:tadpoles_found:2"],
				["talk", "tadpole_3", "flag:tadpoles_found:3"], ["talk", "her_moistness_bulratha", "quest:lost_tadpoles"]],
		"wk_festival_prep": [["talk", "fennick_glissade", "flag:band_asked"], ["talk", "band_skin", "flag:band_parts:1"], ["talk", "band_reed", "flag:band_parts:2"],
				["talk", "hazel_pellicott", "flag:tiptoe_given"], ["talk", "band_string", "flag:band_parts:3"], ["sneak", Vector2(-12.5, 196), "flag:organ_sneaked"], ["go", Vector2(92, 321), "flag:tiptoe_done"],
				["talk", "pellicott_pond", "quest:tiptoe"], ["talk", "fennick_glissade", "quest:tune_the_band"]],
		"wk_festival": [["go", Vector2(262, -10), "flag:festival_over"]],
		"wk_visitors": [["go", Vector2(-76, 14), "flag:visitors_asked"], ["fart", "visitor_1", "woken:visitor_1"], ["fart", "visitor_2", "woken:visitor_2"], ["fart", "visitor_3", "woken:visitor_3"],
				["fart", "visitor_4", "woken:visitor_4"], ["fart", "visitor_5", "woken:visitor_5"], ["fart", "visitor_6", "woken:visitor_6"],
				["fart", "visitor_7", "woken:visitor_7"], ["fart", "visitor_8", "woken:visitor_8"], ["fart", "visitor_9", "woken:visitor_9"],
				["fart", "second_drummer", "woken:second_drummer"], ["talk", "mistle", "quest:wake_visitors"]],
		"wk_murk": [["go", Vector2(0, 201), "flag:murk_arrived"], ["fight", "murk", "flag:dream_seen"]],   # the piano and the dream follow the push by themselves
		"wk_road": [["leave", Vector2(320, 375.5), ""]],
	}
	if _has("--side"):
		out["wk_tutorial"] = _side_steps() + (out["wk_tutorial"] as Array)
	return out


## The side quests anyone can do as soon as Wickwater opens. Nutley is asked before the others, as each of them only then answers.
func _side_steps() -> Array:
	var out := [["talk", "market_stallholders", "quest:ice_cream_rain"], ["talk", "mr_teeterlow", "flag:bunting_asked"]]
	for i in range(1, 7):
		out.append(["talk", "bunting_%d" % i, "flag:bunting_found:%d" % i])
	out.append_array([["talk", "mr_teeterlow", "quest:teeterlow_bunting"], ["talk", "bramwell_nutley", "flag:treaty_asked"],
			["talk", "ondine_twitch", "flag:treaty_twitch"], ["talk", "treaty_stone", "flag:treaty_seen"],
			["talk", "hazel_pellicott", "flag:treaty_pellicott"], ["talk", "bramwell_nutley", "quest:treaty"]])
	return out


## True when he got there and what the step should bring about is so.
func _do(step: Array) -> bool:
	var verb: String = step[0]
	var before := metres
	var arrived := false
	match verb:
		"go", "leave":
			arrived = await _walk_to(step[1], 3.0 if verb == "go" else 1.0)  # Talk leaves only from right under the gate
			if verb == "leave":
				_say("at %s, arrived %s, end of road %.1f m off" % [_at(), arrived, _at().distance_to(step[1])])
				await _press("talk")
				await _wait(1.0)
				return arrived
			await _wait(0.6)
			await _click_through(2.0)
		"fight":
			arrived = await _murk_fight()
			await _click_through(4.0)
		"sneak":
			arrived = await _walk_to(step[1], 1.0)
			await _click_through(2.0)
			await _press("talk")
			await _skip_game()
		"talk", "fart":
			var id: String = step[1]
			arrived = await _walk_to_npc(id, 2.6 if verb == "talk" else 3.5, verb == "talk")
			if verb == "talk":
				await _press("talk")
				await _wait(0.2)
				if not _occupied():
					_check(false, "Talk beside %s does nothing" % id)
				await _click_through(2.0)
			else:
				await _press("fart")
				await _wait(1.6)
				await _click_through(2.0)
	var ok := true
	if String(step[2]) != "":
		ok = QuestLog.passes(step[2])
	_say("%s %s: %.0f m" % [verb, step[1], metres - before])
	return arrived and ok


## The murk fight round the Organ's pond, as a fair player: runs round to whoever needs him most and lets one off, until it's won.
func _murk_fight(limit := 300.0) -> bool:
	const LANE := 9.5
	var w := _scene()
	var t := 0.0
	while not w.murk_fight.fighting and t < 5.0:
		await _wait(0.25)
		t += 0.25
	_check(w.murk_fight.fighting, "the murk fight starts")
	t = 0.0
	var who := -1
	var path: Array[Vector2] = []
	var age := 1.0
	while _scene() == w and w.murk_fight.fighting and t < limit:
		if get_tree().paused:   # after two surges the card offers easy mode or a skip: carry on
			_stick(Vector2.ZERO)
			await _press("talk")
			await _wait(0.5)
			t += 0.5
			continue
		var rules: MurkFightRules = w.murk_fight.rules
		var me := _at() - Cinema3D.MURK_AT
		if who < 0:
			var worst := INF
			for i in rules.spots.size():
				var hunted := rules.blobs.any(func(b: Dictionary) -> bool: return b["who"] == i)
				var score: float = rules.energy[i] - (0.4 if hunted else 0.0) + absf(angle_difference(me.angle(), rules.spots[i].angle())) * 0.25
				if score < worst:
					worst = score
					who = i
		var off := angle_difference(me.angle(), rules.spots[who].angle())
		if rules.won or w._fart_t > 0.0:
			_stick(Vector2.ZERO)
		elif me.distance_to(rules.spots[who]) < MurkFightRules.REACH - 0.6:
			_stick(Vector2.ZERO)
			await _press("fart")
			who = -1
		else:
			if not w._run:
				await _press("run_toggle")
			# along the lane between the pond and the ring of people, and in through a gap if he is outside it
			var ahead := Vector2.from_angle(me.angle() + clampf(off, -0.9, 0.9)) * LANE if absf(off) > 0.2 else rules.spots[who]
			if age > 0.25:
				path = _local_path(_at(), Cinema3D.MURK_AT + ahead, LOOK)
				age = 0.0
			while path.size() > 1 and _at().distance_to(path[0]) < 0.45:
				path.remove_at(0)
			var to := path[0] if not path.is_empty() else Cinema3D.MURK_AT + ahead
			_stick((to - _at()).normalized().rotated(w._cam_yaw))
			age += 1.0 / 60.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_stick(Vector2.ZERO)
	_say("murk fight: %.0f s" % t)
	return t < limit


## The place's own minigame has just been asked for: through what its host says, then "Skip this game" on its card, as she may.
func _skip_game() -> void:
	var t := 0.0
	while _scene().place_game == null and t < 60.0:
		if DialogueBox.is_open(get_tree()) or not _occupied():
			await _press("talk")
		await _wait(0.25)
		t += 0.25
	if _scene().place_game == null:
		_say("NOTE  no game at %s: prompt '%s'" % [_scene()._pip.position, _scene()._spot_label.text])
	_check(_scene().place_game != null, "Talk starts the game there")
	await _wait(2.0)
	await _press("menu")
	await _wait(0.3)
	_check(MinigameAssist.is_open(), "Menu opens the game's own card")
	for i in 2:
		await _press("move_down")
		await _wait(0.2)
	await _press("talk")
	await _wait(1.0)
	_check(_scene().place_game == null and not get_tree().paused, "Skip leaves the game, unpaused")
	await _click_through(2.0)


func _world_ready() -> void:
	var w := _scene()
	var t := 0.0
	while t < 60.0:
		var all := true
		for id: String in w._ids_near(_at()):
			if not w._chunks.has(id) or w._chunks[id]["state"] != "ready":
				all = false
		if all:
			return
		await _wait(0.2)
		t += 0.2
	_check(false, "the ground round Pip never finished building")


func _pause_menu_check() -> void:
	await _press("menu")
	await _wait(0.5)
	_check(PauseMenu.is_open, "the pause menu opens in Wickwater")
	await _press("cancel")
	await _wait(0.5)
	_check(not PauseMenu.is_open and not get_tree().paused, "and closes")


func _at() -> Vector2:
	var p: Vector3 = _scene()._pip.position
	return Vector2(p.x, p.z)


func _npc_square(id: String) -> String:
	return String(_scene()._story_squares().get(id, ""))


## Walks to a villager wherever a routine has taken them. `exactly`: until Talk would pick them.
func _walk_to_npc(id: String, near: float, exactly: bool) -> bool:
	var w := _scene()
	var home: Vector2 = w.squares[_npc_square(id)]["c"]
	if w.npc_position(id) == Vector3.INF and not await _walk_to(home, float(w.squares[_npc_square(id)]["r"])):
		return false
	var tries := 0
	while tries < 12:
		tries += 1
		var stand: Vector3 = w.npc_stand(id)
		var pos: Vector3 = w.npc_position(id)
		if pos == Vector3.INF:
			await _wait(2.0)
			continue
		var goal := Vector2(stand.x, stand.z) if tries < 3 else Vector2(pos.x, pos.z)
		# Someone else standing nearer gets the Talk, so each go ends closer to the one he wants.
		var stop: float = 1.2 if tries < 3 else [2.2, 1.6, 1.0, 0.6][mini(tries - 3, 3)]
		var ok := await _walk_to(goal, stop, 25.0 if tries > 1 else 600.0)
		if _scene() != w:
			return false
		pos = w.npc_position(id)
		if exactly:
			if w._story_npc_near() == id:
				return true
		elif pos != Vector3.INF and _at().distance_to(Vector2(pos.x, pos.z)) <= near:
			return true
		if tries == 6:
			_note("%s is hard to reach: Pip at %s, they are at %s, Talk would pick '%s'" % [id, _at(), pos, w._story_npc_near()])
		if not ok:
			await _wait(2.0)
	return false


## The streets from here to there, as the points where each meets a square's rim. Districts join where the open ends of
## their streets (the gates) come within a few metres of each other.
func _roads(from: Vector2, to: Vector2) -> Array[Vector2]:
	var w := _scene()
	var graph := AStar2D.new()
	var at_square := {}  # square id -> the points on its rim
	var gates: Array[int] = []
	for st: Dictionary in w.streets:
		var ends: Array[int] = []
		for side: String in ["a", "b"]:
			var i := graph.get_point_count()
			graph.add_point(i, st[side])
			ends.append(i)
			var sq: String = st[side + "_sq"]
			if sq == "":
				gates.append(i)
				continue
			for j: int in at_square.get(sq, []):
				graph.connect_points(i, j)
			at_square[sq] = at_square.get(sq, []) + [i]
		graph.connect_points(ends[0], ends[1])
	for i in gates:
		for j in gates:
			if i < j and graph.get_point_position(i).distance_to(graph.get_point_position(j)) < GATE_GAP:
				graph.connect_points(i, j)
	var path := graph.get_point_path(graph.get_closest_point(from), graph.get_closest_point(to))
	if path.is_empty():
		_note("no street joins %s and %s" % [from, to])
	var out: Array[Vector2] = []
	out.assign(path)
	out.append(to)
	return out


## Walks to `goal` with the stick. False when he can't get there.
func _walk_to(goal: Vector2, near: float, limit := 600.0) -> bool:
	var w := _scene()
	var route: Array[Vector2] = [goal]
	if _route == "road" and _at().distance_to(goal) > 30.0:
		route = _roads(_at(), goal)
	var leg := 0
	var t := 0.0
	var since := 0.0           # seconds since the last metre of progress
	var mark := _at()
	var path: Array[Vector2] = []
	var plan_age := 0.0
	var stuck := 0
	var last := _at()
	while t < limit:
		if _scene() != w or ScreenChanger.busy:
			break
		if DialogueBox.is_open(get_tree()) or _occupied():
			await _click_through(0.5)
			if _scene() != w:
				break  # --nasty loaded a save: this district is gone
			since = 0.0
			last = _at()
			path.clear()
		var here := _at()
		metres += here.distance_to(last)
		last = here
		if here.distance_to(goal) <= near:
			_stick(Vector2.ZERO)
			return true
		while leg < route.size() - 1 and (here.distance_to(route[leg]) < 3.5 or here.distance_to(route[leg + 1]) < route[leg].distance_to(route[leg + 1])):
			leg += 1
			path.clear()
		if here.distance_to(mark) > 1.0:
			mark = here
			since = 0.0
		if path.is_empty() or plan_age > 1.5:
			path = _local_path(here, route[leg], LOOK * (1.0 + stuck))
			plan_age = 0.0
			if path.is_empty():
				path = [route[leg]]
		while path.size() > 1 and here.distance_to(path[0]) < 0.45:
			path.remove_at(0)
		var carrying: bool = not w._active_carry().is_empty()
		if w._run == carrying:
			await _press("run_toggle")
		var path_dir := (path[0] - here).normalized()
		_stick(path_dir.rotated(w._cam_yaw))
		await get_tree().physics_frame
		var dt := 1.0 / 60.0
		t += dt
		plan_age += dt
		since += dt
		if since > STUCK_S:
			stuck += 1
			since = 0.0
			path.clear()
			if stuck == 2:
				_note("stuck at (%.1f, %.1f) going to (%.0f, %.0f): %s" % [here.x, here.y, route[leg].x, route[leg].y, _around(here)])
			if stuck > 5:
				break
			await _sidestep(path_dir)
	_stick(Vector2.ZERO)
	return false


## Held up by something finer than the path grid: a step to whichever side is open, as a player would.
func _sidestep(ahead: Vector2) -> void:
	var w := _scene()
	for side: Vector2 in [ahead.orthogonal(), -ahead.orthogonal(), -ahead]:
		if w._free(_at() + side * 0.6, _at()):
			_stick(side.rotated(w._cam_yaw))
			await _wait(0.5)
			return


func _around(p: Vector2) -> String:
	var w := _scene()
	var out := "ground %s, cliff %s" % [w._walkable_ground(p), w._on_raised(p)]
	var ways := ""
	for d: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		ways += "1" if w._free(p + d * 0.1, p) else "0"
	out += ", free N E S W %s, indoors %s, busy %s, stick %s" % [ways, w._interior_open, w._int_busy or w._story.busy, Input.get_vector("move_left", "move_right", "move_up", "move_down")]
	for b: Dictionary in w._active_blockers:
		var c: Vector2 = b["c"]
		if p.distance_to(c) < (float(b["r"]) if b.has("r") else maxf(float(b["hx"]), float(b["hz"]))) + 1.0:
			out += " | %s r%s at (%.1f, %.1f)" % ["round" if b.has("r") else "box", b.get("r", "%s x %s" % [b.get("hx"), b.get("hz")]), c.x, c.y]
	return out


## A path over the ground Pip can stand on, on a 0.5 m grid round him, towards `to` (or the nearest point he can get to).
func _local_path(from: Vector2, to: Vector2, reach: float) -> Array[Vector2]:
	var w := _scene()
	var n := int(reach / CELL)
	var o := from - Vector2(n, n) * CELL
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, n * 2 + 1, n * 2 + 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in n * 2 + 1:
		for x in n * 2 + 1:
			if not w._walkable_ground(o + Vector2(x, y) * CELL):
				grid.set_point_solid(Vector2i(x, y))
	for b: Dictionary in w._active_blockers:
		var c: Vector2 = b["c"]
		var ext := float(b["r"]) if b.has("r") else Vector2(float(b["hx"]), float(b["hz"])).length()
		if absf(c.x - from.x) > reach + ext or absf(c.y - from.y) > reach + ext:
			continue
		var lo := Vector2i(((c - Vector2(ext, ext) - o) / CELL).floor()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)
		var hi := Vector2i(((c + Vector2(ext, ext) - o) / CELL).ceil()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var p := o + Vector2(x, y) * CELL
				if b.has("r"):
					if p.distance_to(c) < float(b["r"]) + 0.1:
						grid.set_point_solid(Vector2i(x, y))
				else:
					var q := (p - c).rotated(deg_to_rad(float(b["yaw"])))
					if absf(q.x) < float(b["hx"]) + 0.1 and absf(q.y) < float(b["hz"]) + 0.1:
						grid.set_point_solid(Vector2i(x, y))
	var me := Vector2i(n, n)
	grid.set_point_solid(me, false)
	var aim := to if from.distance_to(to) < reach - 1.0 else from + (to - from).normalized() * (reach - 1.0)
	var cells := grid.get_id_path(me, Vector2i(((aim - o) / CELL).round()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE), true)
	var out: Array[Vector2] = []
	for i in range(1, cells.size()):
		out.append(o + Vector2(cells[i]) * CELL)
	return out
