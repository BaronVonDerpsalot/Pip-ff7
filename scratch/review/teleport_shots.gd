extends Node
## Jumps to each place the review list can teleport to, says where Pip ended up and takes a picture; then sets off the
## random things. godot --path . res://scratch/review/teleport_shots.tscn -- <folder>


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	ReviewList.store = out
	await get_tree().process_frame
	get_tree().current_scene = null  # so a jump's scene change leaves this running
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	var done := {}
	var makes: Array[Dictionary] = []
	for it in ReviewList.items():
		if OS.get_cmdline_user_args().has("divide") and String(it.get("jump", {}).get("scene", "")) != ReviewList.DIVIDE:
			if it.has("make"):
				makes.append(it)
			continue
		if it.has("make"):
			makes.append(it)
		for place in ReviewList.places_in(it):
			if done.has(place["say"]):
				continue
			done[place["say"]] = true
			await list.teleport(it, place)
			await _secs(3.0)
			var scene := get_tree().current_scene
			var pip: Variant = scene.get("_pip")
			if scene.get("here") != null:
				pip = scene.get("here").get("pip")
			var at: Vector3 = (pip as Node3D).global_position
			print("PLACE %s [%s] want %s got (%.1f, %.1f, %.1f)" % [place["say"], it["id"], place["at"], at.x, at.y, at.z])
			await _shot("%s/%02d_%s.png" % [out, done.size(), String(place["say"]).validate_filename().replace(" ", "_")])
	for it in makes:
		await list.make_happen(it)
		await _secs(3.0)
		print("MADE %s" % it["id"])
		await _shot("%s/make_%s.png" % [out, it["make"]])
	get_tree().quit()


func _secs(s: float) -> void:
	RenderingServer.render_loop_enabled = false  # needs --fixed-fps; nothing is drawn while waiting
	await get_tree().create_timer(s).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
