extends Node3D
# A line-up of the festival's band and dancers to look at: -- --out=/tmp/x
func _ready() -> void:
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8fb0a0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 30, 0); add_child(sun)
	var cam := Camera3D.new(); cam.fov = 30; add_child(cam)
	if "--close" in OS.get_cmdline_user_args():
		cam.look_at_from_position(Vector3(-1.65, 1.1, 5.2), Vector3(-1.65, 0.55, 0))
	else:
		cam.look_at_from_position(Vector3(0, 1.4, 8.5), Vector3(0, 0.55, 0))
	var skins := ["croaksworth", "spawnbury", "bulratha", "croaksworth", "spawnbury", "bulratha"]
	var ins := ["pipe", "fiddle", "drum", "none", "none", "none"]
	var kcs := []
	for i in 6:
		var kc := KitCreature.new(); kc.creature = "frog"; kc.skin = skins[i]; kc.instrument = ins[i]; kc.action = "idle"; kc.walking = true
		kc.position = Vector3(-2.75 + i * 1.1, 0, 0); kc.rotation_degrees.y = 25 if i < 3 else 0
		add_child(kc); kcs.append(kc)
	await get_tree().create_timer(0.3).timeout
	for i in 3:
		kcs[3 + i].dance(i, 0.0, 80.0)
	for f in 6:
		for k in 9:
			KitBand.beat += 0.0667 * 80.0 / 60.0
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/band_%d.png" % f)
	get_tree().quit()
