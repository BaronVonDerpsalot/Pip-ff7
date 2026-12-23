class_name LowmereGlimpse
extends Node3D
## The bottom of Lowmere for as long as one cutaway needs it (THE-295, `general_glimpse` in lines/cutscenes.txt): the drowned
## old town at night, the smoke from everybody Pip has woken pooling in the middle, and Wickwater's lamps a row of specks over
## the rim. Built by Cinema3D's `lair` step a long way outside the village and freed with the scene. It has its own air on the
## camera, so the village's sky, fog and time of day are never touched. A stand-in for the region, not its layout.

const AT := Vector2(0, 2600)      ## the middle, in the district's metres: nothing of the village is within sight of it
const FOG := Color("3a2160")
const SKY := Color("382560")
const SMOKE := [Color(0.62, 0.34, 0.86), Color(0.46, 0.24, 0.74), Color(0.78, 0.46, 0.92)]
const THREADS := 6
const PUFFS := 90                 ## in each thread
const RIM := 58.0
const LAMPS_AT := Vector2(0, -52) ## where the village's lamps show over the rim, from the middle
const HOUSE := "res://assets/houses/lowmere/waterlogged_house.glb"
const PIP := "res://assets/pip/live3d/pip_live.glb"
## x, z, width, turn, lean, how far it has sunk
const HOUSES := [[-13.0, -15.0, 9.0, 40.0, 9.0, 1.6], [14.5, -17.0, 10.0, -35.0, -7.0, 2.2], [-22.0, -3.0, 9.0, 80.0, -11.0, 2.6],
		[23.0, -1.0, 9.5, -80.0, 8.0, 1.8], [-27.0, -24.0, 12.0, 30.0, 6.0, 3.0], [28.0, -27.0, 12.0, -20.0, -9.0, 2.4], [-17.0, 15.0, 9.0, 130.0, 7.0, 2.0],
		[18.0, 16.0, 9.0, -140.0, -8.0, 2.4]]
## Pairs of eyes in the dark, nearest first: x, z, height, how far apart
const EYES := [[-4.6, -5.4, 1.5, 0.3], [5.2, -6.6, 1.9, 0.36], [-8.0, -8.4, 1.1, 0.26], [8.8, -9.4, 1.4, 0.3], [-1.9, -10.4, 2.3, 0.42],
		[-11.6, -11.0, 1.9, 0.36], [3.1, -12.4, 1.3, 0.28], [12.4, -12.0, 2.2, 0.42], [-6.2, -14.0, 1.5, 0.3], [7.0, -15.0, 2.4, 0.44],
		[-15.4, -9.0, 1.2, 0.28], [16.0, -8.0, 1.3, 0.3], [0.6, -17.0, 1.7, 0.34], [-10.0, -18.0, 2.2, 0.42], [11.0, -19.0, 1.6, 0.32], [-18.5, -14.0, 1.8, 0.36]]

static var _dot: GradientTexture2D

var _cam: Camera3D
var _cam_env: Environment     # what the camera had before
var _haze: Node3D
var _smoke: MultiMesh
var _eyes: Array[MeshInstance3D] = []
var _shape: KitCreature
var _shape_mats: Array[ShaderMaterial] = []
var _t := 0.0


func setup(cam: Camera3D, ground: float) -> void:
	position = Vector3(AT.x, ground, AT.y)
	_cam = cam
	_cam_env = cam.environment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6a55a0")
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = FOG
	env.fog_density = 0.013
	env.fog_sky_affect = 0.0
	cam.environment = env
	_haze = cam.get_node_or_null(^"GradientFog") as Node3D   # the village's distance fog hangs on the camera (Look3DAtmosphere)
	if _haze != null:
		_haze.visible = false
	_build_ground()
	_build_rim()
	for h: Array in HOUSES:
		_house(h)
	_build_lamps()
	_build_smoke()
	for e: Array in EYES:
		for side: float in [-0.5, 0.5]:
			var eye := _light(Vector3(e[0] + e[3] * side, e[2], e[1]), 0.75, Color(0.95, 0.62, 1.0))
			eye.scale = Vector3(1.0, 0.01, 1.0)
			eye.visible = false
			_eyes.append(eye)


