class_name BluebellGlade
extends Node3D
## The bluebell glade and the woman in the light (THE-245). The drifting light goes down in the middle of it, and as she
## speaks (`shows:` in her block in lines/story_3d.txt) she shows herself a little more: a glow, a shape, then somebody
## sitting among the flowers, which lean toward her. No face, ever. All shapes from code, a stand-in until she is modelled.

const WOMAN := "bluebell_woman"
const PLANTS := 1100
const NOSE := 1.5        ## how much taller than the plant is drawn they grow: up to about Pip's nose (the user, 24 Dec)
const MOUND := 0.34      ## metres: the bank she sits on
const FIRST := 0.3       ## how much of her shows once Pip is right beside her
const FAINT := 0.025     ## and from anywhere further off: a thickening of the light, if you know where to look
const NEAR := 3.0        ## metres from the middle where all of FIRST shows (he can't get nearer than 2.8)
const FAR := 5.0         ## and where only FAINT does

var radius := 7.2
## The ring round it. The ones between the camera and Pip duck out of the way.
var trees: Array[Node3D] = []
## Pip is dreaming of her (Cinema3D, `dream`): she shows whatever the story has got to, and the scene has the camera.
var dreamt := false
var _framing := false
var _look_again := 0.0
var _host: Node3D
var _figure: Node3D
var _halo: MeshInstance3D
var _soft: MeshInstance3D
var _flower_mat: ShaderMaterial
var _skin: Array[ShaderMaterial] = []
var _t := 0.0
## How much of her shows now; probes read it.
var shown := 0.0


## Put it at `at`, on the ground of `host` (the district), with `r` metres of flowers.
func setup(host: Node3D, at: Vector3, r: float, seed_: int) -> void:
	_host = host
	radius = r
	position = at
	add_to_group(&"bluebell_glades")
	_flower_mat = ShaderMaterial.new()
	_flower_mat.shader = preload("res://scripts/bluebell.gdshader")
	_flower_mat.set_shader_parameter("middle", at)
	_plant(seed_)
	_build_woman()
	_show(0.0)


func _plant(seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true   # without it some renderers multiply the paint by nothing and it comes out black
	many.mesh = plant_mesh()
	many.instance_count = PLANTS
	for i in PLANTS:
		var a := rng.randf() * TAU
		var d := lerpf(1.35, radius, sqrt(rng.randf()))
		var x := cos(a) * d
		var z := sin(a) * d
		var tall := rng.randf_range(0.85, 1.35) * lerpf(1.0, 0.7, smoothstep(radius * 0.7, radius, d)) * lerpf(0.65, 1.0, smoothstep(1.3, 3.4, d))
		var y := float(_host.call("_ground_y", position.x + x, position.z + z)) - position.y
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall * 1.2, tall * NOSE, tall * 1.2)), Vector3(x, y, z)))
		many.set_instance_color(i, Color.WHITE)
		many.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	var field := MultiMeshInstance3D.new()
	field.name = "Bluebells"
	field.multimesh = many
	field.material_override = _flower_mat
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.visibility_range_end = 70.0
	add_child(field)
	# the blue haze a bluebell wood has between the stems
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([Color(0.30, 0.44, 0.58, 0.85), Color(0.32, 0.45, 0.60, 0.75), Color(0.34, 0.48, 0.62, 0.0)])
	tex.gradient.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * radius * 2.15
	var carpet := MeshInstance3D.new()
	carpet.mesh = flat
	carpet.material_override = mat
	carpet.position.y = 0.05
	carpet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(carpet)


