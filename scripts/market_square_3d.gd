extends Node3D
## PROBE (side probe, THE-161 area): Wickwater's Market Square built fully in 3D, to judge a 3D-first world against the
## painted screen (assets/screens/wick/market_square). Run scenes/market_square_3d.tscn with F6.
##
## The layout comes from a blockout spec made by tools/blockout/layout.js (data/probes/market_square_3d.spec.json: the same
## kind of spec the painting was made from, seven roads, six houses, five stalls, four lamps, the fountain), and the
## camera is that spec's fixed camera, so a 3D frame lines up with the painting's. Everything in it is already in the
## repo: the Kenney town kit (assets/fancy_world), the Meshy props and creatures (assets/creatures), live 3D Pip, and the
## toon fill and ink-hull lines (m3d_toon.gdshader and m3d_hull.gdshader are the world versions of Pip's).
##
## Controls: Pip walks with the move actions. Accept cycles 3D, painted, split (painted left, 3D right). Focus-next cycles
## the camera (painted view, low street view, high orbit). Focus-prev cycles the light (day, golden hour, dusk).
##
## Probe flags (after --): --shot=<dir> writes shots there and quits; --cam=painted|low|orbit; --light=day|golden|dusk.

const SPEC_PATH := "res://data/probes/market_square_3d.spec.json"
const PAINTED := preload("res://assets/screens/wick/market_square/bg.jpg")
const TOON := preload("res://scripts/m3d_toon.gdshader")
const HULL := preload("res://scripts/m3d_hull.gdshader")
const PAINT := preload("res://scripts/m3d_paint.gdshader")
const GRAIN_TEX := preload("res://assets/pip/live3d/pip_paper_grain_320.png")
const PIP_TOON := preload("res://scripts/pip_toon.gdshader")
const PIP_HULL := preload("res://scripts/pip_hull.gdshader")
const PIP_MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const T := "res://assets/fancy_world/town/"
const C := "res://assets/creatures/"

## Houses' colours: lantern town, cream plaster with dark timber, red roofs (region-looks.md, Wickwater).
const PLASTER := Color("a97a52")
const TIMBER := Color("5a3a28")
const ROOF_A := Color("56804a")
const ROOF_B := Color("3c5f3c")
const GRASS_A := Color("5a8a34")
const GRASS_B := Color("7d9c3e")
const COBBLE_A := Color("b9b2a2")
const COBBLE_B := Color("9b948a")
const DIRT_A := Color("c7a572")
const DIRT_B := Color("a98655")

const LIGHTS := {
	# Morning and afternoon (THE-289): the story's day creeps from one to the next, a step a quest (scripts/day_clock.gd).
	"morning": {"sun": Color("ffe6bd"), "energy": 1.45, "pos": Vector3(-12, 9.5, -6), "ambient": Color("b6b8dc"), "amb_e": 0.58,
		"sky_top": Color("4a8ce0"), "sky_hor": Color("d2e2f0"), "fog": Color("d9e4ee"), "lamp": 0.0},
	"afternoon": {"sun": Color("ffdca2"), "energy": 1.32, "pos": Vector3(12.5, 9, -6), "ambient": Color("a8a5ca"), "amb_e": 0.52,
		"sky_top": Color("3f79d2"), "sky_hor": Color("dcd6c4"), "fog": Color("dfd8c8"), "lamp": 0.0},
	"day": {"sun": Color("fff1d6"), "energy": 1.25, "pos": Vector3(9, 12, -7), "ambient": Color("aeb0cf"), "amb_e": 0.5,
		"sky_top": Color("2f6fd6"), "sky_hor": Color("a9cdf0"), "fog": Color("c6dcf0"), "lamp": 0.0},
	"golden": {"sun": Color("ffb35c"), "energy": 1.35, "pos": Vector3(14, 6.5, -5), "ambient": Color("9a8fbe"), "amb_e": 0.55,
		"sky_top": Color("5d8ad0"), "sky_hor": Color("f6c98a"), "fog": Color("efc79a"), "lamp": 0.6},
	"dusk": {"sun": Color("ff8a4a"), "energy": 0.8, "pos": Vector3(15, 3.2, -4), "ambient": Color("5d5f9c"), "amb_e": 0.5,
		"sky_top": Color("2d3a7a"), "sky_hor": Color("e88a63"), "fog": Color("b2799a"), "lamp": 2.4},
	# Night (THE debug-menu time of day): moonlight for the sun, a deep blue sky, the lamps at full. Other lights
	# (fairy lights, windows) key off the name "night".
	"night": {"sun": Color("8fa4e8"), "energy": 0.35, "pos": Vector3(-9, 11, 6), "ambient": Color("3d4780"), "amb_e": 0.45,
		"sky_top": Color("070b24"), "sky_hor": Color("1b2550"), "fog": Color("141b3d"), "lamp": 2.2},
	# The blue hour (THE-243): after dusk with a last band of rose, dark enough for lanterns to light the place. For cinematics.
	"bluehour": {"sun": Color("8f8fe8"), "energy": 0.24, "pos": Vector3(12, 8, 5), "ambient": Color("4a5296"), "amb_e": 0.4,
		"sky_top": Color("0e1540"), "sky_hor": Color("a05a7c"), "fog": Color("3d3768"), "lamp": 2.6},
	# The murk (THE-205): a sickly green dark. The finale's chapter holds this; the lamps stay lit against it.
	"murk": {"sun": Color("8a9a5a"), "energy": 0.3, "pos": Vector3(-9, 7, 6), "ambient": Color("3f5240"), "amb_e": 0.45,
		"sky_top": Color("141d14"), "sky_hor": Color("43502e"), "fog": Color("2c3823"), "lamp": 2.0},
}
const CAMS := {
	"painted": {"target": Vector3(0, 0.8, 1.0), "dist": 31.0, "pitch": 21.0, "yaw": 0.0, "fov": 55.0},
	"blockout": {"target": Vector3(0, 0.4, -1), "dist": 44.0, "pitch": 38.0, "yaw": 0.0, "fov": 32.0},
	"close": {"target": Vector3(2.0, 0.9, 4.0), "dist": 7.5, "pitch": 14.0, "yaw": 18.0, "fov": 40.0},
	"low": {"target": Vector3(0, 1.4, 2), "dist": 15.0, "pitch": 13.0, "yaw": 22.0, "fov": 48.0},
	"orbit": {"target": Vector3(0, 0.5, 0), "dist": 36.0, "pitch": 52.0, "yaw": -58.0, "fov": 34.0},
}

