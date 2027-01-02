extends "res://scripts/towns/grey_town.gd"
## The Tidesend look for any district drawn on the map tool (THE-354, docs/recipes/tidesend-look.md): a hazy warm morning, still tea-brown water,
## lanes of trodden shell through olive grass, squares and bridges of real boards, tide marks, moss, washing, jar lanterns and water sounds.
## The walking, the tide and the ferry are grey_town.gd's. A district is a script that extends this one (the_divide.gd) and says which streets
## a race would use, which bank a big block stands on, and what its landmark is.

const GROUND := preload("res://scripts/towns/tidesend_ground.gdshader")
const WATER := preload("res://scripts/towns/tidesend_water.gdshader")
const SKY := preload("res://scripts/towns/tidesend_sky.gdshader")
const ROCK := preload("res://scripts/towns/tidesend_rock.gdshader")
const FALLING := preload("res://scripts/towns/tidesend_fall.gdshader")
const PAINT := preload("res://assets/houses/tidesend/ground_paint_base.png")
const HAZE := Color("ede3c4")
const SUN := Vector3(-34, -42, 0)
const POND := {"tea_shallow": Color("8fa06a"), "tea_deep": Color("2c5a55")}   ## a pond's own colours by day
const TIDE_MARK := 0.84              ## a hand over the high tide: wood below it is stained

var dressing: TownDressing
var grass: TownGrass
var scatter: TownScatter            ## rocks, gravel, shrubs, if the district has a recipe for them
var sounds: PlaceSounds
var tracks: TownTracks              ## prints in sand and mud, and rings and light in the shallows
var nebulas: NebulaPools              ## those on its map, if any (docs/recipes/nebula-pools.md)
var air: Look3DAtmosphere            ## the clear haze, the blue sky and the paper grain, always on (the user, 28 Dec 2026)
const FOV := 46.0
var _cards_up := true
var _look_in := 0.0                  ## how far the camera has gone over to whoever is talking
var _looking := Transform3D.IDENTITY
var _paint_ground: ShaderMaterial
var _paint_rock: ShaderMaterial
var _pond_paint: ShaderMaterial           ## the ponds' water, if there are any
var _boards: PlankWays
var _sea: MeshInstance3D             ## the water beyond the drawn ground


## What PlankHouses is told: {"homes": {model: Rect2}, "blocks", "folder", "models", "apart"}.
func _house_rules() -> Dictionary:
	return {}


## The set of houses it is built of: The Divide's, or a style of its own (docs/recipes/plank-kit.md).
func _house_folder() -> String:
	return PlankHouses.KIT


## What TownDressing is told: {"lap", "keep", "broad"}.
func _dressing_rules() -> Dictionary:
	return {}


## What lies about on the bare ground, as so many to a hectare: TownScatter's ingredients (docs/recipes/town-scatter.md). {} for none.
func _scatter() -> Dictionary:
	return {}


## Squares of trodden earth, by name. The others are decked with boards.
func _earth() -> Array[String]:
	return []


func _town() -> TownGround:
	var g := super()
	g.earth = _earth()
	if not _scatter().is_empty():
		TownScatter.lay_gravel(g, _scatter())
	return g


## The last thing a district does in `_stand_houses`, once everything it builds has its plot.
func _strew(kit: PlankHouses) -> void:
	if not _scatter().is_empty():
		scatter = TownScatter.new(ground, kit, dressing, _scatter())


func _raise() -> void:
	await super()
	await _grow_grass()
	await _breath()
	_build_sounds()
	await _breath()
	await _build_map()
	await _breath()
	if not ground.nebulas.is_empty():
		nebulas = NebulaPools.new(self)
		await _apart(nebulas.prepare)
		add_child(nebulas)
		await _breath()
	if not gently:   # one built next door opens its own when Pip comes in
		_open_air()
		return
	while Look3DAtmosphere.warm_one():
		await get_tree().process_frame
		if not is_inside_tree():
			return


func _grow_grass() -> void:
	grass = TownGrass.new(ground)
	add_child(grass)
	if gently:
		for j in ground.joins:   # where he will come in; the rest grows once he is here
			while not grass.grown(j["at"], TownGrass.REACH):
				await _breath()
				grass.tick(j["at"], 1500)
	else:
		grass.tick(Vector2(pip.position.x, pip.position.z), 250000)


