extends "res://scripts/towns/plain_district.gd"
## The wild country between Tidesend's districts, in plain grey (THE-439, docs/recipes/one-map.md). tidesend.gd keeps one of these standing the whole
## time, so that every district is seen where it really is, and gives Pip to it whenever he walks off a district's own ground.
## A district that is built stands in a hole in it. One that isn't is seen from far off as plain boxes.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/wilds.tscn -- --check      every road run both ways, and straight across country
##   ... -- --shot=<dir>                                                                      pictures (needs a display)

const SQUARE := 64           ## cells a side of one drawn square: 128 m
const FINE_TO := 230.0       ## metres from its middle at which a square is drawn a quarter as fine
const SOLID := 32            ## cells a side of one solid square: 64 m
const LAID := 72.0           ## solid ground is laid this far round Pip
const LIFTED := 200.0        ## and taken up again this far off
const HOLES := 10            ## every district there is, and one over
const TOWER_BIG := 1.2      ## how big the bell tower is close to,
const TOWER_FAR := 2.6      ## and from half a kilometre off

var wood: SwampWood          ## the Swamp Wood, once it stands
var giant: Giant             ## the giant in the Broken Hills, once he stands
var holes: Array[Rect2] = [] ## where the districts are, with the ground each draws past its edge: never solid here
var _stand_ins := {}         ## district -> what is seen of it from far off
var _wet := {}
var _wet_by := {}            ## district -> the sheet of water where it lies
var _tower: Node3D
var _tower_coat: ShaderMaterial
var _solids := {}            ## square -> its shape
var _skin: ShaderMaterial


# --- In the Swamp Wood -------------------------------------------------------------------------------------------------

func _in_wood() -> bool:
	return wood != null and wood.inside


func _near() -> String:
	return "wood" if _in_wood() else super()


func _use() -> void:
	if _in_wood():
		wood.use()
	else:
		super()


func _hint_words() -> String:
	return wood.hint() if _in_wood() else super()


## Firefly keeps by him, unless he has sent her ahead in the wood.
func _by_him() -> Vector3:
	var at := wood.her_place() if wood != null else Vector3.INF
	return super() if at == Vector3.INF else to_global(at)


func _map_id() -> String:
	return "wild"


func _called() -> String:
	return "The wilds"


func _town() -> TownGround:
	var g := WildGround.whole()
	for id: String in g.spots:
		holes.append((g.spots[id] as Rect2).grow(TownGround.MARGIN))
	return g


## The plain grey, cut away wherever a district really stands.
func _cut_out() -> ShaderMaterial:
	if _skin == null:
		_skin = ShaderMaterial.new()
		_skin.shader = Shader.new()
		_skin.shader.code = _plain().shader.code.replace("varying float up;", "varying float up;\nvarying vec2 own;\nuniform vec4 holes[%d];   // from x, z to x, z, in its own metres" % HOLES) \
				.replace("void vertex() {", "void vertex() {\n\town = VERTEX.xz;") \
				.replace("void fragment() {", "void fragment() {\n\tfor (int i = 0; i < %d; i++) {\n\t\tif (own.x > holes[i].x && own.y > holes[i].y && own.x < holes[i].z && own.y < holes[i].w) {\n\t\t\tdiscard;\n\t\t}\n\t}" % HOLES)
	return _skin


func _build() -> void:
	var wild := ground as WildGround
	_paint_ground = ShaderMaterial.new()   # nothing wears it
	_land = StaticBody3D.new()
	add_child(_land)
	await _squares(4)
	_houses = _stand_houses()
	add_child(_houses)
	_edges()
	for w in ground.ways:
		var mi := _show_mesh(await _apart(ground.way_mesh.bind(w, _way_colour(w))))
		_way_nodes[w["id"]] = mi
		_solid(mi)
		await _breath()
	for id: String in wild.spots:
		var seen := _show_mesh(await _apart(wild.boxes.bind(id)))
		_stand_ins[id] = seen
		await _breath()
	_build_tower()
	var holes_by := {}
	for i in holes.size():
		holes_by[wild.spots.keys()[i]] = holes[i]
	_wet = await _apart(wild.water_parts.bind(holes_by))
	_build_water()
	_after_tide()
	await _breath()
	await _squares(1)
	var crag: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Giant.FOLDER + "crag.json"))
	var wood_at := Rect2(SwampWood.BOUNDS)
	var growth := WildGrowth.new()
	growth.name = "Growth"
	var found: Dictionary = await _apart(WildGrowth.work_out.bind(wild, wood_at, Vector2(crag["at"][0], crag["at"][1]) - wild.origin))
	await _breath()
	add_child(growth)
	growth.plant(found)
	await _breath()
	wood = SwampWood.attach(self)
	await _breath()
	giant = Giant.attach(self)
	await giant.build()


