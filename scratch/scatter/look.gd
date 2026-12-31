extends "res://scripts/towns/the_divide.gd"
## The Divide's ground as Pip sees it, at a dozen spots, with what each costs to draw (docs/recipes/town-scatter.md).
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution 960x540 res://scratch/scatter/look.tscn -- --out=<dir> [--only=a,b] [--at=x,z,facing x,facing z] [--time] [--bare: with nothing strewn]
const SPOTS := {
	"west_front": [Vector2(35, 118), Vector2(0.1, -1)], "west_back": [Vector2(22, 60), Vector2(0.3, 1)], "drain_head": [Vector2(75, 27), Vector2(-0.6, -1)],
	"pool": [Vector2(108, 20), Vector2(0.9, -1)], "under_bluff": [Vector2(116, 74), Vector2(1, -0.5)], "lily": [Vector2(160, 86), Vector2(0.4, -1)],
	"quay_steps": [Vector2(172, 37), Vector2(1, -0.3)], "east_wood": [Vector2(212, 72), Vector2(-0.2, 1)], "lace_row": [Vector2(196, 120), Vector2(1, 0.5)],
	"net_loft": [Vector2(180, 199), Vector2(1, -0.6)], "tanner": [Vector2(24, 160), Vector2(1, 0.2)], "causeway": [Vector2(28, 218), Vector2(0.8, -1)], "cliff_top": [Vector2(181, 14), Vector2(-1, -0.1)],
}


func _scatter() -> Dictionary:
	return {} if "--bare" in OS.get_cmdline_user_args() else super()


func _raise() -> void:
	var t0 := Time.get_ticks_msec()
	await super()
	print("BUILT in %d ms" % (Time.get_ticks_msec() - t0))
	_look.call_deferred()


func _look() -> void:
	var o := {"out": "/tmp/sc", "only": ""}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		o[q[0]] = q[1] if q.size() > 1 else "yes"
	DirAccess.make_dir_recursive_absolute(o["out"])
	RenderingServer.render_loop_enabled = false   # drawn only for the pictures: needs --fixed-fps 60
	await _settle()
	if scatter != null: print("SCATTER ", scatter.placed, " solid ", scatter.solids.size())
	(_hint.get_parent() as CanvasLayer).visible = false
	set_tide("mid", true)
	var spots := SPOTS.duplicate()
	if o.has("at"):
		var n := String(o["at"]).split_floats(",")
		spots = {"at": [Vector2(n[0], n[1]), Vector2(n[2], n[3])]}
	for id: String in spots:
		if o["only"] != "" and not String(o["only"]).split(",").has(id):
			continue
		put_pip(spots[id][0])
		var way: Vector2 = spots[id][1]
		_yaw = atan2(-way.x, -way.y)
		pip.look.rotation.y = _yaw + PI
		for i in 3:
			await get_tree().process_frame
		_follow(1.0, true)
		grass.tick(Vector2(pip.position.x, pip.position.z), 250000)
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(String(o["out"]).path_join(id + ".jpg"), 0.9)
		var ms := 0.0
		if o.has("time"):
			var t := Time.get_ticks_usec()
			for i in 5:
				await RenderingServer.frame_post_draw
			ms = (Time.get_ticks_usec() - t) / 5000.0
		print("SHOT %s tris %d draws %d %.0f ms" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ms])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
