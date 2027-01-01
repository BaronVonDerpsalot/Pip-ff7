extends Node
## A picture of where each of the Strand's review items puts Pip (scratch).
##   xvfb-run ... --fixed-fps 60 res://scratch/strand/stops.tscn -- --pics=<dir> <store folder>


func _ready() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
		else:
			ReviewList.store = a
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().process_frame
	get_tree().current_scene = null   # so a jump's scene change leaves this running
	ReviewList.install(get_tree())
	RenderingServer.render_loop_enabled = false
	for it in ReviewList.items():
		if it.get("stop") != "strand":
			continue
		await ReviewList.current().jump(it)
		var here: Node3D = get_tree().current_scene.get("here")
		while not bool(here.get("built")):
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir + "/%s.jpg" % it["id"], 0.85)
		RenderingServer.render_loop_enabled = false
		print("pic ", it["id"], " ", (here.get("pip") as Node3D).position, " near ", (here.get("quest") as StrandQuest).dig.near((here.get("pip") as Node3D).position) if here.get("quest") is StrandQuest else "")
	get_tree().quit()
