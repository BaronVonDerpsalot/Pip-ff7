extends Node
## Plays a little of Wickwater with the companion on, so its page and notes can be checked from outside:
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/companion_probe/probe.tscn -- --companion --companion-dir=/tmp/notes
## Prints READY when the page has something to show, then stays up for `--stay=<seconds>` (default 60).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null   # so changing scene leaves this one be
	get_tree().change_scene_to_file("res://scenes/wickwater_3d.tscn")
	for i in 3000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s != null and s.get("_pip") != null and s.get("_starting") != true:
			break
	for i in 60:
		await get_tree().process_frame
	Input.action_press("move_up")
	await get_tree().create_timer(3.0).timeout
	Input.action_release("move_up")
	var box := DialogueBox.open(get_tree(), "lantern_first", false, LakeLanterns.FILE)
	await get_tree().create_timer(1.0).timeout
	print("READY ", "talk open" if box else "no talk")
	if box:
		box.queue_free()
	var scene := get_tree().current_scene
	var data: WorldMapData = scene.get("_map_hud").data
	for sq: Dictionary in data.squares:
		if sq["name"] == "Market Square":
			(scene.get("_pip") as Node3D).position = Vector3(sq["c"].x, 2.0, sq["c"].y)
	await get_tree().create_timer(3.0).timeout
	var c := Companion._current
	var from := Time.get_ticks_usec()
	for i in 100:
		c._sample(0.5)
	print("SAMPLE costs %.2f ms; place '%s', doing '%s'" % [(Time.get_ticks_usec() - from) / 100000.0, c._now["place"], c._now["doing"]])
	# F3 turns it off and on again
	for i in 2:
		c.turn_off() if c.port != 0 else c.turn_on()
		print("port now ", c.port)
	var stay := 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stay="):
			stay = float(a.trim_prefix("--stay="))
	await get_tree().create_timer(stay).timeout
	get_tree().quit()
