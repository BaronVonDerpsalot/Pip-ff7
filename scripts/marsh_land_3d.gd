class_name MarshLand3D
extends PrologueOverworld
## One of the Prologue's four painted marsh screens as a real 3D place, in the overworld's look (THE-241). It is only
## the land: the painted Screen still runs the story, and MarshView3D shows it here. `setup` hands over the screen, whose
## painting pixels become metres (`to_world`, `to_px`), so the path, the props and the people stand where they were painted.

## What each screen is. `long`: metres from the bottom of the painting to the far end of its walk area. `grow`: how much
## wider Pip may roam than the painted path. `spine`: the middle of the path in painting pixels ([]: read off the walk
## area). `ponds`: x, y in painting pixels, then the radius in metres. `haze`: the colour of the distance, and
## the metres where it starts and is full. `clear`: a round of bare earth, as `keep`. `reeds`: how many stands of reeds. `keep`: spots kept clear (x, y in pixels, metres).
## `bin`: a dustbin to search (MarshBin), at a dead end. `bubble`: a mud bubble to poke (MarshBubble).
## `banks`: spots that stay dry, the same way. `looks`: a cutscene camera point on something tall in the painting, then
## the foot of that thing here and the height to look at.
const PLACES := {
	"m1_arrival_morning_01": {"long": 27.0, "grow": 2.4, "haze": [Color(0.90, 0.94, 0.90), 32.0, 185.0], "clear": [950, 625, 1.7], "reeds": 900, "seed": 11, "spine": [],
		"ponds": [[600, 410, 3.6], [345, 600, 4.6], [560, 760, 3.2], [1330, 455, 3.8], [1440, 640, 4.4], [1560, 800, 3.6]],
		"keep": [[950, 620, 4.0]]},
	"m1_sign_morning_01": {"long": 26.0, "grow": 2.2, "haze": [Color(0.80, 0.90, 0.93), 34.0, 190.0], "clear": [700, 850, 1.2], "reeds": 1500, "seed": 23, "spine": [],
		"ponds": [[640, 480, 3.0], [1330, 440, 4.2], [1560, 620, 3.0], [1480, 850, 2.0]],
		"keep": [[560, 800, 4.2]], "looks": [[560, 400, 480, 790, 2.1]]},
	"m1_lilypad_pool_morning_01": {"long": 25.0, "grow": 1.9, "haze": [Color(0.78, 0.90, 0.95), 38.0, 210.0], "clear": [], "reeds": 700, "seed": 37,
		"spine": [[178, 384], [118, 520], [100, 690], [170, 830], [300, 930], [620, 940], [940, 905], [1230, 850], [1470, 750],
			[1640, 610], [1712, 480], [1760, 376]],
		"ponds": [[930, 560, 6.4], [660, 560, 5.6], [1190, 550, 5.4], [800, 680, 5.0], [1060, 670, 4.6], [930, 440, 5.0],
			[620, 450, 4.0], [1240, 440, 4.0]],
		"keep": [[1200, 830, 3.0], [311, 1000, 3.0]], "bin": [160, 415], "bubble": [560, 868], "banks": [[1262, 800, 1.5], [1140, 800, 1.2], [1462, 800, 1.2]]},
	"m1_light_in_mist_morning_01": {"long": 34.0, "grow": 2.2, "haze": [Color(0.97, 0.94, 0.86), 18.0, 115.0], "clear": [], "reeds": 2300, "seed": 41, "spine": [],
		"ponds": [[560, 470, 4.0], [430, 660, 3.6], [1500, 480, 4.0], [1560, 700, 3.8], [520, 860, 2.6], [1430, 900, 2.6]],
		"keep": [[955, 800, 3.0]]},
}

## Where the doormat lies (Pip wipes his feet on it), and the tub beside the path that the reeds half hide.
const MAT_AT := Vector2(815, 850)
const TUB_AT := Vector2(712, 742)

## Pip stands this tall here, and is this many pixels tall in the painting: that is what turns one into the other.
const SPREAD := 1.9
const NEAR_Z := 24.0

