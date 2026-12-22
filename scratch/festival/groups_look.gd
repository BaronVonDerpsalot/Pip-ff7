extends "res://scripts/wickwater_3d.gd"
# Pictures of the visitors' groups before and after waking: -- --groups=visitor_1,visitor_5 --out=/tmp/g   (run through groups_look.tscn)
func _ready() -> void:
	super._ready()
	_groups.call_deferred()


func _groups() -> void:
	GameState.reset()
	StorySpine.jump("wk_visitors")
	for f in ["visitors_asked", "cutscene:visitors_arrive", "linked:wk_visitors", "lm_welcomed", "firefly_joined", "festival_over"]:
		GameState.set_flag(f)
	QuestLog.refresh(true)
	var out := _arg_value("--out=")
	var where := _story_squares()
	for id in _arg_value("--groups=").split(","):
		var ok: bool = await _go_to_npc(id, where[id])
		print("GROUP ", id, " reached ", ok)
		await get_tree().create_timer(2.5).timeout
		await _snap(out + "/" + id + "_0.jpg")
		let_fart()
		await get_tree().create_timer(1.6).timeout
		await _snap(out + "/" + id + "_1.jpg")
		for k in 12:
			for b in get_tree().root.find_children("*", "DialogueBox", true, false):
				b.finished.emit()
				b.queue_free()
			await get_tree().create_timer(0.3).timeout
		print("GROUP ", id, " woken ", GameState.get_npc_flag(id, "woken"), " music level ", _story.cinema._visitor_level, " ", Music.ensure(self).track_path)
		await _snap(out + "/" + id + "_2.jpg")
	get_tree().quit()


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path)
