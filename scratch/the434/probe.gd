extends Node
## THE-434: pictures of the washing game's waves. Run with a display:
##   xvfb-run -a godot --rendering-method gl_compatibility --path . res://scratch/the434/probe.tscn


func _ready() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	var town: Node3D = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(town)
	while not bool(town.get("built")) or town.get("folk") == null or town.get("quest") == null:
		await get_tree().process_frame
	for i in 90:
		await get_tree().process_frame
	var folk: DivideFolk = town.get("folk")
	folk.talking = false
	folk.view = []
	var game := WashingGame.new(town, folk)
	add_child(game)
	for i in 10:
		await get_tree().process_frame
	print("built at frame ", Engine.get_process_frames(), " decks ", game.decks.map(func(d: Array) -> float: return d[0].y))
	for shot: Array in [["wave1", 12.6, 0], ["wave3", 32.7, 1], ["late", 52.6, 3]]:
		game.going = false
		game.clock = shot[1]
		game.floor_at = shot[2]
		game.x = 1.0
		for i in 40:
			RenderingServer.render_loop_enabled = i > 34
			game._show(1.0 / 60.0)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		img.save_png("/tmp/%s.png" % shot[0])
		print(shot[0], " sea ", game.water())
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
