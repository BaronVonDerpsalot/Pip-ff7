extends Node3D
## Every shared clip on one creature, as a contact sheet: a row per clip, five moments of it left to right.
## `xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --resolution 1000x900
## res://tools/new_models/clips.tscn -- --who=otter --out=/tmp/clips --file=2` (`--file` is its place in KitCreature.CLIP_FILES).

const ROWS := 6
const MOMENTS := 5


func _ready() -> void:
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	var who := _arg("--who=", "otter")
	var file := int(_arg("--file=", "2"))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 9.6
	add_child(cam)
	cam.look_at_from_position(Vector3(6, 8, 20), Vector3(0, 0, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.8, 0.85, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var names: PackedStringArray = KitCreature._open_clips(KitCreature.CLIP_FILES[file], false)[1].get_animation_list()
	var scene: PackedScene = load("res://assets/creatures/%s/%s_live.glb" % [who, who])
	for page in ceili(float(names.size()) / ROWS):
		var shown: Array[Node] = []
		for row in ROWS:
			if page * ROWS + row >= names.size():
				break
			var clip := names[page * ROWS + row]
			for m in MOMENTS:
				var body := scene.instantiate() as Node3D
				add_child(body)
				shown.append(body)
				var at := cam.basis * Vector3(-3.2 + 1.9 * m, 3.1 - 1.55 * row, 0)
				body.position = at
				var anim := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
				body.scale = Vector3.ONE * (1.0 / maxf(_tall(body), 0.01))
				var full := SharedClips.ensure(body, anim, clip)
				if full == "":
					print("CANNOT %s %s" % [who, clip])
					continue
				anim.play(full)
				anim.seek(anim.get_animation(full).length * (0.05 + 0.22 * m), true)
				anim.pause()
			var l := Label3D.new()
			l.text = clip
			l.font_size = 48
			l.modulate = Color.BLACK
			l.outline_size = 0
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position = cam.basis * Vector3(-4.5, 3.6 - 1.55 * row, 0)
			add_child(l)
			shown.append(l)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s_%d_%d.jpg" % [_arg("--out=", "/tmp/clips"), who, file, page], 0.85)
		for n in shown:
			n.queue_free()
	get_tree().quit()


func _tall(body: Node3D) -> float:
	var top := 0.0
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, mi.get_aabb().size.y)
	return top
