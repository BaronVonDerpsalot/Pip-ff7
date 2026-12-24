extends Node3D
## Contact sheets for finding characters that come apart: a row per character, a column per clip, close enough to see a hand
## through a chest. `xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy
## --resolution 1600x1000 res://tools/mangle_check/sheet.tscn -- --who=frog,squirrel --out=/tmp/m/a`
## `--clips=rest,own,idle_2,talk` picks the columns ("rest" the bind pose, "own" the model's walk), `--at=0.4` the moment in each,
## `--turn=35` the way they face.

const ROWS := 4


func _ready() -> void:
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var who := _arg("--who=", "squirrel").split(",")
	var clips := _arg("--clips=", "rest,own,idle_2,talk,talk_big,talk_hip,chat,argue").split(",")
	var at := float(_arg("--at=", "0.4"))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = ROWS * 1.25
	add_child(cam)
	cam.position = Vector3(0, 0, 20)
	var wide := cam.size * get_viewport().get_visible_rect().size.aspect()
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
	for page in ceili(float(who.size()) / ROWS):
		var shown: Array[Node] = []
		for row in ROWS:
			var n := page * ROWS + row
			if n >= who.size():
				break
			for c in clips.size():
				var body := (load("res://assets/creatures/%s/%s_live.glb" % [who[n], who[n]]) as PackedScene).instantiate() as Node3D
				add_child(body)
				shown.append(body)
				var tall := 0.01
				for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
					tall = maxf(tall, mi.get_aabb().size.y)
				body.scale = Vector3.ONE / tall
				body.rotation_degrees.y = float(_arg("--turn=", "30"))
				body.position = Vector3(wide * ((c + 0.5) / clips.size() - 0.5), cam.size / 2.0 - 1.25 * row - 1.18, 0)
				_pose(body, clips[c], at)
				var l := Label3D.new()
				l.text = "%s %s" % [who[n], clips[c]]
				l.font_size = 26
				l.modulate = Color.BLACK
				l.outline_size = 0
				l.position = Vector3(body.position.x, body.position.y + 1.13, 5)
				add_child(l)
				shown.append(l)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%d.jpg" % [_arg("--out=", "/tmp/m/a"), page], 0.88)
		for n in shown:
			n.queue_free()
	get_tree().quit()


func _pose(body: Node3D, clip: String, at: float) -> void:
	var skel := body.find_children("*", "Skeleton3D", true, false)
	var players := body.find_children("*", "AnimationPlayer", true, false)
	if skel.is_empty() or players.is_empty() or clip == "rest":
		if not skel.is_empty():
			(skel[0] as Skeleton3D).reset_bone_poses()
		return
	var anim := players[0] as AnimationPlayer
	var full := String(anim.get_animation_list()[0]) if clip == "own" and not anim.get_animation_list().is_empty() else SharedClips.ensure(body, anim, clip)
	if full == "":
		return
	anim.play(full)
	anim.seek(anim.get_animation(full).length * at, true)
	anim.pause()
