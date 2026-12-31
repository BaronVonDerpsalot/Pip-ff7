extends Node3D
## Both Tads the same height beside Pip, and the new one with his spanner and mug, for the user to judge (THE-431).
## xvfb-run -a godot --path . --fixed-fps 60 --rendering-method gl_compatibility --resolution 1600x900 res://scratch/tad_look/compare.tscn -- <out_dir> <props_dir>
const STEEL := Color(0.60, 0.62, 0.64)


func _tad(creature: String, x: float, turn: float, clip: String) -> KitCreature:
	var t: KitCreature = Tad.new() if creature == "tad" else KitCreature.new()
	t.creature = creature
	t.height = Tad.TALL
	add_child(t)
	t.position.x = x
	t.rotation.y = turn
	t.play_clip(clip)
	if creature != "tad":   # Pip's line is too thick for so finely drawn a face: LINE_SCALE would do this in the game
		for m: ShaderMaterial in t._body_mats:
			(m.next_pass as ShaderMaterial).set_shader_parameter("thickness", float((m.next_pass as ShaderMaterial).get_shader_parameter("thickness")) * 0.35)
		_grip(t, {})
	return t


func _thing(t: KitCreature, file: String, colours: Array[Color]) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(file, state)
	var n := doc.generate_scene(state) as Node3D
	t.add_child(n)
	var i := 0
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		t._dress(_only(mi), null, colours[mini(i, colours.size() - 1)], KitCreature.PIP_LINE * (0.25 if colours.size() > 1 else 0.55), 0.0, false, {})
		i += 1
	return n


## `_dress` looks below a node, so each mesh gets a parent of its own.
func _only(mi: Node) -> Node3D:
	var p := Node3D.new()
	mi.get_parent().add_child(p)
	mi.reparent(p)
	return p


func _grip(t: KitCreature, hold: Dictionary) -> void:
	var g := TadGrip.new()
	g.body = t
	g.hold = hold
	(t.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(g)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.80, 0.86, 0.88)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.75)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	cam.make_current()
	_tad("tad", -1.05, 0.3, "talk")
	var pip := KartPip.new()
	pip.standing = true
	add_child(pip)
	_tad("tad_new", 0.95, -0.15, "talk")
	(_tad("tad_new", 1.95, -0.3, "talk").find_children("*", "Skeleton3D", true, false)[0].get_child(-1) as TadGrip).head = 1.25
	var a := _tad("tad_new", 6.0, 0.1, "idle")
	var b := _tad("tad_new", 12.0, 0.1, "idle")
	await get_tree().process_frame
	var spanner := _thing(a, args[1].path_join("spanner.glb"), [STEEL])
	var mug := _thing(b, args[1].path_join("mug.glb"), [Color(0.93, 0.87, 0.76), Color(0.25, 0.14, 0.08)])
	# The palm is 0.13 m from the wrist along the fingers; the tool lies a little out of it.
	var up := Vector3(0.28, 1.0, 0.0).normalized()
	var wrist := Vector3(-0.50, 1.25, 0.24)
	_grip(a, {"Right": {"at": wrist, "fingers": Vector3(0.15, 0, 1), "thumb": up, "curl": 0.85, "thumb_curl": 1.2},
		"Left": {"at": Vector3(0.40, 0.93, 0.05), "fingers": Vector3(-0.5, -0.5, 0.5), "thumb": Vector3(0, 0.4, 1), "curl": 0.9}})
	spanner.transform = Transform3D(Basis(Vector3.FORWARD, 0.27), wrist + Vector3(0.040, 0.0, 0.098))
	var cup := Vector3(-0.02, 1.02, 0.50)
	mug.position = cup
	_grip(b, {"Right": {"at": cup + Vector3(-0.125, 0.055, -0.115), "fingers": Vector3(0.12, 0, 1), "thumb": Vector3.UP, "curl": 0.55},
		"Left": {"at": cup + Vector3(0.175, 0.055, -0.10), "fingers": Vector3(-0.25, 0, 1), "thumb": Vector3.UP, "curl": 0.85}})
	for s: Array in [["both", Vector3(0.4, 1.3, 5.6), Vector3(0.4, 1.05, 0)], ["face", Vector3(0.62, 1.72, 1.7), Vector3(1.0, 1.66, 0)], ["back", Vector3(8.6, 1.4, 3.6), Vector3(6.0, 1.05, 0)],
			["spanner", Vector3(5.95, 1.6, 3.0), Vector3(5.95, 1.35, 0.2)], ["mug", Vector3(12.0, 1.6, 3.0), Vector3(12.0, 1.35, 0.2)],
			["spanner_side", Vector3(5.0, 1.5, 1.5), Vector3(5.55, 1.27, 0.35)], ["mug_top", Vector3(12.9, 1.8, 1.6), Vector3(12.0, 1.08, 0.4)]]:
		cam.look_at_from_position(s[1], s[2])
		# Needs --fixed-fps 60: undrawn frames are free. Remove if this ever gets GPU particles.
		RenderingServer.render_loop_enabled = false
		for i in 20: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join("c_%s.png" % s[0]))
	get_tree().quit()
