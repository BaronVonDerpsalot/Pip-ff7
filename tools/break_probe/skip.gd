extends "res://tools/break_probe/monkey.gd"
## Skipping (THE-264): every scene Cancel or Menu may skip (`moment: yes` triggers and quest givers' openings) is skipped
## at several moments, mashed at, and loaded over. Each time Pip must come out free and able to walk, and the story must
## hold what it holds when the scene is skipped at the very start.
##   godot --headless --fixed-fps 60 --path . res://tools/break_probe/skip.tscn -- --bot --as-gift [--scene=<id>]

const SKIPS: Array[float] = [0.0, 0.5, 2.5, 7.0, 15.0]


## [cutscene, chapter, npc or "" for a trigger, trigger's ground position]
func _scenes(w: Node) -> Array:
	var out: Array = []
	for t: Dictionary in w._story.read_triggers():
		if t.get("moment", "") != "yes":
			continue
		var at := String(t.get("at", "0,0")).split(",")
		var chapter := ""
		for chk in String(t.get("when", "")).split("+", false):
			if chk.strip_edges().begins_with("ch:"):
				chapter = chk.strip_edges().trim_prefix("ch:")
		out.append([String(t["cutscene"]), chapter, "", Vector2(float(at[0]), float(at[1]))])
	for id: String in w._story._npcs:
		var parts := String(w._story._npcs[id].get("scene", "")).split("|", false)
		if parts.size() > 1:
			out.append([parts[1].strip_edges(), "wk_arrive", id, w._map_hud.data.story_pos.get(id, Vector2.ZERO)])
	return out


## The run's flags and items, without what changes by itself.
func _story_state() -> Dictionary:
	var d := GameState.to_dict()
	d.erase("play_seconds")
	d.erase("visited")
	return {"flags": d.get("flags", {}), "items": d.get("items", {})}


func _fresh(chapter: String, at: Vector2) -> Node:
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.set_flag(FireflyFollower.FLAG)
	StorySpine.jump(chapter if chapter != "" else "wk_arrive")
	StorySpine.mark_linked()
	ScreenChanger.go(WORLD, &"")
	await _wait(2.0)
	await _settle()
	var w := _world()
	w._story.links_on = false
	for c: Dictionary in w._story.read_triggers():   # nothing else starts by itself
		GameState.set_flag("cutscene:" + String(c.get("cutscene", "")))
	if at != Vector2.ZERO:
		w._pip.position = Vector3(at.x, w._ground_y(at.x, at.y), at.y)
		await _wait(2.5)
	return w


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			only = a.trim_prefix("--scene=")
	_rng.seed = 1
	await _fresh("", Vector2.ZERO)
	var scenes := _scenes(_world())
	for s: Array in scenes:
		var id: String = s[0]
		if only != "" and id != only:
			continue
		var first: Dictionary = {}
		for i in SKIPS.size() + 1:
			var load_mid := i == SKIPS.size()
			var w := await _fresh(s[1], s[3])
			if load_mid:
				SaveGame.save(SaveGame.AUTOSAVE, w)
				SaveGame.finish_writing()
			var before := _fails
			w._story._play_skippable(id)
			if load_mid:
				await _wait(3.0)
				print("SKIP ", id, " loaded over at 3.0: ", SaveGame.load_slot(SaveGame.AUTOSAVE))
				await _wait(3.0)
			else:
				await _wait(SKIPS[i])
				if _world() == w and w._story.busy:
					_key(KEY_ESCAPE, true)
					await _wait(0.05)
					_key(KEY_ESCAPE, false)
					for n in 6:   # and everything else, while it fades
						await _tap([KEY_E, KEY_ESCAPE, KEY_Q, KEY_M, KEY_J, KEY_SPACE][n], 0.03)
			if not await _settle():
				_fail("%s skipped at %s: Pip never gets free" % [id, "load" if load_mid else SKIPS[i]])
			await _check_free()
			w = _world()
			if w != null and w._story.busy:
				_fail("%s: the story is still busy" % id)
			if not load_mid:
				var now := _story_state()
				if i == 0:
					first = now
				elif now != first:
					for part: String in ["flags", "items"]:
						var a: Dictionary = first[part]
						var b: Dictionary = now[part]
						for k: Variant in (a.keys() + b.keys()):
							if a.get(k) != b.get(k) and not String(k).begins_with("cutscene:"):
								print("DIFF %s at %s: %s %s was %s, now %s" % [id, SKIPS[i], part, k, a.get(k), b.get(k)])
			print("SKIP %s %s: %s" % [id, "load" if load_mid else str(SKIPS[i]), "ok" if _fails == before else "FAIL"])
	SaveGame.clear_all()
	print("SKIP RESULT %s, %d fails" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
