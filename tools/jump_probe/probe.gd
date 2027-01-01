extends Node
## Jumps from the review list out of a road fight, in the middle of it and as it ends, and checks that Pip can
## still move where he lands.
##   godot --headless --fixed-fps 60 --path . res://tools/jump_probe/probe.tscn [-- --case=open|fight|won|swirl|back]

var _bad := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	if not good:
		_bad += 1


## The probe's own jumps: a review item is deleted once the user passes it, so none is read from data/review/.
const ITEMS := {
	"polish_land": {"id": "polish_land", "no": 266, "title": "Music in the cave", "look": ["Go into the cave with music playing. Does it get a bit of the cave's echo, and lose it as you leave? Too much, or too little?"], "jump": {"scene": "res://scenes/grey/tidesend.tscn", "district": "divide", "at": [127, 7], "towns": {"divide": {"heard": {"dv_arrive_sight": 1, "dv_arrive": 1, "dv_arrive_quarrel": 1, "dv_arrive_after": 1, "dv_tolliver_gate": 1, "dv_tad_flypast": 1, "dv_tad_runway": 1, "dv_tad": 1, "dv_tad_measure": 1}}}, "told": true}},
	"fart_shows": {"id": "fart_shows", "no": 276, "title": "Every fart is a show", "look": ["Do a Bubble guff in a road fight with Firefly in it. Does she complain about being Dutch ovened? It's the first bubble of each fight that works."], "jump": {"scene": "res://scenes/grey/tidesend.tscn", "district": "strand_road", "at": [56, 38], "heading": 1.91, "flags": {"firefly_joined": true, "fart_stink": true, "fart_squeak": true, "fart_bubble": true, "fart_snooze": true, "fart_rhythm": true, "fart_tide_turner": true, "fart_compost": true, "battle_free_farts": true}}},
}


func _item(id: String) -> Dictionary:
	return (ITEMS[id] as Dictionary).duplicate(true)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _lands(list: ReviewList, from: String) -> void:
	await list.jump(_item("polish_land"))
	for i in 1200:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s != null and s.get("here") is Node and bool(s.get("here").get("built")) and not ScreenChanger.busy:
			break
	await _frames(60)
	var town: Node3D = get_tree().current_scene.get("here")
	var pip: Node3D = town.get("pip")
	var was := pip.position
	for way: String in ["move_down", "move_left", "move_up", "move_right"]:
		Input.action_press(way)
		await _frames(30)
		Input.action_release(way)
		if pip.position.distance_to(was) > 0.5:
			break
	var fights := get_tree().root.get_children().filter(func(n: Node) -> bool: return n is RoadFight).size()
	print("  paused %s, held %s, busy %s, on_top %s, fights %d, 3D off %s, gait '%s'" % [get_tree().paused, town.get("held"), ScreenChanger.busy,
			Combat.on_top, fights, get_tree().root.disable_3d, town.get("_gait")])
	_ok(pip.position.distance_to(was) > 0.5 and town.get("_gait") != "" and pip.is_visible_in_tree(), "from %s: he walks" % from)
	_ok(not Combat.on_top and fights == 0 and not get_tree().root.disable_3d and (town.get("cam") as Camera3D).current, "from %s: nothing of it is left over" % from)


func _fight(list: ReviewList) -> TurnFight:
	await list.jump(_item("fart_shows"))
	var town: Node3D
	for i in 1200:
		await get_tree().process_frame
		town = get_tree().current_scene.get("here")
		if town != null and bool(town.get("built")) and not ScreenChanger.busy:
			break
	RoadFight.open(get_tree(), "murk_blob", "", RoadFight.here(get_tree().current_scene))
	for i in 1200:
		await get_tree().process_frame
		if get_tree().paused and not ScreenChanger.busy:
			break
	for n in get_tree().root.get_children():
		if n is RoadFight:
			return (n as RoadFight).battle
	return null


func _run() -> void:
	var stand_in := Node.new()   # a jump frees the current scene, and this has to outlive it
	get_tree().root.add_child(stand_in)
	get_tree().current_scene = stand_in
	process_mode = PROCESS_MODE_ALWAYS
	SaveGame.autosave_enabled = false
	ReviewList.store = ProjectSettings.globalize_path("user://jump_probe/")
	await _frames(3)
	ReviewList.install(get_tree())
	await _frames(3)
	var list: ReviewList = ReviewList._current
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			only = a.trim_prefix("--case=")
	if only in ["", "open"]:
		await _lands(list, "nowhere special")
	if only in ["", "fight"]:
		await _fight(list)
		list._open(ReviewList.Page.LIST)
		await _lands(list, "a fight")
	if only in ["", "won"]:   # it ends behind the list, as when A is pressed on the Victory screen
		var battle := await _fight(list)
		list._open(ReviewList.Page.LIST)
		battle._end("won")
		await _frames(200)
		_ok(is_instance_valid(battle) and get_tree().paused, "a fight waits while the list is open")
		await _lands(list, "a fight that ended behind the list")
	if only in ["", "swirl"]:
		var battle := await _fight(list)
		battle._end("won")
		await _frames(5)
		list._open(ReviewList.Page.LIST)
		await _lands(list, "a fight just over")
	if only in ["", "back"]:   # and it goes on again when the list is closed, back to the road
		var battle := await _fight(list)
		list._open(ReviewList.Page.LIST)
		battle._end("won")
		await _frames(100)
		list._close()
		await _frames(300)
		_ok(not get_tree().paused and not is_instance_valid(battle) and not Combat.on_top, "the list closed over a fight that is over: back on the road, not paused")
	var land := get_tree().current_scene
	for i in 3000:   # quitting while the next district is being built on another thread can crash on the way out
		if land.get("next") == null or bool(land.get("ready_next")):
			break
		await get_tree().process_frame
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)