## All of the ground, a corner every `every` cells: fine near him, a quarter as fine from FINE_TO on.
func _squares(every: int) -> void:
	var wild := ground as WildGround
	for z in range(0, wild._nz - 1, SQUARE):
		for x in range(0, wild._nx - 1, SQUARE):
			var mi := _show_mesh(await _apart(wild.square.bind(Vector2i(x, z), SQUARE, every)))
			mi.material_override = _cut_out()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if every == 1:
				mi.visibility_range_end = FINE_TO
			else:
				mi.visibility_range_begin = FINE_TO
			await _breath()


## The tide bell, where it really stands. All of Tidesend steers by it, so the haze only takes some of it, however far off he is, and it is
## drawn taller from far away (lay_round).
func _build_tower() -> void:
	var at := WildGround.bell() - (ground as WildGround).origin
	_tower = _houses.stand("bell_tower", "grey", Vector3(at.x, ground.height(at), at.y), 0.5, TOWER_BIG)
	var coat := (_houses.paint("grey") as ShaderMaterial).duplicate() as ShaderMaterial
	coat.shader = Shader.new()
	coat.shader.code = PlankHouses.FILL.code.replace("render_mode specular_disabled;", "render_mode specular_disabled, fog_disabled;\nuniform vec3 haze : source_color;") \
			.replace("smoothstep(tide_mark - 0.12, tide_mark, high));", "smoothstep(tide_mark - 0.12, tide_mark, high));\n\tfloat lost = min(1.0 - exp(VERTEX.z * 0.0038), 0.45);\n\tALBEDO *= 1.0 - lost;\n\tEMISSION = haze * lost;")
	coat.set_shader_parameter("haze", HAZE)
	_houses.wear(_tower, coat)
	_tower_coat = coat


## The haze over the bell tower goes with the hour (TownDusk). `day` is what the air is by day, which the tower's own is a little off.
func haze_is(now: Color, day: Color) -> void:
	_tower_coat.set_shader_parameter("haze", Color(HAZE.r * now.r / day.r, HAZE.g * now.g / day.g, HAZE.b * now.b / day.b))


## Only the end of the world: a district's own edge is no wall any more.
func _edges() -> void:
	_edge = StaticBody3D.new()
	_edge.collision_layer = TownWalker.EDGE
	add_child(_edge)
	for e: Array in [[Vector3.RIGHT, 6.0], [Vector3.LEFT, 6.0 - ground.size.x], [Vector3.BACK, 6.0], [Vector3.FORWARD, 6.0 - ground.size.y]]:
		var shape := CollisionShape3D.new()
		var plane := WorldBoundaryShape3D.new()
		plane.plane = Plane(e[0], e[1])
		shape.shape = plane
		_edge.add_child(shape)


## The sea, a sheet for the wild and one for each district, which goes when the district comes with water of its own.
func _build_water() -> void:
	_water = MeshInstance3D.new()
	_water.mesh = _wet.get("")
	var m := ShaderMaterial.new()
	m.shader = WATER
	m.set_shader_parameter("sky_paint", PAINT)
	m.set_shader_parameter("sun_way", (get_child(0) as DirectionalLight3D).basis.z)
	_water.material_override = m
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	_sea = MeshInstance3D.new()   # on to the haze, all round the baked ground
	_sea.mesh = ground.sea_mesh()
	_sea.material_override = m
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.add_child(_sea)
	for id: String in _wet:
		if id != "":
			var sheet := MeshInstance3D.new()
			sheet.mesh = _wet[id]
			sheet.material_override = m
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_water.add_child(sheet)
			_wet_by[id] = sheet


