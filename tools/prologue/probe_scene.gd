extends SceneTree
## Cloud probe: runs one scene with the properties given as key=value after `--` and saves a screenshot every N
## frames. Usage (xvfb, see probe_shots.gd): -s tools/prologue/probe_scene.gd -- <scene> <out dir> <every N frames>
##   <max frames> [prop=value ...]   (values: true, false, numbers, else text)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var scene := load(a[0]) as PackedScene
	var out := a[1]
	var every := int(a[2])
	var limit := int(a[3])
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var node := scene.instantiate()
	for i in range(4, a.size()):
		var kv := a[i].split("=")
		var v: Variant = kv[1]
		if kv[1] == "true" or kv[1] == "false":
			v = kv[1] == "true"
		elif kv[1].is_valid_float():
			v = float(kv[1])
		node.set(kv[0], v)
	root.add_child(node)
	var n := 0
	for f in limit:
		await process_frame
		if f % every == 0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(640, 360)
			img.save_png("%s/f%04d.png" % [out, n])
			n += 1
		if not is_instance_valid(node):
			break
	quit()
