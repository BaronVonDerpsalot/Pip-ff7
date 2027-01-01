extends "res://scripts/towns/the_divide.gd"
## The face on "Crazy. Not STUPID." :  xvfb-run ... --fixed-fps 60 res://scratch/ny_review/wry.tscn -- <dir>


func tad_home() -> bool:
	return true


func _ready() -> void:
	super()
	_auto = true
	RenderingServer.render_loop_enabled = false
	var dir := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	for k: Dictionary in KartParts.kinds():
		for p: Dictionary in k["parts"]:
			if p["id"] != "boat":
				KartParts.give(p)
	folk._arrived = true
	put_pip(Vector2(26, 224))
	await _wait(0.5)
	race.open_garage()
	var g: KartGarage = race.building
	await _wait(0.6)
	await _skip()
	await _skip()
	g._act_holding("Crazy. Not STUPID.")
	await _wait(1.5)
	await _snap(dir, "wry")
	get_tree().quit()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await get_tree().process_frame


func _skip() -> void:
	for i in 2:
		var press := InputEventAction.new()
		press.action = "talk"
		press.pressed = true
		Input.parse_input_event(press)
		await _wait(0.3)


func _snap(dir: String, named: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, named])
	RenderingServer.render_loop_enabled = false
