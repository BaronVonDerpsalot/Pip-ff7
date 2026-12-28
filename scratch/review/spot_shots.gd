extends Node
## Takes "Teleport to this spot" for each spot that has one and says where Pip ended up.
## godot --path . res://scratch/review/spot_shots.tscn -- <folder>


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	ReviewList.store = out
	await get_tree().process_frame
	get_tree().current_scene = null  # so a jump's scene change leaves this running
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	for id: String in ReviewList.SPOT_AT:
		var row := list._spot_row(id)
		if row.is_empty():
			print("SPOT %s has nothing to teleport by" % id)
			continue
		await (row["do"] as Callable).call()
		RenderingServer.render_loop_enabled = false  # needs --fixed-fps; nothing is drawn while waiting
		await get_tree().create_timer(3.0).timeout
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		var at: Vector3 = (get_tree().current_scene.get("here").get("pip") as Node3D).global_position
		print("SPOT %s got (%.1f, %.1f, %.1f)" % [id, at.x, at.y, at.z])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/spot_%s.png" % [out, id])
	get_tree().quit()
