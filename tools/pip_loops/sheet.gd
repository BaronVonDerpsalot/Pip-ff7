extends Node
## A contact sheet of Pip's clips, for looking at a walk or a face without playing the game (THE-297).
## Run: xvfb-run -a godot --path . --rendering-method gl_compatibility tools/pip_loops/sheet.tscn -- out=<png>
##      clips=pip_walk,pip_run [views=side,front] [n=8] [old]
##      faces  (his moods instead, one a column: resting above, mid-word below)
## One row per clip and view, `n` moments of the loop across. `old` leaves out PipLoops (the clips as the .glb has them).

const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const CELL := 210
const YAWS := {"side": 90.0, "front": 8.0, "game": 145.0, "face": 25.0}


func _ready() -> void:
	var opts := {}
	for a in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if not opts.has("out"):
		return
	if opts.has("faces"):
		await _faces(opts["out"])
		return
	var n := int(opts.get("n", "8"))
	var rows: Array[Image] = []
	for clip in String(opts.get("clips", "pip_walk,pip_run")).split(","):
		for view in String(opts.get("views", "side,front")).split(","):
			rows.append(await _row(clip, view, n, opts.has("old")))
	var sheet := Image.create(CELL * n, CELL * rows.size(), false, Image.FORMAT_RGB8)
	for i in rows.size():
		rows[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(rows[i], Rect2i(0, 0, CELL * n, CELL), Vector2i(0, CELL * i))
	sheet.save_png(opts["out"])
	get_tree().quit()


func _row(clip: String, view: String, n: int, old: bool) -> Image:
	var port := SubViewport.new()
	port.size = Vector2i(CELL * n, CELL)
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("cfd8c4")
	port.add_child(air)
	var tall := 5.6
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tall
	port.add_child(cam)
	cam.position = Vector3(0, 2.4, 20)
	var ground := MeshInstance3D.new()
	var line := BoxMesh.new()
	line.size = Vector3(tall * n, 0.03, 0.03)
	ground.mesh = line
	port.add_child(ground)
	for i in n:
		var pip := MODEL.instantiate() as Node3D
		port.add_child(pip)
		dress(pip)
		pip.position.x = (i - (n - 1) * 0.5) * tall
		pip.rotation_degrees.y = YAWS[view]
		var grade: float = PipLoops.numbers(clip).get("grade", 0.0)
		if grade != 0.0:   # the hill under him
			var hill := ground.duplicate() as MeshInstance3D
			hill.mesh = BoxMesh.new()
			(hill.mesh as BoxMesh).size = Vector3(1.5, 0.03, 3.4)
			hill.rotation.x = -atan(grade)
			hill.position.y = 0.12
			pip.add_child(hill)
		var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
		if not old:
			PipLoops.learn(anim, false)
		anim.play(clip)
		anim.seek(anim.current_animation_length * i / n, true)
		anim.pause()
	for f in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := port.get_texture().get_image()
	port.queue_free()
	return image


static func dress(pip: Node3D) -> void:
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", 0.022)
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			var called := src.resource_name if src else ""
			if called.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color)
			elif called == "pip_brow":
				mat.set_shader_parameter("base_tex", BROW)
			else:
				mat.set_shader_parameter("base_tex", BODY)
				mat.next_pass = hull
			mi.set_surface_override_material(i, mat)


func _faces(out: String) -> void:
	var port := SubViewport.new()
	var moods := PipFace.MOODS.keys()
	port.size = Vector2i(CELL * moods.size(), CELL * 2)
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("cfd8c4")
	port.add_child(air)
	var wide := 3.4
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = wide * 2.0
	port.add_child(cam)
	cam.position = Vector3(0, 0, 30)
	for i in moods.size():
		for row in 2:
			var pip := MODEL.instantiate() as Node3D
			port.add_child(pip)
			dress(pip)
			pip.position = Vector3((i - (moods.size() - 1) * 0.5) * wide, (0.5 - row) * wide - 3.3, 0)
			pip.rotation_degrees.y = 18.0
			var face := PipFace.wake(pip)
			(pip.get_node("AnimationPlayer") as AnimationPlayer).play("pip_idle")
			face.mood = moods[i]
			face.wander = false
			face._blink_in = 99.0
			face._anim = null
			face.gaze = Vector2.ZERO if row == 0 else Vector2(PipFace.DART.x * (1 if i % 2 == 0 else -1), PipFace.DART.y * (1 if i % 4 < 2 else -1))
			for f in 40:
				face._process(0.05)
			face.set_process(false)
			face._open = float(row)
	for f in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := port.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(out)
	get_tree().quit()
