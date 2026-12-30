extends Node3D
## Posy in a few clips, and in the neckerchief, without the town.
var _out := "/tmp/clips"
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(1400, 900)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("9fb7b0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.6, 0); add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 5.6; add_child(cam)
	cam.look_at_from_position(Vector3(0, 0, 20), Vector3.ZERO)
	var all := ["wave_help", "wave", "cheer", "idle"]
	for r in all.size():
		for i in 8:
			var k := KitCreature.new()
			k.creature = PosyCart.WHO["creature"]
			k.walking = true; k.action = all[r] if r > 0 else "idle"
			add_child(k)
			await get_tree().process_frame
			k.set_process(false)
			k.position = Vector3(i * 1.05 - 3.7, 1.55 - r * 1.35, 0)
			k.scale = Vector3.ONE * 1.1 / k.height
			k._process(0.6 + i * 0.35)
			if r == 0:
				pass
				var t := InTrouble.new(null); t._arm_up(k._skeleton, 1.0); t.free()
				await get_tree().create_timer(0.15, true, false, true).timeout
			if r == 3:
				k.rotation.y = i * 0.6
				KitOutfit.wear(k, "neckerchief")
	for i in 3: await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_out + "/clips.jpg", 0.9)
	get_tree().quit()
