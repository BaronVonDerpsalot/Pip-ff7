extends "res://scratch/swamp_wood/check.gd"
## Firefly's light in the wood (THE-452), for pictures and for what it costs. Under xvfb:
##   ... res://scratch/swamp_wood/light_shot.tscn -- --pics=<dir> [--only=side,sent,low,flare,swing]


func _shot(named: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, named])


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var want := func(what: String) -> bool: return only == "" or only.split(",").has(what)
	var on_way := Vector2(573, 658)
	await _stand(on_way, Vector2(-0.3, -1))
	wood._dark = 0.99
	if want.call("side"):
		await _shot("side")
	if want.call("low"):
		wood.strength = 0.2
		await _shot("low")
		wood.strength = 1.0
	if want.call("sent"):
		await _stand(_mid("posts") + Vector2(6, 2), Vector2(-1, -0.3))
		wood.use()
		await _frames(60)
		await _shot("sent")
		wood.sent = Vector2.INF
	if want.call("swing"):   # the same trees, with her in three places
		await _stand(on_way, Vector2(-0.3, -1))
		for i in 3:
			wood.sent = on_way + Vector2(-0.3, -1).normalized() * (1.5 + 2.2 * i) + Vector2(i - 1.0, 0)
			await _frames(45)
			await _shot("swing%d" % i)
		wood.sent = Vector2.INF
	if want.call("flare"):
		await _stand(on_way, Vector2(-0.3, -1))
		wood.strength = 0.5
		await _frames(60)
		wood.hit(1.0)
		await _frames(6)
		await _shot("flare")
	if want.call("cost"):   # what the card is asked to draw. Its time can only be measured on the laptop
		await _stand(on_way, Vector2(-0.3, -1))
		await _frames(30)
		var view := get_viewport().get_viewport_rid()
		for on: bool in [false, true]:
			TownEffects.switch("wood_firefly", on)
			await _shot("cost_%s" % on)
			print("COST her light %s: shadow draws %d, shadow triangles %d, seen draws %d" % [on,
					RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
					RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
					RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
