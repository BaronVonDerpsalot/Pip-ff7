extends "res://scratch/road_fights/shows.gd"
## The "Every fart is a show" review fight as a player has it, by the pad's own presses: each fart picked from the menu and its combo
## put in, the whole show the first time and the short one after that, and Compost cloud whole and different every time.
##   godot --headless --path . --audio-driver Dummy --fixed-fps 60 res://scratch/road_fights/reel.tscn -- --only=1 --farts=toot,stink

const WAYS := ["left", "right", "up", "down"]


func _flags() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string("res://data/review/fart_shows.json")) as Dictionary)["jump"]["flags"].keys()


func press(action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = "move_" + action if action in WAYS else action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


## Plays the ring's part and times the show. Gives back the seconds.
func watch() -> float:
	var spent := 0.0
	var on := false
	while spent < 20.0:
		await get_tree().process_frame
		spent += Feel.real(get_process_delta_time())
		var ring := fight._ring
		if is_instance_valid(ring) and ring.grade == "":
			if not ring.closing():
				await press(String(ring.steps[ring.at_step]))
			elif ring._t >= 0.7:
				await press(String(ring.steps[-1]))
				got = ring.grade
		if fight._waiting_for_a:
			await press("talk")
		if fight._shows.on and not on:
			on = true
			spent = 0.0
			was_brief = fight._shows.brief
		if on and not fight._shows.on:
			break
	return spent


var got := ""
var was_brief := false


func his_go() -> void:
	while fight.menu != TurnFight.Menu.COMMANDS:
		await get_tree().process_frame
		if fight._waiting_for_a:
			await press("talk")
		if fight.menu == TurnFight.Menu.FIREFLY:   # not her go
			await press("cancel")


func _played() -> void:
	held = null
	held = null
	CompostShows.bag = []
	var known := fight.farts.map(func(f: Dictionary) -> String: return f["id"])
	ok(known.size() == 8, "he knows them all: %s" % [known])
	var seen_scenes := {}
	for id: String in String(_args().get("farts", "toot,stink")).split(","):
		for go in 5 if id == "compost" else 2:
			await his_go()
			while fight.commands[fight.cursor] != "Fart":
				await press("down")
			await press("talk")
			while fight.menu == TurnFight.Menu.FARTS and fight.farts[fight.sub_cursor]["id"] != id:
				await press("down")
			ok(fight._combo != null, "%s: its combo is in the menu" % id)
			if dir != "" and go == 0:
				RenderingServer.render_loop_enabled = true
				for i in 3:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(dir.path_join("menu_%s.png" % id))
				RenderingServer.render_loop_enabled = false
			await press("talk")
			if fight.menu == TurnFight.Menu.TARGET:
				await press("talk")
			var secs := await watch()
			var whole := go == 0 or id == "compost"
			ok(was_brief != whole and got in ["perfect", "good"], "%s, go %d: the %s one, %.1f s, %s" % [id, go + 1, "short" if was_brief else "whole", secs, got])
			if id == "compost":
				seen_scenes[CompostShows._last] = secs
	if not seen_scenes.is_empty():
		ok(seen_scenes.size() == 5, "five goes, five scenes: %s" % seen_scenes)
	ok(fight.pip_fp == 30 and fight._alive().size() == fight.foes.size(), "it cost nothing and everybody is still here")
	await his_go()
