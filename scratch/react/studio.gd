extends Node3D
## Scratch (THE-251): shoots every creature that lives in the districts through a clip, so a new shared clip can be judged.
## xvfb-run godot --path . res://scratch/react/studio.tscn -- --out=/tmp/r --clip=sick --at=0.3,0.8,1.1,1.6,2.15,3.0
const KINDS := ["frog/frog_live", "squirrel_cel/squirrel_cel_live", "goose/goose_live"]

func _ready() -> void:
	var out := "/tmp/r"; var clip := "sick"; var ats: PackedStringArray = ["0.3", "0.8", "1.1", "1.6", "2.15", "3.0"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--clip="): clip = a.substr(7)
		if a.begins_with("--at="): ats = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("cfd8c0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 30
	cam.look_at_from_position(Vector3(5.5, 2.0, 5.0), Vector3(0.6, 0.55, 0.4))
	var x := -1.6
	var react := NpcReact.new(); add_child(react)
	for k: String in KINDS:
		var b := (load("res://assets/creatures/%s.glb" % k) as PackedScene).instantiate() as Node3D
		add_child(b)
		b.scale = Vector3.ONE * 1.2; b.position.x = x; x += 1.7
		var anim := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
		SharedClips.dress(b, anim)
		b.set_meta("tall", 1.2)
		if clip == "sick":
			NpcSick.start(b, 1.2)
		if react._clip(b, clip) <= 0.0:
			react._tip(b, 0.55, 0.3, 0.5)
	var t := 0.0; var i := 0
	while i < ats.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= float(ats[i]):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, clip, i]); i += 1
	get_tree().quit()
