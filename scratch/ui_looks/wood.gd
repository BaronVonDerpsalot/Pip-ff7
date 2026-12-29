extends Node
## The map's own wood and paper (Rustic) in the sizes the "wood and paper" menu mock-ups need, as see-through pictures.
## Run as capture.gd is.

const PIECES := {
	"board_main": [Rustic.BOARD, Vector2(1330, 820), 9.0], "sheet_main": [Rustic.SHEET, Vector2(1230, 700), 1.0],
	"board_cmd": [Rustic.BOARD, Vector2(400, 760), 9.0], "arm": [Rustic.ARM, Vector2(470, 74), 1.0],
	"board_small": [Rustic.BOARD, Vector2(400, 150), 2.0], "plate": [Rustic.PLATE, Vector2(560, 80), 1.0],
	"lid": [Rustic.LID, Vector2(400, 400), 5.0], "sheet_talk": [Rustic.SHEET, Vector2(1500, 320), 1.0],
	"plate_name": [Rustic.PLATE, Vector2(300, 78), 1.0], "board_fight": [Rustic.BOARD, Vector2(380, 400), 5.0],
	"board_party": [Rustic.BOARD, Vector2(1120, 270), 3.0], "sheet_party": [Rustic.SHEET, Vector2(1060, 222), 1.0],
	"plate_help": [Rustic.PLATE, Vector2(900, 84), 1.0],
}


func _ready() -> void:
	var dir := "/tmp/ui"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
	var n := 0.0
	for called: String in PIECES:
		var p: Array = PIECES[called]
		var v := SubViewport.new()
		v.transparent_bg = true
		v.size = Vector2i(p[1])
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		n += 3.7
		v.add_child(Rustic.surface(p[0], p[1], p[2], n))
		for i in 2:
			await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(dir.path_join("w_%s.png" % called))
		v.queue_free()
	get_tree().quit()
