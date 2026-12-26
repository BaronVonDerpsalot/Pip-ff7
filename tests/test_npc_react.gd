extends SmokeTest
## People reacting to Pip: hellos in three levels (THE-251), being sick at a fart, and what they say in a line (THE-250).


class Place extends Node3D:
	var _pip := Node3D.new()
	var _active_npcs: Array = []
	var visitor_groups: VisitorGroups

	func _init() -> void:
		add_child(_pip)
		_pip.position = Vector3(0, 0, 2)

	func villager(path: String, at: Vector3) -> Dictionary:
		var body := (load(path) as PackedScene).instantiate() as Node3D
		add_child(body)
		body.position = at
		var anim := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim != null:
			SharedClips.dress(body, anim)
		var n := {"pos": at, "node": body, "who": "villager"}
		_active_npcs.append(n)
		return n


const FROG := "res://assets/creatures/frog/frog_live.glb"
const GOOSE := "res://assets/creatures/goose/goose_live.glb"

var _place: Place
var _react: NpcReact


func _start() -> void:
	Engine.time_scale = 8.0
	_place = Place.new()
	add_child(_place)
	_react = NpcReact.new()
	_place.add_child(_react)
	_react.setup(_place)


func _stop() -> void:
	Engine.time_scale = 1.0
	_place.queue_free()
	await frames(2)


func _settle(n: Dictionary) -> void:
	for i in 4000:
		if not n.has("reacting"):
			return
		await frames(1)
	fail("still reacting after a long wait")


## A seed whose first roll after the startle is (or isn't) an answer.
func _seed_for(answers: bool) -> void:
	for s in 200:
		_react.rng.seed = s
		if (_react.rng.randf() < NpcReact.ANSWER_CHANCE) == answers:
			_react.rng.seed = s
			return


func test_ignored_hellos_climb_and_the_third_always_lands() -> void:
	_start()
	var n := _place.villager(FROG, Vector3.ZERO)
	for level in [1, 2]:
		_seed_for(false)
		check(_react.hello_near(Vector2(0, 2)), "nobody to say hello to")
		check(not _react.hello_near(Vector2(0, 2)), "a second hello started on top of the first")
		await _settle(n)
		check(int(n["hello"]) == level + 1, "an ignored level %d hello didn't climb" % level)
	for shock in 6:   # falls and the other surprises
		n["hello"] = 3
		_react.rng.seed = shock
		_react.hello(n)
		await _settle(n)
		check(int(n["hello"]) == 1, "level 3 didn't end in a hello")
	var anim := (n["node"] as Node3D).find_child("AnimationPlayer", true, false) as AnimationPlayer
	check(not anim.has_meta("acting") and anim.is_playing(), "they never went back to standing")
	await _stop()


func test_an_answer_brings_him_back_to_chirpy() -> void:
	_start()
	var n := _place.villager(FROG, Vector3.ZERO)
	n["hello"] = 2
	_seed_for(true)
	_react.hello(n)
	await _settle(n)
	check(int(n["hello"]) == 1, "answered at level 2, but not back to level 1")
	await _stop()


func test_a_fart_makes_the_near_ones_sick_and_no_others() -> void:
	_start()
	var near := _place.villager(FROG, Vector3.ZERO)
	var goose := _place.villager(GOOSE, Vector3(1.5, 0, 0))
	var far := _place.villager(FROG, Vector3(0, 0, -20))
	var y: float = (near["node"] as Node3D).position.y
	_react.folk.force = "sick"
	_react.fart(Vector2(0, 2))
	check(near.has("reacting") and goose.has("reacting") and not far.has("reacting"), "the wrong people caught it")
	await _settle(near)
	await _settle(goose)
	check(_react.sick == 2, "%d were sick, not 2" % _react.sick)
	check(is_equal_approx((near["node"] as Node3D).position.y, y), "left off the ground")
	check(absf((goose["node"] as Node3D).rotation.x) < 0.01, "the goose never stood up again")
	for i in 3000:
		if not (near["node"] as Node3D).has_meta(&"sick"):
			break
		await frames(1)
	check(not (near["node"] as Node3D).has_meta(&"sick"), "still green")
	await _stop()


