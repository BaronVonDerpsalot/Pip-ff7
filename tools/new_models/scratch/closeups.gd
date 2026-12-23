extends Node
## Close looks at what look.gd can't reach: `-- --what=platformer|piano|glade|shroom|grim|black --out=/tmp/x`.

const PLACE := "res://scenes/wickwater_3d.tscn"
const GLADE := Vector2(334.72, -16.36)
var out := "/tmp/x"
var chapter := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var what := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--what="):
			what = a.trim_prefix("--what=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	get_tree().current_scene = null
	await call(what)
	get_tree().quit()


func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [out, tag], 0.88)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func platformer() -> void:
	get_tree().change_scene_to_file("res://scenes/minigames/pip_platformer.tscn")
	await get_tree().scene_changed
	var g := get_tree().current_scene
	for i in 60:
		var ev := InputEventAction.new()
		ev.action = "talk"
		ev.pressed = i % 12 < 6
		Input.parse_input_event(ev)
		await get_tree().process_frame
	print("walkers ", g._walkers.size(), " secret ", g.level.secret)
	for i in mini(3, g._walkers.size()):
		var w: Dictionary = g._walkers[i]
		g.pos = w["pos"] + Vector2(-2.5, 4.0)
		g._cam_pos = w["pos"]
		await _wait(12)
		await _snap("w%d" % i)
	g.pos = Vector2(g.level.secret) + Vector2(1.5, 0.0)
	await _wait(3)
	await _snap("secret")


func _town(at: Vector2) -> Node3D:
	GameState.reset()
	for flag: String in ["lm_welcomed", "firefly_joined"]:
		GameState.set_flag(flag, true)
	if chapter != "":
		StorySpine.jump(chapter)
	get_tree().change_scene_to_file(PLACE)
	await get_tree().scene_changed
	var w := get_tree().current_scene as Node3D
	w.get("_story").set("links_on", false)
	var pip: Node3D = w.get("_pip")
	pip.position = Vector3(at.x, w.call("_ground_y", at.x, at.y), at.y)
	get_viewport().disable_3d = true
	for i in 400:
		await get_tree().process_frame
		if i > 20 and (w.get("_chunks") as Dictionary).values().all(func(c: Dictionary) -> bool: return c["state"] in ["ready", "none"]):
			break
	get_viewport().disable_3d = false
	await _wait(3)
	return w


func glade() -> void:
	chapter = "wk_tutorial"
	var w := await _town(GLADE + Vector2(6, 6))
	var g := w.find_children("*", "BluebellGlade", true, false)
	print("glades ", g.size())
	if g.is_empty():
		return
	var c := (g[0] as Node3D)
	var at: Vector3 = c.global_position
	if at.length() < 1.0:
		at = Vector3(GLADE.x, w.call("_ground_y", GLADE.x, GLADE.y), GLADE.y)
	w.set("_cam_follow", false)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.make_current()
	c.set_process(false)
	c.call("_show", 1.0)
	at = (c.get("_figure") as Node3D).global_position
	for i in 3:
		var a: float = [0.6, 2.4, 0.6][i]
		var far: float = [7.0, 7.0, 3.0][i]
		cam.look_at_from_position(at + Vector3(sin(a) * far, far * 0.3 + 0.6, cos(a) * far), at + Vector3(0, 0.7, 0))
		await _wait(4)
		await _snap("g%d" % i)


