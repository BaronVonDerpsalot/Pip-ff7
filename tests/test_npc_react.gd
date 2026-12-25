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
