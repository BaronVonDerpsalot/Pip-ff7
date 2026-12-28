extends SmokeTest
## What Music can do to a band while it plays (THE-365): named shapes that multiply and let go by themselves, the muffle,
## and everybody stopping. And The Divide's two halves. No private music is needed: it runs on the placeholder stems.

const TRACK := "res://assets/music/placeholder/track.json"


func _music() -> Music:
	var music := Music.new()
	add_child(music)
	music.play_track(TRACK, 0.0)
	music.track.parts = {"beat": [music.track.stems.find("drums")] as Array[int], "low": [music.track.stems.find("pulse")] as Array[int]}
	music.set_mood("battle", "now", 0.0)
	return music


func _hold(music: Music, seconds: float, shapes: Dictionary) -> void:
	var t := 0.0
	while t < seconds:
		for called: String in shapes:
			var s: Array = shapes[called]
			music.shape(called, s[0], s[1], s[2], s[3])
		await get_tree().process_frame
		t += get_process_delta_time()


func test_shares_by_job_name_and_everybody() -> void:
	var t := MusicTrack.load_json(TRACK)
	t.parts = {"beat": [1] as Array[int]}
	var s := t.shares({"*": 0.5, "beat": 0.5, t.stems[2]: 0.0, "nobody": 0.0})
	check(is_equal_approx(s[0], 0.5) and is_equal_approx(s[1], 0.25) and s[2] == 0.0, "shares multiply: %s" % s)
	check(t.back_in.size() == t.stems.size(), "everybody comes back in after a stop")


func test_shapes_multiply_and_let_go() -> void:
	var music := _music()
	while music.level < 2.0:   # the change to battle has its moment's lead
		await get_tree().process_frame
	var drums := music.track.stems.find("drums")
	var full := music._shares()[drums]
	check(full > 0.5, "the drums play in battle")
	await _hold(music, 0.3, {"a": [{"beat": 0.5}, "now", 0.1, 0.0], "b": [{"*": 0.5}, "now", 0.1, 650.0]})
	check(is_equal_approx(music._shares()[drums], full * 0.25), "two shapes multiply: %.2f of %.2f" % [music._shares()[drums], full])
	check(music._low_pass != null and is_equal_approx(music._low_pass.cutoff_hz, 650.0), "and the muffle is down")
	await _hold(music, 1.6, {"b": [{"*": 0.5}, "now", 0.1, 650.0]})
	check(is_equal_approx(music._shares()[drums], full * 0.5), "one lets go by itself")
	await _hold(music, 1.6, {})
	check(is_equal_approx(music._shares()[drums], full) and music._shapes.is_empty(), "and then the other")
	check(music._low_pass.cutoff_hz >= Music.OPEN_HZ, "with the muffle")
	music.free()


func test_a_shape_waits_for_its_beat() -> void:
	var music := _music()
	while music.level < 2.0:   # the change to battle has its moment's lead
		await get_tree().process_frame
	var drums := music.track.stems.find("drums")
	var full := music._shares()[drums]
	var spb := music.track.seconds_per_beat()
	music.shape("a", {"beat": 0.0}, "beat", 0.1)
	var at: float = music._shapes["a"]["at"]
	check(is_equal_approx(roundf(at / spb), at / spb), "it is due on a beat")
	while music.music_time() < at - 0.03:
		check(is_equal_approx(music._shares()[drums], full), "nothing before the beat")
		music.shape("a", {"beat": 0.0}, "beat", 0.1)
		await get_tree().process_frame
	await _hold(music, 0.3, {"a": [{"beat": 0.0}, "beat", 0.1, 0.0]})
	check(music._shares()[drums] == 0.0, "and then they are out")
	music.free()


func test_the_band_stops_and_comes_back() -> void:
	var music := _music()
	while music.level < 2.0:   # the change to battle has its moment's lead
		await get_tree().process_frame
	music.stop_band(1.0, 1.0)
	var back := music._back_at.duplicate()
	var spb := music.track.seconds_per_beat()
	check(music.band_stopped(), "the band has stopped")
	var times := {}
	for t in back:
		times[t] = true
		check(absf(t / spb - roundf(t / spb)) < 0.001, "everybody comes back on a beat")
	check(times.size() > 1, "and not all at once")
	await get_tree().create_timer(0.12).timeout
	for i in music.track.stems.size():
		check(music._stream.get_sync_stream_volume(i) <= -60.0, "nobody plays while it is stopped")
	while music.band_stopped() and music.music_time() < 12.0:
		await get_tree().process_frame
	check(not music.band_stopped(), "it is over by itself")
	music.free()


func test_the_two_banks() -> void:
	var west := DivideMusic.halves(DivideMusic.WEST_X)
	var east := DivideMusic.halves(DivideMusic.EAST_X)
	var mid := DivideMusic.halves((DivideMusic.WEST_X + DivideMusic.EAST_X) / 2.0)
	check(west == Vector2(1, 0) and east == Vector2(0, 1), "each bank has only its own half: %s %s" % [west, east])
	check(mid.x > 0.3 and mid.y > 0.3, "and out in the middle there is some of both: %s" % mid)


func test_the_band_grows_up_the_field() -> void:
	var playing := func(at: int, field: int) -> int:
		return KartMusic.band(at, field).values().count(1.0)
	check(playing.call(4, 4) == 0 and playing.call(3, 4) == 1 and playing.call(2, 4) == 2 and playing.call(1, 4) == 3, "one more joins for each of four places")
	check(playing.call(2, 2) == 0 and playing.call(1, 2) == 3, "and with two karts, all or nothing")


func test_hurrying_and_settling() -> void:
	var music := _music()
	await frames(2)
	for i in 60:
		music.hurry(1.2, 4.0)
		await get_tree().process_frame
		if music.tempo >= 1.2:
			break
	check(is_equal_approx(music.tempo, 1.2) and is_equal_approx(music._player.pitch_scale, 1.2), "it speeds up, to %.2f" % music.tempo)
	await get_tree().create_timer(0.4).timeout
	check(is_equal_approx(music.tempo, 1.0), "and settles by itself, at %.2f" % music.tempo)
	music.hurry(1.2, 4.0)   # a race asks, and then is over
	await get_tree().create_timer(0.4).timeout
	get_tree().paused = true
	await get_tree().create_timer(0.4).timeout
	check(is_equal_approx(music.tempo, 1.0), "a menu opened afterwards doesn't bring it back, at %.2f" % music.tempo)
	get_tree().paused = false
	music.free()
