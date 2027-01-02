extends "res://scripts/towns/plain_district.gd"
## The wild country between Tidesend's districts, in the colours of whoever is nearest (THE-439, THE-486, docs/recipes/one-map.md,
## wild-country.md). tidesend.gd keeps one of these standing the whole
## time, so that every district is seen where it really is, and gives Pip to it whenever he walks off a district's own ground.
## A district that is built stands in a hole in it. One that isn't is seen from far off as plain boxes.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/wilds.tscn -- --check      every road run both ways, and straight across country
##   ... -- --shot=<dir>                                                                      pictures (needs a display)

const SQUARE := 64           ## cells a side of one drawn square: 128 m
const FINE_TO := 230.0       ## metres from its middle at which a square is drawn a quarter as fine
const SOLID := 32            ## cells a side of one solid square: 64 m
const LAID := 72.0           ## solid ground is laid this far round Pip
const LIFTED := 200.0        ## and taken up again this far off
const LOOK := preload("res://scripts/towns/wild_ground.gdshader")
const HOLES := 10            ## every district there is, and one over
const WOOD_SEEN := 420.0     ## metres round the Swamp Wood from which it is drawn: past that the haze has it, and it is 400 things to draw
const TOWER_BIG := 1.2      ## how big the bell tower is close to,
const TOWER_FAR := 2.6      ## and from half a kilometre off

var wood: SwampWood          ## the Swamp Wood, once it stands
var giant: Giant             ## the giant in the Broken Hills, once he stands
var folk: HelpingFolk           ## the odd things off the roads, and whoever is at them (wild_helping.gd)
var quest: HelpingQuest
var folk_about: RoadPeople      ## the odd person along the roads
var holes: Array[Rect2] = [] ## where the districts are, with the ground each draws past its edge: never solid here
var _stand_ins := {}         ## district -> what is seen of it from far off
var _wet := {}
var _wet_by := {}            ## district -> the sheet of water where it lies
var _tower: Node3D
var _tower_coat: ShaderMaterial
var _solids := {}            ## square -> its shape
var country: WildCountry     ## whose land is whose
var growth: WildGrowth
const GLOOM := {"morning": 0.0, "day": 0.0, "golden": 0.12, "dusk": 0.55, "night": 1.0}
var night := 0.0             ## as looks_district.gd's
var lights: TownLights
var shows: Array[Node3D] = []


# --- In the Swamp Wood -------------------------------------------------------------------------------------------------

func _in_wood() -> bool:
	return wood != null and wood.inside


func _near() -> String:
	if _in_wood():
		return "wood"
	var who := folk_about.near(pip.position) if folk_about != null else ""
	if who != "" or quest == null:
		return who if who != "" else super()
	if quest.near(pip.position) != "":
		return "quest"
	return "folk" if not folk.near(pip.position, true).is_empty() else super()


func _use() -> void:
	if _in_wood():
		wood.use()
	elif folk_about != null and folk_about.near(pip.position) != "":
		folk_about.talk(folk_about.near(pip.position))
	elif _near() == "quest":
		quest.use(quest.near(pip.position))
	elif _near() == "folk":
		folk.talk(folk.near(pip.position, true))
	else:
		super()


func _hint_words() -> String:
	if _in_wood():
		return wood.hint()
	if quest != null and _near() in ["quest", "folk"]:
		return "" if folk.talking else "Talk: " + (quest.offer(quest.near(pip.position)) if _near() == "quest" else "talk")
	return "Talk: talk" if folk_about != null and not folk_about.talking and folk_about.near(pip.position) != "" else super()


## Firefly keeps by him, unless he has sent her ahead in the wood.
func _by_him() -> Vector3:
	if folk != null and folk.talking and folk.view.size() == 2:   # out of the picture's middle
		var right := (folk.view[1] - folk.view[0]).cross(Vector3.UP).normalized()
		return pip.look.global_position + right * (0.85 if right.dot(pip.position - folk.view[1]) > 0.0 else -0.85) + Vector3.UP * 1.25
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


