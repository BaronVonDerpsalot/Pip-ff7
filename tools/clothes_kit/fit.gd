extends Node3D
## The fitting room (docs/recipes/clothes-kit.md): everybody asked for, in a row for each turn.
##   fit.tscn -- --bake                     cuts every outfit again for the bodies that wear it, into assets/clothes/
##   fit.tscn -- --out=/tmp/fit.png [--turns=0,40,180] [--px=420] [--clip=idle] [--at=0.3] who ...
## who is a name from PEOPLE, or creature:skin:height:width:outfit:hue or palette
const PEOPLE := {"duke": DivideFolk.DUKE, "man": DivideFolk.DUKES_MAN, "duchess": DivideFolk.DUCHESS, "maid": DivideFolk.DUCHESSS_MAID,
	"tansley": DivideFolk.TANSLEY, "pobble": DivideFolk.POBBLE}

func _ready() -> void:
	var opt := {"out": "/tmp/fit.png", "turns": "0", "px": "420", "clip": "idle", "at": "0.3", "tall": "3.0", "bare": ""}
	var who: Array[Dictionary] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			opt[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
		elif PEOPLE.has(a):
			who.append(PEOPLE[a])
		else:
			var s := a.split(":")
			s.resize(6)
			var d := {"creature": s[0], "skin": s[1], "height": float(s[2]) if s[2] else 1.2, "width": float(s[3]) if s[3] else 1.0}
			if s[4]:
				d["outfit"] = s[4]
			if s[5].is_valid_float():
				d["hue"] = float(s[5])
			elif s[5]:
				d["colours"] = s[5]
			who.append(d)
	ClothesKit.fresh = true
	if opt.has("bake"):
		for outfit: String in ClothesKit.WARDROBE:
			who.append({"creature": "frog", "height": 1.0, "outfit": outfit})
	var turns: PackedStringArray = opt["turns"].split(",")
	var tall := float(opt["tall"])
	var px := int(opt["px"])
	const WIDE := 1.75
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d9e2d6")
	add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tall * turns.size()
	cam.position = Vector3(WIDE * (who.size() - 1) / 2.0, tall * turns.size() / 2.0 - 0.1, 12)
	add_child(cam)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(int(px * WIDE / tall * who.size()), px * turns.size())
	var took := 0
	for t in turns.size():
		for i in who.size():
			var b := TownFolk.body_for(who[i])
			b.action = opt["clip"]
			b.walking = true
			b.position = Vector3(i * WIDE, tall * (turns.size() - 1 - t), 0)
			b.rotation.y = deg_to_rad(float(turns[t]))
			add_child(b)
			await get_tree().process_frame
			var from := Time.get_ticks_msec()
			if opt["bare"] == "":
				TownFolk.dress(b, who[i])
			took += Time.get_ticks_msec() - from
			b.set_process(false)
			b._process(float(opt["at"]))
	for k: String in KitOutfit._made:
		if KitOutfit._made[k] is ArrayMesh:
			if opt.has("bake"):
				ResourceSaver.save(KitOutfit._made[k], ClothesKit.CUT % [k.get_slice("/", 0), k.get_slice("/", 1)], ResourceSaver.FLAG_COMPRESS)
			print("cut ", k, ": ", (KitOutfit._made[k] as ArrayMesh).surface_get_array_index_len(0) / 3, " triangles")
	if opt.has("bake"):
		get_tree().quit()
		return
	print("dressing took ", took, " ms")
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(opt["out"])
	get_tree().quit()