## It is the only sea there is, so it stays while Pip is in a district.
func _tuck() -> void:
	super()
	if _sea != null:
		_sea.visible = true


func _build_signs() -> void:
	pass


func _build_chest() -> void:
	pass


## The districts that really stand now: the rest are seen from far off.
func standing(ids: Array[String]) -> void:
	var cut := PackedVector4Array()
	for id: String in _stand_ins:
		var on := ids.has(id)
		(_stand_ins[id] as Node3D).visible = not on
		if _wet_by.has(id):
			(_wet_by[id] as Node3D).visible = not on
		if on:
			var r := ((ground as WildGround).spots[id] as Rect2).grow(TownGround.MARGIN)
			cut.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	cut.resize(HOLES)
	_cut_out().set_shader_parameter("holes", cut)


## Lays the solid ground round `at`, in these metres, and takes up what is far behind: `most` squares at a time, the nearest first.
func lay_round(at: Vector2, most := 1) -> void:
	if _tower != null:
		_tower.scale = Vector3.ONE * lerpf(TOWER_BIG, TOWER_FAR, smoothstep(80.0, 500.0, at.distance_to(Vector2(_tower.position.x, _tower.position.z))))
	var wild := ground as WildGround
	var each := float(SOLID * wild.cell)
	var want: Array[Vector2i] = []
	var from := ((at - Vector2.ONE * LAID) / each).floor()
	var to := ((at + Vector2.ONE * LAID) / each).floor()
	for z in range(int(from.y), int(to.y) + 1):
		for x in range(int(from.x), int(to.x) + 1):
			var k := Vector2i(x, z)
			if not _solids.has(k) and x >= 0 and z >= 0 and x * SOLID < wild._nx - 1 and z * SOLID < wild._nz - 1:
				want.append(k)
	var far := func(k: Vector2i) -> float: return ((Vector2(k) + Vector2.ONE * 0.5) * each).distance_squared_to(at)
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return far.call(a) < far.call(b))
	for k in want.slice(0, most):
		var faces := wild.square_faces(k * SOLID, SOLID, holes)
		var shape: CollisionShape3D = null
		if not faces.is_empty():
			shape = CollisionShape3D.new()
			shape.shape = ConcavePolygonShape3D.new()
			(shape.shape as ConcavePolygonShape3D).backface_collision = true
			(shape.shape as ConcavePolygonShape3D).set_faces(faces)
			_land.add_child(shape)
		_solids[k] = shape
	if want.is_empty():
		for k: Vector2i in _solids.keys():
			if far.call(k) > LIFTED * LIFTED:
				if _solids[k] != null:
					(_solids[k] as Node).queue_free()
				_solids.erase(k)
				return


func _physics_process(delta: float) -> void:
	if alone and pip != null:
		lay_round(Vector2(pip.position.x, pip.position.z), 1)
	super(delta)


func _start() -> Vector2:
	return (ground.ways[0]["line"] as PackedVector2Array)[1]


func put_pip(at: Vector2, from := INF) -> void:
	lay_round(at, 16)
	super(at, from)


## The nearest spot out of the water, however far off that is: out on the flats it can be a long wade.
func _sand_above(at: Vector2) -> Vector2:
	for r in range(1, 60):
		for k in 32:
			var p := at + Vector2.from_angle(TAU * k / 32.0) * r * 3.0
			if ground.height(p) > TownGround.LEVELS["high"] + 0.1:
				return p
	return Vector2.INF


## A few banks and streams, and the wind.
func _sound_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for z in range(20, int(ground.size.y), 40):
		for x in range(20, int(ground.size.x), 40):
			var y := ground.height(Vector2(x, z))
			if absf(y) < 1.3:
				out.append({"kind": "lapping" if y < 0.3 else "reeds", "at": Vector2(x, z), "r": 9.0})
	return out


# --- Checking it ------------------------------------------------------------------------------------------------------------------------

