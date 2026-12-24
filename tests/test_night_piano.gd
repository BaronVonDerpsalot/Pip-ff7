extends SmokeTest
## Pip's piano. On the Green at night it is a performance: nothing to press, every shot gets its turn, Skip goes to the end, and Pip is
## handed back as he was. Against the murk it is a game: the chart is the same every time and written for both hands, the arrows
## and the buttons both catch notes, and nobody can fail. With its music there, the band gets together round him (MurkBand): the real song
## is private, so here it is a made-up one.

const STEP := 1.0 / 30.0

var _world: FakeDistrict
var _night: NightPiano


## What the piano asks of the village.
class FakeDistrict extends Node3D:
	var pip: Node3D
	var asleep: Node3D
	var _run := true
	var _cam := Camera3D.new()
	var _cam_focus := Vector3.ZERO

	func _ready() -> void:
		pip = (load("res://assets/pip/live3d/pip_live.glb") as PackedScene).instantiate()
		add_child(pip)
		asleep = Node3D.new()
		add_child(asleep)
		add_child(_cam)
		_cam.position = Vector3(0, 2, 5)

	func pip_node() -> Node3D:
		return pip

	func stage_ground(_x: float, _z: float) -> float:
		return 0.0

	func stage_bodies(_at: Vector3, _radius: float) -> Array[Node3D]:
		return [asleep]


## A clock moved by hand, so the song can be run faster than real time.
class HandClock extends BeatClock:
	var at := 0.0

	func audio_time() -> float:
		return at

	func start() -> void:
		at = -lead_in
		running = true


func _open(seconds: float) -> void:
	NightFilm.never = not NightFilm.always   # the private song may be on this machine
	_world = FakeDistrict.new()
	add_child(_world)
	_night = NightPiano.bring(_world, Vector3.ZERO, seconds)
	_night.set_process(false)
	(_night.clock as BeatClock).stop()
	var hand := HandClock.new()
	_night.add_child(hand)
	hand.set_process(false)
	_night.clock = hand
	await frames(2)


func _close() -> void:
	NightFilm.never = false
	_night.gone()
	await frames(2)
	_world.queue_free()
	await frames(2)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		_night._input(e)


## Runs the song to its end. `each` is called every step with the time in the song.
func _run(each := Callable()) -> void:
	_night.play()
	var hand := _night.clock as HandClock
	var n := 0
	while _night._state == "playing" and n < 12000:
		hand.at += STEP
		if each.is_valid():
			each.call(_night._now())
		_night._process(STEP)
		n += 1
	check(_night._state != "playing", "the song never ended")


func test_chart() -> void:
	var parts: Array[AudioStream] = []
	for path: String in NightPiano.SONGS[-1]:
		parts.append(load(path))
	var a := SongChart.listen(parts, 1.0)
	var b := SongChart.listen(parts, 1.0)
	check(str(a.notes) == str(b.notes), "the chart changes from one time to the next")
	check(a.notes.size() > 40, "hardly any notes (%d)" % a.notes.size())
	var lanes := {}
	var early := {}
	for i in a.notes.size():
		lanes[a.notes[i].lane] = true
		if a.notes[i].t < a.seconds * 0.09:
			early[int(a.notes[i].lane) / 4] = true
	check(lanes.size() == 8, "only %d of the 8 lanes are used" % lanes.size())
	check(not early.has(1), "buttons are asked for before the arrows are learnt")
	var easy := SongChart.listen(parts, 1.6)
	check(easy.notes.size() < a.notes.size(), "easy has as many notes")


func test_arrows_and_buttons_catch() -> void:
	await _open_on_murk(40.0)
	var hands := {}
	await _run(func(now: float) -> void:
		for n: Dictionary in _night._notes:
			if n.state == "" and absf(n.t - now) <= STEP:
				var lane: int = n.lane
				_press(RhythmStage3D.ARROWS[lane] if lane < 4 else StringName(NightPiano.BUTTONS[lane - 4][0]))
				if n.state == "hit":
					hands[lane / 4] = true)
	check(int(_night._counts["miss"]) == 0, "%d notes pressed on time were missed" % _night._counts["miss"])
	check(hands.has(0) and hands.has(1), "arrows and buttons don't both catch notes (%s)" % str(hands.keys()))
	await _close()


