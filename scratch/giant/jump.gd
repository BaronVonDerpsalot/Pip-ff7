extends Node
## The review list's own jump to him, and what the player then sees: godot --path . res://scratch/giant/jump.tscn -- --pic=<file>


func _ready() -> void:
	var tree := get_tree()
	SaveGame.autosave_enabled = false
	var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/giant_in_the_cliff.json"))
	it["id"] = "giant_in_the_cliff"
	reparent.call_deferred(tree.root)
	await tree.process_frame
	tree.current_scene = null
	RenderingServer.render_loop_enabled = false
	var list := ReviewList.new()
	tree.root.add_child(list)
	await list.jump(it)
	var giant: Node = null
	for i in 20000:
		await tree.process_frame
		giant = tree.root.find_child("Giant", true, false)
		if giant != null and giant.host.built:
			break
	for i in 240:
		await tree.process_frame
	var pip: Vector3 = giant.host.pip.global_position
	print("JUMP: Pip is %.0f m from him, camera tilt %.1f" % [Vector2(pip.x - giant.global_position.x, pip.z - giant.global_position.z).length(), giant._tilt])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pic="):
			RenderingServer.render_loop_enabled = true
			for i in 4:
				await tree.process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--pic="))
	tree.quit()