func _exit_tree() -> void:
	if is_instance_valid(_cam):
		_cam.environment = _cam_env
	if is_instance_valid(_haze):
		_haze.visible = true


## Whether a point in the district's metres is down here.
func holds(p: Vector3) -> bool:
	return p != Vector3.INF and Vector2(p.x, p.z).distance_to(AT) < RIM


## A creature standing in here is lit from behind by the smoke: a dark front with a violet edge.
func dress(who: Node3D) -> void:
	for mi: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null or m.shader != KitCreature.TOON:
				continue
			m.set_shader_parameter("light_dir", Vector3(0.62, -0.42, 0.3).normalized())
			m.set_shader_parameter("base_colour", Color(0.8, 0.7, 0.95))
			m.set_shader_parameter("tone_dark", Color(0.32, 0.25, 0.46))
			m.set_shader_parameter("tone_mid", Color(0.46, 0.36, 0.6))
			m.set_shader_parameter("rim", 0.7)
			m.set_shader_parameter("rim_colour", Color(0.62, 0.36, 0.9))


## The smoke folds itself into a small Pip, trotting along on the spot, `at` metres from the middle.
func show_shape(at: Vector2, yaw: float, secs: float) -> void:
	_shape = KitCreature.new()
	_shape.model_override = load(PIP)
	_shape.walking = true
	_shape.position = Vector3(at.x, 0.12, at.y)
	_shape.rotation_degrees.y = yaw
	add_child(_shape)
	var anim := _shape._anim
	if anim != null and anim.has_animation("pip_walk"):
		anim.get_animation("pip_walk").loop_mode = Animation.LOOP_LINEAR
		anim.play("pip_walk")
	for mi: MeshInstance3D in _shape.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/smoke_figure.gdshader")
			mi.set_surface_override_material(i, m)
			_shape_mats.append(m)
	var mist := PurpleMist.make(0.35, 10, 0.32)
	_shape.add_child(mist)
	var tw := create_tween()
	tw.tween_method(_set_shape, 0.0, 1.0, maxf(secs, 0.01))
	await tw.finished


func _set_shape(k: float) -> void:
	for m in _shape_mats:
		m.set_shader_parameter("shown", k)


## Trodden out.
func burst_shape() -> void:
	if _shape == null:
		return
	var puff := PurpleMist.make(0.4, 6, 0.3)
	puff.position = _shape.position
	add_child(puff)
	puff.burst()
	_shape.queue_free()
	_shape = null
	_shape_mats.clear()


## The eyes in the dark open a pair at a time, the nearest first, faster and faster.
func open_eyes(secs: float) -> void:
	var pairs := _eyes.size() / 2
	for i in pairs:
		for eye: MeshInstance3D in [_eyes[i * 2], _eyes[i * 2 + 1]]:
			eye.visible = true
			create_tween().tween_property(eye, "scale:y", 0.55, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# the first two take their time
		await get_tree().create_timer(secs * (0.24 if i < 2 else 0.52 / maxf(pairs - 2, 1))).timeout


func _process(delta: float) -> void:
	_t += delta
	_step_smoke()


# --- The place ------------------------------------------------------------------------------------------------

## Wet silt: near black, with the smoke's violet lying in the middle of it.
func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[float] = [0.0, 2.5, 5.0, 8.0, 12.0, 18.0, 28.0, 45.0, 70.0]
	var glow := Color("7a45b8")
	var silt := Color("150d24")
	const N := 48
	for r in rings:
		for i in N + 1:
			st.set_color(glow.lerp(silt, smoothstep(1.0, 17.0, r)))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(sin(TAU * i / N) * r, 0.0, cos(TAU * i / N) * r))
	for j in rings.size() - 1:
		for i in N:
			var a := j * (N + 1) + i
			for k: int in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(k)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(st.commit(), m)


