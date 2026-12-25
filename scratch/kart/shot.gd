extends Node
## Drives a circuit by bot and takes pictures: xvfb-run -a godot --rendering-method gl_compatibility --path . --resolution
## 1280x720 res://scratch/kart/shot.tscn -- <out dir> <course id> [menu]
var test: Node3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	test = (load("res://scenes/kart/kart_test.tscn") as PackedScene).instantiate()
	add_child(test)
	test.autopilot = true
	if args.has("menu"):
		await _wait(0.5)
		await _shot(out, "menu")
	var t0 := Time.get_ticks_msec()
	await test.drive(args[1])
	print("loaded in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var game: KartGame = test.game
	if game.host is KartPlace:
		_left_standing(game)
		print("put away ", (game.host as KartPlace).put_away, " pulled ", (game.host as KartPlace).pulled, " hidden ", (game.host as KartPlace)._hidden.size())
	await _wait(1.0)
	await _shot(out, "%s_00" % args[1])
	var n := 8
	for k: int in ([int(args[2])] if args.size() > 2 and args[2].is_valid_int() else range(1, n)):
		var want := k * game.course.length / n
		game._count = 0.0
		game.set_process(false)   # driven without drawing, then a few frames to look at
		while game._gone < want - 2.0 and game.state != KartGame.State.DONE:
			var hands := game._hands()
			if game.state == KartGame.State.COUNT:
				game._countdown(0.0)
			if hands["fart"]:
				game._fart()
			game._steer = move_toward(game._steer, hands["steer"], 7.0 / 60.0)
			game._race(1.0 / 60.0, hands)
			game._film(1.0 / 60.0)
		game.set_process(true)
		for i in 3:
			await get_tree().process_frame
		if args.has("seen"):
			_seen(k)
		else:
			await _shot(out, "%s_%02d" % [args[1], k])
	# the rest of the race in one go
	game.set_process(false)
	while game.state != KartGame.State.DONE:
		game._race(1.0 / 60.0, game._hands())
		var h := game._hands()
		game._steer = move_toward(game._steer, h["steer"], 7.0 / 60.0)
	game.set_process(true)
	await _wait(1.5)
	await _shot(out, "%s_card" % args[1])
	print(game._card_body.text)
	MinigameLink.leave()
	await _wait(0.5)
	print("back at the menu: ", test._menu.visible, " folder ", SaveGame.folder)
	get_tree().quit()

func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)

func _shot(out: String, called: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, called])

## What's still standing where the kart drives, for the log.
func _left_standing(game: KartGame) -> void:
	for mi: GeometryInstance3D in test._host.find_children("*", "GeometryInstance3D", true, false):
		if game.host.is_ancestor_of(mi) or not mi.is_visible_in_tree() or mi is MultiMeshInstance3D:
			continue
		var box := mi.global_transform * mi.get_aabb()
		if maxf(box.size.x, box.size.z) > 6.0 or box.size.y < 0.3:
			continue
		var c := box.get_center()
		var at := game.course.locate(Vector2(c.x, c.z))
		if absf(at.y) < game.course.half_width(at.x) and box.position.y < game.ground.call(c.x, c.z) + 1.8:
			print("standing: ", mi.name, " ", mi.get_parent().name, " at ", c, " size ", box.size, " u ", at.y)


## Everything whose box covers a fair part of the picture, and where, when a picture shows something nobody can place.
func _seen(k: int) -> void:
	var cam := get_viewport().get_camera_3d()
	for mi: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var boxes: Array[AABB] = []
		if mi is MultiMeshInstance3D:
			var mm := (mi as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				boxes.append(mi.global_transform * mm.get_instance_transform(i) * mm.mesh.get_aabb())
		else:
			boxes.append(mi.global_transform * mi.get_aabb())
		for box in boxes:
			if cam.is_position_behind(box.get_center()):
				continue
			var at := cam.unproject_position(box.get_center()) / get_viewport().get_visible_rect().size
			var wide := box.size.length() / cam.global_position.distance_to(box.get_center())
			if wide > 0.3 and at.x > 0.6 and at.x < 1.8 and at.y > 0.3 and at.y < 1.2 and box.size.length() < 30.0:
				print("seen %d: %s %s at %.2f,%.2f big %.2f" % [k, mi.get_path(), box, at.x, at.y, wide])