func test_putting_the_square_away_mid_hello_is_safe() -> void:
	_start()
	var n := _place.villager(FROG, Vector3.ZERO)
	n["hello"] = 3
	_react.hello(n)
	_react.fart(Vector2(0, 2))
	await frames(12)
	(n["node"] as Node3D).free()
	await _settle(n)
	await _stop()


func _until(what: Callable) -> bool:
	for i in 3000:
		if what.call():
			return true
		await frames(1)
	return false


## Knocks them down, and waits till they're lying there.
func _floor(n: Dictionary) -> void:
	var turn := _react._begin(n, "hello")
	_react.folk.fall(n, n["node"], turn)
	check(await _until(func() -> bool: return n.has("floor") and (n["floor"] as Dictionary).has("y")), "never landed")


func test_farting_on_somebody_down_keeps_them_there_and_then_they_get_up() -> void:
	_start()
	for path: String in [FROG, GOOSE]:
		var n := _place.villager(path, Vector3.ZERO)
		var y: float = (n["node"] as Node3D).position.y
		await _floor(n)
		_react.fart(Vector2(0, 2))
		check(await _until(func() -> bool: return n.has("floor") and int(n["floor"]["hits"]) == 1), "lying down, and never noticed the fart")
		check(FartFolk.lines("lying_1").has(_react._labels.filter(func(l: Label3D) -> bool: return l.visible)[-1].text), "said nothing about it")
		await _settle(n)
		check(not FartFolk.is_down(n) and _react.folk.grudge(n) != "", "up again with no hard feelings")
		check(is_equal_approx((n["node"] as Node3D).position.y, y) and absf((n["node"] as Node3D).rotation.x) < 0.01, "not back on their feet")
		_place._active_npcs.clear()
		(n["node"] as Node3D).queue_free()
	await _stop()


func test_three_farts_while_falling_or_down_and_they_never_get_up() -> void:
	_start()
	GameState.clear_flag(FartFolk.NEVER)
	var n := _place.villager(FROG, Vector3.ZERO)
	n["sq"] = "C"
	n["slot"] = 4
	_react.folk.fall(n, n["node"], _react._begin(n, "hello"))
	for i in 3:   # the first of them before he has even landed
		_react.fart(Vector2(0, 2))
		await get_tree().create_timer(1.5).timeout
	check(await _until(func() -> bool: return n.has("stays")), "got up again")
	check(FartFolk.stays_down(n) and FartFolk.never_list().size() == 1, "not remembered")
	await get_tree().create_timer(30.0).timeout
	check(n.has("stays") and n.has("reacting"), "thought better of it")
	check(_react.hello_near(Vector2(0, 2)), "can't be talked to down there")
	_react.fart(Vector2(0, 2))
	await get_tree().create_timer(2.0).timeout
	check(n.has("stays"), "one more fart got them up")
	# their square is put away and built again
	(n["node"] as Node3D).free()
	_place._active_npcs.clear()
	var again := _place.villager(FROG, Vector3.ZERO)
	again["sq"] = "C"
	again["slot"] = 4
	again["pos"] = Vector3(0, 0, -40)   # out of his sight
	check(await _until(func() -> bool: return again.has("stays") and (again["stays"] as Dictionary).has("sign")), "on their feet when he came back, or no sign")
	check(NpcReact._anim(again["node"]).assigned_animation.begins_with("kit/"), "standing about with a sign")
	# and there are only so many who can
	var list := PackedStringArray()
	for i in FartFolk.NEVER_MOST:
		list.append("X#%d" % i)
	list[0] = "C#4"
	GameState.set_flag(FartFolk.NEVER, "|".join(list))
	var extra := _place.villager(FROG, Vector3(1, 0, 0))
	extra["sq"] = "C"
	extra["slot"] = 5
	_react._begin(extra, "hello")
	_react.folk._stay(extra, extra["node"], 0.0)
	await _settle(again)
	check(not FartFolk.is_down(again) and not FartFolk.stays_down(again) and FartFolk.never_list().size() == FartFolk.NEVER_MOST, "thirteen of them down")
	GameState.clear_flag(FartFolk.NEVER)
	await _stop()


