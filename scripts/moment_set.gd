class_name MomentSet
extends Room3D
## The indoor places a district's own moment needs for half a minute (THE-211): the toad's front room, the committee chamber and
## the Great Bath. Built by Cinema3D's `room on <name>` a long way outside the village, with its middle at 0,2600, and gone with the
## scene. It has its own air on the camera, so the village is never touched. Pip can't walk into these; his rooms are RoomHost's.
## Every wall is one-sided: a camera behind one sees straight through it.

const AT := Vector2(0, 2600)
const REACH := 40.0
const PAPER := [Color("f3e8cc"), Color("e9dcb8"), Color("fbf4e0"), Color("dfcfa6")]
const POOL := Vector2(3.7, 2.4)        ## half its width and depth
const POOL_AT := Vector3(0, 0, -0.7)
const WATER := 0.3
const GRATE := Vector3(5.45, 0.75, -2.0)

var kind := ""
var beat := 0.0

var _cam: Camera3D
var _cam_env: Environment
var _sun: Node3D
var _sun_was := true
var _haze: Node3D
var _haze_was := true
var _panes: Array[ShaderMaterial] = []
var _pane_light: OmniLight3D
var _cushion: Node3D
var _on_foot: KitCreature
var _bathers: Array[KitCreature] = []
var _towels: Array[Node3D] = []
var _steam: Array[Dictionary] = []     # {"node", "mat", "at", "phase"}
var _thick := 1.0
var _threads: Array[Dictionary] = []   # purple going out through the grate
var _awake := false


static func knows(which: String) -> bool:
	return which in ["toad", "chamber", "baths"]


func setup(cam: Camera3D, sun: Node3D, ground: float) -> void:
	position = Vector3(AT.x, ground, AT.y)
	_cam = cam
	_cam_env = cam.environment
	_sun = sun
	if _sun != null:
		_sun_was = _sun.visible
		_sun.visible = false
	_haze = cam.get_node_or_null(^"GradientFog") as Node3D
	if _haze != null:
		_haze_was = _haze.visible
		_haze.visible = false
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = backdrop
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = ambient
	air.ambient_light_energy = ambient_strength
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	air.glow_enabled = true
	air.glow_intensity = 0.5
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 1.1
	cam.environment = air


func _ready() -> void:
	_set = Node3D.new()
	match kind:
		"toad":
			_toads_room()
		"chamber":
			_chamber()
		"baths":
			_baths()
	var still := MeshInstance3D.new()
	still.mesh = KitForms.baked(_set)
	add_child(still)
	_set = null


func _exit_tree() -> void:
	if is_instance_valid(_cam):
		_cam.environment = _cam_env
	if is_instance_valid(_sun):
		_sun.visible = _sun_was
	if is_instance_valid(_haze):
		_haze.visible = _haze_was


## A set has no Pip, prompts or doors of its own.
func _physics_process(_delta: float) -> void:
	pass


## Whether a point in the district's metres is in here.
func holds(p: Vector3) -> bool:
	return p != Vector3.INF and Vector2(p.x, p.z).distance_to(AT) < REACH


## What a `room <effect> ...` step does. Returns when it is over.
func effect(args: PackedStringArray, cast: Dictionary) -> void:
	match args[0]:
		"cushion":
			if args.size() > 1 and cast.get(args[1]) is KitCreature and _cushion != null:
				await _put_cushion_on(cast[args[1]])
		"papers":
			_papers_fly()
		"steam":
			var tw := create_tween().set_trans(Tween.TRANS_SINE)
			tw.tween_property(self, "_thick", float(args[1]), maxf(float(args[2]) if args.size() > 2 else 0.0, 0.01))
			await tw.finished
		"wake":
			_wake_bathers()
		"splash":
			_splash()


# --- Building ---------------------------------------------------------------------------------------------------

func _key(colour: Color, power: float, turn := Vector3(-48, 24, 0)) -> void:
	var key := DirectionalLight3D.new()
	key.light_color = colour
	key.light_energy = power
	key.rotation_degrees = turn
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	add_child(key)


