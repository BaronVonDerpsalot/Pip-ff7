extends Node
## A test player that misbehaves. It goes round Tidesend's districts in any order, tries whatever is there whether or not it is time, leaves half way
## through, and every time it leaves, the run is saved as text, the district thrown away and what it goes back to built from the save. Then it plays
## on until every day is over, and says so if it can't.
##   python3 tools/run_tests.py --probes wander-1 wander-2 wander-day     three players side by side, about two minutes
##   godot --headless --path . res://tools/wanderer/wanderer.tscn -- --seed=3 [--hops=6] [--log]      one of them; --seed=day is a new one every day
## What it can do in a district is the quest's own `acts()` and `act()` (TownQuest). docs/recipes/tidesend-days.md.
##
## It looks for: something he did that the save doesn't have, a strip with nothing to do on it while the main quest isn't over, the same talk paying
## twice, an evening that comes twice or in the wrong order, two of a thing he can only have one of, and a story that can't be finished.

const ROUNDS := 8                        ## round every district this often and still not over: it is stuck
const MAPS := "res://data/town_maps/joins.json"

var luck := RandomNumberGenerator.new()
var town: Node3D
var quest: TownQuest
var folk: TownFolk
var here := ""
var fails: Array[String] = []
var luck_was := 1
var story := PackedStringArray()         ## what it did, for whoever has to do it again
var _paid := {}                          ## talk -> how much it gave
var _nights: Array[String] = []
var _finished := {}                      ## quests that were done once


func _ready() -> void:
	_play.call_deferred()