## The minimap, and O or Start for the full map (review 153).
func _build_map() -> void:
	tracks = TownTracks.new(self)
	add_child(tracks)
	var hud := TownMapHud.new()
	add_child(hud)
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	var id := String(call("_map_id") if has_method("_map_id") else get("MAP"))
	hud.setup_town(self, id, String((maps["districts"].get(id, {}) as Dictionary).get("name", id.capitalize())))
	if gently:
		await _apart((hud.data as TownMapData).make_ready)
		hud.data.picture()


## One built next door gets its sky, haze and water dressed here, out of sight. Left until Pip walked in, they changed in front of him, with a stutter.
func stand_next_door(at: Vector2) -> void:
	if air == null and (dressing != null or grass != null):
		_open_air()
		air.rest(true)
		for i in 2:   # it dresses at the end of a frame, and needs the sky before this is put by
			await get_tree().process_frame
			if not is_inside_tree():
				return
	await super(at)


func _open_air() -> void:
	air = Look3DAtmosphere.new()
	air.name = "Atmosphere"
	air.pale_below = true
	add_child(air)


func _light() -> void:
	super()
	var sun := get_child(0) as DirectionalLight3D
	sun.rotation_degrees = SUN
	TownEffects.sun_way = sun.basis.z
	sun.light_color = Color("ffe6bb")
	sun.light_energy = 0.6
	var env := (get_child(1) as WorldEnvironment).environment
	var dome := ShaderMaterial.new()
	dome.shader = SKY
	dome.set_shader_parameter("sky_paint", PAINT)
	dome.set_shader_parameter("sun_way", sun.basis.z)
	env.sky = Sky.new()
	env.sky.sky_material = dome
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color = Color("e6e4f0")
	env.ambient_light_energy = 0.42
	env.fog_light_color = HAZE
	env.fog_density = 0.0038
	env.fog_sky_affect = 0.0


func _stand_houses() -> PlankHouses:
	var kit := PlankHouses.new(ground, _house_folder(), {"tide_mark": TIDE_MARK}.merged(_house_rules()))
	_boards = PlankWays.new(ground, kit.rows)
	_boards.gaps = _rail_gaps()
	dressing = TownDressing.new(ground, kit, _dressing_rules())
	return kit


## Where this district's rails are open (PlankWays.gaps).
func _rail_gaps() -> PackedVector3Array:
	return PackedVector3Array()


func _build_pip() -> void:
	super()
	TownEffects.edge(pip.look, 2.4, 0.5)   # his warm skin shows it less


func _housed() -> void:
	add_child(dressing)
	if scatter != null:
		add_child(scatter)


# --- The ground and what lies on it -----------------------------------------------------------------------------------------------------

func _dress_land(mi: MeshInstance3D) -> void:
	_paint_ground = ShaderMaterial.new()
	_paint_ground.shader = GROUND
	_paint_ground.set_shader_parameter("paint", PAINT)
	mi.material_override = _paint_ground


func _land_mesh() -> ArrayMesh:
	return ground.painted_ground()


func _dress_space(mi: MeshInstance3D, s: Dictionary) -> void:
	if _earth().has(String(s["name"])):
		mi.mesh = await _apart(ground.painted.bind(mi.mesh))
		mi.material_override = _paint_ground
		return
	# the plain square stays, a finger lower and dark, as what shows between the boards
	mi.mesh = ground.space_mesh(s, Color(0.17, 0.13, 0.10))
	mi.position.y = -0.03
	(mi.get_child(0) as Node3D).position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box: Rect2 = s["box"]
	_wood(self, await _apart(_boards.deck.bind(s, 0.09 if box.size.x > box.size.y else PI * 0.5 + 0.09)))


func _dress_rock(mi: MeshInstance3D, part: String, rock: TownRock) -> void:
	match part:
		"turf":
			mi.material_override = _paint_ground
		"fall":
			mi.mesh = null   # the flat one is the grey town's
			mi.add_child(TownFall.new(rock, ground))
		"brook":
			var m := ShaderMaterial.new()
			m.shader = FALLING
			m.set_shader_parameter("paint", PAINT)
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_:
			if _paint_rock == null:
				_paint_rock = ShaderMaterial.new()
				_paint_rock.shader = ROCK
				_paint_rock.set_shader_parameter("paint", PAINT)
				if not rock.brook.is_empty():
					var pool: Vector2 = rock.brook["to"]
					_paint_rock.set_shader_parameter("pool", Vector3(pool.x, ground.height(pool), pool.y))
					TownEffects.add("ripples", _paint_rock, "ripples", 1.0)
			if part == "cave":
				mi.add_child(TownShafts.new(rock))
			mi.material_override = _paint_rock


