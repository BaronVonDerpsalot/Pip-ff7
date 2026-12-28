extends "res://scripts/towns/the_divide.gd"
## Pictures of The Divide's look (THE-358), drawing only what is kept.
##   xvfb-run ... scratch/divide_richer/views.tscn -- --out=<dir> [--only=a,b] [--light=dusk|night]
##   "signs" is the nearest three cards with writing on, from 4 m
## Each: where Pip stands and the way he looks, or where the camera is and what it looks at.
const VIEWS := [
	["arrive", Vector2(74, 192), -0.45], ["west", Vector2(37, 125), 0.25], ["halfway", Vector2(58, 136), -1.5], ["fall", Vector2(106, 17), -1.15],
	["fall_near", Vector3(121, 4.5, 14), Vector3(127, 6, 5)], ["foot", Vector3(117, 5.5, 22), Vector3(121, 2.0, 13)], ["lily", Vector2(160, 82), -0.5], ["quay", Vector2(156, 176), 0.6], ["bluff", Vector2(120, 78), -0.4],
	["over_west", Vector3(75, 30, 165), Vector3(35, 0, 110)], ["over_east", Vector3(130, 30, 165), Vector3(185, 0, 100)],
	["walk1", Vector2(150, 90), 2.2], ["walk2", Vector2(143, 95), 2.2], ["houses", Vector3(139, 9, 118), Vector3(160, 1, 100)], ["houses2", Vector3(172, 9, 118), Vector3(186, 2, 96)],
	["trees", Vector3(150, 9, 95), Vector3(120, 4, 200)]]

var light := ""


func _raise() -> void:
	await super()
	var out := "/tmp/dr"
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		if a.begins_with("--light="):
			light = a.trim_prefix("--light=")
	_go.call_deferred(out, only)


func _go(out: String, only: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps: only the frames that are kept are drawn
	await _settle()
	if light != "":
		var d := TownDusk.new(self)
		add_child(d)
		d.turn(light)
	var views := VIEWS.duplicate()
	if only.has("signs"):
		for l: Label3D in find_children("*", "Label3D", true, false).slice(0, 400):
			if l.text.length() > 3 and views.filter(func(x: Array) -> bool: return String(x[0]).begins_with("signs")).size() < 40:
				var p := l.global_position
				var way := l.global_basis.z * 3.5 if l.billboard == BaseMaterial3D.BILLBOARD_DISABLED else Vector3(2.0, 0.3, 3.0)
				views.append(["signs%d" % views.size(), p + way + Vector3(0, 0.3, 0), p])
				print("SIGN %d %s '%s' %s" % [views.size() - 1, l.font.get_font_name() if l.font != null else "-", l.text.left(30).replace("\n", " "), l.is_visible_in_tree()])
	for v: Array in views:
		if not only.is_empty() and not only.has(v[0]) and not only.has(String(v[0]).rstrip("0123456789")):
			continue
		_said.text = ""
		_hint.visible = false
		var eye := v[1] is Vector3
		var at := Vector2(v[1].x, v[1].z) if eye else v[1] as Vector2
		set_process(not eye)
		set_physics_process(not eye)
		if not eye:
			put_pip(at)
			_yaw = v[2]
			pip.look.rotation.y = _yaw + PI
			await _settle()
			_follow(1.0, true)
		else:
			cam.look_at_from_position(v[1], v[2])
			folk.tick(0.1, cam, pip.position)
		if grass != null:
			grass.tick(at, 60000000)
		RenderingServer.render_loop_enabled = true
		await _snap(out, v[0])
		print("VIEW %s: %.2f M triangles, %d draws, tufts %d" % [v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), grass.in_view(cam)])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
