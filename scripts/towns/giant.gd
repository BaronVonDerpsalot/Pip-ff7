class_name Giant
extends Node3D
## The sleeping giant of the Broken Hills (THE-451, docs/plans/tidesend-wilds.md, docs/recipes/giant.md): a test of whether he looks like part of
## the land. His head and the collar of his jumper, and the crag he is buried in, which tools/giant/build.py makes round him. At first he is asleep,
## drawn back into the rock with the cliff grown over his face (tools/giant/muck.py), and only breathes. Pip coming near wakes him: an eye, then the
## other, then he shakes the muck off and puts his head out. From then on he blinks slowly and gazes about, and when Pip is close he turns to him,
## smiles, and watches him wherever he goes. He is awake until the wild is next built. Stands in the wild (wilds.gd).
## Look at him: scratch/giant/look.tscn.

const FOLDER := "res://assets/giant/"
const CLOSE := 52.0          ## metres off at which he turns to Pip, smiles, and keeps watching him
const LOSES := 62.0          ## and at which he lets him go again
const STIRS := 42.0          ## and at which he first wakes, when Pip has him well in view
const UP := 10.0              ## seconds from his first stirring until he is himself
const NECK := Vector3(0.0, -0.50, -0.10)   ## what his head turns about, in his model's units
const TURNS := 0.32          ## radians his head turns to either side; his eyes do the rest
const NODS := 0.17           ## and tips down
const BREATH := 7.5          ## seconds from one breath to the next
const MOST_TILT := 22.0      ## degrees: more, and Pip drops out of the bottom of the picture
const DOZY := 0.16           ## how far shut his eyes are when they are open
const TREES: Array = [["moss_oak", -19.0, -12.0, 0.8], ["cypress", 17.0, -17.0, 1.0], ["moss_oak_2", 27.0, -14.0, 0.7], ["cypress_2", -31.0, -9.0, 0.9],
		["moss_oak", 36.0, 2.0, 0.75], ["cypress_3", -6.0, -25.0, 0.9]]   ## on the crag: model, where in his own frame, size

const WIDE := 62.0           ## metres from his middle to the crag's foot, at the sides
const BY_HIM := 1.5          ## how many times an oak's size the one at his shoulder is

var host: Node3D
var skin := ShaderMaterial.new()
var gaze := Vector2.ZERO
var shut := DOZY
var turn := Vector2.ZERO     ## his head: radians to his left, and down
var glad := 0.0              ## how pleased he is, 0 to 1
var watching := false        ## Pip is close, and he has seen him
var woke := -1.0             ## seconds since he stirred; under 0 he is asleep under the muck, over UP it is all over
var back := Vector3.ZERO     ## how far his head is drawn back into the rock
var caked := 0.0             ## how much dirt is still on him
var still := false           ## for pictures: he keeps the face he is given
var _head := Node3D.new()    ## what sits on his head and has to go with it
var _about: Dictionary
var _muck := ShaderMaterial.new()
var _dust := ShaderMaterial.new()
var _dusty: MultiMeshInstance3D
var _under := Vector3.ZERO   ## how far back his head is when he is asleep
var _pieces: Array           ## of the muck: middle x, y, z, when it goes, where it lands x, y, z, what is left of it, how long it falls, its size
var _to := Vector2.ZERO
var _next_look := 4.0
var _next_blink := 3.0
var _blink := -1.0
var _slow := 1.0
var _turning := Vector2.ZERO ## how fast his head is going round
var _tilt := 0.0             ## degrees the camera has been tipped up for him
var _t := 0.0
var _rng := RandomNumberGenerator.new()


static func attach(to: Node3D) -> Giant:
	var g := Giant.new()
	g.name = "Giant"
	g.host = to
	g.set_process(false)
	to.add_child(g)
	return g


