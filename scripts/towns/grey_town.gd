extends Node3D
## A town from the map tool in plain grey, to walk round before anything is dressed (THE-349). Debug only: F1, Fights and
## minigames, "The Divide", dressed by tidesend_town.gd. Nothing in the story leads here. It runs by itself, or as one district of a town
## joined up by tidesend.gd, which builds it behind the scenes (`gently`) and hands Pip over (docs/recipes/district-joins.md).
##   Talk by the winch house or either end of the gate: free it, or jam it again. Talk at the ferry: ride across.
##   Talk anywhere else: turn the tide.
##   godot --headless --path . res://scenes/grey/the_divide.tscn -- --check       walks every road at every tide, PASS or FAIL
##   ... -- --check=low,mid   or   high,freed   or   rest   or   land              part of it, to run side by side
##   ... -- --shot=<dir>                                                          pictures (needs a display)

const MAP := "divide"
const ROOM := 2.4            ## metres the camera wants behind him before it swings aside
const RUN := 6.9             ## as in Wickwater
const WADE := 8.0             ## how fast the tide sees him back up a beach
const WALK := 3.45
const PITCH := 18.0
const FLAT := deg_to_rad(12.0)   ## as low as the camera goes behind Pip
const NIGHT_PITCH := 4.0         ## where it rests on a starry night, and comes back to when he walks off looking up
const SKY_TILT := 42.0           ## degrees it can look up from there under the stars
const TIDES: Array[String] = ["low", "mid", "high"]
const TIDE_WORDS := {"low": "Low tide", "mid": "Middle tide", "high": "High tide"}
const TIDE_TIME := 4.0       ## seconds for the water to move from one tide to the next
const REACH := 5.0

var ground: TownGround
var pip: TownWalker
var cam: Camera3D
var _blur: TiltShift3D
var _anim: AnimationPlayer
var _gait := ""
var _water: MeshInstance3D
var _sheet: Mesh
var _way_nodes := {}
var _floats := {}            ## way id -> its corners at the three tides
var _up_beach := Vector2.INF  ## where the tide is walking him back to
var _refloat := 0            ## frames since the floating paths' solid shapes last moved
var _land: StaticBody3D      ## the bare ground, where the water's rule holds
var _eye := PhysicsShapeQueryParameters3D.new()
var _gate: Node3D
var _boat: AnimatableBody3D
var way: TownTrail           ## the trail and arrow to wherever he is going, made with the map (TownMapHud)
var _houses: PlankHouses
var _yaw := 0.0
var _pitch := deg_to_rad(PITCH)
var sky_up := 0.0             ## 0 to 1: how far the camera may tilt up off Pip to the sky (TownDusk, on a starry night)
var _dist := 17.0
var _focus := Vector3.INF
var _run := true
var sprint: Sprint
var _cam_help := CamFollow.new()
var still_for := 0.0         ## seconds Pip stands where he is, whatever is pressed (a fart in the wilds)
var held := false            ## a game has the camera, Pip and the tide (KartTown): the town only stands there
var tide_time := TIDE_TIME
var _riding := false
var _berth := 0.0            ## which end of its line the ferry waits at
var _carried := false        ## the last ferry kept him aboard, for --check
var _going := 1              ## which way the tide is turning
var _auto := false
var _hint: Label
var _said: Label
var _said_t := 0.0
var joins: Array = []        ## the exits that lead into another district: {exit}. Set before it is in the scene
var alone := true            ## the scene itself, which answers --check and --shot, not a district of tidesend.gd's, on the one map with open country round it
var gently := false          ## built a little a frame, unseen, while Pip is next door. Set before it is in the scene
var slice := 4               ## milliseconds a frame that may take
var waits := false           ## and none at all for now
var built := false
var asleep := false          ## Pip is next door: only the look of it and its solid ground are here
var home := Vector2.ZERO     ## where its own map's corner is in the scene: not zero while it is next door
var _rest := ["", 0.0]        ## a tide, and the level it rests at
var _slice_from := 0
var _task := -1              ## something of its being made on another thread
var _late: Array[Callable] = []   ## solid ground still to lay
var _tucked: Array[CanvasLayer] = []
var _layers: Array[CanvasLayer] = []   ## all there are so far, while it is being built
var _edge: StaticBody3D
var _painted: Array[ShaderMaterial] = []


func _ready() -> void:
	if gently:
		process_mode = PROCESS_MODE_DISABLED   # nothing of it runs, and nothing of it is solid, until it is in its place
		visible = false
		get_tree().node_added.connect(_came)
	await _raise()
	_begin()
	if not gently:
		ScreenMusic.apply(self)   # a district listed there has music of its own; one built next door waits for wake()
	built = true


## Everything that stands there. A town with more to it builds the rest after this, with an `await _breath()` between the pieces.
func _raise() -> void:
	ground = await _apart(_town)
	_light()
	await _breath()
	await _build()
	_build_pip()
	await _breath()
	_build_words()
	if ground.rocks.any(func(rock: TownRock) -> bool: return not rock.cave.is_empty()):
		add_child(CaveEcho.new(func() -> bool: return not asleep and not held and _cave_round() != null))


func _begin() -> void:
	if not alone:
		return
	if OS.has_feature("template") and ProjectSettings.get_setting("application/config/version", "") != "":
		say(ProjectSettings.get_setting("application/config/version"))   # which build this is, on a phone
		_said_t = 10.0
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--check" or a.begins_with("--check="):
			_auto = true
			_check.call_deferred(a.trim_prefix("--check").trim_prefix("="))
		if a.begins_with("--shot="):
			_auto = true
			_shots.call_deferred(a.trim_prefix("--shot="))


func _town() -> TownGround:
	return TownGround.read(MAP, joins, _corner(MAP))


## Where it lies on the one map, if it does.
func _corner(id: String) -> Vector2:
	return WildGround.corner(id) if not alone else Vector2.INF


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_energy = 0.62          # with the ambient this adds up to one: a sunlit wall shows its paint as painted
	sun.light_color = Color("fff0d2")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_normal_bias = 3.0              # less, and the flat ground shades itself in stripes
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("d9e2d6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f0ecf2")
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color("d9e2d6")
	env.fog_density = 0.0022
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## Plain colour, with faint lines every 2 m on anything flat: without them a bare square gives no sense of speed or size.
func _plain() -> ShaderMaterial:
	if _grey == null:
		_grey = ShaderMaterial.new()
		_grey.shader = Shader.new()
		_grey.shader.code = """shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 world;
varying float up;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL.y;
}
void fragment() {
	vec2 g = abs(fract(world.xz * 0.5) - 0.5);
	vec2 w = fwidth(world.xz * 0.5);
	vec2 l = smoothstep(0.5 - w * 1.2 - 0.008, vec2(0.5), g);
	float line = max(l.x, l.y) * clamp(1.0 - max(w.x, w.y) * 5.0, 0.0, 1.0) * step(0.8, abs(up));
	ALBEDO = min(pow(COLOR.rgb, vec3(2.2)) * 1.4, vec3(0.8)) * (1.0 - 0.18 * line);
	ROUGHNESS = 1.0;
}
"""
	return _grey


var _grey: ShaderMaterial


## The same for what floats: moved by the tide from its UVs (TownGround.floating_mesh). Kept apart, because a shader that moves
## corners makes everything wearing it cast both faces into the shadow map, and the streets came out striped.
func _floating() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = _plain().shader.code.replace("void vertex() {", "uniform vec2 tide = vec2(0.0);   // how much of the low and of the high tide\nvoid vertex() {\n\tVERTEX.y += dot(UV, tide);")
	return m


