extends Node3D
## The hypnotised eyes up close: the cousins, a plain frog and a squirrel, from in front, the side and a few metres off.
##   xvfb-run -a godot --path . --resolution 900x600 --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/swirl_eyes/look.tscn -- --shot=<dir>

const WHO: Array[Dictionary] = [{"creature": "frog", "skin": "croaksworth"}, {"creature": "frog", "skin": "spawnbury"}, {"creature": "frog", "skin": ""}, {"creature": "squirrel", "skin": ""}]


func _ready() -> void:
	RenderingServer.render_loop_enabled = false   # only the pictures are drawn; needs --fixed-fps
	var dir := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			dir = a.trim_prefix("--shot=")
	DirAccess.make_dir_recursive_absolute(dir)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.5)
	add_child(env)
	var cam := Camera3D.new()
	cam.fov = 28.0
	add_child(cam)
	for i in WHO.size():
		var kc := KitCreature.new()
		kc.creature = WHO[i]["creature"]
		if WHO[i]["skin"] != "":
			kc.skin = WHO[i]["skin"]
		kc.swirl_eyes = true
		kc.position.x = i * 6.0
		add_child(kc)
	for f in 20:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in WHO.size():
		var kc := get_child(3 + i) as KitCreature
		var sk := kc.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var tall := kc.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("Head")).origin)).y if sk.find_bone("Head") >= 0 else 1.0
		var face := kc.position + Vector3.UP * tall * 1.12
		print("tall ", tall)
		for from: Array in [["front", Vector3(0.0, 0.05, 1.7)], ["side", Vector3(1.2, 0.1, 1.2)], ["far", Vector3(0.6, 0.5, 4.2)]]:
			cam.position = face + (from[1] as Vector3) * tall
			cam.look_at(face)
			for f in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dir.path_join("%d_%s.jpg" % [i, from[0]]), 0.92)
	get_tree().quit()
