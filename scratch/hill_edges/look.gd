extends "res://scripts/towns/tidesend.gd"
## Pictures of where one district's drawn ground stops, from the shops in The Divide and from the Strand road: is the underside of a hill showing?
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/hill_edges/look.tscn -- --shot=<dir>

func _shots(dir: String) -> void:
	RenderingServer.render_loop_enabled = false   # only the pictures are drawn; needs --fixed-fps
	DirAccess.make_dir_recursive_absolute(dir)
	var g: TownGround = here.get("ground")
	var j := g.join("xStrand")
	here.set("held", false)
	here.set("_auto", true)
	here.call("put_pip", Vector2(178, 153))
	await _until(func() -> bool: return ready_next)
	RenderingServer.render_loop_enabled = true
	for spot: Array in [["shops_east", Vector2(178, 153), Vector2.RIGHT], ["south_east", Vector2(222, 200), Vector2(1, 0.3)], ["south", Vector2(222, 230), Vector2(1, -0.2)], ["far_south", Vector2(200, 246), Vector2(1, 0.0)]]:
		here.call("put_pip", spot[1])
		await _look(dir, spot[0], spot[2])
	here.set_process(false)
	var cam: Camera3D = here.get("cam")
	var mid: Vector2 = j["at"]
	for up: Array in [["low_south", Vector3(mid.x - 5, 8, mid.y + 95)], ["above_near", Vector3(mid.x - 40, 30, mid.y + 60)], ["above_north", Vector3(mid.x - 30, 45, mid.y - 110)]]:
		cam.position = up[1]
		cam.look_at(Vector3(mid.x + 40, 0, mid.y), Vector3.UP)
		await here.call("_snap", dir, up[0])
	get_tree().quit()

