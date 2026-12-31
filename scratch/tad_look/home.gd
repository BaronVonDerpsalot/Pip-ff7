extends Node3D
## Pictures of Tad beside Pip, in his own boat: xvfb-run ... --fixed-fps 60 res://scratch/tad_look/home.tscn -- <dir> [names]
const SHOTS := {
	"stand": [Vector3(-0.3, 1.35, 1.6), Vector3(-1.55, 1.0, -1.6)], "night": [Vector3(-0.4, 1.5, -0.9), Vector3(-2.75, 0.8, -3.9)],
	"wink": [Vector3(-1.05, 1.42, 0.0), Vector3(-1.72, 1.42, -1.6)], "after": [Vector3(-0.75, 1.4, 0.5), Vector3(-1.72, 1.05, -1.6)],
	"sling": [Vector3(-1.35, 1.5, -0.35), Vector3(-1.72, 1.15, -1.6)], "sling_side": [Vector3(-0.55, 1.5, -1.0), Vector3(-1.72, 1.15, -1.6)],
	"after_back": [Vector3(-3.3, 1.6, -3.8), Vector3(-1.75, 1.1, -1.6)],
	"chair": [Vector3(-1.0, 1.5, -3.6), Vector3(-3.3, 0.85, -2.0)], "chair_side": [Vector3(-1.3, 1.2, -0.6), Vector3(-3.3, 0.85, -2.0)],
	"chair_top": [Vector3(-2.2, 1.8, -3.3), Vector3(-3.3, 0.85, -2.0)], "plane_top": [Vector3(0.7, 2.7, 0.0), Vector3(0, 1.6, -1.1)],
	"plane": [Vector3(3.9, 2.0, 0.9), Vector3(0, 1.75, -0.6)], "plane_wink": [Vector3(2.3, 1.85, 0.1), Vector3(0.05, 1.95, -0.85)], "plane_side": [Vector3(4.4, 2.3, -0.7), Vector3(0, 1.55, -0.5)],
}
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var cam := Camera3D.new(); cam.fov = 40.0; add_child(cam); cam.make_current()
	var home := TadHome.new(); add_child(home)
	home.make_bed(TadHome.Bed.MADE)
	var tad := Tad.new(); add_child(tad)
	var pip := KartPip.new(); add_child(pip)
	for called: String in SHOTS:
		if args.size() > 1 and not args.has(called): continue
		var at := Transform3D(Basis(Vector3.UP, 0.45), Vector3(-1.75, 0, -1.6))
		var pat := Vector3(-0.85, 0, -1.6); var pface := -0.5
		var flying := called.begins_with("plane")
		var seat := Tad.Seat.PLANE if flying else Tad.Seat.CHAIR if called.begins_with("chair") else Tad.Seat.NONE
		if called == "night":
			at = Transform3D(Basis(Vector3.UP, 1.1), Vector3(-2.35, 0, -3.5)); pat = Vector3(-2.2, 0, -2.75); pface = 1.3
		elif seat == Tad.Seat.CHAIR:
			at = home.chair_seat(); pat = Vector3(-3.0, 0, -3.35); pface = -0.2
		elif flying:
			home.plane.parked = false; home.plane.transform = Transform3D.IDENTITY; home.plane._lean()
			at = Transform3D(Basis.IDENTITY, TadPlane.BACK)
			for c in home.get_children():
				if c is Node3D and not c is Light3D and c != home.plane: c.visible = false
		home.night(called in ["night", "chair", "chair_side"])
		tad.after_clog = (called.begins_with("after") or called.begins_with("sling")); tad.winking = called.ends_with("wink")
		tad.glance = Vector3(1.0, -0.12, 0.75) if called == "plane_wink" else Vector3.ZERO
		tad.transform = at; tad.sit(seat); tad.play_clip("talk" if called in ["stand", "wink"] else "idle")
		if called.begins_with("sling"): pat.x = 5.0   # out of the picture
		pip.position = pat + Vector3(0, KartPip.HIPS * KartPip.SIZE, 0); pip.rotation.y = pface
		if flying:
			pip.position = TadPlane.FRONT; pip.rotation.y = 0.0; pip.sit(0.016, 0.0, KartBody.new())
		cam.look_at_from_position(SHOTS[called][0], SHOTS[called][1])
		# Needs --fixed-fps 60: undrawn frames are free. Remove if the room ever gets GPU particles.
		RenderingServer.render_loop_enabled = false
		for i in 26: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(args[0].path_join(called + ".jpg"), 0.92)
	get_tree().quit()
