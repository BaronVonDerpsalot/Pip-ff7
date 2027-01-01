extends Node
## Pictures of the Strand's scenes and people as the game frames them (scratch: run by hand).
##   xvfb-run ... res://scratch/strand/scenes.tscn -- --pics=<dir> [--only=name,name]

var town: Node3D
var dir := ""
var only: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.render_loop_enabled = false
	GameState.set_flag("firefly_joined", true)
	town = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	_go.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func snap(named: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/" + named + ".jpg", 0.85)
	RenderingServer.render_loop_enabled = false
	print("pic ", named)


func want(n: String) -> bool:
	return only.is_empty() or only.has(n)


## The box that is up now, if any.
func box() -> DialogueBox:
	var all := get_tree().root.find_children("*", "DialogueBox", true, false)
	return null if all.is_empty() else all[-1]


## Plays `go`, with a picture at each of the lines in `at`, and presses on to the end.
func film(named: String, go: Callable, at: Array) -> void:
	var over := [false]
	var run := func() -> void:
		await go.call()
		over[0] = true
	run.call()
	var line := 0
	var stuck := 0
	while not over[0] and stuck < 1500:
		await _frames(1)
		stuck += 1
		var b := box()
		if b == null or not b.visible:
			continue
		if line in at:
			await _frames(70)
			await snap("%s_%02d" % [named, line])
		if not is_instance_valid(b) or b.is_queued_for_deletion():
			continue
		b._next()
		line += 1
		stuck = 0
		await _frames(3)


func _go() -> void:
	var folk: StrandFolk = town.folk
	var quest: StrandQuest = town.quest
	var stand := func(p: Vector2, way: Vector2) -> void:
		town.put_pip(p)
		town._yaw = atan2(-way.x, -way.y)
		town.pip.look.rotation.y = atan2(way.x, way.y)
		town._follow(1.0, true)
	folk.heard["st_arrive"] = 1
	folk.heard["st_signs"] = 1
	town.set_tide("low", true)
	await _frames(20)
	if want("views"):
		for v: Array in [["front", Vector2(70, 94), Vector2(1, 0.4)], ["benches", Vector2(140.5, 110), Vector2(0.4, 1)], ["duchess", Vector2(199, 103), Vector2(0, -1)], ["bix", Vector2(183.5, 108), Vector2(0.1, -1)], ["signs", Vector2(157, 110), Vector2(0.3, 1)], ["d5", Vector2(114, 155), Vector2(0.6, 1)], ["tuffet", Vector2(122, 106), Vector2(0, -1)], ["anchor", Vector2(160, 163), Vector2(0.6, -1)]]:
			stand.call(v[1], v[2])
			await _frames(25)
			await snap("v_" + v[0])
	if want("talks"):
		for id: String in ["duchess", "pennick", "larkin", "twill", "tuffet"]:
			var n := folk.who(id)
			n["until"] = INF
			var p: Vector3 = n["pos"]
			if id == "larkin":
				town.pip.put(p + Vector3(0, 0.1, 1.5))
			else:
				stand.call(Vector2(p.x, p.z) + Vector2(sin(n["turn"]), cos(n["turn"])) * 1.5, Vector2(0, -1))
			await _frames(5)
			await film("t_" + id, func() -> void: await folk.talk(n), [1])
	if want("dig"):
		for id: String in ["d2", "d1", "d5", "anchor"]:
			var at: Vector2 = quest.dig.spots[id]["at"]
			stand.call(at + Vector2(-1.7, 0), Vector2(1, 0))
			await _frames(15)
			await snap("g_%s_0" % id)
			quest.dig.begin(id)
			var h: BeachDig.Hole = quest.dig.spots[id]["hole"]
			h.crusts.clear()
			h.tugs.clear()
			for k in int(h.need * 0.6):
				quest.dig.paw(1 if k % 2 == 0 else -1)
				h._rest = 0.0
			await _frames(40)
			h.depth = h.need * 0.6
			quest.dig.paw(1)
			quest.dig.paw(-1)
			await _frames(6)
			await snap("g_%s_1" % id)
			quest.dig.active = ""
			quest.dig._ui.visible = false
			folk.talking = false
			folk.view = []
			town.pip.look.rotation.x = 0.0
	if want("found"):
		quest.found_mossop = true
		quest.dig.emptied("d1")
		folk.show_mossop(true)
		town.put_pip(quest.dig.spots["d1"]["at"] + Vector2(-1.6, 0))
		quest._look_at_hole("d1")
		await film("f_mossop", func() -> void: await quest._scene("st_mossop_found"), [1])
		town.put_pip(quest.dig.spots["d2"]["at"] + Vector2(-1.6, 0))
		await film("f_piece", func() -> void: await quest._got_piece("d2"), [0, 2])
		quest.found_hatch = true
		quest.dig.emptied("d5", true)
		town.put_pip(quest.dig.spots["d5"]["at"] + Vector2(-1.6, 0))
		await _frames(5)
		await film("f_home", func() -> void: await quest.call_on_her(), [1, 4, 5, 6, 8, 9])
	if want("bench"):
		stand.call(Vector2(140.5, 113.2), Vector2(0, 1))
		await _frames(5)
		await film("b_bench", func() -> void: await town._sit(), [0])
	if want("float"):
		quest.has_the = true
		quest.has_pair = true
		quest.has_us = true
		quest.signed = true
		town.put_pip(quest.stern() + Vector2(-1.6, 0))
		await film("z_float", func() -> void: await quest._up_she_comes(), [0, 3, 4, 6, 7, 9, 10])
		town.pip.put(town._pier_side + Vector3(0, 0.1, -14))
		town._yaw = PI
		town._follow(1.0, true)
		await _frames(30)
		await snap("z_moored")
		await town._step_across(true)
		await _frames(30)
		await snap("z_aboard")
		folk.settle_bix()
		stand.call(Vector2(82, 101), Vector2(-0.3, 1))
		await _frames(20)
		await snap("z_bix_lamp")
	get_tree().quit()
