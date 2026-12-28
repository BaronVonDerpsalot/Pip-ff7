extends Node3D
## Pictures of Tad's plane and the inside of his boat: xvfb-run ... --fixed-fps 60 res://scratch/kart/tad.tscn -- <dir> [names]
## The flypast is flypast.tscn.

const SHOTS := {
	"plane_front": [Vector3(3.1, 2.4, 4.9), Vector3(0.1, 1.45, 0.3)], "plane_back": [Vector3(-3.6, 3.4, -4.6), Vector3(0, 1.3, -0.4)],
	"plane_name_left": [Vector3(-3.0, 1.3, -0.15), Vector3(0, 1.3, -0.15)], "plane_name": [Vector3(2.3, 1.75, -1.5), Vector3(0.3, 1.3, -0.05)], "plane_side": [Vector3(6.2, 1.7, -0.6), Vector3(0, 1.3, -0.5)], "seats": [Vector3(1.5, 3.3, -2.6), Vector3(0, 1.6, -0.2)],
	"home_day": [Vector3(0.6, 2.0, 5.0), Vector3(-0.9, 1.2, -3.0)], "home_night": [Vector3(0.6, 2.0, 3.0), Vector3(-2.4, 0.9, -3.0)],
	"above": [Vector3(3.0, 9.5, 3.5), Vector3(-0.4, 0, -2.4)], "wall": [Vector3(0.6, 1.6, -0.6), Vector3(-4.0, 1.1, -0.9)],
	"bench": [Vector3(-0.4, 1.8, 0.4), Vector3(4.0, 1.2, -1.1)],
	"sheet": [Vector3(-1.2, 1.6, -2.0), Vector3(-3.6, 0.55, -4.0)], "bed": [Vector3(-1.2, 1.7, -2.3), Vector3(-3.7, 0.6, -4.0)],
	"bed_night": [Vector3(-1.0, 1.6, -1.6), Vector3(-3.5, 0.65, -3.8)], "bare": [Vector3(-1.4, 1.5, -5.0), Vector3(-3.6, 0.5, -4.0)],
}


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.make_current()
	var home := TadHome.new()
	add_child(home)
	var plane := home.plane
	for called: String in SHOTS:
		if args.size() > 1 and not args.has(called):
			continue
		home.make_bed(TadHome.Bed.SHEET if called in ["sheet", "home_day"] else TadHome.Bed.BARE if called == "bare" else TadHome.Bed.MADE)
		var alone := called.begins_with("plane") or called == "seats"
		for c in home.get_children():
			if c is Node3D and not c is Light3D and c != plane:
				c.visible = not alone and (c.visible or not c in home._shelves)
		plane.transform = Transform3D.IDENTITY if alone else Transform3D(Basis(Vector3.UP, TadHome.PLANE_TURN), TadHome.PLANE_AT)
		plane.parked = not called in ["plane_side", "plane_name", "plane_name_left"]
		home.night(called.ends_with("night"))
		var pip: KartPip = null
		if called in ["seats", "plane_side", "plane_front"]:
			pip = _pip(plane.body, TadPlane.FRONT)
		cam.look_at_from_position(SHOTS[called][0], SHOTS[called][1])
		await _snap(args[0].path_join(called + ".jpg"))
		if pip != null:
			pip.free()
	get_tree().quit()


func _pip(on: Node3D, at: Vector3) -> KartPip:
	var pip := KartPip.new()
	pip.position = at
	on.add_child(pip)
	pip.sit(0.016, 0.0, KartBody.new())
	return pip


func _snap(path: String, wait := 3) -> void:
	RenderingServer.render_loop_enabled = true
	for i in wait:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.92)
	RenderingServer.render_loop_enabled = false
