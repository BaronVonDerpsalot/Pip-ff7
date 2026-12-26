extends "res://scripts/wickwater_3d.gd"
## Scratch (THE-330): Pip farts beside named people and passers-by in the town, and this prints every word anybody says about it.
## Fails if a named person never gives their own line. Two pictures with --out=.
## xvfb-run godot --rendering-method gl_compatibility --path . res://scratch/react/fart_words.tscn -- --out=/tmp/t
const WHO := ["dorrit_sump", "organ_steward", "tuppence_whistlewick", "mr_teeterlow", "her_moistness_bulratha", "mistle"]


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _go() -> void:
	var out := _arg_value("--out=")
	var where := _story_squares()
	RenderingServer.render_loop_enabled = false
	await get_tree().process_frame
	GameState.reset()
	StorySpine.jump("wk_tutorial")
	GameState.set_flag("firefly_joined")
	_skip_story_triggers()
	var only := _arg_value("--npc=").split(",", false)
	for id: String in (WHO if only.is_empty() else Array(only)):
		await _go_to_npc(id, where[id])
		var n := npc_entry(id)
		await get_tree().create_timer(2.0).timeout   # till their routine has hold of them
		for s: Dictionary in _routines.states:   # out of the house, and staying put for this
			if is_same(s["n"], n):
				if s["inside"]:
					_routines._show(s)
				s["phase"] = "wait"
				s["t"] = 60.0
		await get_tree().create_timer(1.5).timeout
		_pip.position = n["pos"] + Vector3(1.2, 0, 0)
		_check(NpcReact.body_of(n) != null, "%s: reached" % id)
		if out != "":   # before, to compare
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/before_%s.png" % [out, id])
		var own: String = FartFolk.lines("after_" + id)[0]
		var seen := {}
		var shot := false
		let_fart()
		var t := 0.0
		while t < 9.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			for l in _react._labels:
				if l.visible and not seen.has(l.text):
					seen[l.text] = true
					print("SAID by %s: %s" % [id, l.text])
				if l.visible and l.text == own and out != "" and not shot and id in ["dorrit_sump", "her_moistness_bulratha"]:
					shot = true
					await get_tree().create_timer(0.4).timeout
					RenderingServer.force_draw(false)
					RenderingServer.force_draw(false)
					get_viewport().get_texture().get_image().save_png("%s/fart_%s.png" % [out, id])
		_check(seen.has(own), "%s: said their own line" % id)
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)
