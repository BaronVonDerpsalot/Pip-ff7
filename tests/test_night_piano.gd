extends SmokeTest
## The piano on the Green at night: the chart is the same every time and written for both hands, the arrows and the
## buttons both catch notes, nobody can fail, and Pip is handed back as he was.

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
	while _night._state == "playing" and n < 4000:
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
	await _open(40.0)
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


func test_nobody_fails() -> void:
	await _open(30.0)
	_world.asleep.visible = true
	_night._send_to_bed()
	check(not _world.asleep.visible, "somebody is still up")
	await _run()
	check(int(_night._counts["miss"]) > 5, "a song nobody plays has no misses")
	await _close()
	check(not is_instance_valid(_night), "the piano is still there")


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