var _spec: Dictionary = {}
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _mats := {}
var _twins := {}
static var _model_twins := {}   ## the same for meshes out of model files, kept while the game runs: they never change
var _blockers: Array = []  # {c: Vector2, r: float} circles and {c, hx, hz, yaw} boxes
var _lamps: Array[Vector3] = []
var _lamp_lights: Array[OmniLight3D] = []
var _pip: Node3D
var _pip_anim: AnimationPlayer
var _pip_moving := false
var _people: Array[Dictionary] = []
var _cam_name := "painted"
var _light_name := "day"
var _look_now: Dictionary = LIGHTS["day"]  ## the values showing now (the day clock mixes two of LIGHTS)
var _view := 0
var _paint_rect: ColorRect
var _paint_on := false
var _painted_rect: TextureRect
var _split_clip: Control
var _label: Label
var _shot_dir := ""
var _rng := RandomNumberGenerator.new()
## Set by the debug menu while it is in front: Pip and the camera stand still so its arrows only move the menu.
var debug_frozen := false
## Pip's walk and run speed times this (debug menu, "Walk speed").
var speed_scale := 1.0


func _ready() -> void:
	_rng.seed = 56
	_spec = JSON.parse_string(FileAccess.get_file_as_string(SPEC_PATH))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot_dir = a.trim_prefix("--shot=")
		elif a.begins_with("--cam="):
			_cam_name = a.trim_prefix("--cam=")
		elif a == "--paint":
			_paint_on = true
		elif a.begins_with("--light="):
			_light_name = a.trim_prefix("--light=")
	_build_environment()
	_build_ground()
	_build_spec_pieces()
	_build_fountain()
	_build_bunting()
	_build_hedges()
	_build_scenery()
	_build_sky_props()
	_build_people()
	_build_ui()
	_apply_light(_light_name)
	_apply_camera(_cam_name)
	_set_paint(_paint_on)
	if OS.get_cmdline_user_args().has("--fps"):
		_measure_fps.call_deferred()
	if _shot_dir != "":
		_shoot.call_deferred()


# --- Environment, light, camera ------------------------------------------------------------------------------

func _build_environment() -> void:
	_env = Environment.new()
	_sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.12
	_env.adjustment_contrast = 1.04
	_env.fog_enabled = true
	_env.fog_density = 0.0022
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 80.0
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.2
	add_child(_sun)
	_cam = Camera3D.new()
	_cam.far = 400.0
	_cam.near = 0.5
	add_child(_cam)
	_cam.current = true
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED  # FXAA does the smoothing (ScreenChanger)
	Quality.register(get_viewport(), _env, _sun, _cam)  # the saved graphics tier (THE-206); Max leaves the above as it is


func _apply_light(name_: String) -> void:
	_light_name = name_
	_put_light(_light_values(name_))
	_update_label()


## What a time of day looks like. The districts mix "day" from how far the story has got.
func _light_values(name_: String) -> Dictionary:
	return LIGHTS[name_]


func _put_light(l: Dictionary) -> void:
	_look_now = l
	_sun.light_color = l["sun"]
	_sun.light_energy = l["energy"]
	_sun.look_at_from_position(l["pos"], Vector3.ZERO)
	_env.ambient_light_color = l["ambient"]
	_env.ambient_light_energy = l["amb_e"]
	_env.fog_light_color = l["fog"]
	_sky_mat.sky_top_color = l["sky_top"]
	_sky_mat.sky_horizon_color = l["sky_hor"]
	_sky_mat.ground_horizon_color = l["sky_hor"]
	_sky_mat.ground_bottom_color = l["fog"]
	# A streamed district frees lamps with their chunk, so drop the freed ones before touching the rest.
	_lamp_lights.assign(_lamp_lights.filter(func(om: Variant) -> bool: return is_instance_valid(om)))
	for om in _lamp_lights:
		om.light_energy = l["lamp"]
		om.visible = l["lamp"] > 0.0


func _apply_camera(name_: String) -> void:
	_cam_name = name_
	var c: Dictionary = CAMS[name_]
	var p := deg_to_rad(float(c["pitch"]))
	var yaw := deg_to_rad(float(c["yaw"]))
	var target: Vector3 = c["target"]
	var offset := Vector3(cos(p) * sin(yaw), sin(p), cos(p) * cos(yaw)) * float(c["dist"])
	_cam.fov = c["fov"]
	_cam.look_at_from_position(target + offset, target, Vector3.UP)
	_update_label()


# --- Materials and meshes ------------------------------------------------------------------------------------

func _mat(kind: int, col: Color, col_b := Color.WHITE, pattern := 1.0, emit := 0.0, tex: Texture2D = null) -> ShaderMaterial:
	var key := "%d|%s|%s|%.2f|%.2f|%s" % [kind, col.to_html(), col_b.to_html(), pattern, emit, str(tex)]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("colour", col)
	m.set_shader_parameter("colour_b", col_b)
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("emit", emit)
	if tex != null:
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("use_tex", true)
	_mats[key] = m
	return m


var _hull_mats := {}
var _dress_mats := {}


## One ink material per line width: Forward+ draws copies of a mesh in one call only when they share their material too (THE-314).
func _hull(width := 0.045) -> ShaderMaterial:
	var key := snappedf(width, 0.0005)
	if not _hull_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = HULL
		m.set_shader_parameter("width", key)
		_hull_mats[key] = m
	return _hull_mats[key]


