class_name MarshArrival3D
extends PrologueOverworld
## The game's first playable moment, straight out of the fakeout (THE-88, THE-241): the pixels peel away and the camera
## is skimming a sunlit marsh, rises over the reeds, finds Pip, and the real title comes up. Then Pip can run about, and
## the first-land lines play. Walking into the glow at the far end hands on to the painted marsh (`NEXT_SCENE`).
## No gate, no Wickwater houses and no Firefly (she catches up later in the Prologue).

const NEXT_SCENE := "res://scenes/screens/m1_arrival_morning_01.tscn"
const FIRST_LAND := "pr_first_land"
const EXIT_Z := -30.0
const EXIT_REACH := 3.6
## The opening shot: seconds the camera takes, and where it flies, as offsets from Pip (the last is the chase camera).
const SHOT_TIME := 9.0
const SHOT_FROM: Array[Vector3] = [Vector3(-13.0, 0.9, -34.0), Vector3(-9.0, 1.4, -17.0), Vector3(-5.5, 2.6, 3.0), Vector3(0.0, 4.6, 8.6)]
const SHOT_AT: Array[Vector3] = [Vector3(-4.0, 3.4, -60.0), Vector3(2.0, 2.6, -40.0), Vector3(0.0, 1.0, -2.0), Vector3(0.0, 1.5, -4.0)]

## The camera while he talks, one row for each line of FIRST_LAND: where it sits and looks (offsets from Pip), how far it
## drifts a second, which way he faces (degrees, 180 is up the path), and whether he hops. A row the same as the one
## before it carries on without a cut. The last row is the chase camera's side, so the walk starts without a swing.
const FEET := [Vector3(1.0, 0.75, -2.9), Vector3(0.0, 1.0, 0.0), Vector3(-0.08, 0.02, 0.05), 180.0]
const POOLS := [Vector3(-3.4, 2.7, 6.2), Vector3(3.2, 1.6, -16.0), Vector3(0.16, 0.05, -0.05), 180.0]
const PROUD := [Vector3(-1.5, 1.2, -3.1), Vector3(0.1, 1.15, 0.0), Vector3(0.06, 0.0, 0.03), 195.0]
const SHOUT := [Vector3(2.6, 1.5, 3.9), Vector3(-1.4, 1.3, -1.4), Vector3(0.0, 0.0, 0.0), 235.0]
const SHOUT_BACK := [Vector3(-2.6, 1.4, 5.6), Vector3(1.6, 1.4, -1.8), Vector3(0.0, 0.0, 0.0), 125.0]
const NOBODY := [Vector3(-4.6, 4.2, 8.6), Vector3(3.0, 1.6, -9.0), Vector3(-0.05, 0.12, 0.06), 125.0]
const SHE := [Vector3(1.5, 1.15, -3.0), Vector3(0.0, 1.2, 0.0), Vector3(-0.05, 0.0, 0.08), 180.0]
const ONWARD := [Vector3(0.0, 3.4, 7.2), Vector3(0.0, 1.5, -4.0), Vector3(0.0, 0.1, 0.1), 180.0]
const LOOKS := [FEET, FEET, FEET, POOLS, PROUD, SHOUT, SHOUT_BACK, NOBODY, SHE, ONWARD]
const HOPS: Array[int] = [1, 5, 6, 9]   ## the lines he hops on

var _look := -1          ## the line whose row the camera is on, -1 when it is his
var _look_t := 0.0
var _shot := -1.0
var _title: Control
var _skip := false


func _ready() -> void:
	camera_offset = SHOT_FROM[3]
	camera_aim = SHOT_AT[3]
	super()
	if backdrop:
		return
	if Prologue.active() and not Prologue.done(FIRST_LAND):
		_shot = 0.0
		_build_title()
		_aim_shot(0.0)
	Music.ensure(self).set_mood("explore")


func _build_environment() -> void:
	super()
	# Early morning after a wet night: low gold sun ahead of him, blue shade, and the distance gone to milk.
	set_light(Vector3(-24.0, 158.0, 0.0), Color(1.0, 0.88, 0.66), 1.25, Color(0.60, 0.72, 0.82), 0.62,
			Color(0.96, 0.90, 0.76), 16.0, 105.0, Color(0.98, 0.98, 1.0))