var place := {}
var _screen: Screen
var _px_near := 200.0
var _px_per_y := 0.25
var _stretch := 10.0
## The middle of the path in metres, near end first, carried on past both ends of the painting.
var spine := PackedVector2Array()
var _is_loop := false
var _keep: Array[Vector3] = []
var _banks: Array[Vector3] = []
var _post := Vector3.ZERO
var _mat: MeshInstance3D  # the doormat, on the sign screen


func setup(screen: Screen) -> void:
	_screen = screen
	place = PLACES[screen.scene_file_path.get_file().get_basename()]
	seed_value = place["seed"]
	_px_near = screen.height_at(1075.0)
	_px_per_y = (screen.near_height - screen.far_height) / (screen.near_y - screen.far_y)
	var top := INF
	for p in screen.walk_area.polygon:
		top = minf(top, p.y)
	_stretch = float(place["long"]) / log(_px_near / maxf(screen.height_at(top), 8.0))
	_is_loop = not (place["spine"] as Array).is_empty()
	for k: Array in place["keep"]:
		var at := to_world(Vector2(k[0], k[1]))
		_keep.append(Vector3(at.x, at.y, k[2]))
	for k: Array in place.get("banks", []):
		var at := to_world(Vector2(k[0], k[1]))
		_banks.append(Vector3(at.x, at.y, k[2]))
	_trace_path()


## The land is built once and stands still: Pip and the camera belong to MarshView3D.
func _ready() -> void:
	_sounds.queue_free()  # Pip's steps and farts sound from the Screen's own Pip
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.03
	_patches = NoiseTexture2D.new()
	var soft := FastNoiseLite.new()
	soft.seed = seed_value
	soft.frequency = 0.012
	_patches.noise = soft
	_patches.width = 512
	_patches.height = 512
	_patches.seamless = true
	_patches.generate_mipmaps = true
	_place_pools()
	_build_environment()
	_build_ground()
	_build_pools()
	_scatter()
	_build_grass()
	_dress()


func _physics_process(_delta: float) -> void:
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass


func save_spot() -> Dictionary:
	return {}


# --- painting pixels and metres --------------------------------------------------------------------------------

## Where a point on the painted ground lies here: x east, y south (the ground's z).
func to_world(px: Vector2) -> Vector2:
	var tall := _tall(px.y)
	return Vector2((px.x - 960.0) * SPREAD / sqrt(tall * _px_near), NEAR_Z - _stretch * log(_px_near / tall))


func to_px(at: Vector2) -> Vector2:
	var tall := _px_near * exp((at.y - NEAR_Z) / _stretch)
	return Vector2(960.0 + at.x * sqrt(tall * _px_near) / SPREAD, _screen.far_y + (tall - _screen.far_height) / _px_per_y)


func _tall(y: float) -> float:
	return maxf(_screen.height_at(y), 6.0)


## A spot on the ground from painting pixels.
func spot(px: Vector2) -> Vector3:
	var at := to_world(px)
	var y := ground_height(at.x, at.y)
	if _mat != null and absf(at.x - _mat.position.x) < 0.95 and absf(at.y - _mat.position.z) < 0.62:
		y += 0.095  # standing on it, not in it
	return Vector3(at.x, y, at.y)


# --- the path --------------------------------------------------------------------------------------------------

func _trace_path() -> void:
	var points := PackedVector2Array()
	if _is_loop:
		for p: Array in place["spine"]:
			points.append(to_world(Vector2(p[0], p[1])))
		# Both arms carry on past the painting's edge.
		var first := points[0]
		var last := points[points.size() - 1]
		points.insert(0, first + Vector2(-6.0, -14.0))
		points.append(last + Vector2(5.0, -12.0))
		spine = points
		return
	var poly := _screen.walk_area.polygon
	var bottom := to_world(Vector2(960, 1075)).y
	for i in 19:
		var y := to_px(Vector2(0.0, bottom - float(place["long"]) * i / 18.0)).y
		var xs := PackedFloat32Array()
		for j in poly.size():
			var a := poly[j]
			var b := poly[(j + 1) % poly.size()]
			if (a.y <= y) != (b.y <= y):
				xs.append(lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)))
		if xs.size() >= 2:
			xs.sort()
			points.append(to_world(Vector2((xs[0] + xs[xs.size() - 1]) * 0.5, y)))
	var smooth := PackedVector2Array()
	for i in points.size():
		var a := points[maxi(i - 1, 0)]
		var b := points[mini(i + 1, points.size() - 1)]
		smooth.append(points[i] * 0.5 + (a + b) * 0.25)
	var start := smooth[0]
	var end := smooth[smooth.size() - 1]
	smooth.insert(0, start + Vector2(-1.5, 16.0))
	smooth.insert(0, start + Vector2(-5.0, 40.0))
	smooth.append(end + Vector2(1.5, -14.0))
	smooth.append(end + Vector2(-3.0, -34.0))
	smooth.append(end + Vector2(2.0, -70.0))
	spine = smooth


