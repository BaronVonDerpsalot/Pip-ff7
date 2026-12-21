extends Node3D
## Adds the atmosphere to a bare scene, switches parts off live and removes it; checks the environment comes back.
func _ready() -> void:
	var env := Environment.new()
	env.fog_enabled = true
	env.background_mode = Environment.BG_COLOR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	add_child(cam)
	var a := Look3DAtmosphere.new()
	add_child(a)
	await get_tree().process_frame
	await get_tree().process_frame
	print("ATMO on: bg=", env.background_mode, " fog=", env.fog_enabled, " sky=", env.sky != null, " quad=", cam.get_child_count())
	a.gradient_fog = false
	a.anime_sky = false
	a.paper_overlay = false
	await get_tree().process_frame
	print("ATMO parts off: bg=", env.background_mode, " fog=", env.fog_enabled, " sky=", env.sky != null)
	a.gradient_fog = true
	a.anime_sky = true
	await get_tree().process_frame
	a.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("ATMO removed: bg=", env.background_mode, " fog=", env.fog_enabled, " sky=", env.sky != null, " camkids=", cam.get_child_count())
	get_tree().quit()
