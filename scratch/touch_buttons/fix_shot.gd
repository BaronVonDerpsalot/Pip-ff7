extends Node
## The phone's Sprint and Hide/Show buttons in The Divide, card up and then hidden. Run with xvfb.

func _ready() -> void:
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	reparent(get_tree().root)
	get_tree().current_scene = null
	ReviewList.store = ProjectSettings.globalize_path("user://fix_shot/")
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	var it: Dictionary = ReviewList.items().filter(func(i: Dictionary) -> bool: return int(i["no"]) == 244)[0]
	for t: TouchControls in get_tree().root.find_children("*", "TouchControls", true, false):
		t.visible = true
	list.jump(it)
	await get_tree().create_timer(12.0).timeout
	for t: TouchControls in get_tree().root.find_children("*", "TouchControls", true, false):
		t.visible = true
	await _shot("card")
	Input.action_press(ReviewList.HIDE_ACTION)
	var e := InputEventAction.new()
	e.action = ReviewList.HIDE_ACTION
	e.pressed = true
	list._input(e)
	await _shot("hidden")
	get_tree().quit()


func _shot(name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 8:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot2/%s.png" % name_)
	RenderingServer.render_loop_enabled = false