func road_x(z: float) -> float:
	if spine.is_empty() or _is_loop:
		return 0.0
	for i in spine.size() - 1:
		var a := spine[i]
		var b := spine[i + 1]
		if (z <= a.y and z >= b.y) and a.y > b.y:
			return lerpf(a.x, b.x, (a.y - z) / (a.y - b.y))
	return spine[0].x if z > spine[0].y else spine[spine.size() - 1].x


func road_off(x: float, z: float) -> float:
	var best := INF
	var at := Vector2(x, z)
	for i in spine.size() - 1:
		var a := spine[i]
		var along := spine[i + 1] - a
		var k := clampf((at - a).dot(along) / along.length_squared(), 0.0, 1.0)
		best = minf(best, at.distance_squared_to(a + along * k))
	var off := sqrt(best)
	var bare: Array = place["clear"]
	if not bare.is_empty():
		off = minf(off, maxf(at.distance_to(to_world(Vector2(bare[0], bare[1]))) - float(bare[2]), 0.0))
	return off


func _beside_path(side: float, z: float) -> Vector2:
	if not _is_loop:
		return super(side, z)
	var i := _rng.randi() % (spine.size() - 1)
	var along := spine[i + 1] - spine[i]
	return spine[i] + along * _rng.randf() + along.orthogonal().normalized() * side


func valley_half(z: float) -> float:
	return BOWL_HALF + 4.0 * sin(z * 0.07)


# --- ground and water ------------------------------------------------------------------------------------------

func _place_pools() -> void:
	pools = []
	for p: Array in place["ponds"]:
		var at := to_world(Vector2(p[0], p[1]))
		var r: float = p[2]
		if not _is_loop:
			var gap := absf(at.x - road_x(at.y)) - r * 1.15
			if gap < 1.9:
				at.x += signf(at.x - road_x(at.y)) * (1.9 - gap)
		pools.append(Vector3(at.x, at.y, r))
	# More water out in the marsh, where nobody walks.
	for i in 16:
		var at := Vector2(_rng.randf_range(-30.0, 30.0), _rng.randf_range(-44.0, 22.0))
		var r := _rng.randf_range(3.0, 6.0)
		if road_off(at.x, at.y) > r + 9.0 and _shore(at.x, at.y) > r + 1.5:
			pools.append(Vector3(at.x, at.y, r))


## Metres to the nearest water's edge, below 0 in the water. Pools that touch run into one another.
func _shore(x: float, z: float) -> float:
	var best := 1000.0
	for p: Vector3 in pools:
		best = minf(best, Vector2(x - p.x, z - p.y).length() - p.z)
	best += _noise.get_noise_2d(x * 9.0, z * 9.0) * 0.55
	if best < 2.5:
		# The path and the banks people stand on stay dry.
		best = maxf(best, 2.3 - road_off(x, z))
		for b in _banks:
			best = maxf(best, b.z + 0.9 - Vector2(x - b.x, z - b.y).length())
	return best


func ground_height(x: float, z: float) -> float:
	var out := _outside(x, z)
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var land := maxf(_noise.get_noise_2d(x * 0.5, z * 0.5) * 0.35 + _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.06, -0.12)
	land += smoothstep(0.0, 13.0, out) * (2.5 + 4.0 * n + 0.05 * maxf(out, 0.0))
	return lerpf(-POOL_DEPTH, land, smoothstep(-1.3, 0.9, _shore(x, z)))


func _wet(x: float, z: float) -> float:
	return 1.0 - smoothstep(-0.2, 1.5, _shore(x, z))