## A twin of a mesh with its normals averaged over shared corners, so the inverted hull closes at box edges.
func _smooth_twin(mesh: Mesh) -> ArrayMesh:
	var known: Variant = _twin_key(mesh)
	var kept := _model_twins if known is String else _twins
	if kept.has(known):
		return kept[known]
	if mesh is BoxMesh and (mesh as BoxMesh).subdivide_width + (mesh as BoxMesh).subdivide_height + (mesh as BoxMesh).subdivide_depth == 0:
		kept[known] = _box_twin((mesh as BoxMesh).size)
		return kept[known]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		# this fetches the mesh back from the graphics card and waits for it, a ready-made shape's too: keep the twins few
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if arrays[Mesh.ARRAY_NORMAL] == null or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var norms := PackedVector3Array()
		norms.resize(verts.size())
		var sums := {}
		for i in verts.size():
			var key := Vector3i((verts[i] * 1000.0).round())
			sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i]
		for i in verts.size():
			var key := Vector3i((verts[i] * 1000.0).round())
			norms[i] = (sums[key] as Vector3).normalized()
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_TEX_UV] = null
		arrays[Mesh.ARRAY_TANGENT] = null
		arrays[Mesh.ARRAY_COLOR] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	kept[known] = out
	return out


## A box's twin from its size alone, with nothing fetched from the graphics card: eight corners, each normal pointing out of its corner.
static func _box_twin(size: Vector3) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	for i in 8:
		var way := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		verts.append(way * size / 2.0)
		norms.append(way.normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([1, 5, 7, 1, 7, 3, 0, 2, 6, 0, 6, 4, 2, 3, 7, 2, 7, 6,
			0, 4, 5, 0, 5, 1, 4, 6, 7, 4, 7, 5, 0, 1, 3, 0, 3, 2])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## What a twin is kept under: a model's mesh by its place in the file, a plain shape by its measures, else the mesh itself
## (made for this one scene, so its twin goes with the scene).
func _twin_key(mesh: Mesh) -> Variant:
	if mesh.resource_path != "":
		return mesh.resource_path
	if mesh is BoxMesh:
		return (mesh as BoxMesh).size
	if mesh is CylinderMesh:
		var c := mesh as CylinderMesh
		return [c.top_radius, c.bottom_radius, c.height, c.radial_segments, c.rings, c.cap_top, c.cap_bottom]
	if mesh is SphereMesh:
		var b := mesh as SphereMesh
		return ["ball", b.radius, b.height, b.radial_segments, b.rings, b.is_hemisphere]
	if mesh is TorusMesh:
		var r := mesh as TorusMesh
		return ["ring", r.inner_radius, r.outer_radius, r.rings, r.ring_segments]
	return mesh


func _add_hull(mi: MeshInstance3D, width := 0.045) -> void:
	if mi.mesh == null or OS.get_cmdline_user_args().has("--nohull"):
		return
	var twin := MeshInstance3D.new()
	twin.mesh = _smooth_twin(mi.mesh)
	twin.material_override = _hull(width)
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Quality.tag_ink(twin)
	mi.add_child(twin)


func _shape(mesh: Mesh, mat: Material, pos: Vector3, yaw := 0.0, parent: Node = null, outline := true, hull_w := 0.045) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = yaw
	(parent if parent != null else self).add_child(mi)
	if outline:
		_add_hull(mi, hull_w)
	return mi


## Boxes and posts of one size are one mesh, so copies can be drawn in one call (THE-314). Never resize one after making it.
var _box_meshes := {}
var _post_meshes := {}


func _box(size: Vector3, mat: Material, base: Vector3, yaw := 0.0, parent: Node = null, outline := true) -> MeshInstance3D:
	var bm := _box_meshes.get(size) as BoxMesh
	if bm == null:
		bm = BoxMesh.new()
		bm.size = size
		_box_meshes[size] = bm
	return _shape(bm, mat, base + Vector3(0, size.y / 2.0, 0), yaw, parent, outline)


func _cyl(d: float, h: float, mat: Material, base: Vector3, parent: Node = null, outline := true, segs := 16) -> MeshInstance3D:
	var key := Vector3(d, h, segs)
	var cm := _post_meshes.get(key) as CylinderMesh
	if cm == null:
		cm = CylinderMesh.new()
		cm.top_radius = d / 2.0
		cm.bottom_radius = d / 2.0
		cm.height = h
		cm.radial_segments = segs
		cm.rings = 1
		_post_meshes[key] = cm
	return _shape(cm, mat, base + Vector3(0, h / 2.0, 0), 0.0, parent, outline)


## A frustum (four sloped faces and an underside) from a base rectangle up to a smaller top rectangle: a roof tier.
## UV.x runs along the eave and UV.y up the slope, in metres, for the tile pattern.
func _frustum(bw: float, bd: float, tw: float, td: float, h: float) -> ArrayMesh:
	var b := [Vector3(-bw / 2, 0, -bd / 2), Vector3(bw / 2, 0, -bd / 2), Vector3(bw / 2, 0, bd / 2), Vector3(-bw / 2, 0, bd / 2)]
	var t := [Vector3(-tw / 2, h, -td / 2), Vector3(tw / 2, h, -td / 2), Vector3(tw / 2, h, td / 2), Vector3(-tw / 2, h, td / 2)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var j := (i + 1) % 4
		var a: Vector3 = b[i]
		var bb: Vector3 = b[j]
		var c: Vector3 = t[j]
		var d: Vector3 = t[i]
		var len_e := a.distance_to(bb)
		var slope := ((a + bb) / 2.0).distance_to((c + d) / 2.0)
		var out_n := (((a + bb) / 2.0) * Vector3(1, 0, 1)).normalized()
		_tri(st, a, bb, c, out_n, Vector2(0, 0), Vector2(len_e, 0), Vector2(len_e * 0.8, slope))
		_tri(st, a, c, d, out_n, Vector2(0, 0), Vector2(len_e * 0.8, slope), Vector2(len_e * 0.2, slope))
	_tri(st, b[0], b[2], b[1], Vector3.DOWN, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_tri(st, b[0], b[3], b[2], Vector3.DOWN, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_tri(st, t[0], t[1], t[2], Vector3.UP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_tri(st, t[0], t[2], t[3], Vector3.UP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	st.generate_normals()
	return st.commit()


## One triangle, wound so its front (Godot: clockwise) faces the way `outward` points.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(outward) > 0.0:
		var tmp := b
		b = c
		c = tmp
		var tu := ub
		ub = uc
		uc = tu
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_uv(uc)
	st.add_vertex(c)


# --- Kenney and Meshy pieces ---------------------------------------------------------------------------------

func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var have := false
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = xf * (n as MeshInstance3D).get_aabb()
		have = true
	for c in n.get_children():
		if c is Node3D:
			var sub := _aabb(c, xf * (c as Node3D).transform)
			if sub.size != Vector3.ZERO:
				out = sub if not have else out.merge(sub)
				have = true
	return out


## Swaps a loaded model's materials for the toon fill (keeping its own texture) and gives every mesh its ink line.
func _dress(node: Node, tint := Color.WHITE, hull_w := 0.045, emit := 0.0) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() is MeshInstance3D:
			continue
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _dress_mat(mi.mesh.surface_get_material(i), tint, emit))
		_add_hull(mi, hull_w)


## One fill material per look, shared by every copy of a house or lantern (THE-314). To change one copy only, give it its own.
func _dress_mat(src: Material, tint: Color, emit: float) -> ShaderMaterial:
	var bm := src as BaseMaterial3D
	var picture: Texture2D = bm.albedo_texture if bm != null else null
	var colour := tint if bm == null or picture != null else bm.albedo_color * tint
	var key := [picture, colour, emit]
	if not _dress_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = TOON
		m.set_shader_parameter("colour", colour)
		m.set_shader_parameter("emit", emit)
		if picture != null:
			m.set_shader_parameter("tex", picture)
			m.set_shader_parameter("use_tex", true)
		_dress_mats[key] = m
	return _dress_mats[key]


## Loads a model, fits it to a width (its widest footprint side) or a height, stands it on the ground at pos.
func _piece(path: String, pos: Vector3, yaw: float, width := 0.0, height := 0.0, tint := Color.WHITE, hull_w := 0.045, emit := 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	add_child(holder)
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	var box := _aabb(inst, Transform3D.IDENTITY)
	var s := 1.0
	if width > 0.0:
		s = width / maxf(box.size.x, box.size.z)
	elif height > 0.0:
		s = height / box.size.y
	inst.scale = Vector3.ONE * s
	var c := box.get_center()
	inst.position = Vector3(-c.x, -box.position.y, -c.z) * s
	holder.add_child(inst)
	_dress(inst, tint, hull_w / s * s, emit)
	if path == T + "lantern.glb":
		_clear_near(holder, 2.8)
	elif path.begins_with(T + "tree"):
		_clear_near(holder, 4.5)
	return holder


## A post or a treetop right against the camera would fill the whole picture (the camera comes in to 4 m when there's a
## house behind it), so these thin out once the lens is within `m` metres of their middle.
func _clear_near(n: Node, m: float) -> void:
	var parts: Array[Node] = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		parts.append(n)
	for g: GeometryInstance3D in parts:
		g.visibility_range_begin = m
		g.visibility_range_begin_margin = 0.8
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


# --- The ground and the spec's pieces ------------------------------------------------------------------------

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 420)
	var outer := _shape(plane, _mat(2, GRASS_A, GRASS_B), Vector3(0, -0.04, -40), 0.0, null, false)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a worn dirt disc under the whole square, as the spec's ground ellipse
	var dirt := _cyl(30.0, 0.06, _mat(3, DIRT_A, DIRT_B), Vector3(0, -0.02, 0), null, false, 48)
	dirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_spec_pieces() -> void:
	var houses := 0
	for b: Dictionary in _spec["boxes"]:
		var role: String = b["role"]
		var pos := Vector3(b["x"], b["y"], b["z"])
		var yaw: float = b["yaw"]
		match role:
			"paving":
				var p := _cyl(float(b["w"]) + 1.0, 0.1, _mat(1, Color("bdb29c"), Color("968c7a"), 1.0), Vector3(0, 0.0, 0), null, false, 48)
				p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var rim := _cyl(float(b["w"]) + 1.0, 0.16, _mat(0, Color("8d8576")), Vector3(0, 0, 0), null, false, 48)
				rim.scale = Vector3(1.0, 0.5, 1.0)
				rim.queue_free()
			"path":
				var r := _box(Vector3(float(b["w"]), 0.1, float(b["d"])), _mat(1, Color("b3a891"), Color("968b78")), Vector3(pos.x, 0.0, pos.z), yaw, null, false)
				r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"wall":
				_house(b)
				houses += 1
			"stall":
				_stall(b)
			"lamp":
				if float(b["w"]) < 0.3:
					_lamp(pos)
			"barrel":
				var barrel := _cyl(float(b["w"]), float(b["h"]), _mat(7, Color("8a6240")), pos, null, true, 12)
				barrel.scale = Vector3(1, 1, 1)
				_blockers.append({"c": Vector2(pos.x, pos.z), "r": 0.6})
			"crate":
				_box(Vector3(float(b["w"]), float(b["h"]), float(b["d"])), _mat(7, Color("b48f58")), pos, yaw)
				_blockers.append({"c": Vector2(pos.x, pos.z), "r": 0.8})
			"fence":
				_piece(T + "fence.glb", pos, yaw + 90.0, float(b["w"]) * 0.9, 0.0, Color(0.85, 0.7, 0.55), 0.03)


func _house(b: Dictionary) -> void:
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	var yaw: float = b["yaw"]
	var base := Vector3(b["x"], 0.0, b["z"])
	var root := Node3D.new()
	root.position = base
	root.rotation_degrees.y = yaw
	add_child(root)
	var two := h > 4.0
	var h1 := 2.6 if two else h
	# the plinth, the plaster ground storey with its timber rail
	_box(Vector3(w + 0.2, 0.35, d + 0.2), _mat(0, Color("8d8576")), Vector3.ZERO, 0.0, root)
	_box(Vector3(w, h1 - 0.35, d), _mat(5, PLASTER, TIMBER), Vector3(0, 0.35, 0), 0.0, root)
	# corner posts
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.22, h1, 0.22), _mat(0, TIMBER), Vector3(sx * w / 2.0, 0.0, sz * d / 2.0), 0.0, root)
	var top_y := h1
	var tw := w
	var td := d
	if two:
		# a flared roof tier between the storeys, then the narrower upper storey
		var r1 := MeshInstance3D.new()
		r1.mesh = _frustum(w + 1.8, d + 1.8, w * 0.9, d * 0.9, 0.85)
		r1.material_override = _mat(4, ROOF_A, ROOF_B)
		r1.position = Vector3(0, h1 - 0.1, 0)
		root.add_child(r1)
		_add_hull(r1)
		top_y = h1 + 0.75
		tw = w * 0.82
		td = d * 0.82
		var h2 := h - h1 - 0.2
		_box(Vector3(tw, h2, td), _mat(5, PLASTER, TIMBER), Vector3(0, top_y, 0), 0.0, root)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_box(Vector3(0.2, h2, 0.2), _mat(0, TIMBER), Vector3(sx * tw / 2.0, top_y, sz * td / 2.0), 0.0, root)
		top_y += h2
	# the big top roof, with a flared eave and a finial
	var rh := 1.7 if two else 1.9
	var r2 := MeshInstance3D.new()
	r2.mesh = _frustum(tw + 2.0, td + 2.0, maxf(tw * 0.22, 0.5), maxf(td * 0.22, 0.5), rh)
	r2.material_override = _mat(4, ROOF_A, ROOF_B)
	r2.position = Vector3(0, top_y - 0.1, 0)
	root.add_child(r2)
	_add_hull(r2)
	_cyl(0.16, 0.7, _mat(0, Color("d9a441")), Vector3(0, top_y + rh - 0.2, 0), root, true, 8)
	# door and lit windows on the side that faces the square
	var local_to_centre := root.global_transform.basis.inverse() * (-base).normalized()
	var face := 1.0 if local_to_centre.z > 0.0 else -1.0
	var door := _box(Vector3(1.0, 1.85, 0.16), _mat(0, Color("4a2f20")), Vector3(0, 0.35, face * (d / 2.0 + 0.04)), 0.0, root)
	door.name = "Door"
	_box(Vector3(1.3, 0.12, 0.5), _mat(0, Color("d9a441")), Vector3(0, 2.2, face * (d / 2.0 + 0.1)), 0.0, root, false)
	for k in [-1.0, 1.0]:
		var ww := minf(w * 0.28, 1.2)
		_box(Vector3(ww, 0.9, 0.1), _mat(0, Color("ffd36a"), Color.WHITE, 1.0, 0.35), Vector3(k * w * 0.3, 1.2, face * (d / 2.0 + 0.04)), 0.0, root)
		if two:
			_box(Vector3(ww * 0.9, 0.85, 0.1), _mat(0, Color("ffd36a"), Color.WHITE, 1.0, 0.35), Vector3(k * tw * 0.28, top_y - 1.5, face * (td / 2.0 + 0.04)), 0.0, root)
	_blockers.append({"c": Vector2(base.x, base.z), "hx": w / 2.0 + 0.9, "hz": d / 2.0 + 0.9, "yaw": yaw})


func _stall(b: Dictionary) -> void:
	var pos := Vector3(b["x"], 0.0, b["z"])
	var yaw: float = b["yaw"]
	var stall := _piece(T + "stall-red.glb", pos, yaw + 90.0, 2.7, 0.0, Color.WHITE, 0.04)
	# goods on the counter (Meshy props), and a stallholder behind
	var goods := ["apple_basket", "fruit_stack", "ice_cream_tub", "apple_basket", "fruit_stack"]
	var idx := _people.size() + int(abs(pos.x * 3.0 + pos.z)) % 3
	var gp: String = goods[idx % goods.size()]
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	for k in 2:
		var local := Vector3(-0.55 + 1.1 * k, 1.0, 0.4)
		var wp := pos + rot * local
		_piece(C + "props/%s.glb" % (gp if k == 0 else goods[(idx + 1) % goods.size()]), wp, yaw + _rng.randf_range(-20, 20), 0.0, 0.5, Color.WHITE, 0.02)
	_blockers.append({"c": Vector2(pos.x, pos.z), "r": 1.45})
	_people.append({"stall_at": pos, "yaw": yaw})


func _lamp(pos: Vector3) -> void:
	_piece(T + "lantern.glb", pos, 0.0, 0.0, 3.1, Color(1.0, 0.95, 0.85), 0.03, 0.0)
	_lamps.append(pos + Vector3(0, 2.9, 0))
	var om := OmniLight3D.new()
	om.position = pos + Vector3(0, 2.7, 0)
	om.omni_range = 8.0
	om.light_color = Color("ffb868")
	var lamp_now: float = _look_now["lamp"]  # a lamp built later (streaming) matches the light now
	om.light_energy = lamp_now
	om.visible = lamp_now > 0.0
	Quality.tune_lamp(om)
	add_child(om)
	_lamp_lights.append(om)
	_clear_near(_cyl(0.46, 0.5, _mat(0, Color("ffd9a0"), Color.WHITE, 1.0, 0.9), pos + Vector3(0, 2.65, 0), null, false, 8), 2.8)
	_blockers.append({"c": Vector2(pos.x, pos.z), "r": 0.5, "word": "lamp"})


func _build_fountain() -> void:
	var stone := _mat(0, Color("b7b2a6"))
	var water := _mat(6, Color("5ea8cf"), Color("a7dbf0"))
	var ring := _cyl(4.6, 0.7, stone, Vector3.ZERO, null, true, 32)
	ring.name = "FountainBasin"
	var inner := _cyl(3.9, 0.2, water, Vector3(0, 0.55, 0), null, false, 32)
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cyl(1.3, 2.0, stone, Vector3(0, 0.1, 0), null, true, 16)
	_cyl(2.4, 0.3, stone, Vector3(0, 1.85, 0), null, true, 20)
	_cyl(2.0, 0.12, water, Vector3(0, 2.15, 0), null, false, 20)
	_cyl(0.5, 0.9, stone, Vector3(0, 2.1, 0), null, true, 10)
	var cap := SphereMesh.new()
	cap.radius = 0.5
	cap.height = 1.0
	cap.radial_segments = 12
	cap.rings = 6
	_shape(cap, _mat(0, Color("d9a441")), Vector3(0, 3.35, 0))
	_blockers.append({"c": Vector2.ZERO, "r": 2.7})
	# a ring of planted bushes round the base, as the painting has
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		var bm := SphereMesh.new()
		bm.radius = 0.55
		bm.height = 0.95
		bm.radial_segments = 10
		bm.rings = 5
		_shape(bm, _mat(0, Color("4f8a3f")), Vector3(cos(a) * 3.35, 0.4, sin(a) * 3.35), rad_to_deg(a))
	_blockers.append({"c": Vector2.ZERO, "r": 3.4})


## Strings between the lamp tops, with little flags on them (the painting's festival bunting).
func _build_bunting() -> void:
	if _lamps.size() < 2:
		return
	var sorted := _lamps.duplicate()
	sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2(a.z, a.x) < atan2(b.z, b.x))
	var colours := [Color("d9402f"), Color("f2c14e"), Color("3f9bb0"), Color("f4efe2"), Color("7bb35a")]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := SurfaceTool.new()
	line.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := sorted.size()
	for i in n:
		var a: Vector3 = sorted[i]
		var b: Vector3 = sorted[(i + 1) % n]
		var steps := 22
		var prev := a
		for s in range(1, steps + 1):
			var t := float(s) / steps
			var p := a.lerp(b, t)
			p.y -= 1.5 * 4.0 * t * (1.0 - t)
			_ribbon(line, prev, p, 0.025)
			if s % 2 == 0 and s < steps:
				var col: Color = colours[(s / 2 + i) % colours.size()]
				var dir := (p - prev).normalized()
				var f := [p - dir * 0.18, p + dir * 0.18, p + Vector3(0, -0.42, 0)]
				for v in f:
					st.set_color(col)
					st.add_vertex(v)
				for v in [f[0], f[2], f[1]]:
					st.set_color(col)
					st.add_vertex(v)
			prev = p
	var fm := MeshInstance3D.new()
	fm.mesh = st.commit()
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.material_override = fmat
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fm)
	var lm := MeshInstance3D.new()
	lm.mesh = line.commit()
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("3a2a22")
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.material_override = lmat
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lm)


