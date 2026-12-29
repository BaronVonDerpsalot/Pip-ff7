extends "res://scripts/towns/the_divide.gd"
## The Items page with all three handles in the bag.  xvfb-run ... bag.tscn -- --out=<folder>
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	RenderingServer.render_loop_enabled = false
	for i in 60:
		await get_tree().physics_frame
	quest.has_flood = true
	quest.has_drain = true
	quest.has_hold = true
	quest.keep()
	print("in the bag: ", Inventory.held_items())
	get_node("/root/PauseMenu").call("open", 1)
	RenderingServer.render_loop_enabled = true
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/bag.png")
	get_tree().quit()
