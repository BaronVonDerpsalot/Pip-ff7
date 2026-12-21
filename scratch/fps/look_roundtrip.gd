extends Node
## Saves a changed look, applies it to a fresh environment, checks the values came back. Run as a scene.
func _ready() -> void:
	var e := Environment.new()
	e.fog_density = 0.0123
	e.adjustment_saturation = 1.37
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.9
	sun.directional_shadow_max_distance = 61.0
	var cam := Camera3D.new()
	cam.fov = 51.0
	add_child(sun)
	add_child(cam)
	LookSaved.save(e, sun, cam, get_viewport(), null)
	var e2 := Environment.new()
	var sun2 := DirectionalLight3D.new()
	var cam2 := Camera3D.new()
	add_child(sun2)
	add_child(cam2)
	LookSaved.apply(e2, sun2, cam2, get_viewport())
	var ok := is_equal_approx(e2.fog_density, 0.0123) and is_equal_approx(e2.adjustment_saturation, 1.37) and e2.tonemap_mode == Environment.TONE_MAPPER_FILMIC and e2.glow_enabled and is_equal_approx(sun2.light_energy, 1.9) and is_equal_approx(sun2.directional_shadow_max_distance, 61.0) and is_equal_approx(cam2.fov, 51.0)
	print("LOOKRT ", "PASS" if ok else "FAIL")
	LookSaved.forget()
	print("LOOKRT forgotten: ", not LookSaved.exists())
	get_tree().quit()
