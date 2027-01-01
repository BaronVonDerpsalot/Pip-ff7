extends Node3D
## The rooms behind the plank houses' windows, on a few houses and nothing else (docs/recipes/window-rooms.md):
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1600x900 res://scratch/window_rooms/look.tscn -- --to=<dir> [--only=day,dusk,night] [--clip]
## front, and the same window from five places along the street; who.jpg has somebody in it, before and after they have turned.

const NAMES: Array[String] = ["shack", "two_storey", "shop", "corner", "row", "houseboat"]


func _ready() -> void:
	var dir := "/tmp/windows"
	var hours: Array = TownDusk.LOOKS.keys()
	var clip := OS.get_cmdline_user_args().has("--clip")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="):
			dir = a.trim_prefix("--to=")
		elif a.begins_with("--only="):
			hours = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.render_loop_enabled = false
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var air := WorldEnvironment.new()
	air.environment = env
	add_child(air)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(300, 300)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.52, 0.38)
	floor_.material_override = m
	add_child(floor_)
	var none := TownGround.new()
	none._take({"id": "windows", "size": [100, 100], "shapes": [], "ways": [], "pins": [], "houses": [], "start": ""})
	var kit := PlankHouses.new(none, PlankHouses.KIT, {"blocks": 0, "lamps": false, "boats": false})
	add_child(kit)
	var x := 0.0
	for i in NAMES.size():
		var box: Array = kit._models[NAMES[i]]["box"]
		x += -float(box[0])
		kit.stand(NAMES[i], kit._skins.keys()[i], Vector3(x, 0, 0))
		x += float(box[1]) + 1.2
	for i in 3:
		await get_tree().process_frame
	var rooms := kit._windows
	rooms.set_process(false)
	print("PANES ", rooms.panes.size(), " people ", rooms.folk.size())
	var wash := CanvasLayer.new()
	wash.layer = -1
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	sheet.material = mul
	wash.add_child(sheet)
	add_child(wash)
	var cam := Camera3D.new()
	cam.fov = 45
	add_child(cam)
	# the first front window of the two-storey house
	var fronts := range(rooms.panes.size()).filter(func(i: int) -> bool: return rooms.panes[i]["round"] < 0.5 and rooms._place(i).basis.z.normalized().z > 0.9 and rooms._place(i).origin.y < 2.5)
	for hour: String in hours:
		var look: Dictionary = TownDusk.LOOKS[hour]
		var how: Vector3 = look["strength"]
		sheet.color = look["wash"]
		sun.light_color = look["sun"]
		sun.light_energy = how.x
		env.ambient_light_color = look["ambient"]
		env.ambient_light_energy = how.y
		env.background_color = look["sky_low"]
		WindowRooms.light(look["hour"])
		cam.look_at_from_position(Vector3(9, 3.2, 15), Vector3(9, 2.2, 0))
		await _shot(dir, hour + "_street")
		cam.look_at_from_position(Vector3(25, 3.0, 11), Vector3(24, 2.0, 0))
		await _shot(dir, hour + "_street2")
		if clip:   # a walk past two of them, as numbered frames
			var a := rooms._place(fronts[1]).origin
			rooms._settle(rooms.folk[0], fronts[1])
			rooms.folk[0]["who"] = 7
			for f in 60:
				var along := lerpf(-2.3, 2.3, f / 59.0)
				rooms.folk[0]["turn"] = clampf((f - 26) / 12.0, 0.0, 1.0)
				rooms._show(rooms.folk[0])
				cam.look_at_from_position(a + Vector3(along, 0.35, 2.1), a + Vector3(along * 0.25, 0.0, 0))
				await _shot(dir, "%s_%02d" % [hour, f])
			continue
		for k in fronts.size():
			var t := rooms._place(fronts[k])
			for s in 3:
				var side: float = [-2.6, 0.0, 2.6][s]
				cam.look_at_from_position(t.origin + Vector3(side, 0.5, 2.6), t.origin)
				if k == 1 or (k < 5 and s == 1):
					await _shot(dir, "%s_w%d_%d" % [hour, k, s], Vector2i(480, 360))
		# one of them, moved to the first window
		var one := rooms.folk[0]
		one["who"] = {"day": 7, "dusk": 2, "night": 3}.get(hour, 7)
		rooms._settle(one, fronts[1] if one["pane"] != fronts[1] else fronts[2])
		var w := rooms._place(one["pane"])
		for s in 4:
			cam.look_at_from_position(w.origin + Vector3([-2.4, 0.3, 2.4, 2.4][s], 0.4, 2.4), w.origin)
			one["turn"] = 1.0 if s == 3 else 0.0
			rooms._show(one)
			await _shot(dir, "%s_who%d" % [hour, s], Vector2i(480, 360))
	get_tree().quit()


func _shot(dir: String, as_: String, crop := Vector2i.ZERO) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	if crop != Vector2i.ZERO:
		img = img.get_region(Rect2i((img.get_size() - crop) / 2, crop))
	img.save_jpg(dir.path_join(as_ + ".jpg"), 0.9)