## Every note is on the beat or half way between two, and is heard where it is asked for.
func test_notes_are_on_the_beat() -> void:
	var parts: Array[AudioStream] = [load(NightPiano.SONGS[-1][0])]
	var chart := SongChart.listen(parts, 1.0)
	check(chart.beats.size() > 80, "only %d beats found" % chart.beats.size())
	var gap := (chart.beats[-1] - chart.beats[0]) / (chart.beats.size() - 1)
	check(absf(gap - 60.0 / 76.0) < 0.01, "the lullaby is at 76 a minute, not %.1f" % (60.0 / gap))
	for n in chart.notes:
		var off := 9.0
		for i in chart.beats.size() - 1:
			off = minf(off, minf(absf(n.t - chart.beats[i]), absf(n.t - (chart.beats[i] + chart.beats[i + 1]) * 0.5)))
		check(off < 0.035, "a note at %.2f is %d ms off the beat" % [n.t, roundi(off * 1000.0)])
		check(chart.strikes.any(func(s: Dictionary) -> bool: return absf(s.t - n.t) < 0.035), "nothing is heard at %.2f" % n.t)


## A player whose sound is late gets used to: presses all late by the same amount end up dead on.
func test_a_late_screen_is_allowed_for() -> void:
	await _open_on_murk(40.0)
	await _run(func(now: float) -> void:
		for n: Dictionary in _night._notes:
			if n.state == "" and now - n.t >= 0.09 and now - n.t < 0.09 + STEP:
				_night._press_lane(n.lane))
	check(_night._lean > 0.05, "presses always 0.1 s late aren't allowed for (%.3f)" % _night._lean)
	var caught := _night._notes.filter(func(n: Dictionary) -> bool: return n.state == "hit")   # it ends early, once the murk is beaten
	check(caught[-1].get("dead_on", false), "the last of them still isn't dead on")
	await _close()


## Without `song` it is the short fight, whatever music is on this machine.
func _open_on_murk(seconds := 0.0, song := {"off": true}) -> MurkWall:
	MurkBand.rehearsal = song
	_world = FakeDistrict.new()
	add_child(_world)
	var murk := MurkWall.new()
	_world.add_child(murk)
	_night = NightPiano.bring(_world, Vector3(-8, 0, 4), seconds, 116.0, murk)
	_night.set_process(false)
	(_night.clock as BeatClock).stop()
	var hand := HandClock.new()
	_night.add_child(hand)
	hand.set_process(false)
	_night.clock = hand
	await frames(2)
	MurkBand.rehearsal = {}
	return murk


## Played well the murk goes down before the song is up; not played at all, it creeps in, the song goes on, and it still ends.
func test_the_murk_is_beaten() -> void:
	var murk := await _open_on_murk()
	check(_world.asleep.visible, "the village went to bed with the murk there")
	_night.autopilot = true
	await _run()
	var well := _night._now()
	check(_night.foe_left <= 0.0 and well < NightPiano.FIGHT, "played perfectly it took %.0f s" % well)
	await frames(2)
	await _close()
	murk = await _open_on_murk()
	var worst := [100.0]
	var last := [0.0]   # a song played right to its end stops its clock at once, so the time is read on the way
	await _run(func(now: float) -> void:
		worst[0] = minf(worst[0], murk.lip)
		last[0] = now)
	check(worst[0] < 14.0, "the murk never came near (%.1f m)" % worst[0])
	check(last[0] > NightPiano.FIGHT, "the song didn't go on (%.0f s)" % last[0])
	check(_night.foe_left <= 0.0, "it was still standing at the end")
	await _close()


func test_nobody_fails() -> void:
	await _open_on_murk(30.0)
	await _run()
	check(int(_night._counts["miss"]) > 5, "a song nobody plays has no misses")
	await _close()
	check(not is_instance_valid(_night), "the piano is still there")


