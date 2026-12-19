extends Node
## Saves two small screenshots of the Prologue overworld (arrival, and near the gate) to /tmp. Run:
##   xvfb-run -a godot --path . --resolution 960x540 res://scratch/prologue_overworld_shot.tscn
func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var w := (load("res://scenes/prologue_overworld.tscn") as PackedScene).instantiate() as PrologueOverworld
	add_child(w)
	for i in 30:
		await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png("/tmp/ow_start.png")
	w._pip.position = w._on_ground(w.road_x(-58.0), -58.0)
	w._camera.position = w._camera_target()
	for i in 20:
		await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png("/tmp/ow_gate.png")
	get_tree().quit()