func _arg(key: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return other


func _fail(what: String) -> void:
	if not fails.has(what):
		fails.append(what)
		print("FAIL  %s  (seed %d, after: %s)" % [what, luck_was, " ".join(story.slice(-14))])


func _play() -> void:
	luck_was = int(Time.get_date_string_from_system().replace("-", "")) if _arg("seed", "1") == "day" else int(_arg("seed", "1"))
	luck.seed = luck_was
	seed(luck_was)
	GameState.reset()
	GameState.set_flag("firefly_joined", true)
	var places: Array[String] = ["divide"]
	for d in TidesendDays.days():
		places.append(d["id"])
	await _go(places[0])
	for hop in int(_arg("hops", "5")):
		for i in luck.randi_range(2, 9):
			await _try(_any(quest.acts()))
		await _go(_any(places))
	var rounds := 0
	while not _over() and rounds < ROUNDS:
		rounds += 1
		var order := places.duplicate()
		_mix(order)
		for id: String in order:
			await _go(id)
			if here != id:
				continue
			var knew := ""
			for sweep in 5:   # everything there, until it makes no odds
				if var_to_str(_what_it_knows()) == knew:
					break
				knew = var_to_str(_what_it_knows())
				var acts := quest.acts()
				_mix(acts)
				for a in acts:
					await _try(a)
	_look_back(rounds)
	if fails.is_empty():
		print("PASS  wanderer %d finished the story after %d things in %d rounds, nights %s" % [luck_was, story.size(), rounds, _nights])
	print("PROBE RESULT ", "PASS" if fails.is_empty() else "FAIL")
	get_tree().quit(1 if not fails.is_empty() else 0)


func _any(of: Array) -> Variant:
	return of[luck.randi() % of.size()]


func _mix(of: Array) -> void:
	for i in range(of.size() - 1, 0, -1):
		var j := luck.randi() % (i + 1)
		var was: Variant = of[i]
		of[i] = of[j]
		of[j] = was


## Every district's day is over, and slept on.
func _over() -> bool:
	return (GameState.towns.get("divide", {}) as Dictionary).get("heard", {}).has("dv_tad_bed") and TidesendDays.due().is_empty() \
			and TidesendDays.days().all(func(d: Dictionary) -> bool: return QuestLog.passes(d["over"]))


# --- Going somewhere ----------------------------------------------------------------------------------------------------------------------

## Saved, thrown away, loaded, and into `id`, if he is let go.
func _go(id: String) -> void:
	var was := {}
	if town != null:
		if String(town.call("kept_in")) != "":
			id = here
		was = _what_it_knows()
		if town.has_method("fall_asleep") and id != here:
			town.call("fall_asleep")
		town.free()
		town = null
	var kept := var_to_str(GameState.to_dict())
	GameState.reset()
	GameState.from_dict(str_to_var(kept))
	story.append("| %s:" % id)
	var from_ms := Time.get_ticks_msec()
	var from := here
	here = id
	town = (load((JSON.parse_string(FileAccess.get_file_as_string(MAPS)) as Dictionary)["districts"][id]["scene"]) as PackedScene).instantiate()
	town.set("alone", false)
	get_tree().root.add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	quest = town.get("quest")
	folk = town.get("folk")
	folk.quick = true
	folk.remembers = true
	await _settle()
	if _has_verbose():
		print("-- %s, built in %d ms" % [id, Time.get_ticks_msec() - from_ms])
	if from == id and not was.is_empty():
		_same(was, _what_it_knows())
	elif not was.is_empty():
		_kept(from, was)
	_check()


func _what_it_knows() -> Dictionary:
	var out := {"heard": folk.heard.keys()}
	var listed: Array = quest.get_script().get_script_constant_map()["KEPT"]
	for k: String in listed:
		out[k] = quest.get(k)
	# by custom what a quest remembers has no underscore, and one left out of KEPT works until the first save
	for v: Dictionary in quest.get_script().get_script_property_list():
		if v["type"] in [TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_ARRAY, TYPE_DICTIONARY] and not String(v["name"]).begins_with("_") and not listed.has(v["name"]) and v["name"] != "busy":
			_fail("%s: the quest's %s isn't in KEPT, so no save will have it" % [here, v["name"]])
	return out.duplicate(true)


## The save had what the district knew when he left it.
func _kept(id: String, was: Dictionary) -> void:
	var has: Dictionary = (GameState.towns.get(id, {}) as Dictionary).duplicate()
	has["heard"] = (has.get("heard", {}) as Dictionary).keys()
	_same(was, has, id)


func _same(was: Dictionary, now: Dictionary, id := here) -> void:
	for k: String in was:
		if k == "heard":
			var lost: Array = (was[k] as Array).filter(func(t: String) -> bool: return not (now[k] as Array).has(t))
			if not lost.is_empty():
				_fail("%s: the save forgot these talks: %s" % [id, lost])
		elif var_to_str(was[k]) != var_to_str(type_convert(now.get(k), typeof(was[k]))):
			_fail("%s: %s was %s, and the save has %s" % [id, k, was[k], now.get(k)])


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame
	for i in 2:
		await get_tree().physics_frame


# --- Doing something ----------------------------------------------------------------------------------------------------------------------

func _try(what: String) -> void:
	story.append(what)
	var said := folk.said.size()
	var had := GameState.pebbles
	var late := TadDay.hour_now() == "dusk"
	quest.act(what)   # not awaited: one that never ends has to be caught
	await _settle()
	var waited := 0
	while folk.talking and waited < 600:
		waited += 1
		await get_tree().process_frame
	if folk.talking:
		_fail("%s: '%s' never ends (%s)" % [here, what, folk.said.slice(-2)])
		folk.talking = false
	var talks := folk.said.slice(said)
	if GameState.pebbles > had and not talks.is_empty():
		var who := "%s/%s" % [here, talks[-1]]
		if _paid.has(who):
			_fail("%s pays twice" % who)
		_paid[who] = GameState.pebbles - had
	for n in TidesendDays.nights():
		if talks.has(n["late"]):
			if _nights.has(n["id"]):
				_fail("the %s night comes twice" % n["id"])
			if not late:
				_fail("the %s night comes by day" % n["id"])
			_nights.append(n["id"])
	if _has_verbose():
		print("  %s %-10s %s | %s" % [here, what, talks, quest.next_step()])
	_check()


func _has_verbose() -> bool:
	return OS.get_cmdline_user_args().has("--log")


# --- Is it all still true? ----------------------------------------------------------------------------------------------------------------

func _check() -> void:
	if not quest.done and quest.next_step() == "":
		_fail("%s: the main quest isn't over, and the strip says nothing" % here)
	if quest.done and quest.goes_on() and quest.next_step() == "":
		_fail("%s: there is more to do, and the strip says nothing" % here)
	if here != "divide" and TadDay.later_evening() and TadDay.homeward().is_empty():
		_fail("%s: it is evening, and the trail doesn't go home" % here)
	for id: String in _finished:
		if not QuestLog.is_done(id):
			_fail("the quest %s was done, and now it isn't" % id)
	for q in QuestLog.quests():
		if q["town"] != "" and QuestLog.is_done(q["id"]):
			_finished[q["id"]] = true
	for item: String in GameState.inventory:
		if GameState.item_count(item) > 1 and not _by_the_handful(item):
			_fail("%s: he has %d of %s" % [here, GameState.item_count(item), item])


## Things he may well have several of: whatever can be used up.
func _by_the_handful(item: String) -> bool:
	return Inventory.item(item, "use", "") != "" or (Inventory.data().get_value("start", "items", {}) as Dictionary).has(item)


func _look_back(rounds: int) -> void:
	if not _over():
		_fail("still not over after %d rounds: %s is at '%s', due %s" % [rounds, here, quest.next_step(), TidesendDays.due().map(func(d: Dictionary) -> String: return d["id"])])
	var order: Array = TidesendDays.nights().map(func(n: Dictionary) -> String: return n["id"])
	if _nights != order.slice(0, _nights.size()):
		_fail("the evenings came as %s, not %s" % [_nights, order])
	for d in TidesendDays.days():
		var id := ""
		for q in QuestLog.quests():
			if q["town"] == d["id"] and q["kind"] == "main":
				id = q["id"]
		if _over() and id != "" and not QuestLog.is_done(id):
			_fail("the day at %s is over, and its quest %s isn't done in the log" % [d["id"], id])
