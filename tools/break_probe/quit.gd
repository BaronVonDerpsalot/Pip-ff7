extends Node
## Quitting mid-scene (THE-264): goes to a scene and closes the game after a while, as the window's X would. It must end
## with exit code 0, no crash and no script error. Start points a fakeout or cutscene would be on are reached by scene.
##   godot --headless --path . res://tools/break_probe/quit.tscn -- --bot --scene=res://scenes/wickwater_3d.tscn --frames=5

var scene := ""
var after := 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			scene = a.trim_prefix("--scene=")
		elif a.begins_with("--frames="):
			after = a.trim_prefix("--frames=").to_int()
	SaveGame.folder = "user://quit_probe/"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	SaveGame.new_game()
	ScreenChanger.go(scene, &"")
	for i in after:
		await get_tree().process_frame
	print("QUIT now")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()
