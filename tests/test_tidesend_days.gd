extends SmokeTest
## Tidesend's days (lines/days.txt, TidesendDays): any order of districts gives each evening once, and the bed comes before anything else.


func _home(talks: Array = ["dv_tad_bed"]) -> void:
	GameState.reset()
	var heard := {}
	for t: String in talks:
		heard[t] = 1
	GameState.towns["divide"] = {"done": true, "heard": heard}


func _hear(id: String) -> void:
	GameState.towns["divide"]["heard"][id] = 1


func _heard(id: String) -> bool:
	return (GameState.towns["divide"]["heard"] as Dictionary).has(id)


## Everything in the file is somewhere: its districts, its talks, and the checks it reads.
func test_the_file_names_real_things() -> void:
	check(TidesendDays.days().size() >= 2 and TidesendDays.nights().size() >= 2, "lines/days.txt is empty")
	var places: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json")) as Dictionary)["districts"]
	for d in TidesendDays.days():
		check(places.has(d["id"]), "no district is called %s" % d["id"])
		check(d["over"] != "", "nothing ends the day at %s" % d["id"])
		check(not DialogueBox.load_conversation(d["door"], TadDay.LINES).is_empty(), "%s: nothing is said at the door (%s)" % [d["id"], d["door"]])
	for n in TidesendDays.nights():
		for key: String in ["supper", "late"]:
			check(n[key] == "" or not DialogueBox.load_conversation(n[key], TadDay.LINES).is_empty(), "the %s night has no talk called %s" % [n["id"], n[key]])
		check(n["late"] != "", "the %s night never ends" % n["id"])


func test_no_evening_before_he_has_a_bed() -> void:
	GameState.reset()
	GameState.towns["strand"] = {"done": true}
	check(TidesendDays.due().is_empty(), "it is evening, and he has nowhere to go")
	TidesendDays.sleep()
	GameState.towns["divide"] = {"done": true, "heard": {"dv_tad_bed": 1}}
	check(TidesendDays.due().is_empty(), "his first morning goes straight into another evening")
	_home()
	GameState.towns["strand"] = {"done": true}
	check(TidesendDays.due().size() == 1 and TadDay.hour_now() == "dusk", "the barge is afloat and it isn't evening")


func test_any_order_has_the_bed_first() -> void:
	var over := {"strand": {"done": true}, "quay": {"done": true, "paid": true}}
	for order: Array in [["strand", "quay"], ["quay", "strand"]]:
		_home()
		var had := []
		for id: String in order:
			GameState.towns[id] = over[id]
			check(TidesendDays.due().size() == 1, "%s: no evening after %s" % [order, id])
			var night := TidesendDays.tonight(_heard)
			had.append(night["id"])
			_hear(night["late"])
			TidesendDays.sleep()
			check(TidesendDays.due().is_empty() and TadDay.hour_now() in TidesendDays.STAGES, "%s: it is still evening in the morning" % [order])
			GameState.from_dict(GameState.to_dict())
			check(TidesendDays.due().is_empty(), "%s: loaded again, it is evening again" % [order])
		check(had == ["bed", "race"], "%s gave the evenings %s" % [order, had])


func test_two_in_a_day_are_one_evening() -> void:
	_home()
	GameState.towns["strand"] = {"done": true}
	GameState.towns["quay"] = {"done": true, "paid": true}
	check(TidesendDays.due().size() == 2, "one of them doesn't count")
	TidesendDays.sleep()
	check(TidesendDays.due().is_empty(), "he has to go to bed twice")


## A game kept from when the second night was only the Strand's.
func test_an_old_save_has_slept_on_the_strand() -> void:
	_home(["dv_tad_bed", "dv_tad_night_2"])
	GameState.towns["strand"] = {"done": true}
	check(TidesendDays.due().is_empty(), "he is sent home again for the Strand")
	GameState.towns["quay"] = {"done": true, "paid": true}
	var due := TidesendDays.due()
	check(due.size() == 1 and due[0]["id"] == "quay", "and not for the Quay")


func test_supper_is_about_a_race_only_if_he_has_raced() -> void:
	_home(["dv_tad_bed", "dv_tad_night_2"])
	var night := TidesendDays.tonight(_heard)
	check(TidesendDays.supper(night) == "", "he is asked about a race he wasn't in")
	GameState.towns["kart"] = {"races": 1}
	check(TidesendDays.supper(night) == "dv_tad_race_supper", "nobody asks about his race")
	_hear(night["late"])
	check(TidesendDays.tonight(_heard)["id"] == "quiet", "there is nothing for him to come home to once the evenings run out")