func _dress_way(mi: MeshInstance3D, w: Dictionary) -> void:
	match String(w["over"] if w["over"] != "" else w["kind"]):
		"street":
			mi.mesh = await _apart(ground.painted.bind(mi.mesh))
			mi.material_override = _paint_ground
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"planks":
			mi.mesh = await _apart(_boards.boards.bind(w))
			mi.material_override = PlankWays.floating_paint(_houses.paint("grey"))
		"mud path":
			var narrow := w.duplicate()
			narrow["w"] = TownGround.board_width(w)
			mi.mesh = await _apart(_boards.boards.bind(narrow))
			mi.material_override = _houses.paint("grey")
		_:
			mi.mesh = await _apart(_boards.boards.bind(w))
			mi.material_override = _houses.paint("grey")
			if (w["kind"] == "bridge" and w["open"] == "") or w["over"] == "bridge":
				_wood(mi, await _apart(_boards.rails.bind(w, 2.4, float(w["up"]) > 0.0)), true)
				if float(w["up"]) <= 0.0:   # a climb's are felt already (TownGround._bumps)
					_fence(_boards.rail_walls(w))


## A wall only Pip feels.
func _fence(faces: PackedVector3Array) -> CollisionShape3D:
	var body := StaticBody3D.new()
	body.collision_layer = TownWalker.EDGE
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	(shape.shape as ConcavePolygonShape3D).set_faces(faces)
	body.add_child(shape)
	add_child(body)
	return shape


