extends Node3D
## The kit's animals as the game draws them, next to Bix, with their triangles under each.
## xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1400x900 res://scratch/animal_audit/sheet.tscn -- --out=/tmp/s.png --cols=7 badger:badger:12,000 burridge:no_lines:6,000:0 ...
## A fourth part is how thick the ink is, as a share of the usual line: 0 for none.

var _bodies: Array[Node3D] = []


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var out := "/tmp/animals.png"
	var cols := 7
	var who: PackedStringArray = []
	var action := "idle"
	var turn := 18.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--cols="):
			cols = a.substr(7).to_int()
		elif a.begins_with("--action="):
			action = a.substr(9)
		elif a.begins_with("--turn="):
			turn = a.substr(7).to_float()
		else:
			who.append(a)
	var wide := 1.5
	var high := 1.75
	for i in who.size():
		var id := who[i].get_slice(":", 0)
		var at := Vector3((i % cols) * wide, -(i / cols) * high, 0.0)
		var body: Node3D
		if id == "bix":
			body = BeachThings.make("bix", 0.8, 0.012, 0.0)
		else:
			var kc := KitCreature.new()
			kc.creature = id
			kc.height = 1.1
			kc.action = action
			body = kc
		add_child(body)
		_bodies.append(body)
		body.position = at
		body.rotation_degrees.y = turn
		var l := Label3D.new()
		l.text = who[i].get_slice(":", 1).replace("_", " ") + "\n" + who[i].get_slice(":", 2)
		l.font_size = 40
		l.pixel_size = 0.0032
		l.outline_size = 0
		l.modulate = Color(0.15, 0.12, 0.1)
		l.position = at + Vector3(0, -0.2, 0.9)
		add_child(l)
	var rows := ceili(float(who.size()) / cols)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var size := Vector2(get_window().size)
	cam.size = maxf(rows * high, cols * wide * size.y / size.x)
	add_child(cam)
	cam.position = Vector3((cols - 1) * wide / 2.0, 0.55 - (rows - 1) * high / 2.0, 12.0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.93, 0.91, 0.86)
	add_child(env)
	# Nothing is drawn while the idle settles: needs --fixed-fps 60, and must go if the game gets GPU particles.
	RenderingServer.render_loop_enabled = false
	for k in 30:
		await get_tree().process_frame
	for i in who.size():
		if who[i].get_slice_count(":") > 3:
			_ink(_bodies[i], who[i].get_slice(":", 3).to_float())
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()


func _ink(body: Node3D, share: float) -> void:
	for n in body.find_children("*", "MeshInstance3D", true, false) + body.get_children(true):
		for m in ([n] if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)):
			var mi := m as MeshInstance3D
			for k in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(k) as ShaderMaterial
				if mat == null or mat.next_pass == null or mat.has_meta("inked"):
					continue
				mat.set_meta("inked", true)
				if share <= 0.0:
					mat.next_pass = null
				else:
					var line := mat.next_pass as ShaderMaterial
					line.set_shader_parameter("thickness", float(line.get_shader_parameter("thickness")) * share)