## One bluebell: a stem that arches over at the top, four bells nodding from one side of it, three strap leaves.
static func plant_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const TALL := 0.52
	var green := Color(0.27, 0.50, 0.22)
	var stem := func(k: float) -> Vector3: return Vector3(0.20 * k * k * k, TALL * (k - 0.10 * k * k * k), 0.0)
	for i in 4:
		var a: Vector3 = stem.call(i / 4.0)
		var b: Vector3 = stem.call((i + 1) / 4.0)
		for s in 3:
			var p := Vector3(cos(s * TAU / 3.0), 0, sin(s * TAU / 3.0)) * 0.011
			var q := Vector3(cos((s + 1) * TAU / 3.0), 0, sin((s + 1) * TAU / 3.0)) * 0.011
			_quad(st, a + p, a + q, b + q, b + p, Color(green, a.y / TALL), Color(green, b.y / TALL))
	for i in 3:
		var turn := Basis(Vector3.UP, i * TAU / 3.0 + 0.5)
		var leaf := Color(0.24, 0.47, 0.20)
		var tip := turn * Vector3(0.26, 0.17, 0.0)
		var mid := turn * Vector3(0.13, 0.22, 0.0)
		var side := turn * Vector3(0.0, 0.0, 0.024)
		_quad(st, side * 0.6, -side * 0.6, mid - side, mid + side, Color(leaf * 0.8, 0.0), Color(leaf, 0.35))
		_quad(st, mid + side, mid - side, tip, tip, Color(leaf, 0.35), Color(leaf.lightened(0.1), 0.35))
	for i in 4:
		var k := [0.62, 0.76, 0.89, 1.0][i] as float
		var from: Vector3 = stem.call(k)
		var hang := from + Vector3(0.055 + 0.012 * i, -0.03, (0.035 if i % 2 == 0 else -0.035))
		var size := lerpf(1.0, 0.72, i / 3.0)
		var out := (hang - from) * Vector3(1, 0, 1)
		var down := (Vector3.DOWN + out.normalized() * 0.35).normalized()
		var across := down.cross(Vector3.FORWARD).normalized()
		var third := down.cross(across)
		var a_up := from.y / TALL
		# along the bell: [how far down, how wide, colour]; the lip curls out
		var rings: Array = [[0.0, 0.018, Color(0.30, 0.30, 0.66)], [0.035, 0.040, Color(0.35, 0.37, 0.80)],
				[0.095, 0.040, Color(0.42, 0.47, 0.93)], [0.120, 0.066, Color(0.66, 0.70, 1.0)]]
		for r in rings.size() - 1:
			for s in 5:
				var c: Array[Vector3] = []
				for w: Array in [[r, s], [r, s + 1], [r + 1, s + 1], [r + 1, s]]:
					var ang: float = int(w[1]) * TAU / 5.0
					var ring: Array = rings[w[0]]
					c.append(hang + (down * float(ring[0]) + (across * cos(ang) + third * sin(ang)) * float(ring[1])) * size)
				_quad(st, c[0], c[1], c[2], c[3], Color(rings[r][2] as Color, a_up), Color(rings[r + 1][2] as Color, a_up))
	st.generate_normals()
	return st.commit()


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color) -> void:
	for v: Array in [[a, low], [b, low], [c, high], [a, low], [c, high], [d, high]]:
		st.set_color(v[1])
		st.add_vertex(v[0])


## Where the modelled figure's face is, as shares of her box.
const FACE := Vector3(0.52, 0.85, 0.58)
## The same for the figure kept with the private files (PrivateFilm.figure), when it is there.
const OWN_FACE := Vector3(0.42, 0.785, 0.39)