## Water on both sides all the way, with the path between.
func _place_pools() -> void:
	pools = [Vector3(-9.5, 43.0, 6.4), Vector3(17.0, 38.0, 6.0), Vector3(-6.0, 22.0, 7.5), Vector3(20.5, 18.0, 6.5),
			Vector3(-13.0, 3.0, 7.0), Vector3(11.5, 0.0, 6.5), Vector3(-15.0, -16.0, 6.0), Vector3(4.5, -18.0, 6.5),
			Vector3(-24.0, 34.0, 5.0), Vector3(-25.0, 13.0, 5.5)]
	for i in range(pools.size() - 1, -1, -1):
		var p := pools[i]
		# Whatever the path does, it stays dry.
		var gap := absf(p.x - road_x(p.y)) - p.z * 1.2
		if gap < 2.2:
			pools[i].x += signf(p.x - road_x(p.y)) * (2.2 - gap)


func _scatter_more() -> void:
	# The wood he landed at the edge of: behind the chase camera, and behind him when he talks (FEET, PROUD, SHE).
	# The mountain starts right there, so they stand along its foot: only bushes in the camera's own lane.
	for i in 40:
		var side := _rng.randf_range(-15.0, 15.0)
		var x := road_x(START_Z) + side
		if absf(side) < 4.6 or i % 4 == 0:
			_card("bush_round", x, _rng.randf_range(61.4, 63.2), _rng.randf_range(1.5, 2.5), 0.5)
		else:
			_card("tree_crooked" if i % 5 == 0 else "tree_round", x, _rng.randf_range(61.0, 64.5), _rng.randf_range(4.5, 7.5), 0.8, Color(0.84, 0.93, 0.80))
	for i in 900:
		var z := _rng.randf_range(EXIT_Z - 14.0, SOUTH_END)
		var x := _rng.randf_range(-BOWL_HALF, BOWL_HALF)
		var off := absf(x - road_x(z))
		if off < 3.4 or _outside(x, z) > -1.0 or _in_view(x, z, 4.0) or _noise.get_noise_2d(x * 1.6, z * 1.6) < 0.02:
			continue
		if _wet(x, z) < 0.98:
			_card("reeds" if _rng.randf() < 0.7 else "tuft", x, z, _rng.randf_range(1.2, 2.5), 0.0)


func _in_view(x: float, z: float, room: float) -> bool:
	return super(x, z, room) or _in_shot(x, z, room)


func _in_shot(x: float, z: float, room: float) -> bool:
	var pip := Vector2(road_x(START_Z), START_Z)
	for i in 25:
		var at := _along(SHOT_FROM, i / 24.0)
		if (pip + Vector2(at.x, at.z)).distance_to(Vector2(x, z)) < room:
			return true
	return false


## The far end is a soft glow in the reeds, not a gate. The mist and the sunbeams belong to the marsh too.
func _build_gate() -> void:
	var glow := OmniLight3D.new()
	glow.name = "ExitGlow"
	glow.position = _on_ground(road_x(EXIT_Z), EXIT_Z) + Vector3(0, 2.0, 0)
	glow.light_color = Color(1.0, 0.9, 0.6)
	glow.light_energy = 2.2
	glow.omni_range = 12.0
	add_child(glow)
	_mist(glow.position + Vector3(0.0, -2.0, 0.0), Vector2(11.0, 8.0), Color(1.0, 0.93, 0.68, 0.75))
	for p in pools:
		_mist(Vector3(p.x, -0.6, p.y), Vector2(p.z * 3.4, 3.0), Color(1.0, 0.98, 0.92, 0.38))
	for i in 9:
		var z := lerpf(38.0, -36.0, i / 8.0)
		var x := road_x(z) + _rng.randf_range(7.0, 17.0) * (1.0 if i % 2 == 0 else -1.0)
		_mist(Vector3(x, -1.0, z), Vector2(_rng.randf_range(2.5, 5.0), 17.0), Color(1.0, 0.92, 0.70, 0.17), 1.0)
	var motes := CPUParticles3D.new()
	motes.amount = 90
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(24.0, 3.0, 46.0)
	motes.position = Vector3(0.0, 2.6, 12.0)
	motes.gravity = Vector3.ZERO
	motes.direction = Vector3(1.0, 0.25, 0.2)
	motes.spread = 60.0
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.5
	var dot := QuadMesh.new()
	dot.size = Vector2(0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.95, 0.72, 0.85)
	dot.material = mat
	motes.mesh = dot
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


## No Firefly yet: an empty node keeps the base class's follow code happy.
func _build_firefly() -> void:
	_firefly = Node3D.new()
	_firefly.name = "Firefly"
	_firefly.visible = false
	add_child(_firefly)


func at_gate() -> bool:
	return Vector2(_pip.position.x - road_x(EXIT_Z), _pip.position.z - EXIT_Z).length() < EXIT_REACH


# --- the opening shot ------------------------------------------------------------------------------------------

