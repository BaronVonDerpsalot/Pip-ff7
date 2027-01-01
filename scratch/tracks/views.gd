extends Node
## Undrawn frames pile up uploads under Vulkan and crawl, so while he walks the 3D is off instead of the drawing.
## Pictures of Pip's prints and the glowing sea (scratch). xvfb-run ... res://scratch/tracks/views.tscn -- --pics=<dir> [--only=dry,wet,near,far,night,mud] [--quality=low]
var town: Node3D
var dir := "/tmp/tracks"
var only: PackedStringArray = []


func _ready() -> void:
	var scene := "strand"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="): dir = a.trim_prefix("--pics=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=").split(",")
		if a.begins_with("--town="): scene = a.trim_prefix("--town=")
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().disable_3d = true
	town = (load("res://scenes/grey/%s.tscn" % scene) as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	print("built ", Time.get_ticks_msec())
	_go.call_deferred(scene)


func walk(way: Vector2, secs: float, run := false) -> void:
	town._run = run
	for i in int(secs * 60):
		town.step(way, 1.0 / 60.0)
		town._follow(1.0 / 60.0)
		await get_tree().physics_frame


func cam(from: Vector3, to: Vector3) -> void:
	town.cam.position = from
	town.cam.look_at_from_position(from + town.global_position, to + town.global_position)


func snap(named: String) -> void:
	for l: CanvasLayer in town.find_children("*", "CanvasLayer", true, false):
		if not l is TownDusk: l.visible = false
	if town.way != null: town.way.visible = false
	town._said.visible = false
	get_viewport().disable_3d = false
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/" + named + ".jpg", 0.9)
	get_viewport().disable_3d = true
	print("pic ", Time.get_ticks_msec(), " ", named, " prints ", town.tracks.prints, " splashes ", town.tracks.splashes)


func want(n: String) -> bool:
	return only.is_empty() or only.has(n)


func _go(scene: String) -> void:
	if "--off" in OS.get_cmdline_user_args():
		TownEffects.switch("tracks", false)
		TownEffects.switch("sea_glow", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tier="): Quality.tier = int(a.trim_prefix("--tier="))
	town._auto = true
	town.held = false
	var g: TownGround = town.ground
	if scene == "strand":
		town.set_tide("low", true)
		if want("dry"):
			town.put_pip(Vector2(204, 121))
			await walk(Vector2(0.2, 1), 0.7, true)
			await walk(Vector2(1, 0.35), 1.1)
			var p: Vector3 = town.pip.position
			cam(p + Vector3(-0.6, 1.25, 1.5), p + Vector3(-1.2, 0, -0.2))
			await snap("dry_close")
			town._yaw = 0.0
			town._follow(1.0, true)
			await snap("dry_play")
			if "--time" in OS.get_cmdline_user_args():
				get_viewport().disable_3d = false
				for on: bool in [true, false, true, false]:
					TownEffects.switch("tracks", on)
					TownEffects.switch("sea_glow", on)
					for i in 3: await get_tree().process_frame
					var t := Time.get_ticks_usec()
					for i in 12: await get_tree().process_frame
					print("frame ", on, " ", (Time.get_ticks_usec() - t) / 12000.0, " ms")
				get_viewport().disable_3d = true
				TownEffects.switch("tracks", true)
				TownEffects.switch("sea_glow", true)
		if want("wet"):
			var z := 130.0
			while g.height(Vector2(205, z)) > g.level + 0.10: z += 0.5
			town.put_pip(Vector2(205, z))
			await walk(Vector2(1, 0), 1.8)
			var p: Vector3 = town.pip.position
			cam(p + Vector3(-1.2, 1.4, 1.7), p + Vector3(-1.2, 0, 0))
			await snap("wet_close")
			town._yaw = 0.5
			town._follow(1.0, true)
			await snap("wet_play")
		if want("wash"):   # the sea comes up over them
			town.put_pip(Vector2(205, 160))
			await walk(Vector2(1, 0), 1.6)
			var p: Vector3 = town.pip.position
			cam(p + Vector3(-1.2, 1.4, 1.7), p + Vector3(-1.2, 0, 0))
			town.set_physics_process(false)
			g.level = g.height(Vector2(p.x, p.z)) - 0.03
			town._after_tide()
			for i in 30: await get_tree().process_frame
			await snap("wash_1")
			g.level += 0.06
			town._after_tide()
			for i in 40: await get_tree().process_frame
			await snap("wash_2")
			g.level -= 0.12
			town._after_tide()
			for i in 90: await get_tree().process_frame
			await snap("wash_3")
			town.set_physics_process(true)
			town.set_tide("low", true)
		if want("night"):
			var dusk := TownDusk.new(town)
			town.add_child(dusk)
			await get_tree().process_frame
			dusk.turn("night")
			var z := 130.0
			while g.height(Vector2(205, z)) > g.level - 0.10: z += 0.05
			town.put_pip(Vector2(203, z))
			for i in 7:   # along the edge, in the water
				var q := Vector2(town.pip.position.x + 3.0, town.pip.position.z)
				while g.height(q) > g.level - 0.12: q.y += 0.1
				while g.height(q) < g.level - 0.16: q.y -= 0.1
				await walk((q - Vector2(town.pip.position.x, town.pip.position.z)).normalized(), 0.45, i < 5)
				print("at ", town.pip.position, " to ", q, " deep ", g.level - g.height(Vector2(town.pip.position.x, town.pip.position.z)), " ", town.tracks.splashes, " ", town.pip.under == town._land)
			town._yaw = -1.2
			town._follow(1.0, true)
			await snap("night_play")
			var p: Vector3 = town.pip.position
			cam(p + Vector3(1.0, 2.6, 4.6), p + Vector3(-3.0, 0, -0.5))
			await snap("night_close")
	else:
		town.set_tide("low", true)
		var tries := 0
		for z in range(164, 165):
			for x in range(83, 84):
				var c := Vector2(x, z)
				if tries < 0 or not (g.soft(c) and g.soft(c + Vector2(4, 0)) and g.soft(c + Vector2(5, 4)) and g.soft(c + Vector2(4, 6)) and g.firm(c - Vector2(2, 0)) and not g.soft(c - Vector2(2, 0))):
					continue
				tries += 1
				town.put_pip(c - Vector2(2.5, 0))
				await walk(Vector2(1, 0), 2.0)
				var from: Vector3 = town.pip.position
				if town._mired < 0.9 or town.pip.under != town._land:
					continue
				await walk(Vector2(1, 0), 1.5)
				if town.pip.position.distance_to(from) > 0.7:
					print("mud at ", c, " after ", tries)
					tries = -1
		await walk(Vector2(1, 0.2), 2.0)
		await walk(Vector2(0.5, 1), 2.5)
		var p: Vector3 = town.pip.position
		cam(p + Vector3(2.0, 2.6, 0.6), p + Vector3(-1.2, -0.2, -1.2))
		await snap("mud_close")
		town._yaw = 1.9
		town._follow(1.0, true)
		await snap("mud_play")
	get_tree().quit()