func test_where_next() -> void:
	GameState.reset()
	check(TidesendDays.next_place() == "", "he is sent on before he has met anybody")
	_home()
	check(TidesendDays.next_place("divide") == "Spawnbury's Strand", "it doesn't say where to go next")
	check(TidesendDays.next_place("strand") == "", "it sends him where he is")
	GameState.towns["strand"] = {"done": true}
	check(TidesendDays.next_place("divide") == "", "it sends him on when it is time to go home")
	TidesendDays.sleep()
	check(TidesendDays.next_place("divide") == "Bell Tower Quay", "it doesn't say the Quay is next")
	GameState.reset()


## With nothing under way, the strip and the trail go to the first district whose day isn't over, and never to the one he is in.
func test_the_next_place() -> void:
	GameState.reset()
	check(TidesendDays.next_id("divide") == "", "sent on before he has a bed")
	_home()
	check(TidesendDays.next_id("divide") == "strand" and TidesendDays.next_id("wild") == "strand", "not sent to the Strand")
	check(TidesendDays.next_id("strand") == "", "sent to where he is")
	GameState.towns["strand"] = {"done": true}
	check(TidesendDays.next_id("divide") == "", "sent on in the evening, when he should go home")
	TidesendDays.sleep()
	check(TidesendDays.next_id("divide") == "quay" and TidesendDays.next_place("divide") == TownWaypoint.district_name("quay"), "not sent to the Quay")


## The big map's list: plain houses have no name, and there are a thousand of them.
func test_the_maps_list_has_no_blanks() -> void:
	var all := TownWaypoint.places("divide")
	check(all.size() > 20 and all.all(func(p: Dictionary) -> bool: return String(p["name"]).strip_edges() != ""), "the list of %d has a row with no name" % all.size())


func test_the_map_keeps_the_cove_to_itself() -> void:
	GameState.reset()
	var named := func() -> bool: return TownWaypoint.places("strand").any(func(p: Dictionary) -> bool: return p["name"] == "The hidden cove")
	check(not named.call(), "the map gives the hidden cove away")
	GameState.set_flag("found_strand_cove")
	check(named.call(), "he has been to the cove and the map still won't say")


## Everybody along the roads has all their talks, and after the first one the rest go round.
func test_the_people_on_the_roads() -> void:
	GameState.reset()
	for w in RoadPeople.WHO:
		for i in int(w["talks"]):
			check(not DialogueBox.load_conversation("wild_%s_%d" % [w["id"], i + 1], RoadPeople.LINES).is_empty(), "%s has no talk %d" % [w["id"], i + 1])
	var had: Array[String] = []
	for i in 5:
		had.append(RoadPeople.next_talk("middle", 3).right(1))
	check("".join(had) == "12323", "the badger's talks went %s" % "".join(had))


func test_the_day_moves_on_with_its_main_quest() -> void:
	GameState.reset()
	check(TadDay.hour_now() == "morning", "Day 1 doesn't start in the morning")
	GameState.towns["divide"] = {"has_drain": true, "has_flood": true}
	check(TadDay.hour_now() == "day", "two of five and it is %s" % TadDay.hour_now())
	GameState.towns["divide"] = {"has_drain": true, "has_flood": true, "has_hold": true, "drained": true}
	check(TadDay.hour_now() == "golden", "four of five and it is %s" % TadDay.hour_now())
	_home()
	check(TadDay.hour_now() == "morning", "a new day starts at %s" % TadDay.hour_now())
	GameState.towns["quay"] = {"rung": 1}
	check(TadDay.hour_now() == "day", "the bell has rung and it is %s" % TadDay.hour_now())
	GameState.towns["quay"] = {"rung": 1, "all_freed": true}
	check(TadDay.hour_now() == "golden", "the houses are free and it is %s" % TadDay.hour_now())
	for d in TidesendDays.days():
		check(d["steps"] != "", "%s: no steps, so its day never moves on" % d["id"])
	for hour: String in ["morning", "day", "golden", "dusk", "night"]:
		check(TownDusk.LOOKS.has(hour) and (load("res://scripts/towns/looks_district.gd").get("GLOOM") as Dictionary).has(hour), "no light for %s" % hour)
	GameState.reset()
