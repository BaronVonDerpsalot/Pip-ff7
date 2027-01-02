extends Node
## The world's rules that only show with a district standing there: nobody is under water at any tide, and while somebody is talking nothing else
## starts: no second scene, no fart. Every district on the one map, one after another.
##   python3 tools/run_tests.py --probes world-rules      docs/recipes/world-rules.md
## `-- --only=quay` for one of them; `-- --spoil` sinks somebody and starts a talk over a talk, and must FAIL.

const MAPS := "res://data/town_maps/joins.json"
const WET := 0.55      ## this much of somebody's height may be in the water: they wade

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(right: bool, what: String) -> void:
	print("PASS  " if right else "FAIL  ", what)
	_fails += int(not right)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var places: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(MAPS)) as Dictionary)["districts"]
	for id: String in places:
		if args.has("--only=" + id) or not Array(args).any(func(a: String) -> bool: return a.begins_with("--only=")):
			await _town(id, places[id]["scene"], args.has("--spoil"))
	print("PROBE RESULT ", "PASS" if _fails == 0 else "FAIL")
	get_tree().quit(0 if _fails == 0 else 1)


func _town(id: String, scene: String, spoil: bool) -> void:
	GameState.reset()
	GameState.set_flag("firefly_joined", true)
	var town: Node3D = (load(scene) as PackedScene).instantiate()
	town.set("alone", false)
	get_tree().root.add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	var folk: TownFolk = town.get("folk")
	var quest: TownQuest = town.get("quest")
	if folk == null or quest == null:
		town.free()
		return
	await _frames(20)
	_nothing_starts(id, town, folk, quest, spoil)
	await _frames(5)
	for tide: String in ["low", "mid", "high"]:
		town.call("set_tide", tide, true)
		await _frames(30)
		var level: float = town.get("ground").level
		var wet: Array[String] = []
		var seen := 0
		for n in folk.folk:
			var body: Node3D = n["body"]
			if body == null or n.has("gone"):   # one far off is hidden only to save drawing him
				continue
			seen += 1
			if spoil and seen == 1:
				body.global_position.y = level - 3.0
			if body.global_position.y + NpcReact._tall(body) * WET < level:
				wet.append("%s at %s, %.1f m down" % [n.get("story", "a stranger"), body.global_position.round(), level - body.global_position.y])
		_ok(wet.is_empty() and seen * 2 >= folk.folk.size(), "%s, %s tide: %s" % [id, tide, "nobody of %d is under water" % seen if wet.is_empty() else ", ".join(wet)])
	town.free()
	await _frames(3)


## As if somebody were in the middle of telling him something, he is put at every pin on the map.
func _nothing_starts(id: String, town: Node3D, folk: TownFolk, quest: TownQuest, spoil: bool) -> void:
	folk.quick = false   # a scene never starts while it is on, which would prove nothing
	var said := folk.said.size()
	var was: Vector3 = (town.get("pip") as Node3D).position
	folk.talking = not spoil
	folk.let_fart()
	_ok(not folk._farting, "%s: no fart gets in while somebody is talking" % id)
	for p: Dictionary in town.get("ground").pins:
		town.call("put_pip", Vector2(p["x"], p["y"]))
		for look: String in ["_process", "_physics_process"]:
			if quest.has_method(look) and quest.get_script().get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == look):
				quest.call(look, 0.1)
		if quest.has_method("watch"):
			quest.call("watch", 0.1 if quest is HelpingQuest else Vector3(p["x"], 0.0, p["y"]))
	_ok(folk.said.size() == said, "%s: nothing else starts while somebody is talking%s" % [id, "" if folk.said.size() == said else ": " + str(folk.said.slice(said))])
	folk.talking = false
	(town.get("pip") as Node3D).position = was


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