## Waited for, because the wild does one thing at a time on its other thread (grey_town.gd, `_apart`).
func build() -> void:
	_rng.seed = 451
	_about = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "crag.json"))
	var at := Vector2(_about["at"][0], _about["at"][1]) - (host.ground as WildGround).origin
	position = Vector3(at.x, 0.0, at.y)
	rotation.y = _about["turn"]
	var land := ShaderMaterial.new()
	land.shader = preload("res://scripts/towns/giant_land.gdshader")
	skin.shader = preload("res://scripts/towns/giant.gdshader")
	var edge := ShaderMaterial.new()
	edge.shader = preload("res://scripts/towns/giant_edge.gdshader")
	for m: ShaderMaterial in [land, edge, skin]:
		m.set_shader_parameter("paint", host.PAINT)
	# read from the disk on the other thread: together they are 12 MB
	var files: Array = await host._apart(func() -> Array: return ["giant_base.png", "crag.glb", "giant.glb"].map(func(f: String) -> Resource: return load(FOLDER + f)))
	skin.set_shader_parameter("paint_him", files[0])
	skin.set_shader_parameter("big", _about["big"])
	skin.set_shader_parameter("neck", NECK)
	_head.position = _neck()
	add_child(_head)
	var crag := _stand(files[1], land, 0.0)
	crag.name = "Crag"
	crag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # `Cast` does it (_bury)
	crag.material_override = null
	crag.set_surface_override_material(0, land)
	crag.set_surface_override_material(1, edge)
	var him := _stand(files[2], skin, _about["foot"])
	him.name = "Him"
	him.extra_cull_margin = 1.0
	await host._breath()
	await _tufts(_about["tufts"])
	var his := _about["on_him"] as Array
	var on_head := func(q: Array) -> bool: return (float(q[1]) - float(_about["foot"]) + 0.25 * float(q[2])) / float(_about["big"]) > -0.57
	await _tufts(his.filter(on_head), _head)
	await _tufts(his.filter(func(q: Array) -> bool: return not on_head.call(q)))
	_nest()
	_scatter("res://assets/nature_kit/Mushroom_Common.gltf", _about["toadstools"])
	_scatter("res://assets/nature_kit/Fern_1.gltf", _about["ferns"])
	_trees()
	await _bury()
	await host._solid_bit_by_bit(crag)
	await host._solid_bit_by_bit(him)
	set_process(true)


## The cliff over his face, and the dust that will come off it.
func _bury() -> void:
	var got: Array = await host._apart(func() -> Array:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "muck.json"))
		var open := func(part: String) -> PackedByteArray: return Marshalls.base64_to_raw(d[part][1]).decompress(int(d[part][0]), FileAccess.COMPRESSION_DEFLATE)
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = open.call("corners").to_vector3_array()
		all[Mesh.ARRAY_NORMAL] = open.call("normals").to_vector3_array()
		all[Mesh.ARRAY_COLOR] = open.call("colours").to_color_array()
		all[Mesh.ARRAY_TEX_UV] = open.call("uvs").to_vector2_array()
		all[Mesh.ARRAY_CUSTOM0] = open.call("first").to_float32_array()
		all[Mesh.ARRAY_CUSTOM1] = open.call("second").to_float32_array()
		var cast := []
		cast.resize(Mesh.ARRAY_MAX)
		cast[Mesh.ARRAY_VERTEX] = open.call("cast").to_vector3_array()
		cast[Mesh.ARRAY_INDEX] = open.call("cast_of").to_int32_array()
		return [d["back"], d["pieces"], all, cast])
	_under = Vector3(got[0][0], got[0][1], got[0][2])
	_pieces = got[1]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, got[2], [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	_muck.shader = preload("res://scripts/towns/giant_muck.gdshader")
	_muck.set_shader_parameter("paint", host.PAINT)
	var mi := MeshInstance3D.new()
	mi.name = "Muck"
	mi.mesh = mesh
	mi.material_override = _muck
	mi.extra_cull_margin = 14.0
	add_child(mi)
	# the crag's shadows come from a far plainer one, and from its far side, so that it can't shade the real one in stripes
	var dark := MeshInstance3D.new()
	dark.name = "Cast"
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, got[3])
	dark.mesh = plain
	var only_back := StandardMaterial3D.new()
	only_back.cull_mode = BaseMaterial3D.CULL_FRONT
	dark.material_override = only_back
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(dark)
	_dust.shader = preload("res://scripts/towns/giant_dust.gdshader")
	_dust.set_shader_parameter("paint", host.PAINT)
	var puffs := MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.use_custom_data = true
	puffs.mesh = QuadMesh.new()
	puffs.instance_count = _pieces.size() * 2
	for i in _pieces.size():
		var q: Array = _pieces[i]
		var size: float = q[9]
		puffs.set_instance_transform(i * 2, Transform3D(Basis.IDENTITY, Vector3(q[0], q[1], q[2] + 1.0)))
		puffs.set_instance_custom_data(i * 2, Color(float(q[3]) - 0.1, size * 1.3, 1.5, _rng.randf()))
		puffs.set_instance_transform(i * 2 + 1, Transform3D(Basis.IDENTITY, Vector3(q[4], float(q[5]) + 0.5, q[6])))
		puffs.set_instance_custom_data(i * 2 + 1, Color(float(q[3]) + float(q[8]) - 0.05, 1.2 + size * 1.2, 2.2, _rng.randf()))
	_dusty = MultiMeshInstance3D.new()
	_dusty.multimesh = puffs
	_dusty.material_override = _dust
	_dusty.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dusty.extra_cull_margin = 6.0
	_dusty.visible = false
	add_child(_dusty)
	back = _under
	caked = 1.0
	shut = 1.0


