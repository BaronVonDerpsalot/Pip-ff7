extends "res://scripts/wickwater_3d.gd"
## Scratch (THE-330): goes up to a few villagers in the region and talks to each of them again and again, as a player would.
## Prints which conversation each visit played, fails if one comes round while there is a new one left, and photographs two.
## xvfb-run godot --rendering-method gl_compatibility --path . res://scratch/react/chats.tscn -- --out=/tmp/t [--npc=gideon_tread,...]
const WHO := ["gideon_tread", "barnaby_soak", "tuppence_whistlewick", "dorrit_sump", "organ_steward"]


func _run_flags(args: PackedStringArray) -> void:
	_go.call_deferred(args)


func _go(_args: PackedStringArray) -> void:
	var out := _arg_value("--out=")
	var where := _story_squares()
	var only := _arg_value("--npc=").split(",", false)
	RenderingServer.render_loop_enabled = false
	await get_tree().process_frame
	GameState.reset()
	StorySpine.jump("wk_tutorial")
	GameState.set_flag("firefly_joined")
	_skip_story_triggers()
	for id: String in (WHO if only.is_empty() else Array(only)):
		_check(await _go_to_npc(id, where[id]), "%s: reached" % id)
		var n := Story3D.chat_count(id)
		var heard: Array[String] = []
		for visit in n + 3:
			var tries := 0
			while _story_npc_near() != id and tries < 5:
				await _go_to_npc(id, where[id])
				tries += 1
			_story.talk(id)
			await get_tree().create_timer(1.2).timeout
			var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
			_check(box != null, "%s: visit %d opens" % [id, visit + 1])
			if box == null:
				break
			var first := box.text_at(0)
			print("VISIT %s %d: %s" % [id, visit + 1, first])
			_check(visit >= n + 2 or not heard.has(first), "%s: visit %d is new" % [id, visit + 1])
			heard.append(first)
			if out != "" and visit == 3 and (id == WHO[0] or id == WHO[1]):
				RenderingServer.force_draw(false)
				RenderingServer.force_draw(false)
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])
			while _story.busy:
				await _press_talk()
			await get_tree().create_timer(0.2).timeout
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)
