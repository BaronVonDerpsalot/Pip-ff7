class_name DebugOverlay
extends CanvasLayer
## The debug menu's readout (DebugMenu, "FPS and info"): frame rate, frame time, the scene, Pip's spot and the
## clock, in the top-left corner. It lives on the root, so it stays across screen changes. It also puts the
## debug menu's game speed back after a hit-stop has reset Engine.time_scale to 1.

var _label: Label


func _ready() -> void:
	layer = 118
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.position = Vector2(24, 20)
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.75))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	add_child(_label)


func _process(_delta: float) -> void:
	if DebugMenu.game_speed != 1.0 and is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = DebugMenu.game_speed
	_label.visible = DebugMenu.show_fps
	if not _label.visible:
		if DebugMenu.game_speed == 1.0:
			queue_free()
		return
	var lines: Array[String] = [
		"%d fps   %.1f ms" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0],
	]
	var scene := get_tree().current_scene
	if scene:
		lines.append(scene.scene_file_path.get_file())
		for n in scene.find_children("*", "", true, false):
			if n is Pip:
				var p := (n as Pip).position
				lines.append("Pip  %d, %d%s" % [p.x, p.y, "   (through walls)" if Pip.noclip else ""])
				break
	var weather := get_tree().root.get_node_or_null("Weather")
	if weather and weather.has_method("clock_text"):
		lines.append(str(weather.call("clock_text")))
	if DebugMenu.game_speed != 1.0:
		lines.append("speed %s×" % DebugMenu.game_speed)
	_label.text = "\n".join(lines)