func _show_mesh(mesh: Mesh, at: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _plain()
	at.add_child(mi)
	return mi


## Gives a drawn mesh the same shape to walk on and bump into.
func _solid(mi: MeshInstance3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = _faces(mi.mesh)
	body.add_child(shape)
	mi.add_child(body)
	return body


## The same for a big one that never moves, in pieces, so that no frame has all of it to do.
func _solid_bit_by_bit(mi: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	mi.add_child(body)
	var all: PackedVector3Array = await _apart(mi.mesh.get_faces)
	const PIECE := 1200
	for i in range(0, all.size(), PIECE):
		await _breath()
		var shape := CollisionShape3D.new()
		shape.shape = ConcavePolygonShape3D.new()
		(shape.shape as ConcavePolygonShape3D).backface_collision = true
		(shape.shape as ConcavePolygonShape3D).set_faces(all.slice(i, i + PIECE))
		body.add_child(shape)


func _faces(mesh: Mesh) -> ConcavePolygonShape3D:
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(mesh.get_faces())
	return s


## Nobody walks off the map.
func _edges() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = TownWalker.EDGE
	add_child(body)
	_edge = body
	if not alone:
		return   # there is country out there (wilds.gd)
	for e: Array in [[Vector3.RIGHT, 0.0], [Vector3.LEFT, -ground.size.x], [Vector3.BACK, 0.0], [Vector3.FORWARD, -ground.size.y]]:
		var shape := CollisionShape3D.new()
		var plane := WorldBoundaryShape3D.new()
		plane.plane = Plane(e[0], e[1])
		shape.shape = plane
		body.add_child(shape)


## Murk packed into a road that leads nowhere yet, higher than he can see over.
func _build_stops() -> void:
	var murk := StandardMaterial3D.new()
	murk.albedo_color = Color(0.16, 0.11, 0.20)
	murk.roughness = 0.35
	var ball := SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 7
	ball.material = murk
	var rng := RandomNumberGenerator.new()
	rng.seed = 431
	for s in ground.stops:
		var a: Vector2 = s["a"]
		var b: Vector2 = s["b"]
		_wall((a + b) * 0.5, b - a, TownGround.STOP_DEEP * 2.0)
		var n := maxi(2, ceili(a.distance_to(b) / 1.3))
		for i in n + 1:
			var on := a.lerp(b, float(i) / n)
			var foot := minf(float(s["y"]), ground.height(on))   # down to the ground, where the road is up on a causeway
			var rows := 3 + ceili((float(s["y"]) - foot) / 1.0)
			for up in rows:
				var p := on + (b - a).normalized().orthogonal() * rng.randf_range(-0.5, 0.5)
				var lump := MeshInstance3D.new()
				lump.mesh = ball
				lump.scale = Vector3(rng.randf_range(2.0, 4.0), rng.randf_range(1.6, 3.0), rng.randf_range(2.2, 3.6))
				lump.rotation.z = rng.randf_range(-0.5, 0.5)
				lump.position = Vector3(p.x, foot + 0.3 + up * rng.randf_range(0.8, 1.3), p.y)
				add_child(lump)


func _wall(mid: Vector2, line: Vector2, thick: float) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(line.length(), 80.0, thick)
	shape.position = Vector3(mid.x, 20.0, mid.y)
	shape.rotation.y = -line.angle()
	_edge.add_child(shape)
	return shape


## What a town with a look of its own does to each piece once it is solid (tidesend_town.gd). Plain grey leaves them as they are.
func _dress_land(_mi: MeshInstance3D) -> void:
	pass


func _dress_space(_mi: MeshInstance3D, _s: Dictionary) -> void:
	pass


func _dress_way(_mi: MeshInstance3D, _w: Dictionary) -> void:
	pass


func _build() -> void:
	var land := _show_mesh(await _apart(_land_mesh))
	_dress_land(land)
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land = StaticBody3D.new()
	land.add_child(_land)
	for faces: PackedVector3Array in await _apart(ground.ground_faces):
		_late.append(_lay.bind(faces))
	if not gently:
		_lay_all()
	_houses = await _apart(_stand_houses)
	_housed()
	await _breath()
	add_child(_houses)
	await _breath()
	var boxes := _show_mesh(await _apart(ground.houses_mesh))   # plain boxes to bump into, the size of what now stands there
	boxes.visible = _plots_seen()
	await _breath()
	await _solid_bit_by_bit(boxes)
	_edges()
	await _breath()
	_build_stops()
	for rock in ground.rocks:
		await _breath()
		await _build_rock(rock)
	for s in ground.spaces:
		await _breath()
		var square := _show_mesh(ground.space_mesh(s, Color(0.69, 0.67, 0.62)))
		_solid(square)
		await _breath()
		await _dress_space(square, s)
	for w in ground.ways:
		await _breath()
		if w["kind"] == "ferry":
			_boat = AnimatableBody3D.new()
			_boat.sync_to_physics = false
			add_child(_boat)
			_boat.add_child(_houses.ferry())
			var hull := CollisionShape3D.new()
			hull.shape = BoxShape3D.new()
			(hull.shape as BoxShape3D).size = Vector3(5.0, 0.5, 3.2)
			_boat.add_child(hull)
			continue
		if w["kind"] == "planks":
			var faces := []
			var mi := _show_mesh(await _apart(ground.floating_mesh.bind(w, _way_colour(w), faces)))
			mi.material_override = _floating()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # its own shadow would stripe it
			mi.extra_cull_margin = 2.0
			_floats[w["id"]] = faces
			_way_nodes[w["id"]] = mi
		else:
			_way_nodes[w["id"]] = _show_mesh(await _apart(ground.way_mesh.bind(w, _way_colour(w))))
		_solid(_way_nodes[w["id"]])
		await _breath()
		await _dress_way(_way_nodes[w["id"]], w)
	_sheet = await _apart(_water_sheet)
	_build_water()
	await _breath()
	_build_gate()
	await _breath()
	_build_tower()
	_build_signs()
	_after_tide()
	await _breath()


## A cliff: its face, its turf and its cave are solid, and a fence only he feels keeps him on top of it.
func _build_rock(rock: TownRock) -> void:
	var made: Dictionary = await _apart(rock.meshes)
	for part: String in ["face", "turf", "cave", "brook", "fall"]:
		if made[part] == null:
			continue
		await _breath()
		var mi := _show_mesh(made[part])
		if part in ["face", "turf", "cave"]:
			_solid(mi)
		_dress_rock(mi, part, rock)
	await _breath()
	var fence := StaticBody3D.new()
	fence.collision_layer = TownWalker.EDGE
	var shape := CollisionShape3D.new()
	shape.shape = _faces(made["wall"])
	fence.add_child(shape)
	add_child(fence)


func _dress_rock(_mi: MeshInstance3D, _part: String, _rock: TownRock) -> void:
	pass


func _land_mesh() -> ArrayMesh:
	return ground.ground_mesh()


## In plain grey the plots' boxes are all there is to see.
func _plots_seen() -> bool:
	return _houses.placed.is_empty()


## The houses are made, and aren't in the scene yet.
func _housed() -> void:
	pass


func _lay(faces: PackedVector3Array) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	(shape.shape as ConcavePolygonShape3D).set_faces(faces)
	_land.add_child(shape)


func _lay_all() -> void:
	for piece in _late:
		piece.call()
	_late.clear()


## The water's own mesh, where it has one.
func _water_sheet() -> Mesh:
	return null


func _build_water() -> void:
	_water = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	_water.mesh = plane
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.46, 0.62, 0.60, 0.88)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.25
	_water.material_override = wet
	_water.position = Vector3(ground.size.x * 0.5, ground.level, ground.size.y * 0.5)
	add_child(_water)
	if not ground.ponds.is_empty():
		_show_mesh(ground.still_mesh()).material_override = wet


## The tide bell stands past the Bell Quay road: something tall to steer by from the first step.
func _build_tower() -> void:
	var quay := ground.pin("xQuay")
	var foot := ground.height(quay + Vector2(26, -6))
	var tower := _box(Vector3(8, 46, 8), Color(0.58, 0.40, 0.35), self)
	tower.position = Vector3(quay.x + 26, foot + 21, quay.y - 6)
	var cap := _box(Vector3(11, 5, 11), Color(0.5, 0.28, 0.22), self)
	cap.position = tower.position + Vector3(0, 25, 0)


func _build_signs() -> void:
	for p in ground.pins:
		if p["kind"] == "exit" and p["id"] != ground.data["start"]:   # the way in would hang in front of his first view
			_sign("To " + String(p["name"]), Vector2(p["x"], p["y"]), 4.6)
		elif p["kind"] == "building" and String(p["name"]) != "":
			_sign(String(p["name"]), Vector2(p["x"], p["y"]), 9.5)
	for s in ground.spaces:
		var mid := Vector2.ZERO
		for q: Vector2 in s["line"]:
			mid += q
		_sign(String(s["name"]), mid / (s["line"] as PackedVector2Array).size(), 6.0)


func _stand_houses() -> PlankHouses:
	return PlankHouses.new(ground)


func _way_colour(w: Dictionary) -> Color:
	match String(w["kind"]):
		"mud path": return Color(0.50, 0.44, 0.37)
		"planks", "bridge": return Color(0.62, 0.56, 0.48)
	return Color(0.68, 0.66, 0.61)


func _box(dims: Vector3, colour: Color, at: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dims
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	mi.material_override = m
	at.add_child(mi)
	return mi


func _sign(text: String, at: Vector2, up: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.outline_size = 18
	l.pixel_size = 0.014
	l.modulate = Color(0.16, 0.12, 0.08)
	l.outline_modulate = Color(1.0, 0.97, 0.88)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(at.x, maxf(ground.height(at), TownGround.LAND) + up, at.y)
	UIStyle.paint_sign(l, "place")
	add_child(l)


## Two great leaves across the harbour mouth. Jammed, they stand half shut and bar the way; freed, they lie down into a bridge.
func _build_gate() -> void:
	_gate = Node3D.new()
	add_child(_gate)
	var w := _freed_way()
	if w.is_empty():
		return
	var line: PackedVector2Array = w["line"]
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var mid := (a + b) * 0.5
		if ground.water_at(mid) < 0.0 or ground.space_at(mid) >= 0:
			continue
		var leaf := _box(Vector3(a.distance_to(b) - 0.25, 6.0 + sin(float(i) * 2.1) * 0.7, 0.8), Color(0.52, 0.34, 0.29), _gate)
		leaf.position = Vector3(mid.x, 0.4, mid.y)
		leaf.rotation = Vector3(sin(float(i) * 1.7) * 0.09, -(b - a).angle(), sin(float(i) * 2.9) * 0.05)


func _freed_way() -> Dictionary:
	for w in ground.ways:
		if w["open"] == "freed":
			return w
	return {}


func _build_pip() -> void:
	pip = TownWalker.new()
	pip.may_stand = func(spot: Vector3, on: CollisionObject3D) -> bool:
		if on != _land:
			return true
		var at := Vector2(spot.x, spot.z)
		# never off a quay into the mud: it would be a drop he couldn't climb back up
		return ground.firm(at) and not (ground.soft(at) and pip.position.y - spot.y > TownWalker.STEP + 0.15)
	add_child(pip)
	pip.look.scale = Vector3.ONE * KartPip.SIZE
	_eye.shape = SphereShape3D.new()
	(_eye.shape as SphereShape3D).radius = 0.25
	_eye.collision_mask = 1   # it may look in from past the map's edge
	var model := PipLive3D.MODEL.instantiate() as Node3D
	pip.look.add_child(model)
	model.position.y = -0.12   # his soles are that far over his model's own floor
	var dresser := PipLive3D.new()
	dresser._dress(model)
	dresser.free()
	PipHat.dress(model)   # his hat and anything he has bought, in every district
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(_anim)
	_anim.play("pip_idle")
	_start_pip()
	PipXray.on(model)
	sprint = Sprint.add(self)
	cam = Camera3D.new()
	cam.fov = 46.0
	cam.far = 900.0
	add_child(cam)
	if not gently:
		cam.make_current()
	_blur = TiltShift3D.attach(self, cam)
	_blur.whom = pip
	if not gently:
		_fit()
	_dist = ViewPrefs.camera_distance()
	_follow(1.0, true)


## Options' Picture quality counts here.
func _fit() -> void:
	Quality.fit(get_viewport(), (get_child(1) as WorldEnvironment).environment, get_child(0) as DirectionalLight3D)


func _exit_tree() -> void:
	if get_child_count() > 0 and get_child(0) is DirectionalLight3D:
		Quality.unfit(get_child(0) as DirectionalLight3D)
	_finish_apart()


## The game is closing, or he is off somewhere else, with a piece still being made on another thread. That thread can be waiting for
## the drawing to take a mesh from it, which only happens here, so closing the game then hung for good (1 Jan 2027).
func _finish_apart() -> void:
	while not let_go and _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		RenderingServer.force_sync()
		OS.delay_msec(1)


## There is no saving in a town opened by itself (a test), but the menu and its options are there (GameMenu).
func opens_menu() -> bool:
	return built and not held and not _auto


## A few steps in from the overworld. It only says where: The Divide asks every frame, so it must never turn him or the camera.
func _first_step() -> Vector2:
	var line := _way_in()
	return line[2] if not line.is_empty() else _start() + (ground.size * 0.5 - _start()).normalized() * 4.0


## Stands him there, facing the town.
func _start_pip() -> void:
	var line := _way_in()
	if not line.is_empty():
		var dir := line[4] - line[2]
		pip.look.rotation.y = atan2(dir.x, dir.y)
		_yaw = pip.look.rotation.y + PI
	put_pip(_first_step())


func _start() -> Vector2:
	return ground.pin(ground.data["start"])


## The line of the way he comes in by, or none.
func _way_in() -> PackedVector2Array:
	for w in ground.ways:
		var line: PackedVector2Array = w["line"]
		if line.size() > 4 and line[1].distance_to(_start()) < 4.0:   # line[0] is past the map's edge
			return line
	return PackedVector2Array()


## `from`: how high he was, for a spot with one path over another. The top one, if left out.
func put_pip(at: Vector2, from := INF) -> void:
	pip.put(Vector3(at.x, ground.stand(at, from), at.y))
	_focus = Vector3.INF


func _build_words() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_to_group(ShopView.TOWN_WORDS)
	add_child(layer)
	_hint = _words(layer, 34, Rect2(40, 990, 1840, 60))
	_said = _words(layer, 44, Rect2(260, 60, 1400, 120))


func _words(at: Node, font_size: int, rect: Rect2) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.10, 0.08))
	l.add_theme_constant_override("outline_size", 12)
	at.add_child(l)
	return l


func say(text: String) -> void:
	_said.text = text
	_said_t = 4.0


# --- Playing it --------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if held:
		return
	_tide_tick(delta)
	_wade(delta)
	if _auto or _riding:
		return
	if still_for > 0.0:
		still_for -= delta
		return
	if Input.is_action_just_pressed("run_toggle"):
		_run = not _run
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	step(stick.rotated(-_yaw), delta)
	if Input.is_action_just_pressed("talk"):
		_use()


func _process(delta: float) -> void:
	_blur.ease_to(cam.current and _blurred(), delta)
	if held:
		_hint.text = ""
		_said.text = ""
		return
	_said_t -= delta
	if _said_t <= 0.0:
		_said.text = ""
	_hint.text = _hint_words()
	if not _auto:
		_follow(delta)


## Is the camera on Pip, so that the tilt-shift blur can keep him sharp? Not in a race or a game, where he has to see what is coming.
func _blurred() -> bool:
	return not held


func _hint_words() -> String:
	return "%s    ·    Talk: %s" % [TIDE_WORDS[ground.tide], _offer(_near())]


## One step the way `dir` points (x, z), sliding along whatever is in the way.
func step(dir: Vector2, delta: float) -> void:
	var moving := dir.length() > 0.15
	var speed := (RUN if _run else WALK) if moving else 0.0
	var boost := sprint.step(moving, delta)
	if boost > 1.0:
		speed = RUN * boost
	speed = _in_the_mud(speed * _footing(dir if moving else Vector2.ZERO, delta), delta)
	pip.walk(dir, speed, delta)
	var at := Vector2(pip.position.x, pip.position.z)
	if moving:
		pip.look.rotation.y = lerp_angle(pip.look.rotation.y, atan2(dir.x, dir.y), minf(1.0, delta * 12.0))
	var gait: Array = PipLoops.gait(speed / KartPip.SIZE, (_run or sprint.on) and _mired <= 0.0, sprint.on and _mired <= 0.0, _hill) if moving and speed > 0.0 else ["pip_idle", 1.0]
	if gait[0] != _gait:
		_gait = gait[0]
		PipLoops.play(_anim, _gait)
	_anim.speed_scale = gait[1]
	for p in ground.pins:
		if p["kind"] == "exit" and moving and p["id"] == ground.data["start"] and ground.join(p["id"]).is_empty() and at.distance_to(Vector2(p["x"], p["y"])) < 2.5:
			say("The way out.")
	for s in ground.stops:
		if moving and absf(pip.position.y - float(s["y"])) < 3.0 and at.distance_to(Geometry2D.get_closest_point_to_segment(at, s["a"], s["b"])) < TownGround.STOP_DEEP + 1.2:
			say(s["says"])


const ROAD_PACE := 1.07      ## on a road, a square or boards: a little quicker,
const ROUGH_PACE := 0.93     ## and a little slower off them
const CLIMB := Vector2(0.14, 1.05)   ## metres up for each metre along: from here a climb slows him, and here it does so
const CLIMB_PACE := 0.4      ## the most
var _foot := 1.0
var _grade := 0.0            ## how steep his way is, eased: metres up for each metre along
var _hill := 0               ## what that is to his legs (PipLoops.HILLS)


## How much of his pace the ground leaves him (the user, 1 Jan 2027). Eased, so that no one stone can trip him up.
func _footing(dir: Vector2, delta: float) -> float:
	if dir == Vector2.ZERO or pip.under == null:
		_grade = move_toward(_grade, 0.0, delta * 3.0)
		_hill = PipLoops.hill(_grade, _hill)
		return _foot
	var to := dir.normalized()
	var lie := pip.lie if pip.lie.y > 0.0 else -pip.lie   # some floors are felt from behind
	var rise := -(lie.x * to.x + lie.z * to.y) / maxf(lie.y, 0.2)
	var up := maxf(0.0, rise)
	_grade = lerpf(_grade, rise, 1.0 - exp(-7.0 * delta))
	_hill = PipLoops.hill(_grade, _hill) if _mired <= 0.0 else 0
	var want := (ROUGH_PACE if pip.under == _land else ROAD_PACE) * lerpf(1.0, CLIMB_PACE, smoothstep(CLIMB.x, CLIMB.y, up))
	_foot = move_toward(_foot, want, delta * 2.5)
	return _foot


const MUD_PACE := 0.6        ## metres a second: so slow it is almost dull
const SUNK := 0.3            ## metres of him the mud has
var _mired := 0.0            ## 0 on firm ground, 1 sunk in
var _stuck_t := 0.0          ## seconds of the first floundering still to go


## Stepping into bare mud he pitches forward, sinks to the knees and wades. Returns the pace it leaves him.
func _in_the_mud(speed: float, delta: float) -> float:
	var at := Vector2(pip.position.x, pip.position.z)
	var in_it: bool = pip.under == _land and ground.soft(at)
	if in_it and _mired <= 0.0:
		_stuck_t = MUD_FALL
		say("Splotch. Pip is in the mud.")
	_stuck_t = maxf(0.0, _stuck_t - delta) if in_it else 0.0
	_mired = move_toward(_mired, 1.0 if in_it else 0.0, delta * 2.5)
	if pip.look.get_child_count() > 0:
		var body := pip.look.get_child(0) as Node3D
		var fall := sin(PI * (1.0 - _stuck_t / MUD_FALL)) if _stuck_t > 0.0 else 0.0
		body.position.y = -(SUNK * _mired + 0.18 * fall)
		body.rotation.x = 0.95 * fall
		body.rotation.z = 0.11 * _mired * sin(Time.get_ticks_msec() / 260.0) if speed > 0.0 else 0.0
	if _stuck_t > 0.0:
		return 0.0
	return minf(speed, MUD_PACE) if in_it else speed


const MUD_FALL := 1.1        ## seconds flat on his face on the way in


func _offer(near: String) -> String:
	return {"gate": "jam the gate" if ground.freed else "free the gate", "ferry": "ride the ferry", "tide": "turn the tide"}[near]


func _near() -> String:
	var at := Vector2(pip.position.x, pip.position.z)
	var gate := _freed_way()
	if not gate.is_empty():
		var line: PackedVector2Array = gate["line"]
		if at.distance_to(line[0]) < REACH or at.distance_to(line[-1]) < REACH:
			return "gate"
	var ferry := ground.way("ferry")
	if not ferry.is_empty() and (at.distance_to(ferry["line"][0]) < REACH or at.distance_to(ferry["line"][-1]) < REACH):
		return "ferry"
	return "tide"


func _use() -> void:
	match _near():
		"gate": free_gate(not ground.freed)
		"ferry": _ride()
		_: turn_tide()


func turn_tide() -> void:
	var i := TIDES.find(ground.tide)
	if i + _going < 0 or i + _going >= TIDES.size():
		_going = -_going
	set_tide(TIDES[i + _going])


func set_tide(to: String, at_once := false) -> void:
	ground.tide = to
	say({"low": "The tide goes out. The Mud Cut is firm enough to walk.", "mid": "Middle tide. The Halfway Path floats level.", "high": "The tide comes in."}[to])
	if at_once:
		ground.level = _tide_level()
		_after_tide()


## Where the water goes at this tide: where it rests next door, if he has walked in from a place with its own idea of it.
func _tide_level() -> float:
	return _rest[1] if _rest[0] == ground.tide else float(TownGround.LEVELS[ground.tide])


func _tide_tick(delta: float) -> void:
	var want := _tide_level()
	if is_equal_approx(ground.level, want):
		return
	ground.level = move_toward(ground.level, want, 0.9 / tide_time * delta)
	_after_tide()


## The water has moved: so have the floating paths, and anyone left standing on one that has shut.
func _after_tide() -> void:
	_water.position.y = ground.level
	ground.refit()
	var still := is_equal_approx(ground.level, _tide_level())
	var at := Vector2(pip.position.x, pip.position.z) if pip != null else Vector2.INF
	_refloat += 1
	for w in ground.ways:
		var node: MeshInstance3D = _way_nodes.get(w["id"])
		if node == null:
			continue
		if w["kind"] == "planks":
			(node.material_override as ShaderMaterial).set_shader_parameter("tide", _tides())
			# what he stands on follows in small steps he can't see, and only under him: the rest waits for the water to stop
			if still or (_refloat % 6 == 0 and (w["box"] as Rect2).grow(2.0).has_point(at)):
				(_shape_of(node).shape as ConcavePolygonShape3D).set_faces(ground.floating_faces(_floats[w["id"]]))
		node.visible = ground.is_open(w) or w["kind"] == "planks"
		_shape_of(node).disabled = not ground.is_open(w)
	_show_gate()
	_houses.tide_moved()
	if _boat != null and not _riding:
		_moor(_berth)
	_ashore()


## How much of the low and of the high tide there is now, as a floating path's material wants it.
func _tides() -> Vector2:
	return Vector2(clampf(ground.level / TownGround.LEVELS["low"], 0.0, 1.0), clampf(ground.level / TownGround.LEVELS["high"], 0.0, 1.0))


func _show_gate() -> void:
	if _gate != null:
		_gate.visible = not ground.freed


func _shape_of(node: MeshInstance3D) -> CollisionShape3D:
	return node.get_child(0).get_child(0) as CollisionShape3D


func _ashore() -> void:
	if pip == null or asleep or held or _riding or (pip.under != null and pip.under.is_in_group("climb")):
		return
	var at := Vector2(pip.position.x, pip.position.z)
	if ground.can_walk(at) if pip.under != _land else ground.firm(at):
		return
	# leaning on the murk is not being lost: hopping him "ashore" from there put him down beyond it
	if pip.under != null and ground.off_stop(at) < TownGround.STOP_DEEP + 0.6 and ground.water_at(at) < 0.0:
		return
	if (pip.under == _land or pip.under == null) and ground.sandy(at):
		if _up_beach == Vector2.INF or not _dry_sand(_up_beach):
			_up_beach = _sand_above(at)
		if _up_beach != Vector2.INF:
			return   # _wade takes him there
	for r in range(1, 160):   # the nearest firm spot
		for k in 24:
			var p := at + Vector2.from_angle(TAU * k / 24.0) * r * 0.5
			if ground.can_walk(p) and ground.water_at(p) < 0.0 and not ground.past_stop(at, p):
				put_pip(p)
				say("Pip hops ashore.")
				return


## Sand the sea is not too deep over, with a little to spare.
func _dry_sand(p: Vector2) -> bool:
	return ground.can_walk(p) and ground.height(p) > ground.level - TownGround.PADDLE + 0.04


## The nearest sand still dry that he can be walked to in a straight line, with no rock or house in between; INF if there is none.
func _sand_above(at: Vector2) -> Vector2:
	for r in range(1, 90):
		for k in 32:
			var p := at + Vector2.from_angle(TAU * k / 32.0) * r * 1.5
			if not _dry_sand(p):
				continue
			var clear := true
			for i in range(1, r + 1):
				var q := at.lerp(p, float(i) / r)
				if ground.house_at(q, 0.8) >= 0 or ground.rocks.any(func(rock: TownRock) -> bool: return rock.inside(q) > -TownRock.OUT):
					clear = false
					break
			if clear:
				return p
	return Vector2.INF


## The tide coming up a beach walks him back ahead of it, a little at a time, so that he is never lifted from one place to another.
func _wade(delta: float) -> void:
	if _up_beach == Vector2.INF or pip == null:
		return
	var at := Vector2(pip.position.x, pip.position.z)
	if asleep or held or (pip.under != null and pip.under != _land) or _dry_sand(at):
		_up_beach = Vector2.INF
		return
	at = at.move_toward(_up_beach, WADE * delta)
	var look_y := pip.look.position.y
	pip.put(Vector3(at.x, ground.stand(at, pip.position.y), at.y))
	pip.look.position.y = look_y
	say("The tide is coming in. It walks Pip back up the beach.")


func free_gate(on: bool) -> void:
	ground.freed = on
	say("The gate groans down flat. That's the short way round." if on else "The gate jams itself half shut again.")
	_after_tide()


func _moor(t: float) -> void:
	var w := ground.way("ferry")
	var a: Vector2 = w["line"][0]
	var b: Vector2 = w["line"][-1]
	var near := 0.0   # it stops where its own length still floats
	while near < 0.45 and ground.water_at(a.lerp(b, near)) < 4.0:
		near += 0.01
	var far := 1.0
	while far > 0.55 and ground.water_at(a.lerp(b, far)) < 4.0:
		far -= 0.01
	var p := a.lerp(b, lerpf(near, far, t))
	var bed := ground.height(p)
	var scrapes := smoothstep(0.75, 0.15, ground.level - bed)   # too little water under her: she bumps along the mud (the user, 2026-12-31)
	var along := lerpf(near, far, t) * a.distance_to(b)
	_boat.position = Vector3(p.x, maxf(ground.level + 0.15, bed + 0.12) + 0.13 * absf(sin(along * 1.9)) * scrapes, p.y)
	_boat.rotation = Vector3(0.035 * sin(along * 1.3) * scrapes, -(b - a).angle(), 0.05 * sin(along * 1.9) * scrapes)


## The ferry sets off with him aboard, or has arrived.
func _ferry_moves(_off: bool) -> void:
	pass


## They have just left the bank.
func _under_way() -> void:
	pass


## How fast she goes just now, against her usual.
func _ride_pace(_t: float) -> float:
	return 1.0


func _ride() -> void:
	var w := ground.way("ferry")
	var a: Vector2 = w["line"][0]
	var b: Vector2 = w["line"][-1]
	var at := Vector2(pip.position.x, pip.position.z)
	var back := at.distance_to(b) < at.distance_to(a)
	await _board_ferry(back)
	if not is_inside_tree():
		return
	_under_way()
	var t := 0.0
	while t < 1.0:   # he only stands there: the boat carries him
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		t = minf(1.0, t + get_physics_process_delta_time() * 7.0 * _ride_pace(t) / a.distance_to(b))
		_moor(1.0 - t if back else t)
		pip.walk(Vector2.ZERO, 0.0, get_physics_process_delta_time())
	_berth = 0.0 if back else 1.0
	_ferry_moves(false)
	_carried = Vector2(pip.position.x, pip.position.z).distance_to(Vector2(_boat.position.x, _boat.position.z)) < 1.0
	_riding = false
	var end := a if back else b
	for r in range(0, 30):   # step off onto the nearest firm spot
		for k in 16:
			var p := end + Vector2.from_angle(TAU * k / 16.0) * r * 0.5
			if ground.can_walk(p):
				put_pip(p)
				return


## The ferry comes to his end if it was left on the other, and he gets on. `back`: from the far end.
func _board_ferry(back: bool) -> void:
	var w := ground.way("ferry")
	var a: Vector2 = w["line"][0]
	var b: Vector2 = w["line"][-1]
	_riding = true
	_anim.play("pip_idle")
	_gait = "pip_idle"
	var here := 1.0 if back else 0.0
	if _berth != here and not _auto:
		say("The ferry comes over to fetch him.")
	while _berth != here:   # it was left on the other side
		_berth = here if _auto else move_toward(_berth, here, get_physics_process_delta_time() * 12.0 / a.distance_to(b))
		_moor(_berth)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	_ferry_moves(true)
	_moor(here)
	await get_tree().physics_frame
	pip.put(_boat.position + Vector3(0, 0.3, 0))
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)


func _behind(yaw: float) -> Vector3:
	var tip := maxf(_pitch, FLAT)
	return Vector3(sin(yaw) * cos(tip), sin(tip), cos(yaw) * cos(tip))


## The least `_pitch` may be. Under FLAT the camera stays where it is behind him and only tilts up.
func _lowest() -> float:
	return FLAT - deg_to_rad(SKY_TILT) * sky_up


## How far back the camera can go that way before the first solid thing: a house, a bank, a bridge.
func _clear(yaw: float) -> float:
	var far := ViewPrefs.camera_distance()
	_eye.motion = _behind(yaw) * far
	return far * get_world_3d().direct_space_state.cast_motion(_eye)[0]


## The cave Pip is in, or null.
func _cave_round() -> TownRock:
	var p := Vector2(pip.position.x, pip.position.z)
	for rock in ground.rocks:
		if not rock.cave.is_empty() and rock.inside(p) > -6.0:   # and just outside a mouth, where the camera is still in it
			var h := rock.hollow(p)
			if h.x > -0.3 and pip.position.y < h.y + float(rock.cave["tall"]):
				return rock
	return null


## `at`, moved in from the cave's walls if it is nearer than `by`. The camera's cast ignores a wall it starts against.
func _off_the_walls(rock: TownRock, at: Vector3, by: float) -> Vector3:
	var p := Vector2(at.x, at.z)
	var line: PackedVector2Array = rock.cave["line"]
	var mid := line[0]
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
		if p.distance_squared_to(q) < p.distance_squared_to(mid):
			mid = q
	var most := maxf(0.0, float(rock.cave["w"]) * 0.5 - by)
	p = mid + (p - mid).limit_length(most)
	return Vector3(p.x, at.y, p.y)


## Is `at` in the rock round the cave, or over its roof?
func _in_rock(rock: TownRock, at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	if rock.inside(p) <= 0.0:
		return false   # outside the cliff altogether, looking in at a mouth
	var h := rock.hollow(p)
	return h.x < 0.25 or at.y > h.y + float(rock.cave["tall"]) - 0.35


func _follow(delta: float, now := false) -> void:
	if not is_inside_tree():   # taken down while it was still being built
		return
	var stick := Vector2.ZERO if _auto else Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	_yaw = wrapf(_yaw - stick.x * 2.2 * delta, -PI, PI)
	_pitch = clampf(_pitch + stick.y * 0.9 * delta, _lowest(), deg_to_rad(65.0))
	if _pitch < deg_to_rad(NIGHT_PITCH) and stick.y == 0.0 and _gait != "" and _gait != "pip_idle":
		_pitch = move_toward(_pitch, deg_to_rad(NIGHT_PITCH), 0.7 * delta)
	var want := pip.position + Vector3(0, 1.0, 0)
	_focus = want if _focus == Vector3.INF or now else _focus.lerp(want, minf(1.0, delta * 7.0))
	var cave := _cave_round()
	var from := _focus if cave == null else _off_the_walls(cave, _focus, 0.6)
	_eye.transform = Transform3D(Basis.IDENTITY, from)
	if stick != Vector2.ZERO:
		_cam_help.looked()
	var helped := _cam_help.turn(_yaw, pip.position, delta)
	if helped != _yaw and _clear(helped) >= minf(ROOM, _clear(_yaw)):   # never round into a wall
		_yaw = helped
	var far := _clear(_yaw)
	if far < ROOM and stick == Vector2.ZERO:   # his back is to a wall: swing round to the nearest side with room, not into it
		for turn: float in [0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4, 1.9, -1.9]:
			if _clear(_yaw + turn) >= ROOM:
				_yaw = wrapf(_yaw + (turn if now else signf(turn) * minf(absf(turn), 2.4 * delta)), -PI, PI)
				far = _clear(_yaw)
				break
	far = maxf(1.6 if cave == null else 0.9, far)
	var unit := _behind(_yaw)
	# out in the open it eases; in a cave it comes in at once, or it is through the wall while it gets there
	_dist = far if now or (cave != null and far < _dist) else lerpf(_dist, far, minf(1.0, delta * 8.0))
	var at := from + unit * _dist
	at.y = maxf(at.y, maxf(ground.height(Vector2(at.x, at.z)), ground.level) + 0.6)
	if cave != null:
		var near := _dist
		while near > 0.9 and _in_rock(cave, at):
			near -= 0.25
			at = from + unit * near
		if _in_rock(cave, at):
			at = _off_the_walls(cave, at, 0.4)
	cam.position = at
	cam.look_at(to_global(_focus), Vector3.UP)
	if _pitch < FLAT:
		cam.rotate_object_local(Vector3.RIGHT, FLAT - _pitch)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:   # on a phone, a finger anywhere but the stick looks round
		var drag := event as InputEventScreenDrag
		_cam_help.looked()
		_yaw = wrapf(_yaw - drag.relative.x * 0.005, -PI, PI)
		_pitch = clampf(_pitch + drag.relative.y * 0.003, _lowest(), deg_to_rad(65.0))
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT:
		var mm := event as InputEventMouseMotion
		_cam_help.looked()
		_yaw = wrapf(_yaw - mm.relative.x * 0.006, -PI, PI)
		_pitch = clampf(_pitch + mm.relative.y * 0.004, _lowest(), deg_to_rad(65.0))


# --- One district of several (tidesend.gd) --------------------------------------------------------------------------------------

## Lets the game have a frame, if this one has gone on long enough. Built all at once, it does nothing.
func _breath() -> void:
	_piece_done()
	if not gently or Time.get_ticks_msec() - _slice_from < slice:
		return
	_tuck()
	await Engine.get_main_loop().process_frame   # not get_tree(): it may be taken out of the scene meanwhile, and is then freed
	while Combat.on_top or waits:   # nothing goes up next door in the middle of a fight
		await Engine.get_main_loop().process_frame
	_slice_from = Time.get_ticks_msec()
	_piece_from = Time.get_ticks_usec()


## For scratch/district_loading: how long each piece of the building holds the game up, by the line that asked for a breath after it.
static var pieces: Dictionary = {}     ## line -> [longest, all of them, how many], in milliseconds
static var time_pieces := false
var _piece_from := 0


func _piece_done() -> void:
	if not time_pieces:
		return
	var took := (Time.get_ticks_usec() - _piece_from) / 1000.0
	_piece_from = Time.get_ticks_usec()
	var at := ""
	for f: Dictionary in get_stack().slice(2, 5):
		at += "%s:%d < " % [String(f["source"]).get_file(), f["line"]]
	var row: Array = pieces.get_or_add(at, [0.0, 0.0, 0])
	pieces[at] = [maxf(row[0], took), float(row[1]) + took, int(row[2]) + 1]


## Answers what the other thread asks of the drawing (a mesh, its size) for this frame's share. Left to the engine it is answered once a
## frame, one question at a time, and The Divide's houses took 18 seconds to stand for want of 1,100 answers (1 Jan 2027).
func _serve(task: int) -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < slice and not WorkerThreadPool.is_task_completed(task):
		RenderingServer.force_sync()
		OS.delay_usec(50)


## Work that touches nothing in the scene, on another thread while it is being built gently.
func _apart(work: Callable) -> Variant:
	if not gently:
		return work.call()
	_piece_done()
	_tuck()
	var got := []
	_task = WorkerThreadPool.add_task(func() -> void: got.append(work.call()))
	while not WorkerThreadPool.is_task_completed(_task):
		if not Combat.on_top and not waits:
			_serve(_task)
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_slice_from = Time.get_ticks_msec()
	_piece_from = Time.get_ticks_usec()
	return got[0]


var let_go := false   ## taken down by something that waits until it isn't `busy_apart`


## Something of it is still being made on another thread, so it can't be freed yet.
func busy_apart() -> bool:
	return _task >= 0


## Puts out of sight what shows wherever it stands: words, light and sky.
func _tuck() -> void:
	var layers: Array = _layers if gently and not asleep else find_children("*", "CanvasLayer", true, false)   # looking for them each frame took longer than the building
	for l: CanvasLayer in layers:
		if is_instance_valid(l) and l.visible:
			l.visible = false
			_tucked.append(l)
	for c in get_children():
		if c is DirectionalLight3D:
			(c as DirectionalLight3D).visible = false
		elif c is WorldEnvironment and (c as WorldEnvironment).environment != null:
			c.set_meta("kept", (c as WorldEnvironment).environment)
			(c as WorldEnvironment).environment = null
	if pip != null:
		pip.visible = false


func _came(n: Node) -> void:
	if n is CanvasLayer and is_ancestor_of(n):
		_layers.append(n)


func _untuck() -> void:
	for l in _tucked:
		if is_instance_valid(l):
			l.visible = true
	_tucked.clear()
	for c in get_children():
		if c is DirectionalLight3D:
			(c as DirectionalLight3D).visible = true
		elif c is WorldEnvironment and c.has_meta("kept"):
			(c as WorldEnvironment).environment = c.get_meta("kept")
			c.remove_meta("kept")
	pip.visible = true


## Built, and now stood next door with its corner at `at`: there to be seen and walked on, a little a frame.
func stand_next_door(at: Vector2) -> void:
	asleep = true
	if get_tree().node_added.is_connected(_came):
		get_tree().node_added.disconnect(_came)
	await _find_paints(gently)
	move_to(at)
	await _breath()
	_tuck()
	for body in _bodies():
		await _breath()
		body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	while not _late.is_empty():
		await _breath()
		(_late.pop_front() as Callable).call()
	visible = true


## Everything solid but its edges, which only hold while Pip is in it.
func _bodies() -> Array[StaticBody3D]:
	var out: Array[StaticBody3D] = []
	for b: StaticBody3D in find_children("*", "StaticBody3D", true, false):
		if b != _edge:
			out.append(b)
	return out


## Pip has gone next door.
func fall_asleep() -> void:
	asleep = true
	for body in _bodies():
		body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	process_mode = PROCESS_MODE_DISABLED
	_tuck()


func move_to(at: Vector2) -> void:
	home = at
	position = Vector3(at.x, 0, at.y)
	for m in _paints():
		m.set_shader_parameter("home", at)


## Materials whose pattern lies in the world, so that it goes with the town when the town is moved.
func _paints() -> Array[ShaderMaterial]:
	if _painted.is_empty():
		_find_paints()   # at once, if it was not stood next door
	return _painted


static var _has_home := {}   ## shader -> whether its pattern lies in the world: asking costs a stop for the drawing


func _find_paints(bit_by_bit := false) -> void:
	if _painted.is_empty():
		var found: Array[ShaderMaterial] = []
		var seen := {}
		for n: Variant in find_children("*", "GeometryInstance3D", true, false):
			if not is_instance_valid(n):   # gone since, while he had a frame
				continue
			var g := n as GeometryInstance3D
			var mats: Array[Material] = [g.material_override]
			var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null else null
			if mesh != null and g.material_override == null:
				for i in mesh.get_surface_count():
					mats.append(mesh.surface_get_material(i))
			for m in mats:
				if m is ShaderMaterial and not seen.has(m) and (m as ShaderMaterial).shader != null:
					seen[m] = true
					var by := (m as ShaderMaterial).shader
					if not _has_home.has(by):
						_has_home[by] = by.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u["name"] == "home")
					if _has_home[by]:
						found.append(m)
			if bit_by_bit:
				await _breath()
		_painted = found


## How Pip, the camera and the water stand, for the district he is walking into.
func hand_over() -> Dictionary:
	return {"at": pip.position, "turn": pip.look.rotation.y, "ease": pip.look.position.y, "yaw": _yaw, "pitch": _pitch, "dist": _dist, "focus": _focus, "run": _run, "gait": _gait, "grade": _grade, "hill": _hill,
			"clip": _anim.current_animation, "clip_at": _anim.current_animation_position if _anim.current_animation != "" else 0.0,
			"pace": _anim.speed_scale, "tide": ground.tide, "level": ground.level, "going": _going, "rest": _tide_level()}


## Pip has come in from next door, `from` as hand_over gives it, with its places already in this map's own metres.
func wake(from: Dictionary) -> void:
	asleep = false
	process_mode = PROCESS_MODE_INHERIT
	_untuck()
	_run = from["run"]
	pip.put(from["at"])
	pip.look.rotation.y = from["turn"]
	pip.look.position.y = from["ease"]
	_gait = from["gait"]
	_grade = from.get("grade", 0.0)
	_hill = from.get("hill", 0)
	if String(from["clip"]) != "":
		_anim.play(from["clip"])
		_anim.seek(from["clip_at"], true)
	_anim.speed_scale = from["pace"]
	_yaw = from["yaw"]
	_pitch = from["pitch"]
	_dist = from["dist"]
	_focus = from["focus"]
	_going = from["going"]
	ground.level = from["level"]
	ground.tide = from["tide"]
	_rest = [from["tide"], from["rest"]]
	if tide_wanted(ground.tide) != ground.tide:
		set_tide(tide_wanted(ground.tide))
	_said.text = ""
	_after_tide()
	cam.make_current()
	_fit()
	_follow(0.0)
	ScreenMusic.apply(self)


## What the water has to do here, when it stands at `now`.
func tide_wanted(now: String) -> String:
	return now


## Whether he may cross into the next district now, and what is said if he can't.
func kept_in() -> String:
	return ""


## The water next door is where it is here.
func water_is(tide: String, level: float) -> void:
	ground.tide = tide
	ground.level = level
	_after_tide()


## Free to walk about: he may cross into the next district, and be saved where he stands.
func at_ease() -> bool:
	return built and not asleep and not held and not _riding and not _auto


## For SaveGame, through tidesend.gd: the place is in this district's own metres.
func save_spot() -> Dictionary:
	return {"position": pip.position, "heading": pip.look.rotation.y} if at_ease() else {}


## Up on a tenement's stairs or walkways, which the plan of the ground knows nothing about?
func _on_a_climb(at: Vector3) -> bool:
	if _houses == null or at.y < ground.stand(Vector2(at.x, at.z), at.y) + 1.0:
		return false
	for c: Dictionary in _houses.climbs:
		var trail: PackedVector3Array = c["trail"]
		for i in trail.size() - 1:
			var q := Geometry3D.get_closest_point_to_segment(at, trail[i], trail[i + 1])
			if Vector2(q.x - at.x, q.z - at.z).length() < 2.5 and absf(q.y - at.y) < 0.8:
				return true
	return false


func place_pip(at: Vector3, turn: float) -> void:
	var flat := Vector2(at.x, at.z)
	if _on_a_climb(at):
		pip.put(at + Vector3.UP * 0.05)
		_focus = Vector3.INF
	else:
		put_pip(flat if ground.can_walk(flat, at.y) else _first_step(), at.y)
	pip.look.rotation.y = turn
	_yaw = turn + PI
	_follow(1.0, true)


# --- Checking it --------------------------------------------------------------------------------------------------------------

var _bad := 0


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	if not good:
		_bad += 1


## Metres from `from` to everywhere by the plan, on a 1 m grid, and the spot each was reached from. A spot with one path over
## another counts twice: z is 1 for the upper one.
func _flood(from: Vector2) -> Dictionary:
	var start := Vector3i(roundi(from.x), roundi(from.y), 0)
	var dist := {start: 0.0}
	var high := {start: ground.stand(from, -INF)}
	var back := {}
	var buckets: Array = [[start]]
	var b := 0
	while b < buckets.size():
		var k := 0
		while k < (buckets[b] as Array).size():
			var c: Vector3i = buckets[b][k]
			k += 1
			if int(float(dist[c]) * 2.0) < b:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var nd := float(dist[c]) + Vector2(d).length()
				var to := Vector2(c.x + d.x, c.y + d.y)
				if nd >= float(dist.get(Vector3i(c.x + d.x, c.y + d.y, 0), INF)) and nd >= float(dist.get(Vector3i(c.x + d.x, c.y + d.y, 1), INF)):
					continue
				var y := _reaches(Vector2(c.x, c.y), high[c], to)
				if is_nan(y):
					continue
				var n := Vector3i(c.x + d.x, c.y + d.y, 1 if y > ground.stand(to, -INF) + 1.0 else 0)
				if nd >= float(dist.get(n, INF)):
					continue
				dist[n] = nd
				high[n] = y
				back[n] = c
				var i := int(nd * 2.0)
				while buckets.size() <= i:
					buckets.append([])
				(buckets[i] as Array).append(n)
		b += 1
	return {"dist": dist, "back": back, "high": high}


## The height he arrives at walking straight from a (at height y) to b in short steps, or NAN if he can't.
func _reaches(a: Vector2, y: float, b: Vector2) -> float:
	for i in 6:
		var p := a.lerp(b, (i + 1) / 6.0)
		if not ground.can_walk(p, y):
			return NAN
		var to := ground.stand(p, y)
		if absf(to - y) > TownWalker.STEP - (0.15 if ground.graded else 0.02) or (to > y + 0.02 and ground.steep(p, to)):
			return NAN
		y = to
	return y


func _close_to(f: Dictionary, p: Vector2) -> Vector3i:
	var best := Vector3i(-1, -1, 0)
	for x in range(-3, 4):
		for z in range(-3, 4):
			var c := Vector3i(roundi(p.x) + x, roundi(p.y) + z, 0)
			if (f["dist"] as Dictionary).has(c) and (best.x < 0 or Vector2(c.x, c.y).distance_to(p) < Vector2(best.x, best.y).distance_to(p)):
				best = c
	return best


## The physics world has taken in whatever moved.
func _settle() -> void:
	RenderingServer.render_loop_enabled = false   # nothing to look at meanwhile
	for i in 3:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true


## Runs him along a line of spots with real physics. Returns the seconds, or -1 if he gets stuck.
func _run_along(path: PackedVector2Array, near := 0.6) -> float:
	var i := 0
	var t := 0.0
	var limit := 5.0
	for k in range(1, path.size()):
		limit += path[k].distance_to(path[k - 1]) / RUN * 1.5
	while i < path.size() and t < limit:
		var here := Vector2(pip.position.x, pip.position.z)
		while i < path.size() and here.distance_to(path[i]) < near:
			i += 1
		if i < path.size():
			var t0 := Time.get_ticks_usec()
			pip.walk(path[i] - here, RUN, 1.0 / 60.0)
			_walk_us += Time.get_ticks_usec() - t0
			_walk_n += 1
		t += 1.0 / 60.0
	if i < path.size():
		print("  stuck at %.1f, %.1f, height %.1f, before %s" % [pip.position.x, pip.position.z, pip.position.y, path[i]])
		return -1.0
	return t


var _walk_us := 0
var _walk_n := 0


func _check(only := "") -> void:
	var from := _first_step()
	await _settle()
	for state: Array in [["low", "low", false], ["mid", "mid", false], ["high", "high", false], ["freed", "high", true]]:
		if only != "" and not only.split(",").has(state[0]):
			continue
		ground.freed = state[2]
		set_tide(state[1], true)
		await _settle()
		var f := _flood(from)
		var want: Dictionary = ground.data["walks"][state[0]]
		var line := PackedStringArray()
		var ran := PackedStringArray()
		var all := true
		var got_there := true
		for id: String in want:
			var c := _close_to(f, ground.pin(id))
			var got: float = f["dist"].get(c, -1.0)
			all = all and got > 0.0 and got < float(want[id]) * 1.1 + 6.0
			line.append("%s %d s (map %d s)" % [id.trim_prefix("x"), roundi(got / RUN), roundi(float(want[id]) / RUN)])
			# then really run it
			var path := PackedVector2Array()
			while f["back"].has(c):
				path.append(Vector2(c.x, c.y))
				c = f["back"][c]
			path.reverse()
			put_pip(from)
			var t := _run_along(path)
			got_there = got_there and t > 0.0 and path.size() > 0 and t < got / RUN * 1.15 + 2.0
			ran.append("%s %.0f s" % [id.trim_prefix("x"), t])
		_ok(all, "%s: every road is reached, no slower than on the map: %s" % [state[0], ", ".join(line)])
		_ok(got_there, "%s: Pip runs them all without snagging: %s" % [state[0], ", ".join(ran)])
		if state[0] == "high":
			var harbour := 0
			for c: Vector3i in f["dist"]:
				var p := Vector2(c.x, c.y)
				if ground.water_at(p) > 2.0 and ground.space_at(p) < 0:
					var on := false
					for w in ground.ways:
						on = on or (ground.is_open(w) and ground.deck(w, p) > -INF)
					harbour += 0 if on else 1
			_ok(harbour == 0, "nobody walks on water: %d spots" % harbour)
			# push at the harbour from every side, as a player would
			var wet := 0
			for k in 40:
				put_pip(ground.way("West Front")["line"][4 + k])
				var out := (Vector2(100, 150) - Vector2(pip.position.x, pip.position.z)).normalized()
				for i in 300:
					pip.walk(out, RUN, 1.0 / 60.0)
				wet += 1 if pip.under == _land and not ground.firm(Vector2(pip.position.x, pip.position.z)) else 0
			_ok(wet == 0, "running at the harbour never gets his feet wet: %d of 40" % wet)
	if only == "" or only.split(",").has("rest"):
		await _check_rest()
	if only == "" or only.split(",").has("land"):
		await _check_land()
	if _walk_n > 0:
		print("walking costs %.3f ms a frame (%d steps)" % [_walk_us / 1000.0 / _walk_n, _walk_n])
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _check_rest() -> void:
	await _check_levels()
	_check_climbs()
	# caught out on the Halfway Path when the tide turns
	ground.freed = false
	set_tide("mid", true)
	var half := ground.way("Halfway Path")
	put_pip(half["line"][(half["line"] as PackedVector2Array).size() / 3])
	set_tide("high", true)
	var end := Vector2(pip.position.x, pip.position.z)
	_ok(ground.can_walk(end) and ground.water_at(end) < 0.0, "a turning tide puts him ashore, not in the water")
	var ferry: PackedVector2Array = ground.way("ferry")["line"]
	put_pip(ferry[0])
	await _ride()
	var over := Vector2(pip.position.x, pip.position.z)
	_ok(_carried, "the ferry carries him while he stands on it")
	_ok(ground.can_walk(over) and over.distance_to(ferry[-1]) < 8.0, "the ferry lands him on the far side")
	put_pip(_freed_way()["line"][0])
	if _near() == "gate":   # a town with a quest frees it another way
		_use()
		_ok(ground.freed, "talking by the gate frees it")
	var yaw_was := _yaw
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(1300, 400)
	drag.relative = Vector2(80, 0)
	Input.parse_input_event(drag)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(not is_equal_approx(yaw_was, _yaw), "a finger dragged across the picture looks round")
	# out on Pontoon Walk with the tide moving: it carries him, and no frame is slow
	ground.freed = false
	set_tide("low", true)
	await _settle()
	var walk := ground.way("Pontoon Walk")
	var mid: Vector2 = walk["line"][(walk["line"] as PackedVector2Array).size() / 2]
	put_pip(mid)
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	var low := pip.position.y
	set_tide("high")
	var worst := 0
	var all := 0
	var n := 0
	var off := 0.0
	while not is_equal_approx(ground.level, TownGround.LEVELS["high"]):
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		var t0 := Time.get_ticks_usec()
		_tide_tick(1.0 / 60.0)
		var us := Time.get_ticks_usec() - t0
		worst = maxi(worst, us)
		all += us
		n += 1
		pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
		off = maxf(off, absf(pip.position.y - ground.stand(mid)))
	await _settle()
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	_ok(pip.position.y > low + 0.8 and off < 0.12, "a floating path lifts him with the tide: up %.2f m, never more than %.2f m out" % [pip.position.y - low, off])
	_ok(all / float(n) < 1000.0, "a moving tide costs %.2f ms a frame, %.2f at worst" % [all / 1000.0 / n, worst / 1000.0])


## The cliffs, the caves in them, the ponds and the isles: all of it can be reached, and none of it goes wrong when pushed.
func _check_land() -> void:
	ground.freed = false
	set_tide("mid", true)
	await _settle()
	var here := func() -> Vector2: return Vector2(pip.position.x, pip.position.z)
	var push := func(way: Vector2, secs: float) -> void:
		for i in int(secs * 60.0):
			pip.walk(way, RUN, 1.0 / 60.0)
	for rock in ground.rocks:
		for w in rock.climbs:
			var line: PackedVector2Array = w["line"]
			put_pip(line[0], 1.0)
			var up := _run_along(line)
			_ok(up > 0.0 and pip.position.y > rock.tall - 1.5, "%s: up in %.0f s, %.1f m over the middle tide" % [w["name"], up, pip.position.y])
			line = line.duplicate()
			line.reverse()
			_ok(_run_along(line) > 0.0 and pip.position.y < ground.height(line[-1]) + 1.5, "and down again")
		if not rock.cave.is_empty():
			var line: PackedVector2Array = rock.cave["line"]
			var tall := 0.0
			for k in 2:
				var from := line[0] + (line[0] - line[1]).normalized() * 1.5
				put_pip(from, 3.0 if k == 0 else 8.0)
				var secs := _run_along(line)
				tall = maxf(tall, pip.position.y)
				_ok(secs > 0.0, "the cave under %s, from end to end in %.0f s" % [rock.name, secs])
				line = line.duplicate()
				line.reverse()
			_ok(tall < rock.tall - 5.0, "and he was under it all the way")
			var stuck := 0
			for i in range(3, line.size() - 3, 2):
				put_pip(line[i], rock.cave["floor"][rock.cave["floor"].size() - 1 - i] + 1.0)
				for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					push.call(way, 0.7)
				stuck += 0 if rock.hollow(here.call()).x > 0.0 and pip.position.y < rock.tall - 5.0 and pip.position.y > 0.5 else 1
			_ok(stuck == 0, "running at the cave's walls never gets him through: %d" % stuck)
		var fell := 0
		var climbed := 0
		var n := 0
		for i in range(0, rock.line.size(), 3):
			var a := rock.line[i]
			var into := (rock.line[(i + 1) % rock.line.size()] - rock.line[i - 1]).normalized().orthogonal()
			into = into if rock.inside(a + into * 2.0) > 0.0 else -into
			if not Rect2(Vector2.ONE * 3.0, ground.size - Vector2.ONE * 6.0).has_point(a + into * 3.0):
				continue
			n += 1
			put_pip(a + into * 3.0)
			push.call(-into.rotated(0.3), 1.5)
			push.call(-into.rotated(-0.6), 1.5)
			if pip.position.y < rock.tall - 1.5 and not rock.climbs.any(func(w: Dictionary) -> bool: return ground.deck(w, here.call(), 1.5) > -INF):
				print("  off the top at %s" % a)
				fell += 1
			var foot := a - into * (TownRock.OUT + 1.5)
			if not ground.can_walk(foot, 7.0) or ground.house_at(foot, 0.6) >= 0:
				continue
			put_pip(foot, 7.0)
			push.call(into, 1.5)
			push.call(into.rotated(0.7), 1.0)
			if pip.position.y > maxf(9.0, maxf(rock.tall - 1.0, ground.height(here.call()) + 1.0)) or (rock.inside(here.call()) > -1.0 and rock.hollow(here.call()).x < -0.8):
				print("  up or into the face at %s: %s" % [a, pip.position])
				climbed += 1
		_ok(fell == 0 and n > 5, "running at the edge from on top never sends him over: %d of %d" % [fell, n])
		_ok(climbed == 0, "and nobody runs up its face or into it: %d" % climbed)
	for q in ground.ponds:
		var wet := 0
		var line: PackedVector2Array = q["line"]
		for i in range(0, line.size(), 4):
			var mid := line[i]
			if not q.has("to"):
				mid = TownGround._box(line, 0.0).get_center()
			for side: float in [-1.0, 1.0]:
				var out := (line[i] - mid).normalized() if not q.has("to") else Vector2(0, side)
				var from := line[i] + out * (float(q.get("half", 0.0)) + 3.0)
				if not ground.can_walk(from) or ground.house_at(from, 0.6) >= 0:
					continue
				put_pip(from)
				push.call(-out, 2.0)
				wet += 1 if pip.under == _land and not ground.firm(here.call()) else 0
		_ok(wet == 0, "running at %s never gets his feet wet: %d" % [q["name"], wet])
	for w in ground.ways:
		if w["late"] and w["open"] == "low":
			_ok(not ground.is_open(w), "%s is under water at the middle tide" % w["name"])
			set_tide("low", true)
			await _settle()
			put_pip(w["line"][0])
			var secs := _run_along(w["line"])
			_ok(secs > 0.0, "and at low tide he hops it in %.0f s" % secs)


## Up every stair of every shared block, along every walkway, and back down to the street.
func _check_climbs() -> void:
	for c in _houses.climbs:
		var trail: PackedVector3Array = c["trail"]
		put_pip(Vector2(trail[0].x, trail[0].z), trail[0].y + 1.0)
		var top := -INF
		var t := 0.0
		for i in range(1, trail.size()):
			var leg := _run_along(PackedVector2Array([Vector2(trail[i].x, trail[i].z)]), 0.25)
			if leg < 0.0 or absf(pip.position.y - trail[i].y) > 0.6:
				print("  off the trail at point %d of %d: he is %.1f up, and it is %.1f" % [i, trail.size(), pip.position.y, trail[i].y])
				t = -1.0
				break
			t += leg
			top = maxf(top, pip.position.y)
		_ok(t > 0.0, "%s: he climbs to the top floor, %.1f m up, and comes down again in %.0f s" % [c["model"], top - trail[0].y, t])
		_check_falls(c["model"], trail)


## He is pushed every way from every place on a block's stairs and walkways: he may never drop off one.
func _check_falls(model: String, trail: PackedVector3Array) -> void:
	var holes := {}
	var starts := trail.duplicate()
	for i in range(1, trail.size()):
		if trail[i].distance_to(trail[i - 1]) > 1.0:
			for f: float in [0.25, 0.5, 0.75]:
				starts.append(trail[i - 1].lerp(trail[i], f))
	for at in starts:
		if at.y < trail[0].y + 1.0:
			continue
		for k in 16:
			pip.put(at + Vector3.UP * 0.1)
			var from := Vector3.INF
			for n in 80:
				pip.walk(Vector2.from_angle(TAU * k / 16.0), RUN, 1.0 / 60.0)
				if pip.under != null:
					from = pip.position
				elif from != Vector3.INF and from.y - pip.position.y > 0.7:
					var spot := (_houses.global_transform.affine_inverse() * from).snapped(Vector3.ONE * 0.5)
					if not holes.has(spot):
						holes[spot] = true
						print("  %s: he falls off at %s, going %d of 16" % [model, from, k])
					break
	_ok(holes.is_empty(), "%s: no way to fall off it (%d found)" % [model, holes.size()])


## Over and under each raised path, then a tower of a hundred floors.
func _check_levels() -> void:
	for w in ground.ways:
		if float(w["up"]) <= 0.0:
			continue
		var line: PackedVector2Array = w["line"]
		put_pip(line[0])
		var t := _run_along(line)
		_ok(t > 0.0 and pip.position.distance_to(Vector3(line[-1].x, w["y"][-1], line[-1].y)) < 1.5, "%s: he runs over it in %.0f s" % [w["name"], t])
		var under := 0
		for other in ground.ways:
			if other == w or not ground.is_open(other):
				continue
			var ol: PackedVector2Array = other["line"]
			for i in range(3, ol.size() - 3):
				var top := ground.deck(w, ol[i])
				if top - ground.stand(ol[i], -INF) < 2.0:
					continue
				put_pip(ol[i - 3], ground.stand(ol[i - 3], -INF))
				var went := _run_along(ol.slice(i - 3, i + 4))
				if went > 0.0 and pip.position.y < top - 1.5:
					under += 1
				else:
					_ok(false, "%s: under it on %s" % [w["name"], other["name"]])
		if w["late"] and under == 0:   # nothing runs under a climb up a cliff but the way out of its cave: _check_land
			continue
		_ok(under > 0, "%s: he runs under it, too (%d spots)" % [w["name"], under])
	var tower := StaticBody3D.new()
	add_child(tower)
	tower.position = Vector3(ground.size.x * 0.5, 200, ground.size.y * 0.5)
	for i in 100:
		var floor_i := CollisionShape3D.new()
		floor_i.shape = BoxShape3D.new()
		(floor_i.shape as BoxShape3D).size = Vector3(20, 0.2, 20)
		floor_i.position.y = i * 2.5
		tower.add_child(floor_i)
	await _settle()
	var right := 0
	var us := 0
	for i in 100:
		var y := tower.position.y + i * 2.5 + 0.1
		pip.put(Vector3(tower.position.x - 5, y, tower.position.z))
		var t0 := Time.get_ticks_usec()
		for k in 60:
			pip.walk(Vector2.RIGHT, RUN, 1.0 / 60.0)
		us += Time.get_ticks_usec() - t0
		right += 1 if absf(pip.position.y - y) < 0.02 and pip.position.x > tower.position.x + 1.5 else 0
	_ok(right == 100, "a hundred floors, one over another: he keeps to his own on %d, at %.3f ms a frame" % [right, us / 6000.0 / 1000.0])
	tower.queue_free()
	await _settle()


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var landing := Vector2(74, 192)
	var views := [["arrive", _first_step(), INF, "mid", false], ["landing_low", landing, -0.45, "low", false], ["landing_mid", landing, -0.45, "mid", false],
			["landing_high", landing, -0.45, "high", false], ["gate_shut", Vector2(82, 203), -1.6, "mid", false], ["gate_freed", Vector2(82, 203), -1.6, "mid", true],
			["halfway", Vector2(58, 136), -1.5, "mid", false], ["over", Vector2(185, 84), 0.45, "mid", false], ["under", Vector2(184, 93.8), 1.2, "mid", false, 0.0], ["street", Vector2(37, 125), 0.25, "mid", false]]
	for v: Array in views:
		ground.freed = v[4]
		set_tide(v[3], true)
		_said.text = ""
		put_pip(v[1], v[5] if v.size() > 5 else INF)
		if v[2] != INF:
			_yaw = v[2]
			pip.look.rotation.y = _yaw + PI
		await _settle()
		_follow(1.0, true)
		await _snap(dir, v[0])
		_hint.visible = false   # on the first one only
	cam.get_world_3d().environment.fog_enabled = false
	for haze in cam.find_children("GradientFog", "", false, false):
		haze.queue_free()
	for tide in TIDES:
		ground.freed = false
		set_tide(tide, true)
		_said.text = ""
		cam.position = Vector3(ground.size.x * 0.5, 175, ground.size.y + 70)
		cam.look_at(Vector3(ground.size.x * 0.5, 0, ground.size.y * 0.5), Vector3.UP)
		await _snap(dir, "above_" + tide)
	get_tree().quit()


func _snap(dir: String, named: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir.path_join(named + ".jpg"), 0.9)
