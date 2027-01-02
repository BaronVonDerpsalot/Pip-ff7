extends SmokeTest
## The kart garage (THE-361): every part builds, has a true line of Tad's and is come by; the red kart drives as it always did; what Pip
## owns and builds is in the run's save; and the garage keeps a kart only when he says so.

var _kept := {}


func _before() -> void:
	_kept = GameState.to_dict()
	GameState.reset()


func _after() -> void:
	GameState.from_dict(_kept)


func test_every_part_builds_and_has_a_line() -> void:
	var red := _pieces({})
	var count := 0
	for k: Dictionary in KartParts.kinds():
		check(not (k["parts"][0] as Dictionary).has("from"), "the first %s has to be Pip's from the start" % k["id"])
		for p: Dictionary in k["parts"]:
			if p["id"] == "none":
				continue
			count += 1
			check(DialogueBox.load_conversation(p["say"], KartGarage.LINES).size() == 1, "no line for %s" % p["id"])
			check(p.has("from") == p.has("got"), "%s: how does he get it?" % p["id"])
			var more := _pieces({k["id"]: p["id"]}) - red
			check(more <= (1 if k["id"] == "top" else 0), "%s draws %d more pieces than the red kart" % [p["id"], more])
	check(count == 13, "%d parts, not 13" % count)


func _pieces(b: Dictionary) -> int:
	var kart := KartModel.new()
	kart.build = KartParts.RED.merged(b, true)
	add_child(kart)
	var n := kart._body.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D).size() + (0 if kart._top == null else kart._top.get_child_count())
	var body := KartBody.new()
	body.boost = 0.5
	body.drift = 1
	for i in 30:
		kart.follow(body, 0.5, 0.0, 0.0, 1.0 / 60.0)
	kart.thump(1.0)
	kart.free()
	return n


func test_the_red_kart_is_untouched() -> void:
	var body := KartBody.new()
	KartParts.fit(body, KartParts.RED)
	check([body.own_pace, body.own_grip, body.own_turn, body.own_push, body.weight, body.boost_long, body.boost_hard].all(func(v: float) -> bool: return v == 1.0), "the red kart's shares aren't all 1")
	check(KartBody.TOP + (KartBody.TOP_BOOST - KartBody.TOP) * body.boost_hard == KartBody.TOP_BOOST, "its boost has changed")


func test_no_kart_is_the_best() -> void:
	var red := _lap(KartParts.RED)
	for kind: String in ["body", "wheels", "exhaust"]:
		for p: Dictionary in KartParts.all_of(kind).slice(1):
			var t := _lap(KartParts.RED.merged({kind: p["id"]}, true))
			check(absf(t - red) < 0.5, "%s laps in %.2f s, the red kart in %.2f" % [p["id"], t, red])


## One lap of The Divide on the rivals' driver.
func _lap(b: Dictionary) -> float:
	var course := KartCourse.read("divide")
	course.cut.open = false
	var body := KartBody.new()
	body.course = course
	KartParts.fit(body, b)
	body.place(course.start)
	var driver := KartDriver.new(body, {"slips": 0.0}, 1)
	var gone := 0.0
	var t := 0.0
	var steer := 0.0
	while gone < course.length and t < 90.0:
		var h := driver.think(1.0 / 60.0, [] as Array[Dictionary], 0.0)
		steer = move_toward(steer, h["steer"], 7.0 / 60.0)
		if h["fart"]:
			body.fart()
		var was := body.s
		body.step(1.0 / 60.0, h["go"], h["brake"], steer, h["drift"])
		gone += wrapf(body.s - was, -course.length * 0.5, course.length * 0.5)
		t += 1.0 / 60.0
	course.cut.main = null
	return t


func test_parts_come_from_people_and_races_and_are_saved() -> void:
	_before()
	check(KartParts.from_talk({"dv_oakes": 1}).is_empty(), "a part for one hello")
	check(KartParts.names(KartParts.from_talk({"dv_oakes": 1, "dv_oakes_1": 1, "dv_plashett_right": 1})) == "Reader Plashett's bathtub and Captain Oakes's ship's bell", "the wrong parts")
	check(KartParts.from_talk({"dv_oakes": 5}).is_empty(), "the bell twice")
	check(KartParts.from_race(false, []).is_empty(), "a part for coming last")
	check(KartParts.from_race(false, ["isolde"]).map(func(p: Dictionary) -> String: return p["id"]) == ["tuba"], "one thing at a time from Isolde")
	check(KartParts.from_race(true, ["isolde", "bartle", "morris"]).size() == 3, "the boat, the hat and the lampshade")
	KartParts.keep({"body": "bathtub", "wheels": "mangle", "exhaust": "tuba", "top": "bell", "colour": "teal"})
	var saved := GameState.to_dict()
	GameState.reset()
	check(KartParts.build() == KartParts.RED, "a new game still has the old kart")
	GameState.from_dict(saved)
	check(KartParts.build() == {"body": "bathtub", "wheels": "plain", "exhaust": "tuba", "top": "bell", "colour": "teal"}, "the save lost the kart, or let him keep rollers he doesn't own: %s" % KartParts.build())
	_after()


