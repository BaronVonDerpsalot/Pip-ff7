extends Node
## The second evening over the whole of Tidesend: dusk on the Strand, the road and the wilds, the way home, the lamp, the night, and the morning,
## saved and loaded at each (scratch).
##   godot --headless --path . res://scratch/tad_day/evening.tscn            PASS or FAIL
##   ... --fixed-fps 60 ... -- --pics=<dir>                                     pictures instead (needs a display)

const TIDESEND := "res://scenes/grey/tidesend.tscn"
var bad := 0
var pics := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			pics = a.trim_prefix("--pics=")
			DirAccess.make_dir_recursive_absolute(pics)
			RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60
	_go.call_deferred()


func ok(yes: bool, what: String) -> void:
	bad += 0 if yes else 1
	print(("PASS " if yes else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func snap(named: String) -> void:
	if pics == "":
		return
	await frames(20)
	RenderingServer.render_loop_enabled = true
	await frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [pics, named], 0.9)
	RenderingServer.render_loop_enabled = false


func open(id: String) -> Node:
	load("res://scripts/towns/tidesend.gd").set("start_district", id)
	var all: Node = (load(TIDESEND) as PackedScene).instantiate()
	get_tree().root.add_child(all)
	while not bool((all.get("here") as Node).get("built")) or all.get("wild") == null:
		await get_tree().process_frame
	await frames(60)
	return all


func look(all: Node) -> String:
	var dusk := TownDusk.found(all.get("here"))
	return dusk.look if dusk != null else "day"


## Saved where he stands, everything forgotten, and loaded again.
func back_again(all: Node, id: String) -> Node:
	if pics != "":
		return all   # a run with arguments is a probe to Tidesend, and isn't saved
	ok(SaveGame.save(1, all), "saved in %s" % id)
	all.free()
	GameState.reset()
	SaveGame.restore(1)
	ok(GameState.towns.get("tidesend", {}).get("at", "") == id, "the save puts him in %s" % id)
	return await open(id)


func stand(town: Node, at: Vector2, yaw: float) -> void:
	town.call("put_pip", at)
	town.set("_yaw", yaw)
	town.call("_follow", 1.0, true)


func _go() -> void:
	SaveGame.folder = "user://saves_tad_evening%s/" % ("_pics" if pics != "" else "")
	GameState.set_flag("firefly_joined", true)
	var heard := {}
	for id in ["dv_arrive_sight", "dv_arrive", "dv_arrive_quarrel", "dv_arrive_after", "dv_tad_flypast", "dv_tad", "dv_tad_measure", "dv_tad_bed", "dv_tad_night_1", "dv_archduke_caught", "dv_duchess_caught"]:
		heard[id] = 1
	GameState.towns["divide"] = {"done": true, "drained": true, "flooded": true, "held": true, "morning": true, "heard": heard}
	GameState.towns["strand"] = {"heard": {"st_arrive": 1, "st_signs": 1, "st_duchess": 1, "st_pennick_form": 1, "st_larkin_anchor": 1}, "has_the": true, "has_pair": true, "has_us": true, "signed": true}
	var all := await open("strand")
	ok(look(all) == "day" and TadDay.homeward().is_empty(), "it is day on the Strand until the barge floats")
	var town: Node = all.get("here")
	var quest: StrandQuest = town.get("quest")
	quest.folk.quick = true
	await quest._up_she_comes()
	quest.folk.quick = false
	quest.keep()
	await frames(60)
	ok(look(all) == "dusk" and quest.next_step() == TadDay.HOMEWARD and quest.folk.heard.has("st_home"), "then it is evening, and he wants to tell Tad")
	all = await back_again(all, "strand")
	town = all.get("here")
	await frames(60)
	var way := town.get("way") as TownTrail
	ok(look(all) == "dusk" and TownEffects.sun != Color.WHITE, "loaded again, it is still evening")
	ok(String(way.told(town.get("guide").lines())["text"]) == TadDay.HOMEWARD and way._goal.distance_to(Vector3(0, way._goal.y, 64)) < 12.0, "the strip and the trail point home: %s" % way._goal)
	if pics != "":
		for a: Array in [["strand_pier", Vector2(168, 100), 0.5], ["strand_beach", Vector2(120, 118), 2.4], ["strand_road_out", Vector2(20, 66), PI * 0.5 + PI]]:
			stand(town, a[1], a[2])
			await snap(a[0])
	for to: Array in [["strand_road", Vector2(230, 52), -PI * 0.5], ["wild", Vector2.INF, 0.0], ["divide", Vector2(60, 222), -PI * 0.5]]:
		while to[0] != "wild" and not (all.get("others") as Dictionary).has(to[0]):
			(all.get("here") as Node).call("put_pip", Vector2(4, 64) if to[0] == "strand_road" else Vector2(4, 60))
			await get_tree().process_frame
			if all.get("here_id") == "wild":
				break
		if not (all.get("others") as Dictionary).has(to[0]) and to[0] != "wild":
			all.free()
			all = await open(to[0])
		else:
			all.call("_cross", to[0])
		ok(look(all) == "dusk", "the evening goes with him into %s" % to[0])
		town = all.get("here")
		if to[1] != Vector2.INF:
			stand(town, to[1], to[2])
		await frames(40)
		if to[0] == "strand_road":
			way = town.get("way")
			ok(String(way.told({"text": "", "where": "", "others": []})["text"]) == TadDay.HOMEWARD and way._goal.x < 20.0, "and the strip and the trail still say home: %s" % way._goal)
		await snap("to_" + String(to[0]))
	var tad: TadDay = (town.get("quest") as DivideQuest).tad
	await frames(60)
	ok(tad._waits and not tad.him().has("gone") and tad._lamp.visible, "the lamp is lit and Tad is by his door")
	ok(town.call("kept_in") == "" and town.get("quest").next_step() != "", "he may still wander off, and the strip says where the light is: %s" % town.get("quest").next_step())
	all = await back_again(all, "divide")
	town = all.get("here")
	tad = (town.get("quest") as DivideQuest).tad
	await frames(60)
	ok(look(all) == "dusk" and tad._waits and tad._lamp.visible, "loaded again before bed, the lamp is still lit")
	var folk: DivideFolk = town.get("folk")
	folk.quick = true
	await folk.talk(tad.him())
	folk.quick = false
	tad._morning()
	await frames(60)
	ok(folk.said.find("dv_tad_barge") >= 0 and folk.said.find("dv_tad_bell") > folk.said.find("dv_tad_supper") and folk.said[-1] == "dv_tad_rested", "he tells Tad, has supper, tries the bed and wakes up: %s" % [folk.said])
	ok(look(all) == "day" and not tad._waits and not tad._lamp.visible and TownEffects.sun == Color.WHITE, "it is day again, and the lamp is out")
	ok((town.get("quest") as DivideQuest).next_step() == "" and TadDay.homeward().is_empty(), "and nobody tells him to go home")
	all = await back_again(all, "divide")
	ok(look(all) == "day" and not TadDay.later_evening(), "loaded again in the morning, it is the morning")
	# the Quay's evening, picked up where he was standing when it fell, and the night after the bed's
	GameState.towns["quay"] = {"done": true, "rung": 3, "freed": [0, 1, 2], "all_freed": true, "heard": {"qy_arrive": 1, "qy_peel": 1}}
	all.free()
	all = await open("quay")
	var at_quay := (all.get("here") as Node).get("quest") as QuayQuest
	await frames(60)
	ok(look(all) == "day" and at_quay.next_step().contains("left something"), "the Quay is done, and it is day until he has found what was left for him")
	at_quay.folk.quick = true
	await at_quay.use("thanks")
	at_quay.folk.quick = false
	at_quay.keep()
	await frames(60)
	ok(look(all) == "dusk" and at_quay.next_step() == TadDay.HOMEWARD and not TadDay.homeward().is_empty(), "then it is evening there too, and he is to go home: %s, %s" % [look(all), at_quay.next_step()])
	all = await back_again(all, "quay")
	await frames(60)
	ok(look(all) == "dusk", "loaded again, it is still evening")
	all.free()
	all = await open("divide")
	town = all.get("here")
	tad = (town.get("quest") as DivideQuest).tad
	folk = town.get("folk")
	await frames(60)
	ok(tad._waits and tad._lamp.visible, "and the lamp is lit for him again")
	folk.quick = true
	await folk.talk(tad.him())
	folk.quick = false
	tad._morning()
	await frames(60)
	ok(folk.said.has("dv_tad_rang") and folk.said[-1] == "dv_tad_night_3" and not folk.said.has("dv_tad_bell"), "he tells Tad about the bell, and has his next night: %s" % [folk.said])
	ok(look(all) == "day" and (town.get("quest") as DivideQuest).next_step() == "", "and it is day")
	while (all.get("others") as Dictionary).is_empty():
		await get_tree().process_frame
	await frames(120)   # quitting while the next district is being built crashes
	all.free()
	SaveGame.clear_all()
	print("%d failed" % bad)
	get_tree().quit(1 if bad > 0 else 0)
