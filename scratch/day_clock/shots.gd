extends "res://scripts/wickwater_3d.gd"
## Pictures of the day passing (THE-289): godot --path . res://scratch/day_clock/shots.tscn -- --out=<dir> [--spawn=<square>]
## One picture at each main quest's step from the same spot, then the festival's dusk, and the time a step takes.


func _run_flags(_args: PackedStringArray) -> void:
	_shots()


func _shots() -> void:
	var out := _arg_value("--out=")
	Engine.time_scale = 6.0   # software drawing is slow; times printed are the game's own
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	QuestLog.refresh(true)
	_map_hud.visible = false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000 and (_building or not _queue.is_empty() or not _preloaded):
		await get_tree().process_frame
	print("BUILT after %d ms" % (Time.get_ticks_msec() - t0))
	for step: Array in [["0_morning", []], ["1_letter", ["owls_letter"]], ["2_side", ["treaty", "taste_for_ripe"]], ["3_tadpoles", ["lost_tadpoles"]],
			["4_band", ["tune_the_band"]], ["5_festival", ["tiptoe"]]]:
		for q: String in step[1]:
			QuestLog.complete(q)
		var t := 0.0
		while _held_light == "" and not is_equal_approx(_day, StorySpine.day_progress()) and t < 60.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		await get_tree().create_timer(1.0).timeout
		print("SHOT %s day=%.2f light=%s held=%s took %.1f s lamps on %d" % [step[0], _day, _light_name, _held_light, t,
				_lamp_lights.filter(func(om: Variant) -> bool: return is_instance_valid(om) and om.visible).size()])
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, step[0]])
	get_tree().quit()