## One still sheet lies under the whole marsh and shows wherever the ground dips below it.
func _build_pools() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.5, 0.5)
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("patches", _patches)
	mat.set_shader_parameter("sky", CLOUDS)
	mat.set_shader_parameter("sheen", Color(0.86, 0.96, 1.0))
	mat.set_shader_parameter("deep", Color(0.08, 0.36, 0.52))
	mat.set_shader_parameter("reflect_amount", 0.62)
	var water := MeshInstance3D.new()
	water.mesh = sheet
	water.material_override = mat
	water.scale = Vector3(180.0, 1.0, 180.0)
	water.position = Vector3(0.0, WATER_Y, -10.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var pads: Array[Transform3D] = []
	for p: Vector3 in pools:
		for i in int(p.z * (3.2 if _is_loop else 2.2)):
			var at := Vector2(p.x, p.y) + Vector2.from_angle(_rng.randf() * TAU) * p.z * sqrt(_rng.randf())
			if _shore(at.x, at.y) > -0.7:
				continue
			var size := _rng.randf_range(1.6, 4.2)
			pads.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size, size)),
					Vector3(at.x, WATER_Y + 0.05, at.y)))
		for i in int(p.z * 8.0):
			var a := _rng.randf() * TAU
			var rim := Vector2(p.x, p.y) + Vector2.from_angle(a) * p.z * _rng.randf_range(0.85, 1.15)
			var off := road_off(rim.x, rim.y)
			if absf(_shore(rim.x, rim.y)) > 0.9 or off < 2.0 or _kept(rim.x, rim.y):
				continue
			# Left open where the path looks in, so the water shows; low where it is near.
			if off < 7.0 and _rng.randf() < 0.75:
				continue
			_card("reeds", rim.x, rim.y, _rng.randf_range(1.2, 1.7) if off < 5.0 else _rng.randf_range(1.7, 2.9), 0.0)
	if _is_loop:
		# The painting's great lily pad, out in the middle.
		var big := to_world(Vector2(950, 520))
		pads.append(Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3(13.0, 8.0, 13.0)), Vector3(big.x, WATER_Y + 0.05, big.y)))
	_flush_pads(pads)


