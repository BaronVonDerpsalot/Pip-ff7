extends Node
## How many footprints 2 s of wet sand take, running and sprinting, against the steps he took.
func _ready() -> void:
	var t: Node3D = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	add_child(t)
	while not t.built:
		await get_tree().process_frame
	t._auto = true
	t.set_tide("low", true)
	t._run = true
	for fast: bool in [false, true]:
		Sprint.wanted = fast
		t.put_pip(Vector2(230, 130))
		for i in 20:
			await get_tree().physics_frame
		var from: int = t.tracks._next
		var steps := 0.0
		for i in 120:
			t.step(Vector2(1, 0), 1.0 / 60.0)
			steps += t._anim.speed_scale / 60.0 / PipLoops.LENGTH * 2.0
			await get_tree().physics_frame
		print("RESULT %s: %.1f steps, %d prints" % [t._gait, steps, posmod(t.tracks._next - from, TownTracks.MANY)])
	get_tree().quit()
