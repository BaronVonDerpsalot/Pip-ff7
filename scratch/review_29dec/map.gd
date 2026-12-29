extends "res://scripts/towns/the_divide.gd"
## Times the map's painting and, under xvfb, takes the full map at each zoom to /tmp/map.
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	var data := TownMapData.of(ground, "divide", "The Divide", [])
	var t := Time.get_ticks_msec()
	data.paint()
	print("MAP painted in ", Time.get_ticks_msec() - t, " ms ", data.paint().get_size())
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute("/tmp/map")
		var panel := WorldMapPanel.open(get_tree(), data, Vector2(88, 204), Vector2(1, 0))
		panel.process_mode = Node.PROCESS_MODE_ALWAYS
		for z in 4:
			if z > 0:
				panel._zoom_by(1)
			# nothing is drawn while it glides (needs --fixed-fps)
			RenderingServer.render_loop_enabled = false
			for i in 20:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/map/z%d.jpg" % z, 0.9)
	get_tree().quit()
