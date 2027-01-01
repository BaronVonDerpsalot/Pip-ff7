extends Node
## "Take me there" on the items with these numbers: says where Pip ended up, and with a screen takes a picture.
## xvfb-run godot --fixed-fps 60 --path . res://scratch/review/item_shots.tscn -- <folder> 312 338


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	ReviewList.store = args[0]
	await get_tree().process_frame
	get_tree().current_scene = null  # so a jump's scene change leaves this running
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	for it: Dictionary in ReviewList.items():
		if not args.has(str(int(it["no"]))):
			continue
		RenderingServer.render_loop_enabled = false  # nothing is drawn while waiting
		await list.jump(it)
		await get_tree().create_timer(8.0).timeout
		var pip: Node3D = get_tree().current_scene.get("here").get("pip")
		print("ITEM %d at %s, wanted %s, in %s" % [it["no"], pip.position, it["jump"]["at"], get_tree().current_scene.get("here")])
		if DisplayServer.get_name() == "headless":
			continue
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/item_%d.jpg" % [args[0], it["no"]], 0.9)
	get_tree().quit()