## Four one-sided walls with a wooden lower half and a rail.
func _walls(wall: Color, wood: Color, high: float, panel := 0.95) -> void:
	for side in 4:
		var turn := side * PI / 2.0
		var across := size.x if side % 2 == 0 else size.y
		var out := (size.y if side % 2 == 0 else size.x) / 2.0
		var face := Basis(Vector3.UP, turn)
		var strips := [[high / 2.0, high, wall, 0.0], [panel / 2.0, panel, wood, 0.03], [panel + 0.05, 0.1, wood.darkened(0.25), 0.05],
				[high - 0.12, 0.24, wood.darkened(0.25), 0.05]]
		for s: Array in strips:
			var q := QuadMesh.new()
			q.size = Vector2(across, s[1])
			KitForms.add(_set, q, KitForms.paint(s[2], 0.0), face * Vector3(0, s[0], -out + float(s[3])), Vector3(0, turn, 0))
		for i in range(1, roundi(across / 0.5)):
			var line := QuadMesh.new()
			line.size = Vector2(0.025, panel)
			KitForms.add(_set, line, KitForms.paint(wood.darkened(0.3), 0.0), face * Vector3(-across / 2.0 + i * 0.5, panel / 2.0, -out + 0.04), Vector3(0, turn, 0))


func _planks(planks: Color) -> void:
	var n := roundi(size.y / 0.42)
	for i in n:
		box(Vector3(size.x, 0.06, size.y / n - 0.025), KitForms.paint(planks.darkened(0.05 * ((i * 3) % 4)), 0.0), Vector3(0, -0.06, -size.y / 2.0 + (i + 0.5) * size.y / n))
	box(Vector3(size.x, 0.05, size.y), KitForms.paint(planks.darkened(0.5), 0.0), Vector3(0, -0.12, 0))


## Reed Row: shutters nailed up against the music, one good chair, and a framed word.
func _toads_room() -> void:
	size = Vector2(5.4, 4.6)
	_planks(Color("7a5438"))
	_walls(Color("6f7f63"), Color("5b3d29"), 3.0)
	ambient_strength = 0.5
	_key(Color(0.75, 0.8, 1.0), 0.22)
	var z := -size.y / 2.0
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = "shader_type spatial;\nrender_mode unshaded;\nuniform float lit = 0.5;\nvoid fragment() { ALBEDO = vec3(1.0, 0.72, 0.36) * (0.45 + lit); }\n"
	_panes.append(glow)
	window(-1.35, 1.65, 1.3, 1.1, glow, Color("5b3d29"))
	var board := KitForms.paint(Color("8d6a48"), INK_LINE)
	for b: Array in [[-1.4, 2.02, 6.0], [-1.3, 1.62, -8.0], [-1.38, 1.24, 4.0]]:
		var plank := box(Vector3(1.85, 0.27, 0.05), board, Vector3(b[0], float(b[1]) - 0.13, z + 0.24))
		plank.rotation.z = deg_to_rad(b[2])
		for sx: float in [-0.8, 0.8]:
			KitForms.ball(_set, 0.028, KitForms.paint(Color("35302e"), 0.0), Vector3(float(b[0]) + sx, float(b[1]) + sx * tan(deg_to_rad(b[2])), z + 0.28))
	_pane_light = lamp(Vector3(-1.3, 1.6, z + 0.7), Color(1.0, 0.7, 0.36), 1.2, 4.5)
	furniture("rugRectangle", Vector3(0.4, 0, 0.1), 0.0, 0.85, false)
	furniture("loungeChair", Vector3(0.5, 0, -0.5), 0.0, 1.05, false)
	furniture("lampRoundFloor", Vector3(1.75, 0, -1.2), 0.0, 1.0, false)
	lamp(Vector3(1.6, 1.75, -0.9), Color(1.0, 0.8, 0.5), 1.5, 4.5, true)
	furniture("bookcaseClosed", Vector3(2.2, 0, 0.4), -90.0, 1.0, false)
	furniture("sideTable", Vector3(-1.35, 0, -1.9), 0.0, 0.8, false)
	# his motto, in a frame
	box(Vector3(0.95, 0.62, 0.05), KitForms.paint(Color("c08a3e"), INK_LINE), Vector3(0.75, 1.72, z + 0.06))
	box(Vector3(0.8, 0.47, 0.05), KitForms.paint(Color("fbf3dc"), 0.0), Vector3(0.75, 1.795, z + 0.08))
	var word := Label3D.new()
	word.text = "NO."
	word.font = UIStyle.menu_font()
	word.font_size = 96
	word.pixel_size = 0.0036
	word.modulate = Color("7a2f2a")
	word.outline_size = 0
	word.position = Vector3(0.75, 2.03, z + 0.12)
	add_child(word)
	_cushion = Node3D.new()
	KitForms.ball(_cushion, 0.25, KitForms.paint(Color("b5483f"), INK_LINE), Vector3.ZERO, Vector3(1.0, 0.42, 1.0))
	KitForms.ball(_cushion, 0.03, KitForms.paint(Color("e8c25a"), 0.0), Vector3(0, 0.1, 0))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		KitForms.ball(_cushion, 0.04, KitForms.paint(Color("e8c25a"), INK_LINE * 0.6), Vector3(sin(a) * 0.24, 0, cos(a) * 0.24))
	_cushion.position = Vector3(1.22, 0.74, -0.35)
	add_child(_cushion)