## The painted ground, cut away wherever a district really stands.
func _cut_out() -> ShaderMaterial:
	return _paint_ground


func _build() -> void:
	var wild := ground as WildGround
	wild.kept = [Rect2(SwampWood.BOUNDS)]
	for r in holes:
		wild.kept.append(r)
	country = WildCountry.new(wild)
	_paint_ground = ShaderMaterial.new()
	_paint_ground.shader = LOOK
	_paint_ground.set_shader_parameter("paint", PAINT)
	_paint_ground.set_shader_parameter("country", ImageTexture.create_from_image(await _apart(country.picture)))
	_paint_ground.set_shader_parameter("wide", ground.size)
	_land = StaticBody3D.new()
	add_child(_land)
	await _squares(4)
	_houses = await _apart(_stand_houses)
	add_child(_houses)
	_edges()
	for w in ground.ways:
		var over: bool = w["kind"] == "bridge"
		var mi := _show_mesh(await _apart(ground.way_mesh.bind(w, _way_colour(w))))
		_way_nodes[w["id"]] = mi
		_solid(mi)
		if over:
			mi.mesh = await _apart(_boards.boards.bind(w))
			mi.material_override = _houses.paint("grey")
			_wood(mi, await _apart(_boards.rails.bind(w, 2.4, true)), true)
		else:
			mi.mesh = null   # only to walk on: the ground itself is painted with it (wild_ground.gdshader)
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
	growth = WildGrowth.new()
	growth.name = "Growth"
	var found: Dictionary = await _apart(WildGrowth.work_out.bind(wild, country, wood_at, Vector2(crag["at"][0], crag["at"][1]) - wild.origin, _keep_clear()))
	add_child(growth)
	for kit in WildGrowth.KITS:   # their pictures and models are read from the disk here, not as they are stood
		growth.hang(kit, await _apart(WildGrowth.kit_of.bind(ground, kit)))
		await _breath()
	for kind: String in WildGrowth.KINDS:
		await _apart(growth.wear.bind(ground, kind))
	for square: Vector2i in found["squares"]:
		await _breath()
		growth.plant(ground, square, found["squares"][square])
	for square: Vector2i in found["solid"]:
		await _breath()
		growth.firm_up(square, found["solid"][square])
	lights = TownLights.new(self)
	var glow: Array[Dictionary] = []
	glow.assign(found["glow"])
	lights.lit(glow)
	add_child(lights)
	print_verbose("WildGrowth: %d planted, %d nodes, %d lights, %d solid squares" % [growth.planted, growth.get_child_count(), glow.size(), (found["solid"] as Dictionary).size()])
	await _breath()
	await _shows(found)
	await _breath()
	folk_about = RoadPeople.attach(self)
	await _breath()
	wood = SwampWood.attach(self)
	while not wood.stood:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await _breath()
	giant = Giant.attach(self)
	await giant.build()


## Small things to find off the roads. Their folk bring a Firefly, as a district's do, but out here she is the road's own.
func _odd_things() -> void:
	var odd := WildHelping.new(self)
	var people := HelpingFolk.new(self, odd)
	odd.folk = people
	add_child(people)
	while not people.settled:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	people.alone = true
	people.firefly.visible = false
	folk = people
	quest = odd
	people.played.connect(func(_id: String) -> void: quest.keep())
	add_child(odd)
	await _breath()


const FLYING: Array[Color] = [Color("ff5d6c"), Color("ffc53d"), Color("39b8b0"), Color("8d6be0"), Color("ff8f3d")]

## What moves out there: the air itself, steam from the Sluice's pipes, and kites on the market's masts.
func _shows(found: Dictionary) -> void:
	shows.append(await _apart(func() -> Node3D: return WildAir.new(self, country, found.get("clocks", []))))
	var pipes: Array[Dictionary] = []
	var smoke: Array[Vector3] = []
	smoke.assign(found.get("smoke", []))
	if not smoke.is_empty():
		shows.append(await _apart(func() -> Node3D: return Steam.new(self, smoke, [] as Array[Vector3], pipes)))
	var tied: Array[Vector3] = []
	tied.assign(found.get("masts", []))
	if not tied.is_empty():
		shows.append(await _apart(func() -> Node3D: return Kites.new(self, tied, [] as Array[Vector3], FLYING)))
	for s in shows:
		add_child(s)
	print_verbose("Wilds: %d clocks, %d smoking, %d kites" % [(found.get("clocks", []) as Array).size(), smoke.size(), tied.size()])