func _build_title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_title = Control.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.modulate.a = 0.0
	layer.add_child(_title)
	for row: Array in [["Pip 2", 230, 190.0, Color(1.0, 0.97, 0.9)], ["Monarch's Wallow", 60, 480.0, Color(1.0, 0.91, 0.68)]]:
		var l := Label.new()
		UIStyle.menu_font_on(l)
		l.text = row[0]
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.offset_top = row[2]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", row[1])
		l.add_theme_color_override("font_color", row[3])
		l.add_theme_color_override("font_outline_color", Color(0.16, 0.13, 0.09, 0.85))
		l.add_theme_constant_override("outline_size", maxi(10, int(row[1]) / 11))
		_title.add_child(l)


## Puts the camera `k` (0 to 1) of the way along the opening shot.
func _aim_shot(k: float) -> void:
	var at := _along(SHOT_FROM, k)
	var p := _pip.position + at
	p.y = maxf(p.y, ground_height(p.x, p.z) + 0.8)
	_camera.position = p
	_camera.look_at(_pip.position + _along(SHOT_AT, k), Vector3.UP)
	_show_pip()


## A smooth curve through four points.
func _along(points: Array[Vector3], k: float) -> Vector3:
	var s := clampf(k, 0.0, 1.0) * 3.0
	var i := mini(int(s), 2)
	return points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, 3)], s - i)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if _shot > 1.5 and event.is_action_pressed("talk"):
		_skip = true


## No saving and no pause menu during the opening shot.
func save_spot() -> Dictionary:
	return {} if _shot >= 0.0 else super()


func _physics_process(delta: float) -> void:
	if _shot < 0.0:
		super(delta)
		if _look >= 0:
			_look_t += delta
			_yaw = lerp_angle(_yaw, deg_to_rad(LOOKS[_look][3]), minf(1.0, delta * 9.0))
			_pip.rotation.y = _yaw
			_aim_look()
		return
	_shot += delta * (5.0 if _skip else 1.0)
	_play("pip_idle", 1.0)
	_aim_shot(smoothstep(0.0, 1.0, _shot / SHOT_TIME))
	_title.modulate.a = smoothstep(2.6, 4.0, _shot) * (1.0 - smoothstep(SHOT_TIME - 1.6, SHOT_TIME - 0.4, _shot))
	if _shot >= SHOT_TIME:
		_shot = -1.0
		_title.get_parent().queue_free()


# --- the lines -------------------------------------------------------------------------------------------------

## The first-land lines, once per run, after the opening shot; the painted arrival then skips them (same beat id).
func _intro_beat() -> void:
	if not Prologue.active() or Prologue.done(FIRST_LAND):
		return
	while _shot >= 0.0 or ScreenChanger.busy or DialogueBox.is_open(get_tree()):
		await get_tree().process_frame
		if not is_inside_tree():
			return  # left while waiting (the title, a load)
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	var box := DialogueBox.open(get_tree(), FIRST_LAND, true, LINES)
	if box == null:
		return
	GameState.set_flag("beat:" + FIRST_LAND)
	_busy = true
	_look_at_line(0)
	box.line_shown.connect(_look_at_line)
	await box.finished
	_look = -1
	_busy = false


## Line `at` has come up: its row of LOOKS takes the camera.
func _look_at_line(at: int) -> void:
	if at >= LOOKS.size():
		return
	if _look < 0 or LOOKS[at] != LOOKS[_look]:
		_look_t = 0.0
	_look = at
	_light_from(LOOKS[at][0].z < 0.0)
	_aim_look()
	if at in HOPS:
		var model := _pip.get_child(0) as Node3D
		var hop := model.create_tween()
		for high: float in [0.22, 0.12]:
			hop.tween_property(model, "position:y", high, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			hop.tween_property(model, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _aim_look() -> void:
	var row: Array = LOOKS[_look]
	var p: Vector3 = _pip.position + row[0] + row[2] * minf(_look_t, 8.0)
	p.y = maxf(p.y, ground_height(p.x, p.z) + 0.4)
	_camera.position = p
	_camera.look_at(_pip.position + row[1], Vector3.UP)
	_show_pip()


## The toon fill's sun shines from behind the camera, or he shows it his dark side.
func _light_from(ahead: bool) -> void:
	for mi: MeshInstance3D in _pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_active_material(i) as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("light_dir", Vector3(0.378, -0.620, 0.688 if ahead else -0.688))


func _enter_wickwater() -> void:
	_busy = true
	ScreenChanger.go(NEXT_SCENE, &"")
	await ScreenChanger.arrived
	_busy = false
