extends Node
## Probe for FpsLogger: loads the Wickwater scene, records for a few seconds with a forced hitch, stops, prints the CSV head.
## godot --headless --path . res://scratch/fps/fps_log_probe.tscn
func _ready() -> void:
	var packed: PackedScene = load("res://scenes/wickwater_3d.tscn")
	var inst := packed.instantiate()
	get_tree().root.add_child.call_deferred(inst)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = inst
	await get_tree().create_timer(1.0).timeout
	FpsLogger.set_on(get_tree(), true)
	await get_tree().create_timer(1.2).timeout
	OS.delay_msec(120)  # a forced hitch
	await get_tree().create_timer(1.5).timeout
	var path := FpsLogger.current_path()
	FpsLogger.set_on(get_tree(), false)
	await get_tree().create_timer(0.3).timeout
	var f := FileAccess.open(path, FileAccess.READ)
	var n := 0
	var hitch := 0
	while not f.eof_reached():
		var l := f.get_line()
		n += 1
		if n <= 4 or l.begins_with("H,"):
			print(l)
	print("PROBE_ROWS ", n)
	get_tree().quit()