## The air goes where he goes, so there is none to see while he is in a district.
func fall_asleep() -> void:
	if quest != null:
		quest.keep()
	super()
	shows[0].visible = false


func wake(from: Dictionary) -> void:
	super(from)
	shows[0].visible = true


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
	if asleep and lights != null:   # seen from a district, where none of this runs
		night = GLOOM[TownDusk.found(self).look]
		lights.tick(night)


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
	if wood != null:
		wood.visible = Rect2(SwampWood.BOUNDS).grow(WOOD_SEEN).has_point(at)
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


func _raise() -> void:
	await super()
	await _odd_things()
	await _grow_grass()
	if not gently:
		_open_air()


func _grow_grass() -> void:
	grass = WildGrass.new(ground as WildGround, country)
	add_child(grass)
	if not gently:
		grass.tick(Vector2(pip.position.x, pip.position.z), 250000)


## Where nothing grows, for what stands there by hand: x, z and a radius.
func _keep_clear() -> Array[Vector3]:
	var out := RoadPeople.clear_of(ground as WildGround)
	out.append_array(WildHelping.clear_of())
	return out


func _people() -> TownFolk:
	return folk


func at_ease() -> bool:
	return super() and (quest == null or not folk.talking and not folk._farting and not quest.busy)


func step(dir: Vector2, delta: float) -> void:
	super(folk.round_them(dir, pip.position) if folk != null and not _in_wood() else dir, delta)


func _process(delta: float) -> void:
	super(delta)
	if quest != null and pip != null and not asleep:
		folk.tick(delta, cam, pip.position)
		if folk.talking:
			_hint.text = ""
	var dusk := TownDusk.found(self)
	night = move_toward(night, GLOOM[dusk.look if dusk != null else "day"], delta * 0.14)
	if lights != null and not asleep:
		lights.tick(night)
		for s in shows:
			s.call("tick", delta)
	if growth != null and pip != null:
		growth.tick(pip.global_position, clampf(_dist - 1.2, 4.0, 14.0))


func _physics_process(delta: float) -> void:
	if alone and pip != null:
		lay_round(Vector2(pip.position.x, pip.position.z), 1)
	if quest == null or held or _in_wood() or folk_about.talking:
		super(delta)
		return
	if folk.talking or folk._farting:
		if folk.talking and not folk.walking_him and _gait != "pip_idle":
			_gait = "pip_idle"
			_anim.speed_scale = 1.0
			_anim.play("pip_idle")
		_tide_tick(delta)
		return
	super(delta)
	if _auto or held or _in_wood():
		return
	if Input.is_action_just_pressed("fart"):
		await folk.let_fart()
		if is_inside_tree() and not folk.talking:
			quest.farted()
	else:
		quest.watch(delta)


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
	if only == "" or only == "helping":
		folk.quick = true
		folk.hurry()
		await quest.check(_ok)
	if only == "helping":
		print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
		get_tree().quit(1 if _bad > 0 else 0)
		return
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
					var clear := false   # square against a trunk, as anybody is now and then: a step to one side must get him by
					for side: float in [1.1, -1.1]:
						for i in 90:
							pip.walk(Vector2.from_angle(TAU * k / 8.0 + (side if i < 30 else 0.0)), RUN, 1.0 / 60.0)
						clear = clear or Vector2(pip.position.x - last.x, pip.position.z - last.z).dot(Vector2.from_angle(TAU * k / 8.0)) > 3.0
					if clear or holes.any(func(r: Rect2) -> bool: return r.grow(2.0).has_point(_here())):   # by it, or on to where a district begins
						last = pip.position
						continue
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
