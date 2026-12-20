extends Node
## Close-range haze probe (needs a display: xvfb-run godot --path . res://tools/haze_probe/probe.tscn -- --out=<dir>).
## Puts the Wickwater camera at several distances from Pip on the same line, with the atmosphere on, and prints the
## picture's mean brightness and contrast for each. The look must stay the same as the camera comes in: a drop in
## contrast at close range is the milky haze (the fog gradient's repeating lookup, fixed in look3d_fog_gradient.gdshader). Optional: --no-atmos, --light=<preset>.

var fails := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1


func _stats(img: Image) -> Vector2:
	img.resize(160, 90)
	var n := 0.0
	var sum := 0.0
	var sum2 := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := c.get_luminance()
			sum += l
			sum2 += l * l
			n += 1.0
	var m := sum / n
	return Vector2(m, sqrt(maxf(sum2 / n - m * m, 0.0)))


func _ready() -> void:
	var out := ""
	var atmos := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a == "--no-atmos":
			atmos = false
	var scene := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(scene)
	for i in 4:
		await get_tree().process_frame
	get_tree().current_scene = scene
	for i in 40:
		await get_tree().process_frame
	if atmos:
		var node := Look3DAtmosphere.new()
		scene.add_child(node)
	for i in 20:
		await get_tree().process_frame
	scene.set("_cam_follow", false)
	var pip := scene.get("_pip") as Node3D
	var cam := scene.get("_cam") as Camera3D
	var target := pip.position + Vector3(0, 1.0, 0)
	var pitch := deg_to_rad(50.0)
	var results := {}
	for d in [17.0, 10.0, 7.0, 5.0, 4.0]:
		cam.position = target + Vector3(0, sin(pitch), cos(pitch)) * d
		cam.look_at(target, Vector3.UP)
		for i in 6:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		if out != "":
			img.save_png("%s/haze_%02d.png" % [out, int(d)])
		var s := _stats(img)
		results[d] = s
		print("PROBE distance %4.1f m: mean brightness %.3f, contrast %.3f" % [d, s.x, s.y])
	# The scene itself gets plainer as the camera comes down onto the paving (about 0.18 contrast with no atmosphere at
	# 4 m); the haze bug took it to 0.10. 0.15 separates the two.
	for d in [10.0, 7.0, 5.0, 4.0]:
		var s: Vector2 = results[d]
		check(s.y >= 0.15, "contrast at %.0f m stays at 0.15 or more, no milky haze (%.3f)" % [d, s.y])
	print("PROBE RESULT ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)