## The Hall: a table, a lamp, and nine years of minutes up to the rafters, which are also minutes.
func _chamber() -> void:
	size = Vector2(8.0, 6.4)
	_planks(Color("8a6042"))
	_walls(Color("c9b48c"), Color("6d4630"), 3.6)
	ambient_strength = 0.45
	_key(Color(1.0, 0.9, 0.76), 0.32)
	var rng := RandomNumberGenerator.new()
	rng.seed = 211
	var spots_at: Array[Vector3] = []   # x, z, height
	for x: float in [-3.6, -2.95, -2.3, -1.55, 1.55, 2.25, 2.9, 3.6]:
		spots_at.append(Vector3(x, -2.75, rng.randf_range(2.2, 3.5)))
	for x: float in [-3.45, -2.7, 2.65, 3.45]:
		spots_at.append(Vector3(x, -2.05, rng.randf_range(0.9, 2.2)))
	for z: float in [-1.2, -0.3, 0.7, 1.6]:
		for sx: float in [-3.55, 3.55]:
			spots_at.append(Vector3(sx, z, rng.randf_range(0.6, 2.9)))
	for at in spots_at:
		_minutes(at.x, at.y, at.z, rng)
	for i in 3:   # rafters
		box(Vector3(size.x, 0.22, 0.3), KitForms.paint(Color("6d4630"), INK_LINE), Vector3(0, 3.35, -2.0 + i * 2.0))
		for k in 5:
			box(Vector3(0.5, rng.randf_range(0.08, 0.2), 0.36), KitForms.paint(PAPER[(i + k) % 4], INK_LINE * 0.5), Vector3(-3.0 + k * 1.5 + rng.randf() * 0.4, 3.57, -2.0 + i * 2.0), rng.randf_range(-14, 14))
	var wood := KitForms.paint(Color("7b4c2f"), INK_LINE)
	box(Vector3(3.7, 0.07, 1.0), wood, Vector3(0, 0.62, -0.7))
	box(Vector3(3.5, 0.62, 0.86), KitForms.paint(Color("8a2f3c"), 0.0), Vector3(0, 0, -0.7))   # the cloth
	box(Vector3(3.52, 0.06, 0.88), KitForms.paint(Color("e0b84f"), 0.0), Vector3(0, 0.05, -0.7))
	box(Vector3(4.2, 0.3, 0.8), wood, Vector3(0, 0, -1.6))   # what they stand on
	KitForms.tube(_set, 0.07, 0.05, 0.1, KitForms.paint(Color("2a2a3c"), INK_LINE * 0.6), Vector3(0.62, 0.69, -0.6))
	box(Vector3(0.36, 0.03, 0.26), KitForms.paint(PAPER[2], 0.0), Vector3(1.05, 0.69, -0.55), 8.0)
	box(Vector3(0.5, 0.12, 0.34), KitForms.paint(PAPER[0], INK_LINE * 0.6), Vector3(-1.62, 0.69, -0.75), -6.0)
	KitForms.tube(_set, 0.07, 0.07, 0.24, KitForms.paint(Color("a9683a"), INK_LINE * 0.6), Vector3(-0.12, 0.74, -0.42), Vector3(0, 0, PI / 2.0))   # the gavel
	KitForms.tube(_set, 0.02, 0.02, 0.3, KitForms.paint(Color("a9683a"), INK_LINE * 0.4), Vector3(-0.24, 0.74, -0.42), Vector3(PI / 2.0, 0, 0))
	round_rug(Vector3(0, 0, 1.3), 1.25, [Color("8a2f3c"), Color("e0b84f"), Color("8a2f3c")] as Array[Color])
	lamp(Vector3(0, 2.6, 0.4), Color(1.0, 0.8, 0.52), 1.1, 6.5, true)
	lamp(Vector3(0.6, 1.7, -0.6), Color(1.0, 0.86, 0.66), 0.8, 4.0)   # and one on Pip, from their side of the table