func _check(only := "") -> void:   # =roads or =country for one half of it
	print("  built in %.1f s" % (Time.get_ticks_msec() / 1000.0))
	await _settle()
	set_tide("low", true)
	var roads := {}
	for w in ground.ways:
		var line: PackedVector2Array = w["line"]
		var whole: PackedVector2Array = roads.get(w["name"], PackedVector2Array())
		whole.append_array(line if float(w["up"]) <= 0.0 else line.slice(2, -2))
		roads[w["name"]] = whole
	for named: String in roads if only != "country" else {}:
		for turn in 2:
			var line: PackedVector2Array = (roads[named] as PackedVector2Array).duplicate()
			if turn == 1:
				line.reverse()
			var far := 0.0
			for i in range(1, line.size()):
				far += line[i].distance_to(line[i - 1])
			var t := await _run_far(line)
			_ok(t > 0.0 and t < far / RUN * 1.25 + 2.0, "%s%s: %.0f m in %.0f s" % [named, ", backwards" if turn == 1 else "", far, t])
	# off the road: straight across country from the middle of every road, eight ways
	var stuck := 0
	var n := 0
	for named: String in roads if only != "roads" else {}:
		var line: PackedVector2Array = roads[named]
		for k in 8:
			put_pip(line[line.size() / 3])
			var last := Vector3(pip.position)
			for s in 12:
				for i in 60:
					if i % 10 == 0:
						lay_round(_here(), 2)
					pip.walk(Vector2.from_angle(TAU * k / 8.0), RUN, 1.0 / 60.0)
				await get_tree().physics_frame
				var gone := pip.position.distance_to(last)
				last = pip.position
				var at := _here()
				n += 1
				if holes.any(func(r: Rect2) -> bool: return r.grow(2.0).has_point(at)):
					break   # a district begins
				var ahead := at + Vector2.from_angle(TAU * k / 8.0) * 4.0
				if gone < 2.0 and ground.firm(ahead) and ground.height(ahead) > ground.level and not giant.is_cliff(ahead):
					stuck += 1
					print("  stuck at %s on the way %d from %s" % [pip.position.round(), k, named])
					break
				if pip.position.y < ground.height(at) - 0.5:
					_ok(false, "he fell through at %s" % at)
					break
	if only != "roads":
		_ok(stuck == 0, "off the road he can go anywhere: stuck %d of %d" % [stuck, n])
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


## _run_along for a line longer than the solid ground is laid.
func _run_far(line: PackedVector2Array) -> float:
	put_pip(line[0])
	await get_tree().physics_frame
	await get_tree().physics_frame
	var t := 0.0
	var i := 1
	var since := 0.0
	while i < line.size():
		var to := line[i] - _here()
		if to.length() < 1.2:
			i += 1
			since = 0.0
			continue
		pip.walk(to, RUN, 1.0 / 60.0)
		t += 1.0 / 60.0
		since += 1.0 / 60.0
		if since > 3.0:
			print("  held up at %s, making for %s at %.1f" % [pip.position, line[i], ground.stand(line[i])])
			return -1.0
		if int(t * 60.0) % 30 == 0:
			lay_round(_here(), 4)
			await get_tree().physics_frame
			if not is_inside_tree():
				return t
	return t


func _shots(dir: String) -> void:
	var c := func(x: float, y: float) -> Vector2: return Vector2(x, y) - (ground as WildGround).origin
	await _pictures(dir, [["1_high_road_over_the_drain", c.call(60, -146), Vector2(1, 0), "low"], ["2_under_the_bridge", c.call(90, -115), Vector2(0, -1), "low"],
			["3_salt_flats", c.call(-60, 300), Vector2(0.3, 1), "low"], ["4_moor", c.call(300, -480), Vector2(1, 0.3), "mid"], ["5_dunes", c.call(720, 0), Vector2(0.2, -1), "mid"],
			["6_towards_the_quay", c.call(330, -90), Vector2(0.7, -0.8), "mid"]], Vector3(ground.size.x * 0.5, 1150, ground.size.y + 500), Vector3(ground.size.x * 0.5, 0, ground.size.y * 0.55))