func test_a_keeper_says_never_and_then_has_to() -> void:
	_start()
	var n := _place.villager(FROG, Vector3.ZERO)
	n["sq"] = "C"
	n["stall"] = 1
	await _floor(n)
	for i in 3:
		_react.fart(Vector2(0, 2))
		await get_tree().create_timer(1.5).timeout
	check(n.has("floor") and bool(n["floor"]["never"]), "never said never")
	await _settle(n)
	check(not FartFolk.is_down(n), "still down, and nobody minding the stall")
	await _stop()


func test_every_way_of_taking_a_fart_ends_on_their_feet() -> void:
	_start()
	for path: String in [FROG, GOOSE]:
		var n := _place.villager(path, Vector3.ZERO)
		var other := _place.villager(FROG, Vector3(1.2, 0, 0))
		var body := n["node"] as Node3D
		var was := body.transform
		for how: String in ["judge", "back", "breath", "keel", "fury", "blame", "sick"]:
			_react.folk.force = how
			_react.fart(Vector2(0, 2))
			await _settle(n)
			await _settle(other)
			check(body.position.is_equal_approx(was.origin) and absf(body.rotation.x) < 0.01 and body.scale.is_equal_approx(was.basis.get_scale()),
					"%s left them crooked: %s %s %s" % [how, body.position, body.rotation, body.scale])
			var anim := NpcReact._anim(body)
			check(anim == null or not anim.has_meta("acting"), "%s never let go of them" % how)
		_react.folk.force = "sick"   # and a second dose, and a Mega, put them on the floor
		_react.fart(Vector2(0, 2))
		await get_tree().create_timer(1.0).timeout
		_react.fart(Vector2(0, 2))
		check(await _until(func() -> bool: return n.has("floor")), "a second dose, and still standing")
		await _settle(n)
		await _settle(other)
		_react.fart(Vector2(0, 2), [], 2.2)
		check(await _until(func() -> bool: return n.has("floor") and other.has("floor")), "a Mega, and somebody is still standing")
		await _settle(n)
		await _settle(other)
		_place._active_npcs.clear()
		(n["node"] as Node3D).queue_free()
		(other["node"] as Node3D).queue_free()
	await _stop()


func test_there_are_words_for_everything() -> void:
	for when: String in ["down", "lying_1", "lying_2", "never", "sulk_over", "up_after", "hello_floor", "never_idle", "never_hello", "never_farted", "sign",
			"dread", "dread_floor", "dread_long", "second", "keel", "blown", "judge_sniff", "judge", "judge_big", "back_warn", "back", "back_goose",
			"breath", "breath_still", "breath_out", "fury", "sick", "after", "blame", "blame_deny", "blame_end", "shop", "grudge", "grudge_3"]:
		check(not FartFolk.lines(when).is_empty(), "nothing to say for %s" % when)


func test_after_being_sick_they_say_what_they_made_of_it() -> void:
	_start()
	var people := FileAccess.get_file_as_string("res://lines/story_3d.txt")
	for l in FileAccess.get_file_as_string(FartFolk.FILE).split("\n"):
		if l.begins_with("== after_") and not l.trim_prefix("== after_") in ["frog", "squirrel", "child", "goose"]:
			check(people.contains("== npc %s\n" % l.trim_prefix("== after_")), "%s: no such person" % l)
	var n := _place.villager(FROG, Vector3.ZERO)
	n["folk"] = "child"
	check(_react.folk.after_words(n, n["node"]) == "after_child", "a child sounds like a grown-up")
	var goose := _place.villager(GOOSE, Vector3(0, 0, -30))
	check(_react.folk.after_words(goose, goose["node"]) == "after_goose", "a goose doesn't sound like one")
	n["story"] = "dorrit_sump"
	var own: String = FartFolk.lines("after_dorrit_sump")[0]
	FartFolk._said.erase(own)
	check(_react.folk._way(n, n["node"], 1.0) == "sick", "the first one isn't sure to get her own line")
	_react.fart(Vector2(0, 2))
	check(await _until(func() -> bool: return _react._labels.any(func(l: Label3D) -> bool: return l.visible and l.text == own)), "never said it")
	check(n.has("reacting"), "off again before she had finished")
	await _settle(n)
	await _stop()


