extends Node
## THE-434: pictures of the washing game's wind, a gust on three floors. Run with a display:
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 60 --path . res://scratch/the434/probe.tscn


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
	# when, where he is, and how much of the time the gust has still to run
	for shot: Array in [["start", 1.0, 4], ["gust_top", 12.4, 4], ["taken", 13.5, 3], ["gust_third", 32.3, 2], ["gust_low", 52.5, 0]]:
		game.going = false
		game.floor_at = shot[2]
		game.x = 1.0
		for i in 60:
			RenderingServer.render_loop_enabled = i > 20   # the leaves need drawn frames
			game.clock = float(shot[1]) + (i - 60) / 60.0
			game._wind_takes()
			game._show(1.0 / 60.0)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		img.save_png("/tmp/wind_%s.png" % shot[0])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