func _minutes(x: float, z: float, tall: float, rng: RandomNumberGenerator) -> void:
	var y := 0.0
	while y < tall:
		var thick := rng.randf_range(0.1, 0.26)
		box(Vector3(0.52, thick - 0.012, 0.4), KitForms.paint(PAPER[rng.randi() % 4], INK_LINE * 0.6),
				Vector3(x + rng.randf_range(-0.04, 0.04) + sin(y * 1.7 + x) * 0.05, y, z + rng.randf_range(-0.03, 0.03)), rng.randf_range(-9, 9))
		if rng.randf() < 0.3:   # tied up with a ribbon
			box(Vector3(0.07, thick, 0.42), KitForms.paint(Color("b5483f"), 0.0), Vector3(x, y, z))
		y += thick


## The Great Bath: tiles, steam, and everybody who has come to the village, being good.
func _baths() -> void:
	size = Vector2(11.0, 8.4)
	backdrop = Color(0.2, 0.26, 0.3)
	ambient = Color(0.62, 0.72, 0.76)
	var pale := KitForms.paint(Color("d8d2c0"), 0.0)
	var teal := KitForms.paint(Color("7fb0a8"), 0.0)
	var n := Vector2i(11, 9)
	for ix in n.x:
		for iz in n.y:
			box(Vector3(0.97, 0.05, 0.9), pale if (ix + iz) % 2 == 0 else teal, Vector3(-5.0 + ix, -0.05, -3.73 + iz * 0.933))
	_walls(Color("a9c4bd"), Color("4f8a86"), 3.8, 1.3)
	ambient_strength = 0.42
	_key(Color(1.0, 0.95, 0.88), 0.32)
	var stone := [KitForms.paint(Color("d9d3c4"), INK_LINE), KitForms.paint(Color("c6bfae"), INK_LINE)]
	for sz: float in [-1.0, 1.0]:
		for i in 8:
			box(Vector3(0.95, 0.42, 0.34), stone[i % 2], POOL_AT + Vector3(-3.36 + i * 0.96, 0, sz * POOL.y))
	for sx: float in [-1.0, 1.0]:
		for i in 5:
			box(Vector3(0.34, 0.42, 0.9), stone[i % 2], POOL_AT + Vector3(sx * POOL.x, 0, -1.84 + i * 0.92))
	for sx: float in [-4.7, 4.7]:
		KitForms.tube(_set, 0.24, 0.2, 3.6, stone[0], Vector3(sx, 0, -3.6), Vector3.ZERO, 16)   # only at the back, out of the camera's way
		box(Vector3(0.62, 0.2, 0.62), stone[1], Vector3(sx, 0, -3.6))
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.36, 0.62, 0.66)
	water.roughness = 1.0
	water.emission_enabled = true
	water.emission = Color(0.1, 0.24, 0.27)
	box(Vector3(POOL.x * 2.0 - 0.2, 0.02, POOL.y * 2.0 - 0.2), water, POOL_AT + Vector3(0, WATER, 0))
	# the boiler room's grate, low in the wall they are all facing
	box(Vector3(0.08, 0.9, 1.5), KitForms.paint(Color("241a30"), 0.0), Vector3(GRATE.x - 0.01, 0.35, GRATE.z))
	var iron := KitForms.paint(Color("4a4650"), INK_LINE * 0.6)
	for i in 6:
		box(Vector3(0.07, 0.96, 0.07), iron, Vector3(GRATE.x - 0.08, 0.32, GRATE.z - 0.7 + i * 0.28))
	for y: float in [0.3, 1.24]:
		box(Vector3(0.09, 0.09, 1.62), iron, Vector3(GRATE.x - 0.08, y, GRATE.z))
	lamp(Vector3(0, 2.9, 0.5), Color(1.0, 0.8, 0.56), 0.9, 8.0)
	lamp(Vector3(1.0, 1.6, 0.4), Color(1.0, 0.86, 0.7), 0.7, 4.0)
	var folk := [["frog", "croaksworth"], ["squirrel", "nutley"], ["frog", "spawnbury"], ["frog", "bulratha"], ["squirrel", "twitch"]]
	var towel := [Color("f4efe2"), Color("f2d6cf"), Color("dbe8f0")]
	for row in 3:
		for k in 4:
			var i := row * 4 + k
			var who: Array = folk[(i * 2 + row) % folk.size()]
			var kc := creature(who[0], who[1], [1.3, 1.42, 1.22][i % 3], POOL_AT + Vector3(-2.6 + k * 1.6 + (row % 2) * 0.3, -0.55 if who[0] == "frog" else -0.38, (row - 1) * 1.35), 90.0, "idle_2")
			kc.hue_turn = fmod(i * 0.19, 1.0)
			kc.swirl_eyes = true
			_bathers.append(kc)
			var t := Node3D.new()
			for f in 3:
				box(Vector3(0.34 - f * 0.02, 0.055, 0.24), KitForms.paint(towel[i % 3], INK_LINE * 0.7), Vector3(0, f * 0.055, 0), 0.0, t)
			add_child(t)
			_towels.append(t)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 1))
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in 46:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = soft
		m.albedo_color = Color(0.9, 0.95, 0.96, 0.0)
		m.no_depth_test = false
		var q := QuadMesh.new()
		q.size = Vector2.ONE * rng.randf_range(2.2, 3.8)
		var at := POOL_AT + Vector3(rng.randf_range(-4.6, 4.6), rng.randf_range(0.5, 2.2), rng.randf_range(-2.6, 3.0))
		_steam.append({"node": KitForms.add(self, q, m, at), "mat": m, "at": at, "phase": rng.randf() * TAU})
	for i in 7:
		var mist := PurpleMist.make(0.12, 16, 0.4)
		mist._haze.position.y = 0.0
		mist._haze.scale_amount_min = 0.35
		mist._haze.scale_amount_max = 0.7
		mist._haze.lifetime = 1.6
		add_child(mist)
		_threads.append({"node": mist, "k": i / 7.0})