## Somebody sitting with her legs folded under a wide skirt, hands in her lap, long hair down her back. Facing +Z.
func _build_woman() -> void:
	_figure = Node3D.new()
	_figure.name = "Woman"
	_figure.scale = Vector3.ONE * 1.6
	_figure.position.y = MOUND
	add_child(_figure)
	# a low green bank to sit on, so the flowers don't hide her
	var bank := SphereMesh.new()
	bank.radius = 1.45
	bank.height = MOUND * 2.0
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color(0.36, 0.56, 0.25)
	var mound := MeshInstance3D.new()
	mound.mesh = bank
	mound.material_override = turf
	add_child(mound)
	_glows()
	var file := NewModels.path("woman")
	if file != "":
		var own := PrivateFilm.figure()
		if own != null:
			_stand_model(own, OWN_FACE)
		else:
			_stand_model((load(file) as PackedScene).instantiate() as Node3D, FACE)
		return
	var dress := _light_mat(Color(0.93, 0.90, 1.0))
	var skin := _light_mat(Color(1.0, 0.86, 0.74))
	var hair := _light_mat(Color(0.80, 0.58, 0.36))
	# the skirt, spread over her folded legs and out among the flowers
	_lathe([[0.0, 0.70], [0.05, 0.69], [0.12, 0.58], [0.20, 0.44], [0.28, 0.27], [0.36, 0.165], [0.42, 0.140]], dress, Vector3(1.0, 1.0, 1.12), Vector3(0, 0, 0.10))
	_lathe([[0.38, 0.142], [0.46, 0.150], [0.56, 0.172], [0.66, 0.178], [0.73, 0.150], [0.775, 0.075], [0.79, 0.045]], dress, Vector3(1.0, 1.0, 0.72))
	_lathe([[0.76, 0.045], [0.80, 0.040], [0.86, 0.042]], skin)
	_ball(Vector3(0, 0.955, 0.015), Vector3(0.105, 0.128, 0.112), skin)
	# hair: over the crown, round the back of the head, and long down her back
	_ball(Vector3(0, 0.985, -0.022), Vector3(0.128, 0.128, 0.126), hair)
	_ball(Vector3(0, 0.80, -0.088), Vector3(0.135, 0.22, 0.078), hair)
	_ball(Vector3(0, 0.60, -0.125), Vector3(0.115, 0.23, 0.062), hair)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 0.098, 0.86, 0.018), Vector3(0.036, 0.15, 0.052), hair)
		var shoulder := Vector3(side * 0.165, 0.70, 0.0)
		var elbow := Vector3(side * 0.225, 0.48, 0.08)
		var hand := Vector3(side * 0.045, 0.375, 0.27)
		_limb(shoulder, elbow, 0.050, dress)
		_limb(elbow, hand, 0.038, skin)


