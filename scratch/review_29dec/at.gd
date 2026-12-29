extends "res://scripts/towns/the_divide.gd"
## Stands The Divide up with a review item's story state (-- id), says where the cousins are, and under xvfb takes a picture to /tmp/jmp.
var _item := {}


func _enter_tree() -> void:
	ReviewList.show_parked = true
	var id := OS.get_cmdline_user_args()[0]
	for x: Dictionary in ReviewList.items():
		if x["id"] == id:
			_item = x
	SaveGame.new_game()
	ReviewList._set_up(_item["jump"])


func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	var at: Array = _item["jump"].get("at", [])
	if at.size() == 2:
		put_pip(Vector2(at[0], at[1]))
	for i in 20:
		await get_tree().process_frame
	print("AT pip ", pip.position, " evening ", quest.tad.evening(), " done ", quest.done, " archduke ", folk.who("archduke")["pos"], " duchess ", folk.who("duchess")["pos"])
	if DisplayServer.get_name() != "headless":
		set_process(false)
		cam.look_at_from_position(Vector3(100, 9, 222), Vector3(117, 2, 206))
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("/tmp/jmp")
		get_viewport().get_texture().get_image().save_jpg("/tmp/jmp/%s.jpg" % _item["id"], 0.85)
	get_tree().quit()