func test_rivals_keep_their_sides_colours() -> void:
	_before()
	var race := KartRace.new()
	var isolde := race._parts_of({"kart": {"exhaust": "tuba"}})
	check(isolde["exhaust"] == "tuba" and not isolde.has("colour"), "Isolde's kart: %s" % isolde)
	KartParts.from_race(false, ["isolde"])
	check(race._parts_of({"kart": {"exhaust": "tuba"}})["exhaust"] == "plain", "she still has the tuba he won")
	race.kart.free()
	race.free()
	_after()


func test_the_garage() -> void:
	_before()
	KartParts.from_talk({"dv_plashett_right": 1})
	var garage := KartGarage.new()
	garage.quick = true
	var shut := [0]
	garage.closed.connect(func() -> void: shut[0] += 1)
	add_child(garage)
	check(garage.said == "dv_tad_garage" and get_viewport().disable_3d, "Tad didn't say hello")
	garage.change(1)
	check(garage.build["body"] == "bathtub" and garage.said == "dv_tad_body_bathtub", "the bathtub won't go on")
	garage.change(1)
	check(garage.build["body"] == "red", "he has a boat he hasn't won")
	garage.change(-1)
	garage.pick_row(1)
	garage.change(1)
	check(garage.build["wheels"] == "plain", "he has wheels he hasn't been given")
	garage.leave()
	check(shut[0] == 1 and KartParts.build() == KartParts.RED, "it kept a kart he walked away from")
	garage.finish()
	check(shut[0] == 2 and KartParts.build()["body"] == "bathtub", "it didn't keep the kart")
	garage.try_engine()
	check(garage.said == "dv_tad_engine_not_yet", "the engine went before Tad had done anything to the seat")
	garage.free()
	# Tad's two lessons, each waiting on a finished race for a cousin
	var memory := KartMemory.recall()
	check(KartGarage.lesson_due(memory) == "", "a lesson before any race")
	for lesson: String in ["hop", "seat"]:
		memory.sided += 1
		memory.keep()
		check(KartGarage.lesson_due(memory) == lesson, "the %s wasn't due" % lesson)
		garage = KartGarage.new()
		garage.quick = true
		add_child(garage)
		check(garage.said == ("dv_tad_hop" if lesson == "hop" else "dv_tad_seat_hold"), "Tad didn't teach the %s, he said %s" % [lesson, garage.said])
		check(KartGarage.lesson_due(memory) == "", "the next lesson came with no race in between")
		if lesson == "hop":
			garage.free()
	garage.try_engine()
	check(garage.said == "dv_tad_seat_again", "the ventilation came up again")
	garage.free()
	check(not get_viewport().disable_3d, "the town is still dark")
	_after()


func test_his_bed_rests_till_night_and_till_morning() -> void:
	_before()
	var garage := KartGarage.new()
	garage.quick = true
	add_child(garage)
	check(not garage.has_bed(), "a bed before he was given one")
	garage.free()
	GameState.set_flag(KartGarage.BED)
	garage = KartGarage.new()
	garage.quick = true
	var rests := [0]
	garage.rest.connect(func() -> void: rests[0] += 1)
	add_child(garage)
	check(garage.has_bed(), "no bed to rest in")
	garage.rest_in_bed()
	garage.pick_row(-1)
	check(garage.on_bed(), "the bed isn't the last row")
	garage.change(1)
	garage.pick_row(1)
	check(garage.row == 0, "the rows don't come round past the bed")
	check(rests[0] == 1, "he didn't rest")
	garage.free()
	GameState.set_flag(TidesendDays.LATE)
	check(TadDay.hour_now() == "night", "he rested till night and it is %s" % TadDay.hour_now())
	TidesendDays.sleep()
	check(TadDay.hour_now() == "morning", "a night's end left it %s" % TadDay.hour_now())
	for to_morning: bool in [false, true]:
		var room := TadSecondNight.new()
		add_child(room)
		room.lie_down(to_morning)
		check(room.pip.position == TadHome.FLOOR_SPOT, "he hasn't tried the bed, and he is on it")
		await room.stay()
		room.free()
	_after()
