extends Node
## Fog-overlay probe (THE: atmosphere hid door labels and beacons). Needs a display:
##   xvfb-run godot --path . res://tools/fog_overlay_probe/probe.tscn -- --out=<dir>
## Builds Wickwater with the atmosphere on, drops a test door (frame, label, light beam) 45 m in front of the camera,
## takes the picture with and without the door and checks that the door changed the pixels where it stands. When the
## gradient-fog quad paints over the door, the two pictures are the same.

var fails := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


## Average colour change over a region. Averaging first washes out the paper grain, which differs every frame.
func _diff(a: Image, b: Image, r: Rect2i) -> float:
	var ma := Vector3.ZERO
	var mb := Vector3.ZERO
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			ma += Vector3(ca.r, ca.g, ca.b)
			mb += Vector3(cb.r, cb.g, cb.b)
	var n := float(r.size.x * r.size.y)
	return ((ma - mb) / n).abs().length()


func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var scene := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(scene)
	for i in 4:
		await get_tree().process_frame
	get_tree().current_scene = scene
	for i in 40:
		await get_tree().process_frame
	scene.add_child(Look3DAtmosphere.new())
	for i in 20:
		await get_tree().process_frame
	scene.set("_cam_follow", false)
	var cam := scene.get("_cam") as Camera3D
	var pip := scene.get("_pip") as Node3D
	cam.global_position = pip.global_position + Vector3(0, 6, 8)
	cam.look_at(pip.global_position + Vector3(0, 6, -40), Vector3.UP)
	var before := scene.get_child_count()
	var spot := cam.global_position + (-cam.global_basis.z) * 45.0
	spot.y = pip.global_position.y
	scene.call("_door", "PROBE DOOR", spot, "none")
	var mine: Array[Node] = []
	var kids := scene.get_children()
	for i in range(before, kids.size()):
		mine.append(kids[i])
	check(mine.size() >= 2, "test door built %d nodes" % mine.size())
	for i in 8:
		await get_tree().process_frame
	var with_door := get_viewport().get_texture().get_image()
	for n in mine:
		(n as Node3D).visible = false
	for i in 8:
		await get_tree().process_frame
	var without := get_viewport().get_texture().get_image()
	if out != "":
		with_door.save_png("%s/with_door.png" % out)
		without.save_png("%s/without_door.png" % out)
	for i in 8:
		await get_tree().process_frame
	var without2 := get_viewport().get_texture().get_image()
	var sz := with_door.get_size()
	# The beam is a thin tall column straight above the door, up in the sky (the paper grain and clouds move a little
	# between frames, so the door must beat the frame-to-frame noise by a wide margin).
	var strip := Rect2i(sz.x / 2 - 8, sz.y / 12, 16, sz.y / 3)
	var d := _diff(with_door, without, strip)
	var noise := _diff(without2, without, strip)
	print("PROBE beam strip: change with door %.4f, frame-to-frame noise %.4f" % [d, noise])
	check(d >= 0.02 and d >= 4.0 * noise, "door beam shows through the fog (%.4f vs noise %.4f)" % [d, noise])
	print("PROBE RESULT ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)
