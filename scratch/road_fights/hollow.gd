extends "res://scratch/road_fights/foes_look.gd"
## The hollow played: the crate with its guard asleep on it, led away, beaten, opened once and once only.
##   godot --headless --fixed-fps 60 --path . res://scratch/road_fights/hollow.tscn        PASS or FAIL; under xvfb-run as foes_look, with --pics=/tmp/hollow, pictures too

var bad := 0


func ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	bad += 0 if good else 1


func _look(road: RoadFoes, _only: Array, dir: String) -> void:
	var tree := get_tree()
	var town := road.town
	var f: Dictionary = road.foes[3]
	var chest: Vector2 = town.chest
	var out := ((f["home"] as Vector2) - chest).normalized()
	road._fighting = false
	town.call("put_pip", chest - out * 1.6)
	road._was = Vector3.INF   # being put there isn't running
	town.set("_yaw", atan2(-out.x, -out.y))
	town.call("_follow", 1.0, true)
	for k in 20:
		await tree.physics_frame
	ok(town.call("_near") == "chest" and f["state"] == RoadFoes.State.IDLE, "creeping round behind, he is at the crate and it sleeps on")
	var had := GameState.pebbles
	town.call("_use")
	ok(not GameState.has_item("stop_sign") and GameState.pebbles == had, "it won't open with its guard on it: %s" % town.get("_said").text)
	await shot(dir, "1_pillow")
	# woken and run from: it goes back to bed
	f["state"] = RoadFoes.State.CHASE
	town.call("put_pip", (f["home"] as Vector2) + out * 5.0)
	for k in 60:
		await tree.physics_frame
	await shot(dir, "2_chase")
	ok(not town.call("guarded"), "led away, the crate is free")
	town.call("put_pip", (f["home"] as Vector2) + out * 40.0)
	for k in 1200:
		await tree.physics_frame
	ok(road.in_bed(f) and f["state"] == RoadFoes.State.IDLE and town.call("guarded"), "he got away, and it goes back to bed")
	# fought
	Combat.autopilot = true
	Engine.time_scale = 4.0
	town.call("put_pip", (f["at"] as Vector2) + out * 1.4)
	while not tree.paused:
		await tree.physics_frame
	while tree.paused or ScreenChanger.busy:
		await tree.process_frame
	if f["state"] != RoadFoes.State.GONE:   # he can lose this one
		print("  lost or ran: beaten by hand")
		road.after_fight(f, "won")
	Engine.time_scale = 1.0
	town.call("put_pip", chest + out * 1.8)
	for k in 10:
		await tree.physics_frame
	had = GameState.pebbles
	town.call("_use")
	ok(GameState.has_item("stop_sign") and Gear.used("bonk") == "stop_sign" and GameState.pebbles == had + 40, "beaten, the crate gives a stop sign and pebbles: %s" % town.get("_said").text)
	for k in 60:
		await tree.process_frame
	await shot(dir, "3_opened")
	for k in 200:
		await tree.process_frame
	town.call("_use")
	ok(GameState.item_count("stop_sign") == 1 and GameState.pebbles == had + 40, "and only once: %s" % town.get("_said").text)
	road._leave()
	road._arrive()
	ok(town.call("guarded"), "next time he comes by, the guard is back")
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
