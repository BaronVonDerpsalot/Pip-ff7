extends Node
## Probe: walk Pip between districts in 3D Wickwater and print the track each arrival gets.
var w: Node


func _ready() -> void:
	GameState.set_flag("lm_welcomed")
	GameState.set_flag("firefly_joined")
	w = load("res://scenes/wickwater_3d.tscn").instantiate()
	add_child(w)
	await _wait(15.0)
	for id: String in ["OC.c", "A", "OC.c", "A"]:
		var c: Vector2 = w.squares[id]["c"]
		w._pip.position = Vector3(c.x, w._pip.position.y, c.y)
		await _wait(3.0)
		var m := Music.current()
		print("%s (%s): %s" % [id, w.district_music.district, m.track_path])
	var m := Music.current()
	for i in 3:
		m._next_in_pool()
		print("next turn: ", m.track_path)
	get_tree().quit()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