## The night's song: the whole of it by itself, every shot in turn and nothing on the picture but Skip.
func test_the_performance() -> void:
	await _open(0.0)
	_world.asleep.visible = true
	_night._send_to_bed()
	check(not _world.asleep.visible, "somebody is still up")
	var seen := {}
	var last := [0.0]
	var struck := [0]
	await _run(func(now: float) -> void:
		seen[_night._shot] = true
		last[0] = now
		struck[0] = maxi(struck[0], _night._next_strike)
		if now > 10.0 and now < 10.0 + STEP:
			for action: StringName in [&"move_left", &"piano_x", &"talk"]:
				_press(action))
	check(last[0] > _night.chart.seconds - 1.0, "it stopped after %.0f s" % last[0])
	check(struck[0] > 40, "he hardly played (%d notes)" % struck[0])
	check(_night._shots.size() >= 7 and seen.size() == _night._shots.size(), "%d of its %d shots were seen" % [seen.size(), _night._shots.size()])
	check(_night._notes.is_empty() and _night._row_shown == 0.0 and _night._counts["miss"] == 0, "there is still a game on it")
	for i in _night._cuts.size() - 1:
		check(_night._cuts[i + 1] - _night._cuts[i] > 4.0, "a shot of %.1f s" % (_night._cuts[i + 1] - _night._cuts[i]))
	await _close()


func test_the_performance_can_be_skipped() -> void:
	await _open(0.0)
	await _run(func(now: float) -> void:
		if now > 5.0:
			_press(&"cancel"))
	check(_night._skipped and _night._now() < 6.0, "Cancel didn't end it (%.0f s)" % _night._now())
	_night._process(STEP)
	check(_night._shot == _night._shots.size() - 1, "the camera isn't on the last shot")
	await _close()


func test_pip_and_the_village_come_back() -> void:
	await _open(6.0)
	var pip := _world.pip
	var size := pip.scale
	_night._send_to_bed()
	_night._hold_pip()
	check(_night.drives_pip(), "the piano doesn't hold Pip")
	_night.gone()
	check(not _night.drives_pip(), "the piano still holds Pip")
	await frames(2)
	check(_world.asleep.visible, "nobody woke up again")
	check(pip.scale.is_equal_approx(size), "Pip is another size")
	check(pip.find_children("*", "SkeletonModifier3D", true, false).filter(func(m: Node) -> bool: return m is PipPianist).is_empty(),
			"Pip still sits as if at a piano")
	_world.queue_free()
	await frames(2)


## The night's film (NightFilm): every shot gets its turn, the piano goes up over the cloud and comes back down to where it stood, and what it
## did to the village's light and sky is put back.
func test_the_film_goes_up_and_comes_home() -> void:
	NightFilm.always = true
	await _open(40.0)
	var seen := {}
	var high := [0.0]
	await _run(func(_now: float) -> void:
		if _night.film != null:
			seen[_night.film.shot] = true
			high[0] = maxf(high[0], _night.global_position.y))
	check(seen.size() == NightFilm.SHOTS.size(), "only %d of %d shots were on" % [seen.size(), NightFilm.SHOTS.size()])
	check(high[0] > NightFilm.CLOUD, "the piano never got over the cloud (%.1f m)" % high[0])
	_night._process(STEP)
	check(absf(_night.global_position.y) < 0.001, "it didn't come home (%.2f m up)" % _night.global_position.y)
	check(_night.film.shot == NightFilm.SHOTS.size() - 1, "it doesn't rest on its last shot")
	NightFilm.always = false
	await _close()


## Skip, with him right up in the sky: he is on the Green at once.
func test_skip_in_the_sky_lands_him() -> void:
	NightFilm.always = true
	await _open(40.0)
	await _run(func(now: float) -> void:
		if now > 25.0:
			check(_night.film.aloft > 50.0, "he isn't up there to be skipped")
			_night._skip())
	_night._process(STEP)
	check(absf(_night.global_position.y) < 0.001, "he was left %.1f m up" % _night.global_position.y)
	NightFilm.always = false
	await _close()