# --- Every frame --------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	clock += delta
	var pulse := pow(1.0 - fposmod(beat, 1.0), 2.0)
	for p in _panes:
		p.set_shader_parameter("lit", 0.12 + 0.75 * pulse)
	if _pane_light != null:
		_pane_light.light_energy = 0.4 + 1.8 * pulse
	if is_instance_valid(_on_foot):
		_cushion.position = _foot_top() + Vector3(0, 0.07 + 0.09 * BoneBend.lift(beat), 0)
		_cushion.rotation = Vector3(0.15 * BoneBend.lift(beat), 0.4, 0.1)
	for i in _bathers.size():
		var kc := _bathers[i]
		if _towels[i].has_meta("gone"):
			continue
		var skel := kc._skeleton
		var head := skel.find_bone("Head") if skel != null else -1
		if head >= 0:
			var at := skel.global_transform * skel.get_bone_global_pose(head).origin
			_towels[i].global_position = at + Vector3(0, (0.25 if kc.creature == "frog" else 0.36) * kc.height, 0)
			_towels[i].rotation.y = kc.rotation.y
	for s in _steam:
		var ph: float = s["phase"]
		(s["node"] as Node3D).position = (s["at"] as Vector3) + Vector3(sin(clock * 0.31 + ph), 0.3 * sin(clock * 0.5 + ph * 2.0), cos(clock * 0.23 + ph)) * 0.45
		(s["mat"] as StandardMaterial3D).albedo_color.a = 0.5 * _thick * (0.75 + 0.25 * sin(clock * 0.6 + ph))
	for t in _threads:
		if _awake:
			continue
		t["k"] = fposmod(float(t["k"]) + delta * 0.16, 1.0)
		var k: float = t["k"]
		var from := POOL_AT + Vector3(-2.6, WATER + 0.15, -1.9)
		var p := from.lerp(GRATE, k)
		(t["node"] as Node3D).position = p + Vector3(0, 0.35 * sin(k * PI), 0.45 * sin(k * TAU * 1.5 + clock * 0.4) * (1.0 - k))


