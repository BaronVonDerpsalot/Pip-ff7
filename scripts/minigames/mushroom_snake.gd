extends Node3D
## Minigame prototype (Later: Minigames, throwaway): the mushroom-trip snake. Pip eats a mushroom, the camera
## pulls out and up, and he plays a real 3D game of snake with ice creams as the dots. The snake is made from
## what exists, with no Blender: Pip's live model (pip_live.glb) is the head, round segments in his colour are
## the body and a cream pom-pom ends the tail. The ground swims and shifts colour, for the trip.
## Not part of the game: open scenes/minigames/mushroom_snake.tscn and run it (F6).
## Controls: move_* (stick, d-pad, WASD, arrows) steer; after a crash, talk or fart starts again.

const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW_TEX := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")

## Cells across and deep.
@export var grid := Vector2i(15, 13)
## Seconds per step at the start, the fastest it gets, and how much quicker each ice cream makes it.
@export var step_time := 0.22
@export var min_step_time := 0.09
@export var speed_up := 0.006
## Segments the snake starts with behind his head.
@export var start_length := 3
## Seconds of the intro (eat the mushroom, pull out and up). 0 skips it.
@export var intro_time := 2.4

const CELL := 1.0
const PIP_HEIGHT_IN_CELLS := 1.6

var _rng := RandomNumberGenerator.new()
var _cells: Array[Vector2i] = []        # head first
var _prev: Array[Vector2i] = []         # where each segment was last step, for smooth motion
var _dir := Vector2i(1, 0)
var _queued: Array[Vector2i] = []
var _timer := 0.0
var _playing := false
var _dead := false
var _score := 0
var _best := 0
var _treat := Vector2i(-1, -1)

var _head: Node3D
var _head_anim: AnimationPlayer
var _segments: Array[MeshInstance3D] = []
var _pom: MeshInstance3D
var _ice: Node3D
var _camera: Camera3D
var _ground_mat: ShaderMaterial
var _env: Environment
var _label: Label
var _big: Label
var _seg_mesh: SphereMesh
var _seg_mat: ShaderMaterial
var _hull: ShaderMaterial
var _time := 0.0


func _ready() -> void:
	_rng.randomize()
	_build_world()
	_build_ui()
	_reset()
	if intro_time > 0.0:
		_intro()
	else:
		_camera_to_game(0.0)
		_playing = true


func _build_world() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.35, 0.2, 0.45)
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)

	# The board: a swimming, hue-cycling meadow, with a low hedge of mushrooms for walls.
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(grid.x + 6, grid.y + 6) * CELL
	plane.subdivide_width = 60
	plane.subdivide_depth = 60
	ground.mesh = plane
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = _trip_shader()
	_ground_mat.set_shader_parameter("grid", Vector2(grid))
	ground.material_override = _ground_mat
	add_child(ground)

	for x in range(-1, grid.x + 1):
		_wall_mushroom(Vector2i(x, -1))
		_wall_mushroom(Vector2i(x, grid.y))
	for y in range(0, grid.y):
		_wall_mushroom(Vector2i(-1, y))
		_wall_mushroom(Vector2i(grid.x, y))

	_hull = ShaderMaterial.new()
	_hull.shader = HULL

	# Head: Pip himself, dressed as in game (toon fill, hull lines), walking on the spot.
	_head = MODEL.instantiate() as Node3D
	add_child(_head)
	var s := PIP_HEIGHT_IN_CELLS * CELL / 4.82
	_head.scale = Vector3.ONE * s
	_hull.set_shader_parameter("thickness", 0.035 / s)
	_dress_pip(_head)
	_head_anim = _head.get_node("AnimationPlayer") as AnimationPlayer
	_head_anim.get_animation("pip_walk").loop_mode = Animation.LOOP_LINEAR

	# Body: round segments in Pip's own orange, sampled from his texture so it matches.
	_seg_mesh = SphereMesh.new()
	_seg_mesh.radius = 0.36 * CELL
	_seg_mesh.height = 0.66 * CELL
	_seg_mat = _toon(_pip_colour())
	var seg_hull := ShaderMaterial.new()
	seg_hull.shader = HULL
	seg_hull.set_shader_parameter("thickness", 0.035)
	_seg_mat.next_pass = seg_hull

	_pom = MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.26 * CELL
	pm.height = 0.52 * CELL
	_pom.mesh = pm
	var pom_mat := _toon(Color(1.0, 0.95, 0.85))
	pom_mat.next_pass = seg_hull
	_pom.material_override = pom_mat
	add_child(_pom)

	_ice = _ice_cream()
	add_child(_ice)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	UIStyle.menu_font_on(_label)
	_label.position = Vector2(40, 30)
	_label.add_theme_font_size_override("font_size", 44)
	_label.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.2))
	_label.add_theme_constant_override("outline_size", 10)
	layer.add_child(_label)
	_big = Label.new()
	UIStyle.menu_font_on(_big)
	_big.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.add_theme_font_size_override("font_size", 72)
	_big.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.2))
	_big.add_theme_constant_override("outline_size", 16)
	layer.add_child(_big)