func _ribbon(st: SurfaceTool, a: Vector3, b: Vector3, w: float) -> void:
	var up := Vector3.UP * w
	for quad in [[a - up, b - up, b + up, a + up]]:
		for v in [quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]]:
			st.add_vertex(v)


## Low hedges along both edges of every road outside the plaza, as the painting's lots have; skipped where a house stands.
func _build_hedges() -> void:
	var hedge_mat := _mat(2, Color("3f7a33"), Color("57923c"), 0.6)
	for b: Dictionary in _spec["boxes"]:
		if b["role"] != "path":
			continue
		var centre := Vector2(b["x"], b["z"])
		var u := centre.normalized()
		var perp := Vector2(-u.y, u.x)
		var r := 9.5
		while r < 30.0:
			for side in [-1.0, 1.0]:
				var p: Vector2 = u * (r + 2.1) + perp * side * (float(b["w"]) * 0.5 + 0.45)
				if _free(p) and p.length() < 33.0:
					var seg := _box(Vector3(4.2, 0.75, 0.7), hedge_mat, Vector3(p.x, 0, p.y), rad_to_deg(atan2(-u.y, u.x)), null, false)
					seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			r += 4.2


func _build_sky_props() -> void:
	var cloud_mat := _mat(0, Color("fbfbff"), Color.WHITE, 1.0, 0.25)
	for i in 9:
		var c := Node3D.new()
		c.position = Vector3(-170.0 + i * 44.0 + _rng.randf_range(-10, 10), _rng.randf_range(26.0, 44.0), -215.0 - _rng.randf() * 30.0)
		add_child(c)
		for k in 6:
			var sm := SphereMesh.new()
			var rr := _rng.randf_range(7.0, 13.0)
			sm.radius = rr
			sm.height = rr * 1.5
			sm.radial_segments = 12
			sm.rings = 6
			var mi := _shape(sm, cloud_mat, Vector3((k - 2.5) * 9.0, _rng.randf_range(-1, 3), _rng.randf_range(-3, 3)), 0.0, c, false)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Scenery beyond the square -------------------------------------------------------------------------------

