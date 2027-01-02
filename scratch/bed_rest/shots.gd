extends "res://scratch/tad_day/scenes.gd"
## Resting till night in Pip's bed, played for real (scratch).
##   xvfb-run ... --fixed-fps 60 res://scratch/bed_rest/shots.tscn -- --out=<dir> rest


func rest() -> void:
	for id in ["dv_tad_flypast", "dv_tad_measure", "dv_tad", "dv_tad_bed", "dv_tad_night_1", "dv_tad_shelf"]:
		folk.heard[id] = 1
	quest.done = true; quest._old = true; quest.morning = true; ground.freed = true; _set_gate(1.0); folk.bridge_moved(); set_tide("mid", true); quest._show()
	GameState.towns["divide"] = {"done": true, "heard": folk.heard}
	for f in ["tad_met", "tad_garage", "tad_measured", "tad_bed", KartGarage.SHOWN_ROUND, KartGarage.LAMPS, KartGarage.NAMED]:
		GameState.set_flag(f, true)
	TidesendDays.sleep()
	quest.tad._comes_home(); quest.tad._had_one = false
	put_pip(Vector2(38, 226)); _follow(1.0, true); await _wait_frames(20); await _shot("0_day")
	for turn: String in ["night", "day"]:
		race.open_garage(); await _wait_frames(40)
		var g: KartGarage = race.building
		g.pick_row(-1); await _wait_frames(5); await _shot("1_garage_" + turn)
		g.rest_in_bed()
		for i in 12:
			await _wait_frames(20); await _shot("2_nap_%s_%02d" % [turn, i])
		for i in 900:
			if race.building == null and not held:
				break
			await get_tree().process_frame
		await _wait_frames(90); await _shot("3_out_" + turn)
		var want: String = turn if turn == "night" else TidesendDays.stage()
		var ok := TadDay.hour_now() == want and quest.tad.dusk.look == want and not held
		print(("PASS " if ok else "FAIL ") + "rested: %s, town light %s, held %s" % [TadDay.hour_now(), quest.tad.dusk.look, held])
