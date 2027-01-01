extends SmokeTest
## The sounds of places (PlaceSounds), Pip's footsteps by ground (PipSounds) and the rests between a pool's tracks (Music): THE-312.


func _place(hour: String) -> PlaceSounds:
	var p := PlaceSounds.new()
	p.pip_at = func() -> Vector3: return Vector3.ZERO
	p.light = func() -> String: return hour
	p.duck = func() -> float: return 0.0
	p.green = func(_at: Vector2) -> bool: return true
	p.windy = func(_at: Vector3) -> float: return 0.0
	p.spots.append({"kind": "fountain", "at": Vector2(0, 0), "r": 2.0})
	p.spots.append({"kind": "reeds", "at": Vector2(100, 0), "r": 5.0})
	p.spots.append({"kind": "steam", "at": Vector2(0, 0), "r": 5.0, "when": func() -> bool: return false})
	add_child(p)
	return p


func test_a_loop_swells_near_its_spot() -> void:
	var p := _place("day")
	p.measure(Vector3.ZERO, "day")
	check(p.levels["fountain"] == 1.0, "the fountain is full beside it")
	check(p.levels["reeds"] == 0.0, "the reeds are too far off")
	check(p.levels["steam"] == 0.0, "a spot whose `when` says no is silent")
	p.measure(Vector3(14, 0, 0), "day")
	check(p.levels["fountain"] > 0.2 and p.levels["fountain"] < 0.8, "the fountain fades with distance (%.2f)" % p.levels["fountain"])
	p.measure(Vector3.ZERO, "murk")
	check(p.levels["fountain"] == 0.0 and p.levels["wind"] > 0.0, "in the murk only the wind is left")
	p.free()


func test_a_room_holds_the_town_still() -> void:
	var p := _place("day")
	await frames(20)
	var fountain := p.get_node("fountain") as AudioStreamPlayer3D
	check(fountain.playing, "the fountain runs")
	p.process_mode = Node.PROCESS_MODE_DISABLED
	check(fountain.stream_paused, "and stops while the town is off")
	p.process_mode = Node.PROCESS_MODE_INHERIT
	check(not fountain.stream_paused, "and comes back")
	p.free()


func test_every_wickwater_name_is_a_square() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater.json"))
	var names := (layout["squares"] as Array).map(func(sq: Dictionary) -> String: return sq["name"])
	for kind: String in PlaceSounds.TOWN:
		check(PlaceSounds.LOOPS.has(kind), "%s is a loop" % kind)
		for called: String in PlaceSounds.TOWN[kind]:
			check(called in names, "%s is a square in Wickwater" % called)


func test_the_bluebells_sound_only_while_the_light_is_there() -> void:
	GameState.reset()
	check(not PlaceSounds.light_in_the_bluebells(), "nothing before the light has settled")
	GameState.set_flag("bluebell_wisp_3_found")
	check(PlaceSounds.light_in_the_bluebells(), "heard once it has")
	GameState.set_flag("bluebell_woman_seen")
	check(not PlaceSounds.light_in_the_bluebells(), "and gone when she is")
	GameState.reset()
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater.json"))
	check((layout["squares"] as Array).any(func(sq: Dictionary) -> bool: return sq["name"] == PlaceSounds.GLADE), "the glade is a square in Wickwater")


func test_every_ground_has_footsteps() -> void:
	for ground: String in PipSounds.GROUNDS:
		var got := PipSounds._load_steps(PipSounds.GROUNDS[ground]["kinds"])
		check((got["takes"] as Array).size() >= 3, "%s has several takes" % ground)


func test_a_pool_rests_between_tracks() -> void:
	var music := Music.new()
	add_child(music)
	var a := "res://assets/music/estuary/track.json"
	var b := "res://assets/music/lotis/track.json"
	music.play_pool([a, b], "", 0.2)
	await frames(2)
	var first := music.track_path
	music._pool_left = 0.0
	await get_tree().create_timer(0.5).timeout
	check(music.resting and music._player.volume_db < -60.0, "the pool is quiet between tracks (%.0f dB)" % music._player.volume_db)
	music.play_pool([a, b], "", 0.2)
	check(music.resting and music.track_path == first, "crossing into another district doesn't break the rest")
	music._pool_left = 0.0
	await get_tree().create_timer(0.5).timeout
	check(not music.resting and music.track_path != first and music._player.volume_db > -20.0, "then the other track comes in")
	music._pool_left = 0.0
	await frames(3)
	music.play_track_once(music.track_path, 0.0)
	await get_tree().create_timer(0.3).timeout
	check(not music.resting and music._player.volume_db > -20.0, "asking for the track that is resting plays it")
	music.free()


func test_a_district_track_comes_first_then_takes_turns() -> void:
	var music := Music.new()
	add_child(music)
	var a := "res://assets/music/estuary/track.json"
	var b := "res://assets/music/lotis/track.json"
	var own := "res://assets/music/autumn/track.json"
	music.play_pool([a, b], "", 0.2)
	await frames(2)
	music.play_pool([a, b], own, 0.2)
	check(music.track_path == own, "arriving in a district plays its own track at once")
	var heard: Array[String] = []
	for i in 4:
		music._next_in_pool()
		heard.append(music.track_path)
	check(heard[0] != own and heard[1] == own and heard[2] != own and heard[3] == own, "then it takes every other turn")
	check(heard[0] != heard[2], "and the pool doesn't repeat itself around it")
	music.play_pool([a, b], "", 0.2)
	check(music.track_path == own or music.track_path in [a, b], "a district with none leaves the pool going")
	music.free()


func test_a_playlist_plays_in_order_and_round_again() -> void:
	var music := Music.new()
	add_child(music)
	var a := "res://assets/music/estuary/track.json"
	var b := "res://assets/music/lotis/track.json"
	check(not music.play_list(["res://local_music/tracks/nothing/track.json"]), "a list with no track here says so")
	check(music.play_list([a, b], 0.2) and music.track_path == a, "the first of the list comes first")
	while music._requested != null:   # read on another thread: until then `track` is still the one before it
		await frames(1)
	await frames(3)
	check(music.track_path == a, "it stays until its end")
	for want: String in [b, a]:
		# As if the track were all but over, without waiting three minutes for it.
		music.track.loop_beats = 0.1
		# Its end comes by the sound's own clock, which frames can outrun, and the next is read on another thread.
		var give_up := Time.get_ticks_msec() + 5000
		while (music.track_path != want or music._requested != null) and Time.get_ticks_msec() < give_up:
			await frames(1)
		check(music.track_path == want and not music.resting, "then %s, with no rest" % want.get_base_dir().get_file())
	music.play_list([a, b], 0.2)
	check(music.track_path == a, "asking again carries on where it is")
	music.free()


func test_every_line_sound_has_its_line_and_its_file() -> void:
	var words := ""
	for file: String in ["res://lines/lantern_market.txt", "res://lines/wickwater.txt"]:
		words += FileAccess.get_file_as_string(file)
	for entry: Array in LineSounds.SOUNDS:
		check(words.contains(entry[0]), "no line says \"%s\" any more" % entry[0])
		check(Sfx.stream(entry[1]) != null, "%s has no sound" % entry[1])
	check(LineSounds.of("(Pip taps it. The whole bandstand goes quiet.)")[1] == "pot_rings", "the pot rings for Fennick")
	check(LineSounds.of("(Pip looks at it.)").is_empty(), "an ordinary line is silent")