## The film's tables run forwards, and every shot is there to be cut to.
func test_the_film_is_in_order() -> void:
	for i in range(1, NightFilm.SHOTS.size()):
		check(NightFilm.SHOTS[i].bar > NightFilm.SHOTS[i - 1].bar, "%s is out of order" % NightFilm.SHOTS[i].id)
	for track: String in NightFilm.TRACKS:
		var keys: Array = NightFilm.TRACKS[track]
		for i in range(1, keys.size()):
			check(keys[i][0] > keys[i - 1][0], "%s goes back at bar %.1f" % [track, keys[i][0]])
	check(NightFilm.at_bar("aloft", NightFilm.BARS) == 0.0 and NightFilm.SHOTS[-1].bar < NightFilm.BARS, "it doesn't end on the ground")


# --- The band -------------------------------------------------------------------------------------------------

## As long as the real one, with a note every other beat, everyone playing from the start and nothing to hear.
func _made_up_song() -> Dictionary:
	var song := {"seconds": 322.0, "strikes": [], "notes": [], "plays": {}}
	for p in MurkBand.PLAYERS:
		song.plays[p.part] = [[0, 1.0]]
	for i in 260:
		song.notes.append({"t": 3.6 + i * 1.2, "lane": (i * 3) % 8})
		song.strikes.append([3.6 + i * 1.2, 60 + i % 12, 0.6, 0])
	return song


## Played well, everyone turns up on their own bar, and the murk goes down with the song's last chorus.
func test_the_band_gets_together() -> void:
	await _open_on_murk(0.0, _made_up_song())
	var band := _night.band
	check(band != null, "no band")
	_night.autopilot = true
	var last := [0.0]
	await _run(func(now: float) -> void: last[0] = now)
	for i in MurkBand.PLAYERS.size():
		check(band._in[i] == float(MurkBand.PLAYERS[i].bar), "%s came in on bar %.0f, not %d" % [MurkBand.PLAYERS[i].name, band._in[i], MurkBand.PLAYERS[i].bar])
	check(_night._counts["miss"] == 0 and band.tight > 0.95, "played perfectly, they still aren't together (%.2f)" % band.tight)
	check(last[0] > MurkBand.LAST * MurkBand.BAR, "it stopped after %.0f s" % last[0])
	check(_night.foe_left <= 0.0, "the murk is still up")
	await _close()


## Not played at all, they still all turn up, only later, and it still ends with the murk beaten.
func test_nobody_loses_the_band() -> void:
	await _open_on_murk(0.0, _made_up_song())
	var band := _night.band
	var loosest := [1.0]
	await _run(func(_now: float) -> void: loosest[0] = minf(loosest[0], band.tight))
	for i in MurkBand.PLAYERS.size():
		var p := MurkBand.PLAYERS[i]
		check(band._landed[i] and band._in[i] > p.bar and band._in[i] <= p.bar + MurkBand.PATIENCE, "%s came in on bar %.0f" % [p.name, band._in[i]])
	check(loosest[0] < 0.1, "nobody noticed the misses (%.2f)" % loosest[0])
	check(_night.foe_left <= 0.0, "it was still standing at the end")
	await _close()


## One miss is felt at once: they come apart, the murk leans in, and its place shakes. The next note caught mends it.
func test_a_miss_is_felt() -> void:
	await _open_on_murk(0.0, _made_up_song())
	var band := _night.band
	band.caught(2, true)
	var before := band.tight
	band.missed(2)
	check(band.tight < before and band.sag == 1.0 and band.hurt(2) == 1.0, "nothing happened")
	check(_night.foe.shove < 0.0, "the murk didn't move")
	band.caught(2, true)
	check(band.sag < 0.5 and band.hurt(2) == 0.0, "the next note didn't mend it")
	await _close()


## On easy, any arrow will do for an arrow and any button for a button. Otherwise it has to be the right one.
func test_easy_takes_any_of_the_same_hand() -> void:
	await _open_on_murk(0.0, _made_up_song())
	GameSettings.ensure()
	var was := GameSettings.easy_minigames
	GameSettings.easy_minigames = false
	check(_night._answers(1, 1) and not _night._answers(1, 2), "any arrow will do without easy")
	GameSettings.easy_minigames = true
	check(_night._answers(1, 2) and _night._answers(4, 7) and not _night._answers(1, 5), "easy doesn't take the same hand")
	GameSettings.easy_minigames = was
	await _close()
