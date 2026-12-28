extends Node3D
## Pictures of Tad's model beside Pip, in his own boat: xvfb-run ... res://scratch/tad_look/home.tscn -- <dir> [names]
const TALL := 2.0      ## to the top of his comb; Pip is 1.15
const SHOTS := {
	"stand": [Vector3(-0.3, 1.35, 1.6), Vector3(-1.55, 1.0, -1.6)], "turn": [Vector3(-3.6, 1.5, -5.2), Vector3(-1.4, 1.0, -1.7)],
	"night": [Vector3(-0.4, 1.5, -0.9), Vector3(-2.75, 0.8, -3.9)], "chair": [Vector3(-0.5, 1.4, -0.2), Vector3(-3.1, 0.95, -2.0)],
}
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var cam := Camera3D.new(); cam.fov = 40.0; add_child(cam); cam.make_current()
	var home := TadHome.new(); add_child(home)
	home.make_bed(TadHome.Bed.MADE)
	var tad := KitCreature.new(); tad.creature = "tad"; tad.height = TALL; tad.walking = true; add_child(tad)
	var pip := KartPip.new(); add_child(pip)
	for called: String in SHOTS:
		if args.size() > 1 and not args.has(called): continue
		var at := Vector3(-1.75, 0, -1.6); var face := 0.45; var clip := "talk"; var pat := Vector3(-0.85, 0, -1.4); var pface := -0.5
		if called == "night":
			at = Vector3(-2.35, 0, -3.5); face = 1.1; clip = "idle_2"; pat = Vector3(-2.2, 0, -2.75); pface = 1.3
		elif called == "chair":
			at = TadHome.CHAIR_AT + Vector3(0.12, 0, 0); face = 1.25; clip = "sit_talk"; pat = Vector3(-2.35, 0, -2.75); pface = -0.35
		home.night(called in ["night", "chair"])
		tad.position = at; tad.rotation.y = face; tad.action = clip
		pip.position = pat + Vector3(0, KartPip.HIPS * KartPip.SIZE, 0); pip.rotation.y = pface
		cam.look_at_from_position(SHOTS[called][0], SHOTS[called][1])
		# Needs --fixed-fps 60: undrawn frames are free. Remove if the room ever gets GPU particles.
		RenderingServer.render_loop_enabled = false
		for i in 26: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(args[0].path_join(called + ".jpg"), 0.92)
	get_tree().quit()
