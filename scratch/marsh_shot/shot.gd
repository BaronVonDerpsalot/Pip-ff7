extends Node
## Saves a crop of the Prologue pool (frog drummer and Mistle) to /tmp/pool.png: run scratch/marsh_shot/shot.tscn under xvfb-run.
func _ready() -> void:
	var pool := (load("res://scenes/screens/m1_lilypad_pool_morning_01.tscn") as PackedScene).instantiate()
	add_child(pool)
	for i in 90:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img = img.get_region(Rect2i(1000, 560, 640, 440))
	img.save_png("/tmp/pool.png")
	get_tree().quit()