func test_every_level_has_a_recording() -> void:
	for when: String in ["hello1", "hello2", "hello3", "fart", "fart_big", "fart_near"]:
		check(PipVoice.has(when), "nothing recorded for %s" % when)


const WHENS: Array[String] = ["hello1", "hello2", "hello3", "again", "answered", "frog", "squirrel", "goose", "shop", "group", "fart", "fart_big",
	"fart_near"]


func test_the_lines_to_record_are_in_order() -> void:
	var people := FileAccess.get_file_as_string("res://lines/story_3d.txt")
	var ids := {}
	for l: Dictionary in PipVoice.read_lines():
		var id := String(l["id"])
		check(not ids.has(id), "%s is there twice" % id)
		ids[id] = true
		check(RegEx.create_from_string("^[a-z0-9_]*[a-z]$").search(id) != null or id.begins_with("hello_l"), "%s: an id ends in a letter" % id)
		check(not (l["when"] as Array).is_empty(), "%s is never said" % id)
		for w: String in l["when"]:
			check(people.contains("== npc %s\n" % w.trim_prefix("id:")) if w.begins_with("id:") else WHENS.has(w), "%s: no such when, %s" % [id, w])


func test_a_new_recording_is_picked_and_its_words_shown() -> void:
	_start()
	var n := _place.villager(FROG, Vector3.ZERO)
	n["story"] = "mistle"
	var take: String = (PipVoice._files()["hello_hi"] as Array)[0]
	var was := PipVoice._lines
	PipVoice._lines = PipVoice.recorded(PipVoice.read_lines(), {"hello_l1": [take], "kind_frog_ribbit": [take], "name_mistle": [take]})
	check(_react.suits(n, n["node"]) == ["frog"], "knew a name before meeting them, or not a frog: %s" % [_react.suits(n, n["node"])])
	GameState.set_npc_flag("mistle", "met", true)
	var heard := {}
	for i in 60:
		_react._say_hello(n, 1)
		heard[_react._pip_label.text] = true
	check(heard.size() == 3 and heard.has("Hello, Mistle!"), "heard only %s" % [heard.keys()])
	check(not PipVoice.has("fart") and PipVoice.say_for(self, "fart").is_empty(), "said a line nobody has recorded")
	GameState.set_npc_flag("mistle", "met", false)
	PipVoice._lines = was
	check(PipVoice.shown("(whispered) Hello!") == "Hello!", "the stage direction shows")
	await _stop()


func test_a_line_never_repeats_itself() -> void:
	var r := NpcRoutines.new()
	var d := NpcRoutines.parse(FileAccess.get_file_as_string(NpcRoutines.FILE))
	check((d["errors"] as Array).is_empty(), "routines.txt: %s" % str(d["errors"]))
	r.stall_talk = d["stall_talk"]
	r.host = Node3D.new()
	add_child(r.host)
	r._pip_seen = Vector2.ZERO
	for kind: String in ["berries", "carver", "cloth", "pots", "rope"]:
		var q := {"kind": kind, "line": [], "recent": [], "hush": 0.0}
		for i in NpcRoutines.QUEUE_MAX:
			q["line"].append({"q": q, "said": [], "pos": Vector2.ZERO, "node": r.host, "bubble": -1})
		for round_ in 200:
			for what: String in ["way", "wait", "buy", "got"]:
				check(not (r.stall_talk[kind].get(what, []) as Array).is_empty(), "%s has nothing to say for %s" % [kind, what])
				var said := {}
				for s: Dictionary in q["line"]:
					r._clock += 10.0
					r._stall_say(s, what)
				for s: Dictionary in q["line"]:
					for text: String in s["said"]:
						check(not said.has(text), "two people at the %s stall said '%s'" % [kind, text])
						said[text] = true
			for s: Dictionary in q["line"]:
				r._release_bubble(s)
			var gone: Dictionary = q["line"].pop_front()   # the front one leaves and somebody new joins
			gone["said"] = []
			q["line"].append(gone)
	r.host.queue_free()
	await frames(2)
