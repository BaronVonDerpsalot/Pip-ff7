extends Node
## Can Pip get stuck on Bell Tower Quay? The crow's nest with the sea back in, and the boat graveyard at high water.
##   godot --headless --fixed-fps 60 --path . res://tools/quay_mast_probe/probe.tscn

var town: Node3D
var pip: TownWalker
var _bad := 0


func _ok(good: bool, what: String) -> void:
	print("PASS " if good else "FAIL ", what)
	_bad += 0 if good else 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _push(way: Vector2, n: int) -> void:
	for i in n:
		town.call("step", way, 1.0 / 60.0)
		await get_tree().physics_frame


func _ready() -> void:
	SaveGame.autosave_enabled = false
	town = (load("res://scenes/grey/quay.tscn") as PackedScene).instantiate()
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	pip = town.get("pip")
	var quest: QuayQuest = town.get("quest")
	var folk: QuayFolk = town.get("folk")
	for id: String in ["qy_arrive", "qy_peel", "qy_hesper", "qy_sea_gone", "qy_tide_beat", "qy_foot", "qy_top"]:
		folk.heard[id] = 1
	quest.rung = 1
	quest.freed = [0]
	quest._left = 100.0
	town.call("set_tide", "low", true)
	await _frames(5)
	var nest: Vector3 = quest._pot.global_position
	quest.kettle = true   # or the first Talk up there is for that
	quest._pot.visible = false
	for from: String in ["the crow's nest", "half way up the mast"]:
		quest._left = 100.0
		town.call("set_tide", "low", true)
		await _frames(5)
		if from == "the crow's nest":
			pip.put(nest + Vector3(0, 0.2, 0.2))
			await _frames(20)
		else:
			pip.put(Vector3(QuayQuest.MAST.x, 0.6, QuayQuest.MAST.y + 1.2))
			await _push(Vector2(0, -1), 160)
			print("  on face ", (town.get("climb") as QuayClimb).on)
		print("  he is at ", pip.position)
		quest._left = 0.01
		await _frames(60 * 15)
		print("  sea ", (town.get("ground") as TownGround).tide, " ", (town.get("ground") as TownGround).level, " he is at ", pip.position)
		print("  the strip along the bottom: ", town.call("_hint_words"))
		town.call("_use")
		await _frames(120)
		for k in 8:
			await _push(Vector2.from_angle(TAU * k / 8.0), 90)
			print("  after pushing ", k, ": ", pip.position, " under ", pip.under)
		await _frames(120)
		var at := Vector2(pip.position.x, pip.position.z)
		_ok(pip.position.y < 4.0 and pip.position.y > (town.get("ground") as TownGround).level - 0.5 and at.distance_to(QuayQuest.MAST) > 6.0, "he gets off from %s with the sea in: %s" % [from, pip.position])
	# the graveyard at high water
	quest.freed = [0, 1, 2, 3]
	town.call("set_tide", "high", true)
	await _frames(5)
	var g: TownGround = town.get("ground")
	var p6 := g.pin("p6")
	_ok(g.tide == "high" and g.can_walk(p6), "the boat graveyard can be stood in at high water: %s, strip: %s" % [p6, quest.next_step()])
	print("RESULT ", "PASS" if _bad == 0 else "FAIL")
	get_tree().quit(_bad)
