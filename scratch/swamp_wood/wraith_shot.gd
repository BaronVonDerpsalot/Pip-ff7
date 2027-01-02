extends Node3D
## One of the lamp carriers on plain ground, from the front, the side and the back, as it stands, comes and hides. Pictures:
##   xvfb-run -a godot --path . res://scratch/swamp_wood/wraith_shot.tscn --fixed-fps 60 -- --pics=<dir>


func _ready() -> void:
	var dir := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.5, 7.5)
	cam.fov = 40.0
	add_child(cam)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.5, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	add_child(sun)
	var all: Array[LampCarrier] = []
	for i in 4:
		var c := LampCarrier.new(2.2)
		c.position.x = (i - 1.5) * 2.0
		c.rotation.y = [0.0, PI * 0.5, PI, PI * 0.25][i]
		add_child(c)
		all.append(c)
	for shot in 6:
		for k in 20:
			for c in all:
				if shot < 5 and shot > 0 and "pace" in c:
					c.set("pace", 1.6)
				c.pose(1.0 / 60.0, shot == 5)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/w%d.png" % [dir, shot])
	get_tree().quit()
