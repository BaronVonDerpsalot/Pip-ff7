extends "res://scripts/towns/the_divide.gd"
## Pictures of the garage: xvfb-run ... --fixed-fps 60 res://scratch/kart/garage.tscn -- <dir>   Outside, the choosing, and the talk about the seat.


## The doors are shut until Tad has landed and measured him (THE-362); this looks at the garage, not the story.
func tad_home() -> bool:
	return true


func _ready() -> void:
	super()
	_auto = true
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60: only the pictures are drawn
	var dir := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	for k: Dictionary in KartParts.kinds():
		for p: Dictionary in k["parts"]:
			if p["id"] != "boat":
				KartParts.give(p)
	folk._arrived = true
	put_pip(Vector2(26, 224))
	for at: Array in [["road", Vector2(22, 224)], ["door", Vector2(37.2, 226)]]:
		put_pip(at[1])
		var way := Vector2(42, 226.5) - (at[1] as Vector2)
		_yaw = atan2(way.x, way.y) + PI
		_follow(1.0, true)
		for i in 6:
			await get_tree().process_frame
		await _snap(dir, at[0])
	print("near: ", _near())
	race.open_garage()
	var g: KartGarage = race.building
	await _wait(0.6)
	await _snap(dir, "hello")
	await _skip()
	await _skip()
	await _wait(0.5)
	await _snap(dir, "red")
	for step: Array in [["tub", 0, 1], ["mangle", 1, 1], ["teapot", 2, 1], ["rod", 3, 1], ["lamp", 3, -2], ["teal", 4, 4]]:
		g.row = step[1]
		for i in absi(step[2]):
			g.change(signi(step[2]))
		await _wait(0.45)
		await _snap(dir, step[0])
	g.finish()
	await _wait(1.0)
	await _snap(dir, "seat")
	await _skip(9)
	await _wait(0.3)
	await _snap(dir, "roar")
	await _skip()
	await _wait(0.2)
	print("closed: ", race.building == null, " held ", held, " built ", KartParts.build())
	race.ask()
	await _wait(0.3)
	await _snap(dir, "ask")
	get_tree().quit()


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _skip(lines := 99) -> void:
	for i in lines:
		var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
		if box == null or box.is_queued_for_deletion():
			break
		box._shown = 9999
		box._text.visible_characters = -1
		box._next()
		await get_tree().process_frame
		await get_tree().process_frame


func _snap(dir: String, called: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	print(called, " draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_viewport().get_texture().get_image().save_jpg(dir.path_join(called + ".jpg"), 0.9)
	RenderingServer.render_loop_enabled = false