## He is awake already, for pictures.
func be_awake() -> void:
	woke = maxf(woke, UP)
	back = Vector3.ZERO
	caked = 0.0
	shut = DOZY
	_settled()


## The stones that are still stones when they land stay there, and Pip has to go round them.
func _settled() -> void:
	_dusty.visible = false
	var body := StaticBody3D.new()
	add_child(body)
	for q: Array in _pieces:
		if float(q[7]) <= 0.0:
			continue
		var round_it := CollisionShape3D.new()
		round_it.shape = SphereShape3D.new()
		(round_it.shape as SphereShape3D).radius = float(q[9]) * float(q[7]) * 0.5
		round_it.position = Vector3(q[4], q[5], q[6])
		body.add_child(round_it)


## His waking, by the second. The pieces over each eye, and when they go, are in tools/giant/muck.py (EYE_AT, FACE_AT, REST_AT).
func _waking(delta: float) -> void:
	var was := woke
	woke += delta
	if was < 0.9 or (was > 5.1 and was < 7.0):
		Feel.rumble(&"tick")
	_dusty.visible = true
	# two eyes in a cliff, one uncovered before the other, and a blink; and when he is out he takes Pip in
	var open := smoothstep(2.2, 3.0, woke) * 0.8 + smoothstep(6.7, 8.4, woke) * 0.2
	var squeeze := smoothstep(3.5, 3.7, woke) * (1.0 - smoothstep(3.75, 4.05, woke)) + smoothstep(4.8, 5.3, woke) * (1.0 - smoothstep(6.5, 7.2, woke))      # screwed up tight for the shake
	shut = lerpf(lerpf(1.0, _at_rest(), open), 1.0, squeeze)
	var way := _pip_way()
	if way != Vector2.INF and woke > 2.6:
		gaze = gaze.lerp(Vector2(clampf((way.x - turn.x) / 0.45, -1.0, 1.0), clampf((turn.y - way.y) / 0.5, -1.0, 0.6)), 1.0 - exp(-delta * 2.5))
	# out of the rock he comes, and shakes his head like a wet dog, if a wet dog were the size of a church
	back = _under * (1.0 - smoothstep(4.7, 7.1, woke))
	var shaking := smoothstep(5.1, 5.7, woke) * (1.0 - smoothstep(6.4, 7.8, woke))
	turn = Vector2(0.30 * shaking * sin((woke - 5.1) * TAU / 1.05), 0.10 * smoothstep(4.7, 5.4, woke) * (1.0 - smoothstep(6.4, 7.8, woke)))
	caked = 1.0 - smoothstep(4.4, 8.4, woke)
	glad = smoothstep(8.2, UP, woke)
	if woke >= UP:
		watching = true
		_turning = Vector2.ZERO
		_next_blink = 1.5
		_settled()