func _build_scenery() -> void:
	var tree_paths := [T + "tree-high-round.glb", T + "tree.glb", T + "tree-crooked.glb"]
	for i in 90:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(26.0, 70.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 0.8 - 8.0)
		if p.z > 8.0:
			continue  # keep the camera's side clear
		# keep the roads' ends clear
		var clear := false
		for ang in [0, 58, 100, 152, 212, 258, 305]:
			var dir := Vector2(sin(deg_to_rad(ang)), -cos(deg_to_rad(ang)))
			var along := Vector2(p.x, p.z).dot(dir)
			var across := absf(Vector2(p.x, p.z).cross(dir))
			if along > 0.0 and across < 4.0:
				clear = true
		if clear:
			continue
		var path: String = tree_paths[_rng.randi() % tree_paths.size()]
		var tint := Color.WHITE.lerp(Color(0.95, 1.0, 0.5), 0.6 + _rng.randf() * 0.4)
		_piece(path, p, _rng.randf() * 360.0, 0.0, _rng.randf_range(4.5, 8.0), tint, 0.06)
	for i in 36:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(17.5, 40.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var bm := SphereMesh.new()
		var s := _rng.randf_range(0.5, 1.1)
		bm.radius = s
		bm.height = s * 1.5
		bm.radial_segments = 10
		bm.rings = 5
		var near_road := false
		for ang in [0, 58, 100, 152, 212, 258, 305]:
			var dir := Vector2(sin(deg_to_rad(ang)), -cos(deg_to_rad(ang)))
			var along := Vector2(p.x, p.z).dot(dir)
			if along > 0.0 and absf(Vector2(p.x, p.z).cross(dir)) < 3.4:
				near_road = true
		if near_road:
			continue
		_shape(bm, _mat(0, Color("4f8a3f").lerp(Color("6fa24a"), _rng.randf())), p + Vector3(0, s * 0.5, 0), _rng.randf() * 360.0)
	var rocks := [T.replace("town", "models") + "rock_smallA.glb", T.replace("town", "models") + "rock_largeA.glb", T.replace("town", "models") + "rock_smallC.glb"]
	for i in 14:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(18.0, 36.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		_piece(rocks[i % rocks.size()], p, _rng.randf() * 360.0, _rng.randf_range(0.7, 1.6), 0.0, Color(0.85, 0.85, 0.9), 0.035)
	# far hills, so the top of the frame has a horizon to sit against
	for i in 9:
		var cone := CylinderMesh.new()
		cone.top_radius = 6.0
		cone.bottom_radius = 38.0
		cone.height = _rng.randf_range(16.0, 30.0)
		cone.radial_segments = 14
		var hill := _shape(cone, _mat(0, Color("5f8f9a"), Color.WHITE, 1.0, 0.1), Vector3(-130 + i * 32.0, cone.height / 2.0 - 2.0, -165 - _rng.randf() * 30.0), 0.0, null, false)
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- People: Pip, villagers, animals --------------------------------------------------------------------------

func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found:
			return found
	return null


func _creature_tint(node: Node, skin: Texture2D, line: float, tint := Color.WHITE, hue := 0.0) -> void:
	var hull := ShaderMaterial.new()
	hull.shader = PIP_HULL
	hull.set_shader_parameter("thickness", line)
	var dir := (Vector3.ZERO - _sun.global_position).normalized() if _sun.is_inside_tree() else Vector3(-0.5, -0.6, 0.4)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = PIP_TOON
			mat.set_shader_parameter("base_colour", tint)
			if hue != 0.0:
				mat.set_shader_parameter("hue_turn", hue)
			mat.set_shader_parameter("light_dir", dir)
			if skin:
				mat.set_shader_parameter("base_tex", skin)
			elif src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				mat.set_shader_parameter("base_tex", (src as BaseMaterial3D).albedo_texture)
			else:
				mat.set_shader_parameter("use_texture", false)
			mat.next_pass = hull
			mi.set_surface_override_material(i, mat)


## The model's lowest and highest points (world, before any scale), over all its meshes.
func _model_extent(node: Node3D) -> Vector2:
	var lo := INF
	var hi := -INF
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var corners := mi.global_transform * mi.get_aabb()
		lo = minf(lo, corners.position.y)
		hi = maxf(hi, corners.end.y)
	return Vector2(lo, hi)


static var _under_mat: ShaderMaterial
var _blob_quads := {}


func _blob(pos: Vector3, radius: float) -> MeshInstance3D:
	var qm := _blob_quads.get(radius) as QuadMesh
	if qm == null:
		qm = QuadMesh.new()
		qm.size = Vector2(radius * 2.0, radius * 2.0)
		_blob_quads[radius] = qm
	if _under_mat == null:   # one for them all: made per blob, every villager had a shader of their own to compile
		_under_mat = ShaderMaterial.new()
		_under_mat.shader = Shader.new()
		_under_mat.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;\nvoid fragment() {\n\tfloat d = length(UV - vec2(0.5)) * 2.0;\n\tALBEDO = vec3(0.12, 0.1, 0.18);\n\tALPHA = (1.0 - smoothstep(0.55, 1.0, d)) * 0.38;\n}\n"
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.material_override = _under_mat
	mi.rotation_degrees.x = -90
	mi.position = pos + Vector3(0, 0.12, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## How deep a villager's soles go into the floor in their own walk, as a share of their height.
const SOLE := 0.015


## A rigged creature standing at pos, fitted to a height, facing yaw degrees, idling on a clip.
func _creature(path: String, pos: Vector3, yaw: float, height: float, skin: Texture2D = null, tint := Color.WHITE, line := 0.02, hue := 0.0) -> Node3D:
	var body := (load(path) as PackedScene).instantiate() as Node3D
	add_child(body)
	body.position = pos
	body.rotation_degrees.y = yaw
	var ext := _model_extent(body)
	var natural := ext.y - ext.x
	var lift := -ext.x
	# the kit's skinned bodies report a bind box of about 0.01 (bones carry a 0.01 scale); they stand about 1 high
	if natural < 0.05:
		natural = 1.0
		lift = 0.0
	var k := height / natural
	body.scale = Vector3.ONE * k
	body.position.y += lift * k
	_creature_tint(body, skin, line / maxf(height, 0.3) * 1.0, tint, hue)
	var anim := _find(body, "AnimationPlayer") as AnimationPlayer
	if anim != null:
		var pick := SharedClips.dress(body, anim, absi(hash(pos)))   # not _rng: that would move everyone placed after
		if pick != "":
			anim.play(pick)
			anim.seek(_rng.randf() * anim.current_animation_length, true)
			anim.speed_scale = _rng.randf_range(0.8, 1.1)
	body.set_meta("tall", height)
	if pos.y < 0.1:
		body.position.y += height * SOLE
		body.set_meta("on_ground", true)   # feet on the floor, not up on a step: the 3D districts lift them onto the paving (stand_y)
	body.set_meta("blob", _blob(pos, height * 0.55))  # routines (npc_routines.gd) move the shadow blob with the body
	return body


func _build_people() -> void:
	# Pip: the live 3D model, dressed as in pip_live3d.gd, standing near the fountain, 1.15 m tall.
	_pip = PIP_MODEL.instantiate() as Node3D
	add_child(_pip)
	_pip.position = Vector3(2.5, 0.0, 5.0)
	var hull := ShaderMaterial.new()
	hull.shader = PIP_HULL
	hull.set_shader_parameter("thickness", 0.022)
	var sun_dir := (Vector3.ZERO - LIGHTS["day"]["pos"]).normalized()
	for mi: MeshInstance3D in _pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = PIP_TOON
			mat.set_shader_parameter("light_dir", sun_dir)
			var mname := src.resource_name if src else ""
			if mname.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif mname == "pip_brow":
				mat.set_shader_parameter("base_tex", PIP_BROW)
			else:
				mat.set_shader_parameter("base_tex", PIP_BODY)
				mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
	_pip_anim = _pip.get_node("AnimationPlayer") as AnimationPlayer
	for clip in _pip_anim.get_animation_list():
		_pip_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	PipFace.wake(_pip)
	_pip_anim.play("pip_idle")
	_pip.scale = Vector3.ONE * 0.26
	_blob(_pip.position, 0.6)

	# Villagers (the frog kit's four skins) at the stalls and about the fountain, a goose, the ox and the wheelbarrow.
	var skins := ["bulratha", "croaksworth", "spawnbury", "toad_grump"]
	var k := 0
	for p: Dictionary in _people.duplicate():
		if not p.has("stall_at"):
			continue
		var pos: Vector3 = p["stall_at"]
		var yaw: float = p["yaw"]
		var behind := pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -0.55)
		var tex := load(C + "frog/skins/%s.png" % skins[k % skins.size()]) as Texture2D
		_creature(C + "frog/frog_live.glb", behind, yaw, 1.3, tex, Color.WHITE, 0.024)
		k += 1
	var strollers := [Vector3(-3.5, 0, 3.0), Vector3(4.6, 0, -2.4), Vector3(-1.5, 0, -4.8), Vector3(6.2, 0, 2.2)]
	for i in strollers.size():
		var tex := load(C + "frog/skins/%s.png" % skins[(i + 1) % skins.size()]) as Texture2D
		_creature(C + "frog/frog_live.glb", strollers[i], _rng.randf() * 360.0, 1.25, tex, Color.WHITE, 0.024)
		_blockers.append({"c": Vector2(strollers[i].x, strollers[i].z), "r": 0.45})
	_creature(C + "squirrel_cel/squirrel_cel_live.glb", Vector3(-6.0, 0, 6.5), 200.0, 1.0, null, Color.WHITE, 0.02)
	_creature(C + "goose/goose_live.glb", Vector3(-4.2, 0, -6.2), 30.0, 0.8, null, Color.WHITE, 0.02)
	_creature(C + "ox/ox_live.glb", Vector3(9.4, 0, 6.8), 250.0, 1.5, null, Color.WHITE, 0.02)
	_piece(C + "wheelbarrow/wheelbarrow_live.glb", Vector3(-6.5, 0, -2.0), 60.0, 1.3, 0.0, Color.WHITE, 0.025)
	_blockers.append({"c": Vector2(-4.2, -6.2), "r": 0.5})
	_blockers.append({"c": Vector2(9.4, 6.8), "r": 1.0})


# --- Movement and views ---------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _pip == null:
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# "up" is up the screen, whatever camera Tab has picked: turn the stick by the camera's yaw
	dir = dir.rotated(-deg_to_rad(float(CAMS[_cam_name]["yaw"])))
	var moving := dir.length() > 0.1
	if moving:
		var step := Vector3(dir.x, 0, dir.y).normalized() * 2.9 * delta
		for axis in [Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			var np: Vector3 = _pip.position + axis
			if _free(Vector2(np.x, np.z)):
				_pip.position = np
		var face := atan2(dir.x, dir.y)
		_pip.rotation.y = lerp_angle(_pip.rotation.y, face, minf(1.0, delta * 12.0))
	if moving != _pip_moving:
		_pip_moving = moving
		var gait := PipLoops.gait(2.9 / _pip.scale.x, false)
		_pip_anim.play(gait[0] if moving else "pip_idle")
		_pip_anim.speed_scale = gait[1] if moving else 1.0


func _free(p: Vector2) -> bool:
	if p.length() > 34.0:
		return false
	for b: Dictionary in _blockers:
		var c: Vector2 = b["c"]
		if b.has("r"):
			if p.distance_to(c) < float(b["r"]):
				return false
		else:
			var local := (p - c).rotated(deg_to_rad(float(b["yaw"])))
			if absf(local.x) < float(b["hx"]) and absf(local.y) < float(b["hz"]):
				return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_view = (_view + 1) % 3
		_apply_view()
	elif event.is_action_pressed("ui_focus_next"):
		var names := CAMS.keys()
		_apply_camera(names[(names.find(_cam_name) + 1) % names.size()])
	elif event.is_action_pressed("ui_page_down"):
		_set_paint(not _paint_on)
	elif event.is_action_pressed("ui_focus_prev"):
		var names := LIGHTS.keys()
		_apply_light(names[(names.find(_light_name) + 1) % names.size()])


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_paint_rect = ColorRect.new()
	_paint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = PAINT
	pm.set_shader_parameter("grain_tex", GRAIN_TEX)
	_paint_rect.material = pm
	_paint_rect.visible = false
	layer.add_child(_paint_rect)
	_split_clip = Control.new()
	_split_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_split_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_split_clip.clip_contents = true
	layer.add_child(_split_clip)
	_painted_rect = TextureRect.new()
	_painted_rect.texture = PAINTED
	_painted_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_painted_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_painted_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_split_clip.add_child(_painted_rect)
	_label = Label.new()
	_label.position = Vector2(20, 12)
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)
	get_viewport().size_changed.connect(_apply_view)
	_apply_view()


func _set_paint(on: bool) -> void:
	_paint_on = on
	_paint_rect.visible = on
	_update_label()


func _apply_view() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	_painted_rect.size = size
	_painted_rect.position = Vector2.ZERO
	_split_clip.position = Vector2.ZERO
	match _view:
		0:
			_split_clip.size = Vector2.ZERO
		1:
			_split_clip.size = size
		2:
			_split_clip.size = Vector2(size.x * 0.5, size.y)
	_update_label()


func _update_label() -> void:
	if _label == null:
		return
	var v: String = ["3D", "painted", "split: painted | 3D"][_view]
	_label.text = "Market Square probe  [%s]  camera: %s  light: %s  paint pass: %s   (Enter: view, Tab: camera, Shift+Tab: light, PgDn: paint pass)" % [v, _cam_name, _light_name, "on" if _paint_on else "off"]
	_label.visible = _shot_dir == ""


## Average frames per second over six seconds of the painted camera, once the first frames have settled.
func _measure_fps() -> void:
	await get_tree().create_timer(2.5).timeout
	var samples: Array[float] = []
	for i in 12:
		await get_tree().create_timer(0.5).timeout
		samples.append(Engine.get_frames_per_second())
	var sum := 0.0
	for f in samples:
		sum += f
	print("PROBE_FPS avg ", snappedf(sum / samples.size(), 0.1), " min ", samples.min(), " window ", get_window().size, " draw_calls ",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


# --- Shots for the write-up -----------------------------------------------------------------------------------

func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	await get_tree().create_timer(1.2).timeout
	var jobs := [["painted", "day", false], ["painted", "day", true], ["painted", "golden", false], ["painted", "dusk", false], ["blockout", "day", false], ["close", "day", false], ["low", "day", false], ["low", "golden", true], ["orbit", "day", false]]
	if OS.get_cmdline_user_args().has("--only-main"):
		jobs = [[_cam_name, _light_name, _paint_on]]
	for j in jobs:
		_apply_camera(j[0])
		_apply_light(j[1])
		_set_paint(j[2])
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot_dir.path_join("%s_%s%s.png" % [j[0], j[1], "_paint" if j[2] else ""]))
	var info := {"fps": Engine.get_frames_per_second(), "draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	print("PROBE_INFO ", JSON.stringify(info))
	get_tree().quit()
