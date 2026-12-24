extends Node
## Scratch: the title as it first shows, over a save with a picture.
## xvfb-run godot --rendering-method gl_compatibility --resolution 960x540 --path . res://scratch/title/shot.tscn -- <png for the save>

func _ready() -> void:
	SaveGame.folder = "user://title_memory_shot/"
	SaveGame.clear_all()
	DirAccess.make_dir_recursive_absolute(SaveGame.folder)
	var cfg := ConfigFile.new()
	cfg.set_value("save", "screen", "res://scenes/wickwater_3d.tscn")
	cfg.set_value("save", "unix", 1.0)
	cfg.set_value("run", "flags", {})
	cfg.save(SaveGame.path(1))
	var img := Image.load_from_file(OS.get_cmdline_user_args()[0])
	img.resize(SaveGame.THUMB_SIZE.x, SaveGame.THUMB_SIZE.y)
	img.save_png(SaveGame.thumb_path(1))
	TitleWorld.enabled = false
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	var title := (load("res://scenes/title_screen.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene = title
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot/title.png")
	SaveGame.clear_all()
	get_tree().quit()