## Whether a spot on the map is his crag, whose sides nobody runs up.
func is_cliff(at: Vector2) -> bool:
	return at.distance_to(Vector2(position.x, position.z)) < WIDE


func _stand(file: PackedScene, paint: Material, up: float) -> MeshInstance3D:
	var scene := file.instantiate()
	var found := scene.find_children("*", "MeshInstance3D", true, false)
	var mi := MeshInstance3D.new()
	mi.mesh = (found[0] as MeshInstance3D).mesh
	mi.material_override = paint
	mi.position.y = up
	add_child(mi)
	scene.free()
	return mi


## Long grass, in the same blades and wind as the rest of Tidesend's. Thinned far off: what stands out there is the ground's own colour.
func _tufts(list: Array, on: Node3D = self) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/grass_clump.gdshader")
	m.set_shader_parameter("color_base", Color("56694a"))
	m.set_shader_parameter("color_tip", Color("9aa862"))
	m.set_shader_parameter("gust_light", 0.2)
	m.set_shader_parameter("fade_start", 85.0 * Quality.reach())
	m.set_shader_parameter("fade_end", 110.0 * Quality.reach())
	var blade := _blades(m)
	var squares := {}
	for q: Array in list:
		squares.get_or_add(Vector2i(floori(q[0] / 24.0), floori(q[2] / 24.0)), []).append(q)
	for part: Array in squares.values():
		await host._breath()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = blade
		mm.instance_count = part.size()
		for i in part.size():
			var q: Array = part[i]
			var size: float = q[3]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size * 1.1, size, size * 1.1)), Vector3(q[0], q[1] - 0.05, q[2])))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 125.0 * Quality.reach()
		mi.position = -on.position if on != self else Vector3.ZERO
		on.add_child(mi)


## One of the nature kit's plants, in many places: [x, y, z, size].
func _scatter(file: String, list: Array) -> void:
	var scene := (load(file) as PackedScene).instantiate()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	mm.instance_count = list.size()
	for i in list.size():
		var q: Array = list[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * float(q[3])), Vector3(q[0], q[1] - 0.04, q[2])))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_end = 125.0 * Quality.reach()
	add_child(mi)