func piano() -> void:
	var w := await _town(Vector2(262, -10))
	var at := Vector3(262, w.call("_ground_y", 262.0, -10.0), -10)
	var night := NightPiano.bring(w, at, 20.0)
	await _wait(20)
	await _snap("p0")
	night.sit()
	await _wait(20)
	await _snap("p1")
	night.play()
	await _wait(40)
	await _snap("p2")
	await _wait(20)
	await _snap("p3")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(at + Vector3(1.4, 2.2, 1.6), at + Vector3(0, 0.8, 0))
	await _wait(2)
	await _snap("p4")
	cam.look_at_from_position(at + Vector3(-3.2, 1.6, -2.6), at + Vector3(0, 0.8, 0))
	await _wait(2)
	await _snap("p5")
	pip_out(w)
	cam.look_at_from_position(at + night.piano.global_basis.z * -1.4 + Vector3(0, 1.9, 0), at + Vector3(0, 0.6, 0))
	await _wait(2)
	await _snap("p6")
	cam.look_at_from_position(at + night.piano.global_basis.z * 1.4 + Vector3(0, 1.9, 0), at + Vector3(0, 0.6, 0))
	await _wait(2)
	await _snap("p7")


func pip_out(w: Node) -> void:
	(w.get("_pip") as Node3D).visible = false


func shroom() -> void:
	var w := await _town(Vector2(-6, 2))
	var pip: Node3D = w.get("_pip")
	w.set("_cam_follow", false)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(pip.position + Vector3(1.4, 1.3, 4.6), pip.position + Vector3(0.9, 0.7, 0))
	var names := ["Mushroom soldier", "Mushroom, green", "Mushroom king", "Mushroom, purple"]
	for i in 4:
		ClipStage.who = names[i]
		ClipStage.clip = ["scheme", "chest_pound", "slam", "sneak"][i]
		ClipStage.show(pip)
		await _wait(14)
		await _snap("m%d" % i)
	ClipStage.clear()
	ClipStage.clip = "cheer"
	var at := pip.position + Vector3(0, 0, -3)
	cam.look_at_from_position(pip.position + Vector3(0, 6, 12), at)
	ClipStage.everyone(w, pip)
	await _wait(9)
	await _snap("all")


## The twelve grim mushrooms in two rows, five rounds of clips, no two alike in a round.
func grim() -> void:
	var w := await _town(Vector2(-6, 2))
	var pip: Node3D = w.get("_pip")
	w.set("_cam_follow", false)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(pip.position + Vector3(0, 1.5, 8.2), pip.position + Vector3(0, 0.85, -0.6))
	var ids := ["shroom_priest", "shroom_brute", "shroom_warlord", "shroom_butcher", "shroom_captain", "shroom_jailer",
		"shroom_stalker", "minion_sporeling", "minion_bonecap", "minion_rotcap", "minion_mouldling", "shroom_witch"]
	var clips: Array[String] = []
	for f: String in KitCreature.CLIP_FILES:
		if f.contains("mean") or f.contains("fight"):
			for n in (KitCreature._open_clips(f, false)[1] as AnimationPlayer).get_animation_list():
				clips.append(String(n))
	for n: Node in w.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var fly: Variant = w.get("_firefly")
	if fly is Node3D:
		(fly as Node3D).visible = false
	pip.position += Vector3(-1.2, 0, 1.6)
	var kcs: Array[KitCreature] = []
	for i in ids.size():
		var kc := KitCreature.new()
		kc.creature = ids[i]
		kc.height = ClipStage.TALL[ids[i]]
		kc.walking = true
		kc.action = "lurch" if i % 2 == 0 else "scheme"
		w.add_child(kc)
		kc.position = pip.position + (Vector3(-4.0 + 2.0 * i, 0, -3.6) if i < 5 else Vector3(-4.2 + 1.4 * (i - 5), 0, -1.4))
		kcs.append(kc)
	for round in 5:
		for i in kcs.size():
			kcs[i].action = clips[(round * 7 + i * 3) % clips.size()]
		await _wait(9)
		await _snap("g%d" % round)


func black() -> void:
	var w := await _town(Vector2(-69, 26))
	for n: Node in w.find_children("*", "Node3D", true, false):
		var at := (n as Node3D).global_position
		if Vector2(at.x + 70.5, at.z - 23.5).length() < 3.5 and n.scene_file_path != "":
			print("NEAR ", n.scene_file_path, " ", at, " ", n.get_parent().name, " tint ", n.get_meta_list())
