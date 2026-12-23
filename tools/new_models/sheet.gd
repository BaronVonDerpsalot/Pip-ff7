extends SceneTree
## A contact sheet of model files, drawn straight from the .glb with no import, to look at a batch before it goes in the game.
## godot --path . --rendering-driver opengl3 --script res://tools/new_models/sheet.gd -- --out=/tmp/s.png --yaw=30 [--walk=0.4] a.glb b.glb ...

const COLS := 6
const STEP := 1.35


func _initialize() -> void:
	var out := "/tmp/sheet.png"
	var yaw := 30.0
	var walk := -1.0
	var files: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--yaw="):
			yaw = a.substr(6).to_float()
		elif a.begins_with("--walk="):
			walk = a.substr(7).to_float()
		else:
			files.append(a)
	var rows := ceili(float(files.size()) / COLS)
	var world := Node3D.new()
	root.add_child(world)
	for i in files.size():
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(files[i]), state) != OK:
			push_error("can't read " + files[i])
			continue
		var model := doc.generate_scene(state) as Node3D
		var hold := Node3D.new()
		world.add_child(hold)
		hold.add_child(model)
		var box := _box(model)
		var s := 1.0 / maxf(box.size.y, maxf(box.size.x, box.size.z))
		hold.rotation_degrees.y = yaw   # each on its own stand, in a row
		hold.scale = Vector3.ONE * s
		hold.position = Vector3((i % COLS) * STEP, -(i / COLS) * STEP, 0.0)
		model.position -= box.get_center()
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if walk >= 0.0 and player != null:
			player.play(player.get_animation_list()[0])
			player.seek(walk, true)
			player.pause()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(rows, COLS * 9.0 / 16.0) * STEP   # the window is 16 by 9
	world.add_child(cam)
	cam.position = Vector3((COLS - 1) * STEP / 2.0, -(rows - 1) * STEP / 2.0, 0.0) + Vector3(0, 2.2, 8.0)
	cam.rotation_degrees.x = -15.4
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 25, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8f9a9f")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	world.add_child(env)
	for k in 4:
		await process_frame
	root.get_texture().get_image().save_png(out)
	quit()


func _box(n: Node) -> AABB:
	var all := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b := mi.get_aabb() if mi.skin != null else mi.global_transform * mi.get_aabb()
		all = b if first else all.merge(b)
		first = false
	return all