func _wood(at: Node, mesh: Mesh, shade := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _houses.paint("grey")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	at.add_child(mi)
	return mi


func _water_sheet() -> Mesh:
	return ground.water_mesh()


func _build_water() -> void:
	_water = MeshInstance3D.new()
	_water.mesh = _sheet
	var m := ShaderMaterial.new()
	m.shader = WATER
	m.set_shader_parameter("sky_paint", PAINT)
	m.set_shader_parameter("sun_way", (get_child(0) as DirectionalLight3D).basis.z)
	_water.material_override = m
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	if not ground.ponds.is_empty():
		var clear := m.duplicate() as ShaderMaterial   # no tide stirs it: green and clear, where the harbour is brown
		clear.set_shader_parameter("tea_shallow", POND["tea_shallow"])
		clear.set_shader_parameter("tea_deep", POND["tea_deep"])
		_pond_paint = clear
		TownEffects.add("ripples", clear, "ripples", 1.0)
		var still := MeshInstance3D.new()
		still.mesh = ground.still_mesh()
		still.material_override = clear
		still.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(still)
	_sea = MeshInstance3D.new()
	_sea.mesh = ground.sea_mesh() if alone else null   # on the one map the sea is the wild's
	_sea.material_override = m
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.add_child(_sea)


## The tide bell, past the Bell Quay road: the whole of Tidesend steers by it.
func _build_tower() -> void:
	var quay := ground.pin("xQuay")
	if quay == Vector2.ZERO or not alone:   # there the real one is seen from here, where it really stands
		return
	var at := quay + Vector2(26, -6)
	_houses.stand("bell_tower", "grey", Vector3(at.x, ground.height(at), at.y), 0.5, 1.2)


func _build_signs() -> void:
	pass   # TownDressing's: posts at the roads out, and names you read from near by


func _after_tide() -> void:
	super()
	_paint_ground.set_shader_parameter("level", ground.level)
	if dressing != null:
		dressing.tide_moved()


func _process(delta: float) -> void:
	super(delta)
	if dressing != null:
		dressing.tick(clampf(_dist - 1.2, 4.0, 14.0))
		dressing.washing.tick(delta, pip.position)
	if scatter != null:
		scatter.tick(pip.position, delta)
	if grass != null:
		grass.tick(Vector2(pip.position.x, pip.position.z))


# --- Its people ------------------------------------------------------------------------------------------------------------------------------

## Who lives here, if the district has any (the_divide.gd, strand.gd). Null for none.
func _people() -> TownFolk:
	return null


## While somebody talks the camera goes to them, and comes back after.
func _follow(delta: float, now := false) -> void:
	super(delta, now)
	var folk := _people()
	if folk == null:
		return
	if _cards_up == folk.talking:   # no names hanging in the air behind a scene
		_cards_up = not folk.talking
		get_tree().call_group(TownDressing.CARDS, "set_visible", _cards_up)
	if folk.film.size() == 2:
		cam.transform = folk.film[0]
		cam.fov = folk.film[1]
		_look_in = 0.0
		return
	if not held:
		cam.fov = FOV
	if folk.view.size() == 2:
		var want := Transform3D(Basis.IDENTITY, folk.view[0]).looking_at(folk.view[1], Vector3.UP)
		if _look_in > 0.99 and _looking.origin.distance_to(want.origin) > 12.0:   # too far to fly: a cut
			_looking = want
		_looking = want if _look_in <= 0.0 else _looking.interpolate_with(want, minf(1.0, delta * 5.0))
	_look_in = move_toward(_look_in, 1.0 if folk.view.size() == 2 and not now else 0.0, delta * 2.2)
	if now:
		_look_in = 0.0
	if _look_in > 0.0:
		if folk.view.size() == 2 and _looking.origin.distance_to(cam.position) > 25.0:
			_look_in = 1.0
		elif folk.view.is_empty() and _looking.origin.distance_to(cam.position) > 25.0:
			_look_in = 0.0
			return
		cam.transform = cam.transform.interpolate_with(_looking, smoothstep(0.0, 1.0, _look_in))


## A talk or a scene has faces near the top of the picture.
func _blurred() -> bool:
	var folk := _people()
	return super() and (folk == null or folk.view.is_empty() and folk.film.is_empty())


# --- Next door ------------------------------------------------------------------------------------------------------------------------------

## Pip goes by at `at` (in this map's own metres) without coming in: the grass along the edge is there before he is.
func passed_by(at: Vector3) -> void:
	if grass != null:
		grass.tick(Vector2(at.x, at.z))


func _tuck() -> void:
	super()
	if _sea != null:
		_sea.visible = false
	if air != null:
		air.rest(true)


func _untuck() -> void:
	super()
	_sea.visible = true
	if air == null:
		_open_air()
	air.rest(false)


# --- Sounds -----------------------------------------------------------------------------------------------------------------------------------

func _build_sounds() -> void:
	sounds = PlaceSounds.in_tidesend(self, _sound_spots())
	sounds.pip_at = func() -> Vector3: return pip.position


## Water that laps at every bank, reeds, creeks that trickle, and wood that creaks where it floats.
func _sound_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for z in range(6, int(ground.size.y), 14):
		for x in range(6, int(ground.size.x), 14):
			var p := Vector2(x, z)
			var wet := ground.water_at(p)
			if wet > 1.0:
				out.append({"kind": "lapping", "at": p, "r": 7.0})
			if absf(wet) < 1.5 and (x + z) % 4 == 0:
				out.append({"kind": "reeds", "at": p, "r": 2.0})
	for w: Dictionary in ground.data["ways"]:
		if w["kind"] == "creek":
			for i in range(0, (w["line"] as Array).size(), 4):
				out.append({"kind": "trickle", "at": Vector2(w["line"][i][0], w["line"][i][1]), "r": 4.0})
	for q in ground.ponds:
		var line: PackedVector2Array = q["line"]
		for i in range(0, line.size(), 5):
			out.append({"kind": "trickle" if q.has("to") else "reeds", "at": line[i], "r": 3.0})
	for rock in ground.rocks:
		if not rock.brook.is_empty():
			for r: float in [3.0, 5.0, 8.0]:   # louder than any creek
				out.append({"kind": "trickle", "at": rock.brook["to"], "r": r})
	for w in ground.ways:
		if w["kind"] in ["planks", "ferry"]:
			for i in range(0, (w["line"] as PackedVector2Array).size(), 4):
				out.append({"kind": "creaks", "at": w["line"][i], "r": 3.0})
	return out


## Where the tide bell's tower stands, in these metres.
func _bell_tower() -> Vector2:
	return ground.pin("xQuay") + Vector2(26, -6) if alone else WildGround.bell() - ground.lies_at


## The bell calls each turn of the tide.
func set_tide(to: String, at_once := false) -> void:
	super(to, at_once)
	if sounds != null and not at_once:
		var from := ground.pin("xQuay") if ground.pin("xQuay") != Vector2.ZERO else ground.size * 0.5
		sounds.call_out("tide_bell", Vector3(from.x, 30.0, from.y), -9.0)
