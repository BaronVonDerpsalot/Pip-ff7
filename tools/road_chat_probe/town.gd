extends "res://scripts/wickwater_3d.gd"
## Pip and Firefly's chats in the real village: a few pictures, one for each thing they notice.
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/road_chat_probe/town.tscn -- --out=<dir>


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _go() -> void:
	var out := _arg_value("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag(FireflyFollower.FLAG)
	_apply_light("day")
	_pip.position = Vector3(5.5, _ground_y(5.5, 5.5), 5.5)
	_check(await _wait_ready(["A"] as Array[String], 100.0), "the Market Square is built")
	stream_frozen = true
	for c in RoadChat.chats():   # only the bank
		if not c["deep"]:
			GameState.set_flag(RoadChat.HEARD + String(c["id"]))
	for want: String in ["at", "near", "news"]:
		var chat := _firefly.chat
		if want == "near":   # nothing about the square
			for c in RoadChat.chats():
				if (c["at"] as Array).has("Market Square"):
					GameState.set_flag(RoadChat.HEARD + String(c["id"]))
		chat.stop()
		if want == "news":
			GameState.set_flag("played_zorbing")
		chat._last = "any"
		var got := false
		for i in 900:   # villagers may be talking, and they go first
			await get_tree().create_timer(0.1).timeout
			if chat.talking() and chat._last == want:
				got = true
				break
			elif chat.talking():   # heard, so the next one is another
				GameState.set_flag(RoadChat.HEARD + String(chat._chat["id"]))
				chat.stop()
				chat._last = "any"
		_check(got, "they say something: %s (%s)" % [want, chat._chat.get("id", "")])
		await get_tree().create_timer(0.6).timeout
		RenderingServer.force_draw(false)
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, want])
	get_tree().quit()