func _reset() -> void:
	_cells.clear()
	var start := Vector2i(grid.x / 2 - 2, grid.y / 2)
	for i in start_length + 1:
		_cells.append(start - Vector2i(i, 0))
	_prev = _cells.duplicate()
	_dir = Vector2i(1, 0)
	_queued.clear()
	_score = 0
	_dead = false
	_timer = 0.0
	for seg in _segments:
		seg.queue_free()
	_segments.clear()
	for i in _cells.size() - 1:
		_add_segment()
	_place_treat()
	_big.text = ""
	_update_label()
	_place_snake(1.0)


func _intro() -> void:
	# Pip stands big in the middle, a mushroom pops up, he gulps it and the camera pulls out and up.
	var mid := _world(Vector2i(grid.x / 2, grid.y / 2))
	_camera.position = mid + Vector3(0, 1.6, 4.0)
	_camera.look_at(mid + Vector3(0, 0.6, 0))
	_head.position = mid
	_head.rotation.y = 0.0
	_head.scale *= 2.2
	_pom.visible = false
	for seg in _segments:
		seg.visible = false
	var shroom := _mushroom()
	shroom.position = mid + Vector3(0.0, 0.0, 1.1)
	shroom.scale = Vector3.ONE * 0.01
	add_child(shroom)
	_big.text = "Pip found a funny mushroom..."
	var t := create_tween()
	t.tween_property(shroom, "scale", Vector3.ONE * 1.4, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35)
	t.tween_property(shroom, "position", mid + Vector3(0, 0.9, 0.3), 0.25)
	t.parallel().tween_property(shroom, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(shroom.queue_free)
	t.tween_callback(func() -> void: _big.text = "...whoa.")
	t.tween_property(_head, "scale", _head.scale / 2.2, intro_time * 0.4)
	t.parallel().tween_method(_camera_to_game, 0.0, 1.0, intro_time * 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		_pom.visible = true
		for seg in _segments:
			seg.visible = true
		_big.text = ""
		_playing = true)


## Moves the camera between the close-up (0) and the game's high three-quarter view (1).
func _camera_to_game(k: float) -> void:
	var mid := _world(Vector2i(grid.x / 2, grid.y / 2))
	var close_at := mid + Vector3(0, 1.6, 4.0)
	var far_at := mid + Vector3(0, grid.y * 1.15, grid.y * 0.62)
	_camera.position = close_at.lerp(far_at, k)
	_camera.look_at(mid + Vector3(0, 0.6 * (1.0 - k), -0.4 * k))


func _unhandled_input(event: InputEvent) -> void:
	if _dead and (event.is_action_pressed("talk") or event.is_action_pressed("fart")):
		_reset()
		_playing = true
		return
	var want := Vector2i.ZERO
	if event.is_action_pressed("move_left"):
		want = Vector2i(-1, 0)
	elif event.is_action_pressed("move_right"):
		want = Vector2i(1, 0)
	elif event.is_action_pressed("move_up"):
		want = Vector2i(0, -1)
	elif event.is_action_pressed("move_down"):
		want = Vector2i(0, 1)
	if want == Vector2i.ZERO or event.is_echo():
		return
	# Queue up to two turns, so a quick left-then-up doesn't get lost between steps; never turn back on himself.
	var last := _queued[-1] if not _queued.is_empty() else _dir
	if want != last and want != -last and _queued.size() < 2:
		_queued.append(want)


func _process(delta: float) -> void:
	_time += delta
	_ground_mat.set_shader_parameter("trip", minf(1.0, 0.55 + _score * 0.05))
	_env.background_color = Color.from_hsv(fmod(0.75 + _time * 0.03, 1.0), 0.55, 0.35)
	_ice.rotation.y += delta * 2.0
	_ice.position.y = 0.08 + sin(_time * 4.0) * 0.08
	_head_anim.play("pip_walk")
	_head_anim.speed_scale = 1.6 if _playing else 0.0
	if not _playing or _dead:
		return
	var current := maxf(min_step_time, step_time - _score * speed_up)
	_timer += delta
	if _timer >= current:
		_timer -= current
		_step()
	_place_snake(_timer / current)


func _step() -> void:
	if not _queued.is_empty():
		_dir = _queued.pop_front()
	var next := _cells[0] + _dir
	var grows := next == _treat
	var body := _cells.slice(0, _cells.size() - (0 if grows else 1))
	if next.x < 0 or next.y < 0 or next.x >= grid.x or next.y >= grid.y or body.has(next):
		_crash()
		return
	_prev = _cells.duplicate()
	_cells.push_front(next)
	if grows:
		_prev.append(_prev[-1])  # the new tail grows out of the old one
		_score += 1
		_add_segment()
		_place_treat()
		_pop(_head)
	else:
		_cells.pop_back()
	_update_label()


func _crash() -> void:
	_dead = true
	_best = maxi(_best, _score)
	_update_label()
	_big.text = "Pip sobers up.\n%d ice creams\n\n(talk or fart to go again)" % _score
	var t := create_tween()
	t.tween_property(_head, "rotation:z", 0.5, 0.15)
	t.tween_property(_head, "rotation:z", -0.5, 0.15)
	t.tween_property(_head, "rotation:z", 0.0, 0.1)


func _place_snake(k: float) -> void:
	var points: Array[Vector3] = []
	for i in _cells.size():
		var from := _world(_prev[mini(i, _prev.size() - 1)])
		points.append(from.lerp(_world(_cells[i]), clampf(k, 0.0, 1.0)))
	_head.position = points[0]
	_head.rotation.y = rotate_toward(_head.rotation.y, atan2(float(_dir.x), float(_dir.y)), 0.35)
	for i in _segments.size():
		var p := points[i + 1]
		var wobble := sin(_time * 8.0 - i * 0.8) * 0.06
		_segments[i].position = p + Vector3(0, 0.33 + wobble, 0)
		var shrink := 1.0 - 0.35 * float(i) / maxf(1.0, _segments.size())
		_segments[i].scale = Vector3.ONE * shrink
	var tail := points[-1]
	var before := points[-2] if points.size() > 1 else tail + Vector3(1, 0, 0)
	_pom.position = tail + (tail - before).normalized() * 0.45 * CELL + Vector3(0, 0.3, 0)


func _add_segment() -> void:
	var seg := MeshInstance3D.new()
	seg.mesh = _seg_mesh
	seg.material_override = _seg_mat
	add_child(seg)
	_segments.append(seg)


func _place_treat() -> void:
	var free: Array[Vector2i] = []
	for y in grid.y:
		for x in grid.x:
			var c := Vector2i(x, y)
			if not _cells.has(c):
				free.append(c)
	_treat = free[_rng.randi() % free.size()]
	var at := _world(_treat)
	_ice.position = Vector3(at.x, 0.0, at.z)
	_pop(_ice)


func _pop(node: Node3D) -> void:
	var base := node.scale
	var t := create_tween()
	t.tween_property(node, "scale", base * 1.3, 0.06)
	t.tween_property(node, "scale", base, 0.1)


func _update_label() -> void:
	_label.text = "Ice creams: %d     Best: %d" % [_score, maxi(_best, _score)]


func _world(c: Vector2i) -> Vector3:
	return Vector3((c.x - (grid.x - 1) * 0.5) * CELL, 0.0, (c.y - (grid.y - 1) * 0.5) * CELL)


func _ice_cream() -> Node3D:
	var root := Node3D.new()
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.0
	cm.height = 0.5
	cone.mesh = cm
	cone.position.y = 0.25
	cone.material_override = _toon(Color(0.86, 0.62, 0.32))
	root.add_child(cone)
	var colours := [Color(1.0, 0.65, 0.75), Color(0.6, 0.9, 0.7), Color(1.0, 0.95, 0.8)]
	for i in 2:
		var scoop := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.2
		sm.height = 0.4
		scoop.mesh = sm
		scoop.position.y = 0.55 + i * 0.26
		scoop.material_override = _toon(colours[i])
		root.add_child(scoop)
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", 0.025)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		(mi.material_override as ShaderMaterial).next_pass = hull
	return root


func _mushroom() -> Node3D:
	var root := Node3D.new()
	var stalk := MeshInstance3D.new()
	var st := CylinderMesh.new()
	st.top_radius = 0.09
	st.bottom_radius = 0.12
	st.height = 0.3
	stalk.mesh = st
	stalk.position.y = 0.15
	stalk.material_override = _toon(Color(0.97, 0.93, 0.85))
	root.add_child(stalk)
	var cap := MeshInstance3D.new()
	var cp := SphereMesh.new()
	cp.radius = 0.24
	cp.height = 0.24
	cp.is_hemisphere = true
	cap.mesh = cp
	cap.position.y = 0.28
	cap.material_override = _toon(Color(0.88, 0.18, 0.15))
	root.add_child(cap)
	for i in 4:
		var dot := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 0.04
		dm.height = 0.08
		dot.mesh = dm
		var a := i * TAU / 4.0 + 0.4
		dot.position = Vector3(cos(a) * 0.15, 0.4, sin(a) * 0.15)
		dot.material_override = _toon(Color.WHITE)
		root.add_child(dot)
	return root


func _wall_mushroom(c: Vector2i) -> void:
	var m := _mushroom()
	m.position = _world(c)
	m.scale = Vector3.ONE * _rng.randf_range(1.2, 1.9)
	m.rotation.y = _rng.randf() * TAU
	add_child(m)


func _toon(colour: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("use_texture", false)
	mat.set_shader_parameter("base_colour", colour)
	return mat


## Pip's base colour: the median of his body texture by brightness, which skips the unused dark corners of the
## UV layout and the lighter belly oval.
func _pip_colour() -> Color:
	var img := BODY_TEX.get_image()
	if img.is_compressed():
		img.decompress()
	var picks: Array[Color] = []
	for y in range(0, img.get_height(), 16):
		for x in range(0, img.get_width(), 16):
			var c := img.get_pixel(x, y)
			if c.get_luminance() > 0.2:
				picks.append(c)
	picks.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return picks[picks.size() / 2] if not picks.is_empty() else Color(0.95, 0.6, 0.45)


## Pip's toon fill and hull lines, as PipLive3D dresses him (eyes flat, brows their own texture).
func _dress_pip(node: Node) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat_name := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if mat_name.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif mat_name == "pip_brow":
				mat.set_shader_parameter("base_tex", BROW_TEX)
			else:
				mat.set_shader_parameter("base_tex", BODY_TEX)
				mat.next_pass = _hull
			mi.set_surface_override_material(i, mat)


func _trip_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform vec2 grid = vec2(15.0, 13.0);
uniform float trip = 0.3;
varying vec3 wpos;
vec3 hsv(float h, float s, float v) {
	vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float inside = step(abs(w.x), grid.x * 0.5) * step(abs(w.z), grid.y * 0.5);
	VERTEX.y += (1.0 - inside) * sin(w.x * 1.3 + TIME * 1.5) * sin(w.z * 1.1 + TIME) * 0.25 * trip;
	wpos = w;
}
void fragment() {
	vec2 p = wpos.xz;
	float swirl = sin(length(p) * 1.4 - TIME * 1.8 + atan(p.y, p.x) * 3.0);
	vec2 cell = floor(p + grid * 0.5);
	float check = mod(cell.x + cell.y, 2.0);
	vec3 meadow = mix(vec3(0.42, 0.66, 0.3), vec3(0.36, 0.6, 0.27), check);
	vec3 rainbow = hsv(fract(TIME * 0.05 + length(p) * 0.04 + swirl * 0.05), 0.7, 0.9);
	vec3 col = mix(meadow, rainbow, trip * (0.5 + 0.2 * swirl));
	bool inside = abs(p.x) < grid.x * 0.5 && abs(p.y) < grid.y * 0.5;
	ALBEDO = inside ? col : col * 0.55;
}
"""
	return sh