## The modelled figure (NewModels) in the same light, 1.1 tall like the one made of shapes, sitting on the bank.
func _stand_model(body: Node3D, face: Vector3) -> void:
	_figure.add_child(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		var mat := _light_mat(Color.WHITE)
		mat.set_shader_parameter("painted", true)
		mat.set_shader_parameter("paint", (mesh.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
		mat.set_shader_parameter("face", box.position + box.size * face)
		mat.set_shader_parameter("face_size", box.size.y * 0.11)
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var k := 1.1 / box.size.y
		body.scale = Vector3.ONE * k
		body.position = -Vector3(box.get_center().x, box.position.y + 0.02, box.get_center().z) * k


func _glows() -> void:
	_soft = DriftLight.glow(6.5, Color(1.0, 0.93, 0.76, 0.0))
	_soft.position.y = MOUND + 1.0
	add_child(_soft)
	_halo = DriftLight.glow(2.7, Color(1.0, 0.97, 0.88, 0.0))
	_halo.position.y = MOUND + 1.0
	add_child(_halo)


func _light_mat(tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/light_figure.gdshader")
	mat.set_shader_parameter("tint", tint)
	_skin.append(mat)
	return mat


func _part(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_figure.add_child(mi)
	return mi


func _ball(at: Vector3, size: Vector3, mat: Material) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 20
	ball.rings = 10
	var mi := _part(ball, mat)
	mi.position = at
	mi.scale = size


func _limb(from: Vector3, to: Vector3, thick: float, mat: Material) -> void:
	var cap := CapsuleMesh.new()
	cap.radius = thick
	cap.height = from.distance_to(to) + thick * 2.0
	cap.radial_segments = 12
	cap.rings = 4
	var mi := _part(cap, mat)
	mi.position = (from + to) * 0.5
	mi.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


## A round shape from [height, radius] rows, bottom to top.
func _lathe(rows: Array, mat: Material, stretch := Vector3.ONE, at := Vector3.ZERO) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 24
	for r: Array in rows:
		for s in SIDES + 1:
			var a := s * TAU / SIDES
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a) * float(r[1]), float(r[0]), sin(a) * float(r[1])))
	for r in rows.size() - 1:
		for s in SIDES:
			var i := r * (SIDES + 1) + s
			var j := i + SIDES + 1
			for k: int in [i, i + 1, j, i + 1, j + 1, j]:
				st.add_index(k)
	st.generate_normals()
	var mi := _part(st.commit(), mat)
	mi.scale = stretch
	mi.position = at


func _exit_tree() -> void:
	if _framing and is_instance_valid(_host):
		_host.set("cam_scene", {})


func _process(delta: float) -> void:
	var story := _host.get("_story") as Story3D
	if story == null:
		return
	_t += delta
	shown = move_toward(shown, _wanted(story), delta * 0.3)
	_show(shown)
	var pip := _host.get("_pip") as Node3D
	_frame(pip, story.talking_to == WOMAN)
	_part_trees(pip, delta)
	if pip != null and shown > 0.0:
		var to := pip.global_position - global_position
		_figure.rotation.y = lerp_angle(_figure.rotation.y, atan2(to.x, to.z), minf(delta * 0.9, 1.0))


## While they talk the camera comes down behind Pip and looks at her past his shoulder.
func _frame(pip: Node3D, talking: bool) -> void:
	if talking and pip != null:
		var back := pip.global_position - global_position
		_host.set("cam_scene", {"at": global_position.lerp(pip.global_position, 0.55) + Vector3(0, 0.1, 0),
				"yaw": atan2(back.x, back.z) + 0.5, "pitch": deg_to_rad(20.0), "dist": 9.0})
	elif _framing:
		_host.set("cam_scene", {})
	_framing = talking


func _part_trees(pip: Node3D, delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or pip == null or pip.global_position.distance_to(global_position) > 45.0:
		return
	var a := Vector2(cam.global_position.x, cam.global_position.z)
	var b := Vector2(pip.global_position.x, pip.global_position.z)
	if _framing:
		b = Vector2(global_position.x, global_position.z)
	_look_again -= delta
	if _look_again <= 0.0:   # the clearing's own trees too, which come up after the glade does
		_look_again = 1.0
		for tree: Node3D in get_tree().get_nodes_in_group(&"ring_trees"):
			if tree.global_position.distance_to(global_position) < 28.0 and not trees.has(tree):
				trees.append(tree)
	for i in trees.size():
		if not is_instance_valid(trees[i]):
			continue
		var tree := trees[i]
		var at := Vector2(tree.global_position.x, tree.global_position.z)
		var in_way := at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)) < 3.0
		var size := move_toward(tree.scale.y, 0.02 if in_way else 1.0, delta * 3.5)
		if size != tree.scale.y:
			tree.scale = Vector3.ONE * size
			tree.visible = size > 0.03


## How much of her should show just now.
func _wanted(story: Story3D) -> float:
	if dreamt:
		return maxf(story.shows, FIRST)
	if story.talking_to == WOMAN:
		return maxf(story.shows, FIRST)
	if GameState.get_flag("bluebell_woman_seen"):
		return 0.0   # once they have spoken she goes, and the bluebells are only bluebells (the user, 24 Dec)
	var hud := _host.get("_map_hud") as WorldMapHud
	if GameState.get_flag("bluebell_wisp_3_found") and (hud == null or hud.turns.on_the_way(WOMAN) == Vector2.INF):
		return _from_here()
	return 0.0


## Hardly anything of her until Pip is very close (the user, 24 Dec): he finds her by walking into the light, not by spotting her.
func _from_here() -> float:
	var pip := _host.get("_pip") as Node3D
	if pip == null:
		return FAINT
	var off := Vector2(pip.global_position.x - global_position.x, pip.global_position.z - global_position.z).length()
	return lerpf(FIRST, FAINT, smoothstep(NEAR, FAR, off))


func _show(k: float) -> void:
	_figure.visible = k > 0.0
	for mat in _skin:
		mat.set_shader_parameter("shown", k)
	var breath := 1.0 + 0.05 * sin(_t * 1.4)
	# first she is mostly light; the more there is of her, the less it hides
	(_halo.material_override as StandardMaterial3D).albedo_color.a = smoothstep(0.0, 0.25, k) * lerpf(0.8, 0.08, smoothstep(0.3, 1.0, k))
	(_soft.material_override as StandardMaterial3D).albedo_color.a = smoothstep(0.0, 0.3, k) * lerpf(0.30, 0.16, k)
	_halo.scale = Vector3.ONE * breath
	_soft.scale = Vector3.ONE * breath
	_flower_mat.set_shader_parameter("lean", k)