# --- The toad's cushion -------------------------------------------------------------------------------------------

func _foot_top() -> Vector3:
	var skel := _on_foot._skeleton
	var toe := skel.find_bone("RightToeBase")
	return to_local(skel.global_transform * skel.get_bone_global_pose(toe if toe >= 0 else skel.find_bone("RightFoot")).origin)


func _put_cushion_on(who: KitCreature) -> void:
	_on_foot = who
	var goal := _foot_top() + Vector3(0, 0.07, 0)
	_on_foot = null
	var from := _cushion.position
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_cushion.position = from.lerp(goal, k) + Vector3(0, 0.5 * sin(k * PI), 0)
		_cushion.rotation = Vector3(TAU * k, 0.4 * k, 0), 0.0, 1.0, 0.55)
	await tw.finished
	_on_foot = who


# --- The chamber's minutes ----------------------------------------------------------------------------------------

func _papers_fly() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 5.0
	p.one_shot = true
	p.explosiveness = 0.55
	var sheet := BoxMesh.new()
	sheet.size = Vector3(0.2, 0.004, 0.27)
	sheet.material = KitForms.paint(PAPER[2], INK_LINE * 0.4)
	p.mesh = sheet
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.2, 0.1, 2.2)
	p.position = Vector3(0, 3.7, -0.4)
	p.direction = Vector3.DOWN
	p.spread = 60.0
	p.gravity = Vector3(0, -0.9, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.damping_min = 0.2
	p.damping_max = 0.5
	p.particle_flag_rotate_y = true
	p.angle_max = 360.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	add_child(p)
	p.emitting = true


# --- The bathers --------------------------------------------------------------------------------------------------

func _wake_bathers() -> void:
	if _awake:
		return
	_awake = true
	for t in _threads:
		(t["node"] as PurpleMist).fade()
	var fizz := bits(POOL_AT + Vector3(0, WATER + 0.06, 0), Color(0.93, 0.99, 0.95), 130, 0.8, 0.07, true)
	fizz.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fizz.emission_box_extents = Vector3(POOL.x - 0.4, 0.02, POOL.y - 0.4)
	fizz.direction = Vector3.UP
	fizz.spread = 10.0
	fizz.initial_velocity_min = 0.2
	fizz.initial_velocity_max = 0.7
	fizz.gravity = Vector3.ZERO
	play("bubbles.ogg", -6.0)
	for i in _bathers.size():
		var kc := _bathers[i]
		var after := create_tween()
		after.tween_interval(0.25 + (kc.position.x + 2.5) * 0.12)
		after.tween_callback(func() -> void:
			kc.show_swirl(false)
			kc.play_clip(["chat", "wave_help", "idle"][i % 3]))


func _splash() -> void:
	for i in _bathers.size():
		var kc := _bathers[i]
		var up := create_tween()
		up.tween_interval(0.13 * ((i * 5) % 12))
		up.tween_callback(func() -> void:
			kc.play_clip("cheer")
			burst(kc.position + Vector3(0.2, 0.95, 0), Color(0.8, 0.95, 0.98), 34, 3.6, 0.06)
			_fling(_towels[i]))


func _fling(towel: Node3D) -> void:
	towel.set_meta("gone", true)
	var from := towel.position
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		towel.position = from + Vector3(sin(from.x * 9.0) * 0.8 * k, 2.6 * k * (1.0 - k) * 1.6 - k * k * (from.y - WATER - 0.03), cos(from.z * 7.0) * 0.6 * k)
		towel.rotation = Vector3(5.0 * k, 3.0 * k, 0) * (1.0 - k), 0.0, 1.0, 1.1)