## The edge of the basin, black against the sky.
func _build_rim() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 120
	for i in N + 1:
		var a := TAU * i / N
		var h := 11.0 + 2.2 * sin(a * 3.0 + 1.0) + 1.1 * sin(a * 11.0) + 0.6 * sin(a * 29.0)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(sin(a) * (RIM - 14.0), -0.2, cos(a) * (RIM - 14.0)))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(sin(a) * RIM, h, cos(a) * RIM))
	for i in N:
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("07050c")
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(st.commit(), m)


func _mesh(mesh: Mesh, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _house(h: Array) -> void:
	var body := (load(HOUSE) as PackedScene).instantiate() as Node3D
	add_child(body)
	var box := AABB()
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var b := body.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_texture = src.albedo_texture if src != null else null
			m.albedo_color = Color(0.1, 0.07, 0.16)
			mi.set_surface_override_material(i, m)
	var s := float(h[2]) / maxf(box.size.x, 0.01)
	body.scale = Vector3.ONE * s
	body.rotation_degrees = Vector3(float(h[4]) * 0.5, h[3], h[4])
	body.position = Vector3(h[0], -box.position.y * s - float(h[5]), h[1])


# --- Lights and smoke -----------------------------------------------------------------------------------------

static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.width = 64
		_dot.height = 64
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.22, 0.4, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0)])
		_dot.gradient = g
	return _dot


## As the dot, with no core to it, so a row of them runs together.
static func _puff() -> GradientTexture2D:
	var soft := _soft_dot().duplicate() as GradientTexture2D
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.36), Color(1, 1, 1, 0)])
	soft.gradient = g
	return soft


static func _dot_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_dot()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	return m


func _light(at: Vector3, size: float, colour: Color) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := _dot_material()
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = colour
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	return mi


## Wickwater, from here: a few warm specks along the top of the rim.
func _build_lamps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 295
	for i in 26:
		var x := (i - 12.5) * 0.72 + rng.randf_range(-0.3, 0.3)
		var up := 13.4 + 2.2 * exp(-x * x * 0.03) * rng.randf_range(0.3, 1.0)
		_light(Vector3(LAMPS_AT.x + x, up, LAMPS_AT.y - 8.0), rng.randf_range(0.7, 1.3), Color(1.0, 0.74, 0.36))
	_light(Vector3(LAMPS_AT.x, 14.0, LAMPS_AT.y - 9.0), 20.0, Color(0.16, 0.08, 0.04))


## A thread of smoke comes down from each side of the rim and winds into the middle.
func _build_smoke() -> void:
	_smoke = MultiMesh.new()
	_smoke.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_smoke.mesh = q
	_smoke.instance_count = THREADS * PUFFS
	var m := _dot_material()
	m.albedo_texture = _puff()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _smoke
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-RIM, -1, -RIM), Vector3(RIM * 2, 24, RIM * 2))
	add_child(mi)
	_step_smoke()


func _step_smoke() -> void:
	for i in THREADS:
		for j in PUFFS:
			var k := fposmod(float(j) / PUFFS + _t * 0.022, 1.0)   # 0 at the rim, 1 in the middle
			var r := lerpf(RIM - 4.0, 1.5, pow(k, 0.62))
			var a := TAU * i / THREADS + 0.5 + pow(k, 2.0) * 3.6 + 0.12 * sin(k * 17.0 + i * 2.0 + _t * 0.4)
			var y := 13.0 * pow(1.0 - k, 2.4) + 0.35 + 0.3 * sin(k * 23.0 + i + _t * 0.6)
			var size := lerpf(3.6, 2.6, k) * (0.8 + 0.4 * absf(sin(j * 12.9 + i)))
			var c: Color = SMOKE[(i + j) % SMOKE.size()]
			c.a = 0.16 * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.93, 1.0, k))
			_smoke.set_instance_transform(i * PUFFS + j, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(sin(a) * r, y, cos(a) * r)))
			_smoke.set_instance_color(i * PUFFS + j, c)
