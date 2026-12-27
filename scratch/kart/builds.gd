extends Node3D
## Karts built from the garage's parts, front and back, for a picture: xvfb-run ... res://scratch/kart/builds.tscn -- out.jpg
## Without a picture name it drives every part round The Divide's lap alone and prints the lap times, so that none is the best:
##   godot --headless --path . res://scratch/kart/builds.tscn [-- all]      `all` is all 27 karts, not each part by itself

const DT := 1.0 / 60.0
const SHOWN: Array[Dictionary] = [
	{}, {"body": "bathtub", "wheels": "mangle", "exhaust": "teapot", "top": "lampshade", "colour": "teal"},
	{"body": "boat", "wheels": "pulleys", "exhaust": "tuba", "top": "rod", "colour": "sky"}, {"top": "bell", "colour": "green", "wheels": "mangle", "exhaust": "tuba"},
	{"body": "bathtub", "top": "hat", "colour": "pink", "wheels": "pulleys"}]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].ends_with(".jpg"):
		await _picture(args[0])
	else:
		_laps(not args.is_empty() and args[0] == "all")
	get_tree().quit()


func _picture(out: String) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d9e2d6")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var body := KartBody.new()
	body.drift = 1
	for row in 2:
		for i in SHOWN.size():
			var k := KartModel.new()
			k.build = KartParts.RED.merged(SHOWN[i], true)
			add_child(k)
			for step in 20:
				k.follow(body, 0.0, 0.0, 0.0, DT)
			k.position = Vector3(i * 1.75 - 3.5, 0, -row * 3.0)
			k.rotation.y = PI + 0.5 if row == 0 else 0.5
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 2.6, 4.2)
	cam.look_at(Vector3(0, 0.45, -1.1))
	cam.fov = 58
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out, 0.9)


func _laps(every: bool) -> void:
	var builds: Array[Dictionary] = [KartParts.RED]
	if every:
		builds.clear()
		for b: Dictionary in KartParts.all_of("body"):
			for w: Dictionary in KartParts.all_of("wheels"):
				for e: Dictionary in KartParts.all_of("exhaust"):
					builds.append(KartParts.RED.merged({"body": b["id"], "wheels": w["id"], "exhaust": e["id"]}, true))
	else:
		for kind: String in ["body", "wheels", "exhaust"]:
			for p: Dictionary in KartParts.all_of(kind).slice(1):
				builds.append(KartParts.RED.merged({kind: p["id"]}, true))
	var red := 0.0
	for b in builds:
		var t := 0.0
		var hits := 0
		for seed_: int in [1, 2, 3, 4, 5, 6]:   # half of them with the held drift
			var got := _lap(b, seed_)
			t += got.x / 6.0
			hits += int(got.y)
		if red == 0.0:
			red = t
		print("%-8s %-8s %-7s %.2f s a lap (%+.2f), %d barriers" % [b["body"], b["wheels"], b["exhaust"], t, t - red, hits])


## Three laps alone, on the driver the rivals have. (seconds a lap, barriers hit)
func _lap(b: Dictionary, seed_: int) -> Vector2:
	var course := KartCourse.read("divide")
	course.cut.open = false
	var body := KartBody.new()
	body.course = course
	KartParts.fit(body, b)
	body.trick = seed_ % 2 == 0
	body.place(course.start - 2.5)
	var driver := KartDriver.new(body, {"pace": 1.0, "drifts": body.trick, "slips": 0.0}, seed_)
	var gone := -2.5
	var t := 0.0
	var steer := 0.0
	while gone < course.length * 3.0 and t < 400.0:
		var h := driver.think(DT, [] as Array[Dictionary], 0.0)
		steer = move_toward(steer, h["steer"], DT * 7.0)
		if h["fart"]:
			body.fart()
		var was := body.s
		body.step(DT, h["go"], h["brake"], steer, h["drift"])
		gone += wrapf(body.s - was, -course.length * 0.5, course.length * 0.5)
		t += DT
	course.cut.main = null
	return Vector2(t / 3.0, body.bumps)
