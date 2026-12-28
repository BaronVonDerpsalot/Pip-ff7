extends SmokeTest
## The layered music engine (Music, MusicTrack): every track.json reads cleanly and its stems line up, the
## beat maths is right, and a mood change and a stinger fire on their boundaries. Headless there's no audio
## clock, so the engine runs on the wall clock here; the audio timing itself is checked by recording the game
## (recipes/music.md).


func _tracks() -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at("res://assets/music/"):
		var path := "res://assets/music/%s/track.json" % d
		if FileAccess.file_exists(path):
			out.append(path)
	return out


func test_every_track_reads_and_lines_up() -> void:
	var paths := _tracks()
	check(paths.size() >= 2, "expected the placeholder and Olympus tracks, found %s" % [paths])
	for path in paths:
		var t := MusicTrack.load_json(path)
		check(t.errors.is_empty(), "%s: %s" % [path, t.errors])
		for f in t.stem_files:
			var s := load(f) as AudioStream
			check(s != null, "%s: stem %s doesn't load" % [path, f])
			if s != null:
				# Every stem must be exactly the loop, or the layers drift apart.
				check(absf(s.get_length() - t.loop_seconds()) < 0.01,
					"%s: %s is %.4f s, the loop is %.4f s" % [path, f, s.get_length(), t.loop_seconds()])
		for name: String in t.stingers:
			check(load(t.stingers[name]["file"]) is AudioStream, "%s: stinger %s doesn't load" % [path, name])
		check(t.mood_index("explore") == 0, "%s: the first mood should be explore" % path)
		check(t.mood_index("battle") == t.moods.size() - 1, "%s: the last mood should be battle" % path)


func test_boundaries_and_mixes() -> void:
	var t := MusicTrack.load_json("res://assets/music/placeholder/track.json")
	var spb := 60.0 / 96.0
	check(is_equal_approx(t.next_boundary(0.1, "beat"), spb), "next beat after 0.1 s")
	check(is_equal_approx(t.next_boundary(spb, "beat"), spb), "a time on a beat is its own boundary")
	check(is_equal_approx(t.next_boundary(spb * 4.0 - 0.01, "bar", 0.06), spb * 8.0), "the lead skips a bar that's too close")
	check(is_equal_approx(t.next_boundary(1.0, "now", 0.06), 1.06), "now is now plus the lead")
	check(is_equal_approx(t.next_boundary(0.5, "phrase"), spb * 16.0), "a phrase is four bars")
	var tension := t.gains_at(1.0)
	check(is_equal_approx(tension[t.stems.find("pulse")], 1.0) and tension[t.stems.find("drums")] == 0.0, "tension mix")
	var half := t.gains_at(1.5)
	check(is_equal_approx(half[t.stems.find("drums")], 0.5), "halfway to battle has half the drums")
	check(is_equal_approx(half[t.stems.find("pad")], 0.7), "halfway to battle, the pad is between 0.8 and 0.6")
	var olympus := MusicTrack.load_json("res://assets/music/olympus/track.json")
	var o := olympus.gains_at(2.25)
	check(is_equal_approx(o[2], 0.75) and is_equal_approx(o[3], 0.25) and o[0] == 0.0, "Olympus blends neighbouring states like before")


func test_mood_and_stinger_fire_on_the_beat() -> void:
	var music := Music.new()
	add_child(music)
	music.play_track("res://assets/music/placeholder/track.json", 0.0)
	await frames(2)
	check(music.current_mood() == "explore", "starts in explore, not %s" % music.current_mood())
	var spb := music.track.seconds_per_beat()
	var starts_at := music.set_mood("battle", "beat", 1.0)
	var fired := [-1.0]
	music.mood_changed.connect(func(_m: String) -> void: fired[0] = music.music_time())
	var hit_beat := music.play_stinger("discover", "beat")
	var played := [-1.0]
	music.stinger_played.connect(func(_s: String, _b: float) -> void: played[0] = music.music_time())
	var waited := 0.0
	while (fired[0] < 0.0 or played[0] < 0.0) and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	check(fired[0] >= starts_at and fired[0] - starts_at < 0.1, "mood change at %.3f, asked for %.3f" % [fired[0], starts_at])
	check(is_equal_approx(fmod(starts_at / spb, 1.0), 0.0) or is_equal_approx(fmod(starts_at / spb, 1.0), 1.0), "mood change starts on a beat")
	check(played[0] >= hit_beat * spb and played[0] - hit_beat * spb < 0.1, "stinger played at %.3f, its hit is at %.3f" % [played[0], hit_beat * spb])
	# A one-beat fade: two beats later it's fully battle.
	while music.music_time() < starts_at + spb * 1.2:
		await get_tree().process_frame
	check(is_equal_approx(music.level, 2.0), "fully battle after the fade, level %.2f" % music.level)
	# drive() pulls it down while called, then it eases back to the set mood.
	for i in 5:
		music.drive(0.0, 100.0)
		await get_tree().process_frame
	check(music.level < 1.0, "drive pulled it down to %.2f" % music.level)
	music.free()


## A fight borrows the music and gives back what was on, playlist and all.
func test_borrow_and_give_back() -> void:
	var music := Music.new()
	add_child(music)
	await frames(2)
	var own := "res://assets/music/placeholder/track.json"
	music.play_track(own, 0.0)
	music.play_list([own, FightMusic.STAND_IN], 0.0)
	await frames(2)
	music.borrow(FightMusic.STAND_IN, 0.0)
	await frames(2)
	check(music.track_path == FightMusic.STAND_IN, "the fight's track isn't on")
	music.give_back(0.0)
	await frames(2)
	check(music.track_path == own, "the place's track didn't come back")
	check(music._pool.size() == 2 and music._in_order, "its playlist didn't come back")
	music.queue_free()
	await frames(2)
