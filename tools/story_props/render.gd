extends Node3D
## Draws the small story pictures a painted screen stands on the ground, from simple shapes in the game's own toon look:
## the ice cream tub (Cutscene.PROPS "tub") and the drummer's log at the lily pad pool. No model or paid tool needed.
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 640x480 res://tools/story_props/render.tscn
## Writes assets/props/story/*.png with a see-through background. The footprint comes from footprint.py.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const OUT := "res://assets/props/story/"

var _view: SubViewport
var _cam: Camera3D


func _ready() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_8X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_cam)
	await _shoot("ice_cream_tub", _tub(), Vector2i(900, 900), 24.0)
	await _shoot("frog_log", _log(), Vector2i(1200, 660), 24.0)
	get_tree().quit()


func _mat(col: Color, line := 0.012) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("use_texture", false)
	m.set_shader_parameter("base_colour", col)
	if line > 0.0:
		var h := ShaderMaterial.new()
		h.shader = HULL
		h.set_shader_parameter("thickness", line)
		m.next_pass = h
	return m


## A round slab: bottom and top radius, height, standing on `y`.
func _round(on: Node3D, r0: float, r1: float, h: float, y: float, col: Color, line := 0.012, sides := 28) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = sides
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = _mat(col, line)
	mi.position.y = y + h * 0.5
	on.add_child(mi)
	return mi


func _ball(on: Node3D, r: float, at: Vector3, squash: float, col: Color, line := 0.012) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = _mat(col, line)
	mi.position = at
	mi.scale.y = squash
	on.add_child(mi)


## A catering tub: wide, straight-sided, a red band and a cream one, dented, the lid blown half off and ice cream
## heaped over the rim. Its size is the joke: it comes up to Pip's belly.
func _tub() -> Node3D:
	var t := Node3D.new()
	_round(t, 0.80, 0.86, 0.34, 0.0, Color("f6ead0"))
	_round(t, 0.87, 0.90, 0.34, 0.34, Color("d8453c"))
	_round(t, 0.90, 0.93, 0.34, 0.68, Color("f6ead0"))
	_round(t, 1.0, 1.0, 0.11, 0.98, Color("fff6e2"))
	# the Mouldworks' mark: a pink scoop on a cream disc
	var badge := Node3D.new()
	badge.position = Vector3(0, 0.51, 0.885)
	badge.rotation_degrees.x = 90.0
	t.add_child(badge)
	_round(badge, 0.27, 0.27, 0.03, 0.0, Color("fff6e2"), 0.008)
	_round(badge, 0.17, 0.17, 0.03, 0.02, Color("f08bb0"), 0.0)
	for at: Vector3 in [Vector3(-0.42, 1.12, 0.12), Vector3(0.36, 1.12, 0.22), Vector3(0.0, 1.16, -0.32), Vector3(-0.02, 1.14, 0.42)]:
		_ball(t, 0.46, at, 0.72, Color("fbeccb"))
	_ball(t, 0.5, Vector3(0.02, 1.42, 0.05), 0.8, Color("f49cbc"))
	_ball(t, 0.3, Vector3(0.12, 1.74, 0.02), 0.85, Color("f7aecb"))
	# drips over the rim
	for d: Array in [[-0.62, 0.15, 1.5], [-0.38, 0.12, 0.9], [0.34, 0.13, 1.2], [0.58, 0.16, 1.9]]:
		var x: float = d[0]
		_ball(t, d[1], Vector3(x, 1.0, sqrt(1.0 - x * x) - 0.05), d[2], Color("fbeccb"), 0.0)
	var lid := Node3D.new()
	lid.position = Vector3(1.02, 0.0, 0.42)
	lid.rotation_degrees = Vector3(12, 0, 68)
	t.add_child(lid)
	_round(lid, 1.0, 1.0, 0.1, 0.0, Color("d8453c")).position.x += 0.95
	_round(lid, 0.8, 0.8, 0.04, 0.09, Color("e96a5c"), 0.0).position.x += 0.95
	t.rotation_degrees = Vector3(0, -8, -4)
	return t


## A fallen trunk, mossy on top, a broken branch and a ring of toadstools: what the frog drums on.
func _log() -> Node3D:
	var t := Node3D.new()
	var trunk := Node3D.new()
	trunk.rotation_degrees = Vector3(0, 14, 90)
	trunk.position = Vector3(1.5, 0.42, 0)
	t.add_child(trunk)
	_round(trunk, 0.44, 0.40, 3.0, 0.0, Color("8a5f3c"), 0.014, 11)
	for b: Array in [[0.5, 20.0], [0.95, 75.0], [1.35, 35.0], [1.8, 80.0], [2.2, 25.0], [2.6, 60.0]]:   # cracks in the bark
		var a := deg_to_rad(b[1])
		var crack := _round(trunk, 0.03, 0.03, 0.42, b[0], Color("5c3a22"), 0.0, 6)
		crack.position.x = -0.41 * cos(a)
		crack.position.z = 0.41 * sin(a)
	for end: Array in [[-0.03, 0.44], [2.97, 0.40]]:
		_round(trunk, end[1] * 0.93, end[1] * 0.93, 0.06, end[0], Color("e0bd86"), 0.01, 11)
		_round(trunk, end[1] * 0.62, end[1] * 0.62, 0.075, end[0] - 0.0075, Color("c99a62"), 0.0, 11)
		_round(trunk, end[1] * 0.3, end[1] * 0.3, 0.09, end[0] - 0.015, Color("e0bd86"), 0.0, 11)
	for m: Array in [[-0.85, 0.42], [-0.35, 0.5], [0.25, 0.46], [0.8, 0.36]]:
		_ball(t, m[1], Vector3(m[0], 0.72, -float(m[0]) * 0.25), 0.34, Color("7fa844"), 0.01)
	var twig := Node3D.new()
	twig.position = Vector3(-0.95, 0.62, 0.3)
	twig.rotation_degrees = Vector3(38, 0, 24)
	t.add_child(twig)
	_round(twig, 0.13, 0.09, 0.42, 0.0, Color("8a5f3c"), 0.012, 8)
	_round(twig, 0.075, 0.075, 0.03, 0.41, Color("e0bd86"), 0.0, 8)
	for s: Array in [[1.02, 0.17, 0.62], [1.22, 0.12, 0.5], [0.86, 0.1, 0.7]]:
		var stool := Node3D.new()
		stool.position = Vector3(s[0], 0, s[2])
		t.add_child(stool)
		_round(stool, s[1] * 0.35, s[1] * 0.3, s[1] * 1.5, 0.0, Color("f4e8d0"), 0.008, 10)
		_ball(stool, s[1], Vector3(0, s[1] * 1.5, 0), 0.62, Color("d8583c"), 0.008)
	return t


func _shoot(name_: String, thing: Node3D, px: Vector2i, pitch: float) -> void:
	_view.size = px
	_view.add_child(thing)
	var box := AABB()
	for mi: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		box = mi.global_transform * mi.get_aabb() if box.size == Vector3.ZERO else box.merge(mi.global_transform * mi.get_aabb())
	var mid := box.get_center()
	var p := deg_to_rad(pitch)
	_cam.size = maxf(box.size.y * cos(p) + box.size.z * sin(p), box.size.x * px.y / px.x) * 1.12
	_cam.look_at_from_position(mid + Vector3(0, sin(p), cos(p)) * 10.0, mid)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _view.get_texture().get_image()
	img = img.get_region(img.get_used_rect())
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	img.save_png(OUT + name_ + ".png")
	print("%s %s" % [name_, img.get_size()])
	thing.free()
