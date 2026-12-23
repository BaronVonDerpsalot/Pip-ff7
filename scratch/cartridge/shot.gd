extends Node
## xvfb-run -a godot --path . --resolution 1280x720 res://scratch/cartridge/shot.tscn -- <out dir>
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	CartridgeTilt.pretend = 0
	var arena: MinigameArena = (load("res://scenes/minigames/zorbing.tscn") as PackedScene).instantiate()
	add_child(arena)
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	await get_tree().create_timer(2.0).timeout
	await _shot(out + "/sign.png")
	CartridgeTilt.pretend = 1
	await get_tree().create_timer(0.3).timeout
	CartridgeTilt.pretend = 0
	await get_tree().create_timer(0.3).timeout
	await _shot(out + "/card.png")
	get_tree().quit()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