## Lily pads as the painting has them: flat, round and bright, with a notch, and now and then a flower.
func _flush_pads(pads: Array[Transform3D]) -> void:
	const SIDES := 26
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SIDES:
		var a := 0.22 + (TAU - 0.44) * i / SIDES
		var b := 0.22 + (TAU - 0.44) * (i + 1) / SIDES
		var vein := 1.0 if i % 4 < 2 else 0.90
		for ring: Array in [[0.0, 0.82, 0.78, 0.92], [0.82, 1.0, 1.12, 1.18]]:
			var inner: float = ring[0]
			var outer: float = ring[1]
			var quad := [[a, inner, ring[2]], [a, outer, ring[3]], [b, outer, ring[3]], [a, inner, ring[2]], [b, outer, ring[3]], [b, inner, ring[2]]]
			for v: Array in quad:
				var shade: float = float(v[2]) * vein
				st.set_color(Color(0.34 * shade, 0.66 * shade, 0.24 * shade))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(v[0]) * v[1], 0.012 if v[1] > 0.9 else 0.0, sin(v[0]) * v[1]) * 0.16)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = pads.size()
	var flowers: Array[Transform3D] = []
	for i in pads.size():
		mm.set_instance_transform(i, pads[i])
		if i % 7 == 3:
			flowers.append(Transform3D(pads[i].basis, pads[i].origin + Vector3(0.0, 0.01, 0.0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_flush_kit(LILY, flowers, 90.0)


# --- plants ----------------------------------------------------------------------------------------------------

## A strip behind every stretch of path stays free of trees, because that is where the camera flies.
func _in_view(x: float, z: float, room: float) -> bool:
	return _kept(x, z) or road_off(x, z - 8.6) < room * 0.75 or road_off(x, z - 4.5) < room * 0.75


func _kept(x: float, z: float) -> bool:
	for k in _keep:
		if Vector2(x - k.x, z - k.y).length() < k.z:
			return true
	return false


func _scatter_more() -> void:
	if _screen.scene_file_path.get_file().begins_with("m1_sign"):
		# The ice cream tub stands half behind these: tall ones at its back, short ones across its near corner.
		var tub := to_world(TUB_AT)
		for r: Array in [[-0.62, 0.30, 1.15], [-0.30, 0.52, 0.72], [0.62, -0.42, 1.3], [-0.75, -0.40, 1.5], [0.1, -0.75, 1.6]]:
			_card("reeds", tub.x + float(r[0]), tub.y + float(r[1]), r[2], 0.0)
	for i in int(place["reeds"]):
		var z := _rng.randf_range(-46.0, 40.0)
		var x := _rng.randf_range(-BOWL_HALF, BOWL_HALF)
		var off := road_off(x, z)
		if off < 3.6 or _outside(x, z) > -1.0 or _kept(x, z) or _noise.get_noise_2d(x * 1.6, z * 1.6) < -0.05:
			continue
		if _shore(x, z) > -0.4:
			# Short beside the path and in front of the camera, tall further off.
			var tall := lerpf(0.9, 2.6, smoothstep(3.6, 9.0, off)) * _rng.randf_range(0.8, 1.15)
			if _in_view(x, z, 4.0):
				tall = minf(tall, 0.9)
			_card("reeds" if _rng.randf() < 0.75 else "tuft", x, z, tall, 0.0)


# --- light, mist and the things that make each place itself ------------------------------------------------------

func _build_environment() -> void:
	super()
	var haze: Array = place["haze"]
	set_light(Vector3(-26.0, 152.0, 0.0), Color(1.0, 0.90, 0.70), 1.25, Color(0.60, 0.72, 0.84), 0.64, haze[0], haze[1],
			haze[2], Color(1.0, 1.0, 1.0))


## Water or the signpost: nowhere to walk.
func solid(x: float, z: float) -> bool:
	if _shore(x, z) < 0.35:
		return true
	return _post != Vector3.ZERO and Vector2(x - _post.x, z - _post.z).length() < 0.6


## Plants between the camera and Pip thin out.
func show_pip(at: Vector3) -> void:
	for mat in _card_mats:
		mat.set_shader_parameter("pip", at + Vector3(0.0, 0.9, 0.0))


## The plants that lean out of Pip's way (GrassStir).
func bending_cards() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for m in _card_mats:
		if m.get_shader_parameter("bends") == 1.0:
			out.append(m)
	return out


func _dress() -> void:
	for p in pools:
		if _rng.randf() < 0.6:
			_mist(Vector3(p.x, -0.6, p.y), Vector2(p.z * 3.4, 2.6), Color(1.0, 0.98, 0.92, 0.22))
	for i in 6:
		var z := lerpf(20.0, -34.0, i / 5.0)
		var x := road_x(z) + _rng.randf_range(9.0, 19.0) * (1.0 if i % 2 == 0 else -1.0)
		_mist(Vector3(x, -1.0, z), Vector2(_rng.randf_range(2.5, 5.0), 17.0), Color(1.0, 0.92, 0.70, 0.15), 1.0)
	_motes()
	match _screen.scene_file_path.get_file().get_basename():
		"m1_sign_morning_01":
			_build_sign()
			_build_mat()
		"m1_light_in_mist_morning_01":
			_build_light_in_mist()


func _motes() -> void:
	var motes := CPUParticles3D.new()
	motes.amount = 60
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(18.0, 3.0, 26.0)
	motes.position = Vector3(0.0, 2.6, 8.0)
	motes.gravity = Vector3.ZERO
	motes.direction = Vector3(1.0, 0.25, 0.2)
	motes.spread = 60.0
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.5
	var dot := QuadMesh.new()
	dot.size = Vector2(0.13, 0.13)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.95, 0.72, 0.9)
	mat.albedo_texture = FireflyFollower.glow_texture()
	dot.material = mat
	motes.mesh = dot
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color, turn := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.albedo_texture = _wood()
	mat.emission_enabled = true  # the sun is behind it, and the near side still has to read as wood
	mat.emission = colour * 0.55
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = _wood()
	mat.uv1_scale = Vector3(maxf(size.x, 0.4) * 0.7, maxf(size.y, 0.4) * 0.7, 1.0)
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation.z = turn
	parent.add_child(mi)
	return mi


var _grain: NoiseTexture2D


## Streaky painted wood, made from noise pulled out along the plank.
func _wood() -> NoiseTexture2D:
	if _grain == null:
		var n := FastNoiseLite.new()
		n.seed = 5
		n.frequency = 0.02
		n.domain_warp_enabled = true
		n.domain_warp_amplitude = 12.0
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(0.62, 0.56, 0.52), Color(0.86, 0.80, 0.74), Color(1.0, 0.95, 0.88)])
		ramp.offsets = PackedFloat32Array([0.25, 0.5, 0.75])
		_grain = NoiseTexture2D.new()
		_grain.noise = n
		_grain.color_ramp = ramp
		_grain.width = 256
		_grain.height = 256
		_grain.seamless = true
	return _grain