func _blades(paint: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		var at := Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25))
		var h := _rng.randf_range(0.3, 0.6)
		var lean := turn * Vector3(0.0, 0.0, _rng.randf_range(0.06, 0.26))
		var side := turn * Vector3(0.055, 0.0, 0.0)
		var half := Vector3(0.0, h * 0.55, 0.0) + lean * 0.3
		for c: Array in [[-side, 1.0], [side, 1.0], [half - side * 0.7, 0.45], [half - side * 0.7, 0.45], [side, 1.0], [half + side * 0.7, 0.45],
				[half - side * 0.7, 0.45], [half + side * 0.7, 0.45], [Vector3(0.0, h, 0.0) + lean, 0.0]]:
			st.set_uv(Vector2(0.5, c[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(at + (c[0] as Vector3))
	st.set_material(paint)
	return st.commit()


## A great untidy nest against his jaw, with three eggs in it.
func _nest() -> void:
	var nest := Node3D.new()
	var at := _about["nest"] as Array
	var out := Vector3(_about["nest_out"][0], 0.0, _about["nest_out"][2]).normalized()
	nest.position = Vector3(at[0], at[1], at[2]) + out * 0.55 - _head.position
	_head.add_child(nest)
	var build := SurfaceTool.new()
	var twig := CylinderMesh.new()
	twig.top_radius = 0.018
	twig.bottom_radius = 0.035
	twig.height = 1.0
	twig.radial_segments = 4
	twig.rings = 0
	for i in 150:
		var turn := _rng.randf() * TAU
		var low := _rng.randf()
		var r := lerpf(0.45, 0.92, sqrt(low)) + _rng.randf_range(-0.06, 0.06)
		var lie := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI * 0.5 + _rng.randf_range(-0.3, 0.3)) * Basis(Vector3.FORWARD, _rng.randf_range(-0.35, 0.35))
		build.append_from(twig, 0, Transform3D(lie.scaled_local(Vector3(1.0, _rng.randf_range(0.7, 1.3), 1.0)), Vector3(cos(turn) * r, low * 0.55 - 0.3, -sin(turn) * r)))
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color("7d6843")
	straw.roughness = 1.0
	_piece(nest, build.commit(), straw, Vector3.ZERO)
	var cup := SphereMesh.new()
	cup.radius = 0.75
	cup.height = 0.9
	cup.radial_segments = 14
	cup.rings = 6
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("57472f")
	dark.roughness = 1.0
	_piece(nest, cup, dark, Vector3(0.0, -0.33, 0.0))
	var egg := SphereMesh.new()
	egg.radius = 0.17
	egg.height = 0.44
	egg.radial_segments = 12
	egg.rings = 6
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color("a9cdc6")
	blue.roughness = 1.0
	for k in 3:
		_piece(nest, egg, blue, Vector3(cos(k * 2.1) * 0.24, 0.2, sin(k * 2.1) * 0.24)).rotation = Vector3(0.5, k * 2.0, 0.3)


func _piece(to: Node3D, mesh: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.position = at
	to.add_child(mi)
	return mi


## The same trees as the rest of Tidesend, on the crag: something whose size everybody knows.
func _trees() -> void:
	var by: Array = _about["tree"]
	host._houses.stand("moss_oak", "grey", transform * Vector3(by[0], by[1] - 0.6, by[2]), 2.0, BY_HIM)
	var spots: Array = _about["tufts"]
	for t: Array in TREES:
		var best: Array = spots[0]
		for q: Array in spots:
			if Vector2(q[0] - t[1], q[2] - t[2]).length_squared() < Vector2(best[0] - t[1], best[2] - t[2]).length_squared():
				best = q
		var at := transform * Vector3(best[0], best[1] - 0.35, best[2])
		host._houses.stand(t[0], "grey", at, float(t[1]), t[3])


func _process(delta: float) -> void:
	_t += delta
	_heads_up(delta)
	var breath := 0.5 - 0.5 * cos(_t * TAU / BREATH)
	skin.set_shader_parameter("breath", breath)
	if not still:
		if woke < 0.0:
			if _pip_off() < STIRS and _pip_way() != Vector2.INF and not host.held:
				woke = 0.0
		elif woke < UP:
			_waking(delta)
		else:
			_look_about(delta)
			_lids(delta)
	_head.position = _neck() + back + Vector3(0.0, 0.17, 0.05) * breath
	_head.basis = Basis(Vector3.UP, turn.x) * Basis(Vector3.RIGHT, turn.y)
	skin.set_shader_parameter("turn", turn)
	skin.set_shader_parameter("glad", glad)
	skin.set_shader_parameter("look", gaze)
	skin.set_shader_parameter("shut", shut)
	skin.set_shader_parameter("back", back)
	skin.set_shader_parameter("caked", caked)
	_muck.set_shader_parameter("woke", woke)
	_muck.set_shader_parameter("breath", breath)
	_dust.set_shader_parameter("woke", woke)


## He is far taller than Pip's camera looks. Walking towards him it tilts up by itself, as far as it can with Pip still in the picture, and
## the stick can tilt it further than it goes elsewhere (as under the stars, grey_town.gd's `sky_up`). It comes down again as he turns away.
func _heads_up(delta: float) -> void:
	if host.pip == null or host.held or not host.can_process():
		return
	var to := transform * Vector3(0.0, _eye_height(), 0.0) - (host.pip.position as Vector3)
	var off := Vector2(to.x, to.z).length()
	var facing := Vector2(-sin(host._yaw), -cos(host._yaw)).dot(Vector2(to.x, to.z) / maxf(off, 0.1))
	var much := (1.0 - smoothstep(110.0, 150.0, off)) * smoothstep(0.55, 0.85, facing)
	var was := _tilt
	_tilt = lerpf(_tilt, much * clampf(rad_to_deg(atan2(to.y, off)) - 1.0, 0.0, MOST_TILT), 1.0 - exp(-delta * 1.6))
	if much <= 0.0 and _tilt < 0.05:
		if was > 0.0:
			_tilt = 0.0
			host.sky_up = 0.0
		return
	host.sky_up = maxf(much, _tilt / 42.0)
	# only as much as it has changed, so that the stick still has its say
	host._pitch = clampf(host._pitch - deg_to_rad(_tilt - was), host._lowest(), deg_to_rad(65.0))


## Left alone he gazes at nothing, with a slow look to one side every so often. When Pip is close his eyes find him first, his head comes round
## after them, and then the smile arrives. It stays a while after Pip has gone.
func _look_about(delta: float) -> void:
	var way := _pip_way()
	var off := INF if way == Vector2.INF else _pip_off()
	watching = off < (LOSES if watching else CLOSE)
	glad = move_toward(glad, 1.0 if watching else 0.0, delta / (2.5 if watching else 6.0))
	var head := Vector2.ZERO
	if watching:
		head = Vector2(clampf(way.x * 0.7, -TURNS, TURNS), clampf(way.y * 0.5, 0.0, NODS))
		# his eyes make up whatever his head hasn't done yet, so they stay on Pip while it comes round
		_to = Vector2(clampf((way.x - turn.x) / 0.45, -1.0, 1.0), clampf((turn.y - way.y) / 0.5, -1.0, 0.6))
		_next_look = 3.0
	else:
		_next_look -= delta
		if _next_look <= 0.0:
			_next_look = _rng.randf_range(4.0, 8.0)
			if _to.length() > 0.3:
				_to = Vector2.ZERO
			else:
				_to = Vector2(_rng.randf_range(0.7, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(-0.3, 0.2))
	gaze = gaze.lerp(_to, 1.0 - exp(-delta * (3.0 if watching else 1.1)))
	# he is the size of a church: his head gathers itself before it moves, and never hurries
	_turning = _turning.lerp((head - turn) * 0.9, 1.0 - exp(-delta * 1.5))
	turn += _turning * delta


func _pip_off() -> float:
	return INF if host.pip == null else Vector2(host.pip.position.x - position.x, host.pip.position.z - position.z).length()


## Which way Pip is from his eyes, in radians to his left and down, or INF if he can't see him.
func _pip_way() -> Vector2:
	if host.pip == null or not host.can_process():
		return Vector2.INF
	var to := transform.affine_inverse() * (host.pip.position as Vector3) - Vector3(0.0, _eye_height(), 3.0)
	if to.z < 1.0:
		return Vector2.INF
	return Vector2(atan2(to.x, to.z), atan2(-to.y, Vector2(to.x, to.z).length()))


func _neck() -> Vector3:
	return NECK * float(_about["big"]) + Vector3(0.0, float(_about["foot"]), 0.0)


func _eye_height() -> float:
	return float(_about["foot"]) + 0.166 * float(_about["big"])


## How far shut his eyes are between blinks: his lids follow his eyes down, and a smile softens them.
func _at_rest() -> float:
	return DOZY + maxf(0.0, -gaze.y) * 0.10 + glad * 0.08


## A blink is two seconds from start to end, and every third or so he very nearly drops off, though not with Pip to look at.
func _lids(delta: float) -> void:
	if _blink < 0.0:
		_next_blink -= delta
		if _next_blink <= 0.0:
			_blink = 0.0
			_slow = 3.0 if _rng.randf() < 0.3 and not watching else 1.0
		shut = _at_rest() + 0.05 * sin(_t * 0.4)
		return
	_blink += delta
	var down := smoothstep(0.0, 0.6 * _slow, _blink)
	var up := smoothstep(0.6 * _slow + 0.25 * _slow, (0.85 + 1.15) * _slow, _blink)
	shut = lerpf(_at_rest(), 1.0, down * (1.0 - up))
	if up >= 1.0:
		_blink = -1.0
		_next_blink = _rng.randf_range(4.0, 9.0)
