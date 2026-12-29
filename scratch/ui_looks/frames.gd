extends Node
## Round two's pieces: wooden window frames to put blue glass in, and the map's boards stained night blue. Run as capture.gd is.

const T := 46.0   # how thick a frame's rails are
const FRAMES := {"main": Vector2(1390, 806), "cmd": Vector2(390, 700), "small": Vector2(390, 150), "talk": Vector2(1500, 326), "fight": Vector2(390, 392), "party": Vector2(1130, 292)}
const BLUE := Color(0.17, 0.27, 0.53)


func _ready() -> void:
	var dir := "/tmp/ui"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
	var n := 0.0
	for called: String in FRAMES:
		var s: Vector2 = FRAMES[called]
		n += 5.3
		var t := T if s.y > 200 else 34.0
		var v := _view(s)
		for right: bool in [false, true]:
			var post := Rustic.surface(Rustic.BOARD, Vector2(s.y - 20, t), 1.0, n + (2.0 if right else 1.0))
			post.rotation = PI / 2
			post.position = Vector2(s.x - 8 if right else t + 8, 10)
			v.add_child(post)
		for foot: bool in [false, true]:
			var rail := Rustic.surface(Rustic.BOARD, Vector2(s.x, t), 1.0, n + (4.0 if foot else 3.0))
			rail.position = Vector2(0, s.y - t - 2 if foot else 2.0)
			v.add_child(rail)
		var top := Control.new()
		top.draw.connect(func() -> void:
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var at := Vector2(lerpf(t * 0.5 + 8, s.x - t * 0.5 - 8, c.x), lerpf(t * 0.5 + 2, s.y - t * 0.5 - 2, c.y))
				if called in ["main", "talk"]:
					Rustic.lashing(top, at, Vector2(1, 1 if c.x == c.y else -1), 4)
				else:
					Rustic.nail(top, at, 8.0))
		v.add_child(top)
		await _save(v, dir.path_join("f_%s.png" % called))
		var b := _view(s)
		var board := Rustic.surface(Rustic.BOARD, s, maxf(1.0, roundf(s.y / 84.0)), n)
		(board.material as ShaderMaterial).set_shader_parameter("wood", BLUE)
		(board.material as ShaderMaterial).set_shader_parameter("ink", Color(0.04, 0.06, 0.17))
		b.add_child(board)
		await _save(b, dir.path_join("n_%s.png" % called))
	for p: Array in [["note", Vector2(650, 286), Rustic.SHEET], ["sheet", Vector2(1430, 258), Rustic.SHEET]]:
		var v := _view(p[1])
		v.add_child(Rustic.surface(p[2], p[1], 1.0, 8.8))
		await _save(v, dir.path_join("w_%s.png" % p[0]))
	get_tree().quit()


func _view(s: Vector2) -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = true
	v.size = Vector2i(s)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v


func _save(v: SubViewport, to: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(to)
	v.queue_free()
