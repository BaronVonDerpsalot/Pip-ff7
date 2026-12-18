extends Node3D
# Throwaway probe: the old foreman next to the dark remake, front and 3/4.
func _ready() -> void:
	var x := 0.0
	for c in ["foreman", "foreman_dark"]:
		for yaw in [0.0, 40.0]:
			var k := KitCreature.new()
			k.creature = c
			k.height = 1.0
			k.position = Vector3(x, 0, 0)
			k.rotation_degrees.y = yaw
			add_child(k)
			x += 0.9
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.8
	add_child(cam)
	cam.position = Vector3(1.35, 0.85, 6.0)
	cam.look_at(Vector3(1.35, 0.75, 0.0))
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-35, 20, 0)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.82, 0.88, 0.78)
	add_child(we)
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/home/user/scratch/fm.png")
	get_tree().quit()
