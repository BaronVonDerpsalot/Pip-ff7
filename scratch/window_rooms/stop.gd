extends Node
## What the user first sees when he jumps to a review item in Tidesend: --item=<id> --pic=<file.png>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/%s.json" % args["item"]))
	RenderingServer.render_loop_enabled = false     # needs --fixed-fps
	var tree := get_tree()
	reparent.call_deferred(tree.root)
	await tree.process_frame
	tree.current_scene = null     # or going to the town frees this node
	var list := tree.root.find_children("*", "ReviewList", true, false)
	var by: ReviewList = list[0] if not list.is_empty() else ReviewList.new()
	if list.is_empty():
		tree.root.add_child(by)
	await by.jump(item)
	await get_tree().create_timer(float(args.get("wait", "12"))).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args["pic"])
	get_tree().quit()
