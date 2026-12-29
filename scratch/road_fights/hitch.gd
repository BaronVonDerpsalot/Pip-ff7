extends "res://scratch/road_fights/in3d.gd"
## Finds what holds a fight up the first time it is seen: every frame is drawn and timed on the real clock, and each part of the
## fight prints its slowest frames beside its middling one. The phone draws in Compatibility too, so what has to be built there is built here.
##   rm -rf .godot/shader_cache; MESA_SHADER_CACHE_DISABLE=true xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 20 --resolution 320x180 res://scratch/road_fights/hitch.tscn

var part := ""
var times := {}
var last := 0


func _process(delta: float) -> void:
	super(delta)
	var now := Time.get_ticks_usec()
	if part != "":
		(times.get_or_add(part, []) as Array).append((now - last) / 1000.0)
	last = now


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	var j: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/review/road_fights.json")) as Dictionary)["jump"]
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
	SaveGame.place_at(j["scene"], Vector3(j["at"][0], 0.0, j["at"][1]), j["heading"])
	tree.change_scene_to_file(j["scene"])
	RenderingServer.render_loop_enabled = false
	var road: RoadFoes = null
	while road == null or road.foes.is_empty() or not road._on:
		await tree.process_frame
		var here: Variant = tree.current_scene.get("here") if tree.current_scene != null else null
		if here != null:
			road = (here as Node).get_node_or_null("RoadFoes") as RoadFoes
	var f: Dictionary = road.foes[1]
	road.town.call("put_pip", (f["at"] as Vector2) + Vector2(1.0, 0.4))
	var told := {}
	for s: Dictionary in BattleData.statuses():
		told[s["id"]] = true
	GameState.set_flag("battle_told", told)
	RenderingServer.render_loop_enabled = true
	for i in 6:   # the road itself, as he has been looking at it
		await tree.process_frame
	road._touched(f, f["at"])
	part = "0 swirl in"
	var fight: TurnFight = null
	while fight == null or ScreenChanger.busy or fight._busy:
		await tree.process_frame
		var found := tree.root.find_children("*", "TurnFight", true, false)
		fight = found[0] if not found.is_empty() else null
	held = fight
	fight.light = 0
	while fight.menu != TurnFight.Menu.COMMANDS:
		await tree.process_frame
	part = "1 waiting"
	await wait(0.6)
	fight._busy = true
	fight.menu = TurnFight.Menu.NONE
	fight._show_menus()
	part = "2 bonk"
	var foe := fight._alive()[0]
	foe.max_hp = 200
	foe.hp = 200
	await fight._pip_bonk(foe)
	part = "3 fart"
	var toot := 0
	while String(fight.farts[toot]["id"]) != "toot":
		toot += 1
	Combat.autopilot = true
	await fight._pip_fart(toot, foe)
	Combat.autopilot = false
	part = "4 sick"
	fight._chunder(foe)
	await wait(0.6)
	part = "5 burst"
	fight._hurt_foe(foe, 999)
	await wait(1.0)
	for g in fight._alive():
		fight._hurt_foe(g, 999)
	await wait(1.0)
	part = "6 victory"
	held = null
	Combat.autopilot = true
	fight._busy = false
	while not fight._waiting_for_a and tree.paused:
		await tree.process_frame
	part = "7 way back"
	while tree.paused or ScreenChanger.busy or is_instance_valid(fight):
		await tree.process_frame
	part = ""
	if "--all" in OS.get_cmdline_user_args():
		for p: String in times:
			print(p, " ", (times[p] as Array).map(func(x: float) -> int: return int(x)))
	for p: String in times:
		var t: Array = times[p]
		var by := t.duplicate()
		by.sort()
		print("HITCH %-12s %3d frames, middle %4d ms, slowest %s" % [p, t.size(), by[by.size() / 2],
				", ".join(by.slice(-3).map(func(x: float) -> String: return "%d (frame %d)" % [x, t.find(x)]))])
	SaveGame.clear_all()
	await stop(0)
