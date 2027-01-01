extends Node
## What the Strand remembers, in the whole of Tidesend: the Duchess met, half a dig and a piece of the name, kept, saved, loaded, and The Divide without her (scratch).
##   godot --headless --path . res://scratch/strand/memory.tscn

const TIDESEND := "res://scenes/grey/tidesend.tscn"
var bad := 0


func _ready() -> void:
	_go.call_deferred()


func ok(yes: bool, what: String) -> void:
	bad += 0 if yes else 1
	print(("PASS " if yes else "FAIL ") + what)


func open(id: String) -> Node:
	load("res://scripts/towns/tidesend.gd").set("start_district", id)
	var all: Node = (load(TIDESEND) as PackedScene).instantiate()
	get_tree().root.add_child(all)
	while not bool((all.get("here") as Node).get("built")):
		await get_tree().process_frame
	for i in 120:
		await get_tree().process_frame
	return all


func _go() -> void:
	SaveGame.folder = "user://saves_strand_memory/"
	GameState.set_flag("firefly_joined", true)
	GameState.towns["divide"] = {"done": true, "heard": {"dv_arrive_sight": 1, "dv_arrive": 1, "dv_arrive_quarrel": 1, "dv_arrive_after": 1, "dv_tad_flypast": 1, "dv_tad_bed": 1, "dv_archduke_caught": 1, "dv_duchess_caught": 1}}
	var all := await open("strand")
	var town: Node = all.get("here")
	var folk: StrandFolk = town.get("folk")
	var quest: StrandQuest = town.get("quest")
	ok(not folk.who("duchess").has("gone"), "the Duchess is on the front the day after")
	ok(not QuestLog.is_active("strand_barge"), "the quest isn't in the list before he has met her")
	folk.heard["st_duchess"] = 1
	folk.heard["st_pennick_form"] = 1
	quest.has_the = true
	(quest.dig.spots["d1"]["hole"] as BeachDig.Hole).depth = 0.5
	quest.keep()
	SaveGame.place_at(TIDESEND, Vector3(203, -0.6, 154), 0.0)   # out on the sand that only the low tide bares
	var again := await open("strand")
	var found: Vector3 = ((again.get("here") as Node).get("pip") as Node3D).position
	ok(Vector2(found.x, found.z).distance_to(Vector2(203, 154)) < 1.0, "loaded out on the low sand, he is still there: %s" % found)
	again.free()
	ok(QuestLog.is_active("strand_barge"), "and it is once he has")
	ok(SaveGame.save(1, all), "saved on the beach")
	all.free()
	GameState.reset()
	var scene := SaveGame.restore(1)
	ok(scene == TIDESEND and GameState.towns.get("tidesend", {}).get("at", "") == "strand", "the save puts him back on the Strand: %s" % [GameState.towns.get("tidesend")])
	all = await open("strand")
	town = all.get("here")
	quest = town.get("quest")
	ok(quest.has_the and quest.pieces() == 1, "one piece of the name, still")
	ok(absf((quest.dig.spots["d1"]["hole"] as BeachDig.Hole).depth - 0.5) < 0.01, "and the hole is as deep as he left it")
	all.free()
	all = await open("divide")
	var there: DivideFolk = (all.get("here") as Node).get("folk")
	ok(there.who("duchess").has("gone") and not (there.who("duchess")["body"] as Node3D).visible, "she isn't in The Divide as well")
	all.free()
	GameState.towns["strand"]["heard"]["st_duchess_letters"] = 1
	GameState.towns["strand"]["done"] = true
	QuestLog.refresh()
	ok(QuestLog.is_done("strand_barge"), "the quest is done in the list")
	all = await open("divide")
	ok(not ((all.get("here") as Node).get("folk") as DivideFolk).who("duchess").has("gone"), "and she comes home after")
	all.free()
	SaveGame.clear_all()
	print("MEMORY: %d failed" % bad)
	get_tree().quit()