## The crooked signpost: MONARCH'S WALLOW, a good deal taller than Pip.
func _build_sign() -> void:
	var post := Node3D.new()
	post.name = "Signpost"
	post.position = spot(Vector2(480, 775))
	post.rotation = Vector3(0.0, 0.22, 0.13)
	add_child(post)
	_box(post, Vector3(0.24, 4.3, 0.2), Vector3(0.0, 1.95, 0.0), Color(0.42, 0.27, 0.18))
	_box(post, Vector3(2.5, 0.66, 0.14), Vector3(0.0, 3.28, 0.16), Color(0.50, 0.32, 0.21), 0.03)
	_box(post, Vector3(2.36, 0.62, 0.14), Vector3(0.04, 2.60, 0.16), Color(0.46, 0.29, 0.19), -0.02)
	for row: Array in [["MONARCH'S", 3.28, 0.03], ["WALLOW", 2.60, -0.02]]:
		var l := Label3D.new()
		l.text = row[0]
		l.font = UIStyle.board_font()
		l.font_size = 96
		l.pixel_size = 0.0046
		l.outline_size = 14
		l.modulate = Color(0.95, 0.80, 0.45)
		l.outline_modulate = Color(0.18, 0.10, 0.06)
		l.position = Vector3(0.02, row[1], 0.245)
		l.rotation.z = row[2]
		l.shaded = false
		post.add_child(l)
	_post = post.position


## The woven doormat somebody has left at the way in.
func _build_mat() -> void:
	var img := Image.create_empty(64, 48, false, Image.FORMAT_RGB8)
	for y in 48:
		for x in 64:
			var over := (x / 4 + y / 4) % 2 == 0
			var ridge := float((x if over else y) % 4) / 3.0
			var c := Color(0.80, 0.56, 0.30) if over else Color(0.66, 0.42, 0.21)
			if x < 4 or y < 4 or x >= 60 or y >= 44:
				c = Color(0.52, 0.31, 0.16)
			img.set_pixel(x, y, c * (0.82 + 0.22 * sin(ridge * PI)))
	img.generate_mipmaps()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.9, 0.09, 1.25)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.uv1_scale = Vector3(3.0, 2.0, 1.0)
	mat.roughness = 1.0
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Doormat"
	mi.mesh = mesh
	mi.position = spot(MAT_AT) + Vector3(0.0, 0.05, 0.0)
	mi.rotation.y = 0.12
	add_child(mi)
	_mat = mi


## The last marsh screen: tall reeds, banks of mist, and a light at the end of the path.
func _build_light_in_mist() -> void:
	var end := spine[spine.size() - 4]
	var glow := OmniLight3D.new()
	glow.position = _on_ground(end.x, end.y - 3.0) + Vector3(0.0, 3.0, 0.0)
	glow.light_color = Color(1.0, 0.90, 0.62)
	glow.light_energy = 3.0
	glow.omni_range = 20.0
	add_child(glow)
	_mist(glow.position + Vector3(0.0, -4.0, -2.0), Vector2(20.0, 15.0), Color(1.0, 0.95, 0.78, 0.62))
	_mist(glow.position + Vector3(0.0, -3.0, -5.0), Vector2(9.0, 11.0), Color(1.0, 0.97, 0.86, 0.8))
	for i in 12:
		var z := lerpf(18.0, end.y, i / 11.0)
		var x := road_x(z) + _rng.randf_range(3.5, 11.0) * (1.0 if i % 2 == 0 else -1.0)
		_mist(Vector3(x, -0.7, z), Vector2(_rng.randf_range(11.0, 17.0), _rng.randf_range(2.2, 4.0)), Color(0.98, 0.99, 0.97, 0.42))
