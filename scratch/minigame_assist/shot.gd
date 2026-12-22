extends Node
## Screenshot of the easy/skip card over a minigame and the Options row. Run with a display:
##   godot --path . res://scratch/minigame_assist/shot.tscn -- <out dir>


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var game := (load("res://scenes/minigames/mushroom_snake.tscn") as PackedScene).instantiate()
	add_child(game)
	await _wait(20)
	MinigameLink.start_here(get_tree(), "mushroom_snake", func() -> void: pass)
	await _wait(5)
	MinigameAssist.open(get_tree(), "Mushroom snake", "Carry on", "Skip this game", func() -> void: pass)
	await _wait(15)
	get_viewport().get_texture().get_image().save_png(out + "/card.png")
	MinigameAssist.dismiss()
	MinigameLink.drop()
	game.queue_free()
	OptionsMenu.open(get_tree())
	await _wait(20)
	get_viewport().get_texture().get_image().save_png(out + "/options.png")
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
