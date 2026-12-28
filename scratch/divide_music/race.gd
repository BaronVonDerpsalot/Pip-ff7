extends Node
## A whole race on autopilot, for hearing what its music does (THE-366). Run like film.gd, with race.tscn; `-- --sound` skips the picture,
## `--pace=1.1` drives better or worse, `--wet=40` washes Pip out that many seconds in. Prints a line whenever something changes; every frame goes to /tmp/race_shares.csv.

var town: Node3D
var _t := 0.0
var _was := ""
var _wet := 0.0
var _log: FileAccess


func _ready() -> void:
	get_viewport().disable_3d = OS.get_cmdline_user_args().has("--sound")
	KartMemory.path = "user://race_film.json"
	_log = FileAccess.open("/tmp/race_shares.csv", FileAccess.WRITE)
	town = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(town)
	_run()


func _run() -> void:
	var pace := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pace="):
			pace = float(a.get_slice("=", 1))
		if a.begins_with("--wet="):
			_wet = float(a.get_slice("=", 1))
		if a.begins_with("--log="):
			_log = FileAccess.open(a.get_slice("=", 1), FileAccess.WRITE)
	await get_tree().create_timer(2.0).timeout
	var host: KartTown = town.get("race")
	await host.race({"autopilot": true, "auto_who": {"pace": pace, "cut": "never", "effort": 1.0, "drifts": true}})
	while host.game.state != KartGame.State.DONE and _t < 260.0:
		await get_tree().process_frame
	await get_tree().create_timer(6.0).timeout
	MinigameLink.leave()
	await get_tree().create_timer(5.0).timeout
	print("DONE %.1f" % _t)
	_log.close()
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta
	var m := Music.current()
	var host: KartTown = town.get("race")
	if m == null or m.track == null or m._stream == null or host == null:
		return
	var game := host.game
	var out := PackedStringArray(["%.3f" % _t, m.track_path.get_base_dir().get_file()])
	for i in m.track.stems.size():
		out.append("%.3f" % db_to_linear(m._stream.get_sync_stream_volume(i)))
	out.append("tempo %.3f" % m.tempo)
	out.append("beat %.3f" % (m.music_time() / m.track.seconds_per_beat()))
	out.append("hz %d" % (m._low_pass.cutoff_hz if m._low_pass != null else 20000.0))
	_log.store_csv_line(out)
	var now := m.track_path.get_base_dir().get_file()
	if game != null and not game.racers.is_empty():
		var me := game.racers[0]
		if _wet > 0.0 and _t > _wet and game.state == KartGame.State.RACE:
			_wet = 0.0
			me.washing = KartRace.WASH
		now += " %s lap %d place %d%s%s%s" % [KartGame.State.keys()[game.state], game.lap, me.place, " boost" if me.body.boost > 0.0 else "", " spin" if me.body.spinning > 0.0 else "", " washing" if me.washing > 0.0 else ""]
	if now != _was:
		_was = now
		print("RACE %6.2f %s | %s" % [_t, now, ", ".join(out.slice(2))])
