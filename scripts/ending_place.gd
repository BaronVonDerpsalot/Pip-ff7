class_name EndingPlace
extends "res://scripts/market_square_3d.gd"
## The ending's two places (scripts/ending.gd), live 3D and made of the village's own kit, paint and light, so they look like
## the game she has just walked through (LPR-36): the green before the bandstand on the last evening, and the road out over
## the marsh with its lamps. Each is a set, only as big as its camera sees. `EndingPlace.view(...)` gives it as a picture to
## lay under the words.

const H := "res://assets/houses/wickwater/"
const PROPS := "res://assets/creatures/props/"
const VIEW := Vector2i(1920, 1080)
const BPM := 104.0
const POSTS := 14
const ROAD_NEAR := 3.6     ## where on the road Pip starts and ends (z), and where he goes out of sight
const ROAD_FAR := -62.0

## Whom the village sends: where they stand, creature, skin, height in metres, and what they do in turn (EndingPlace.MOODS).
const CROWD := [
	[Vector2(-2.9, -0.9), "squirrel", "pellicott", 0.98, "chatty"],
	[Vector2(-4.1, -1.7), "frog", "bulratha", 1.2, "proud"],
	[Vector2(2.7, -1.1), "squirrel", "nutley", 1.04, "chatty"],
	[Vector2(3.9, -1.9), "frog", "spawnbury", 0.95, "dancer"],
	[Vector2(-5.6, 0.7), "frog", "", 0.92, "dancer"],
	[Vector2(5.7, -0.4), "squirrel", "twitch", 0.98, "jumpy"],
	[Vector2(-4.4, 2.7), "frog", "toad_grump", 1.15, "grump"],
	[Vector2(5.3, 1.9), "teeterlow", "", 1.67, "shy"],
	[Vector2(3.6, 1.2), "mistle", "", 0.7, "shy"],
	[Vector2(-1.5, 0.9), "squirrel", "", 0.7, "dancer"],
	[Vector2(-7.3, -1.4), "frog", "croaksworth", 1.0, "chatty"],
]
const BAND := [
	[Vector2(-1.45, -0.75), "frog", "spawnbury", 0.92, "drum"],
	[Vector2(1.45, -0.75), "frog", "croaksworth", 0.95, "pipe"],
	[Vector2(0.75, -1.35), "squirrel", "twitch", 0.9, "fiddle"],
]
## What they do by turns while nothing else is asked of them, and roughly how many seconds they stay at each.
const MOODS := {
	"chatty": [["talk", 5.0], ["idle", 3.0], ["agree", 2.5], ["chat", 5.0], ["wave", 2.5], ["dance_swing", 6.0]],
	"proud": [["idle_2", 4.0], ["talk", 4.0], ["agree", 2.5], ["dance_arms", 6.0], ["idle", 3.0]],
	"dancer": [["dance_groove", 8.0], ["dance_arms", 6.0], ["victory", 2.6], ["dance_swing", 7.0], ["idle", 2.0], ["jump", 1.8]],
	"jumpy": [["chat", 4.0], ["jump", 1.8], ["idle_2", 3.0], ["talk", 3.0], ["dance_groove", 6.0], ["victory", 2.6]],
	"grump": [["stomp", 5.0], ["idle_2", 4.0], ["talk", 3.0], ["idle", 4.0], ["stomp", 4.0]],
	"shy": [["idle", 5.0], ["agree", 2.5], ["idle_2", 4.0], ["wave", 2.5], ["chat", 4.0]],
	"leader": [["cast", 3.4], ["talk", 3.0], ["cast", 3.4], ["dance_arms", 5.0], ["agree", 2.4]],
}

var which := &"village"
## Pip, and Firefly beside him on the road.
var firefly: Firefly3D
var _crowd: Array[Dictionary] = []     # {node, mood, at, left, own}
var _picture: TextureRect
var _t := 0.0
var _from := Vector3.ZERO              # the camera's place and what it looks at, before its slow push in
var _look := Vector3.ZERO
var _push := Vector3.ZERO
var _push_seconds := 40.0
var _push_t := 0.0
var _road_lamps: Array[Dictionary] = []   # {light, bulb, halo, on}
var _windows: Array[Node3D] = []


## The place as a picture the size of the screen. `view.get_meta(&"place")` is the set in it.
static func view(place: StringName) -> TextureRect:
	var port := SubViewport.new()
	port.size = VIEW
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var set_ := EndingPlace.new()
	set_.which = place
	port.add_child(set_)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(VIEW)
	picture.add_child(port)
	picture.texture = port.get_texture()
	picture.set_meta(&"place", set_)
	set_._picture = picture
	return picture


func _ready() -> void:
	_rng.seed = 254
	_build_environment()
	_ground()
	if which == &"village":
		_village()
	else:
		_road()


func _physics_process(_delta: float) -> void:
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _update_label() -> void:
	pass


func _process(delta: float) -> void:
	if not _picture.is_visible_in_tree():
		return
	_t += delta
	KitBand.beat += delta * BPM / 60.0
	_push_t += delta
	var k := smoothstep(0.0, 1.0, clampf(_push_t / _push_seconds, 0.0, 1.0))
	_cam.look_at_from_position(_from + _push * k + Vector3(sin(_t * 0.21) * 0.12, sin(_t * 0.33) * 0.05, 0.0), _look, Vector3.UP)
	for c in _crowd:
		c["left"] = float(c["left"]) - delta
		if float(c["left"]) <= 0.0:
			_next_turn(c)


## Where something in the set shows on the 1920 x 1080 picture.
func on_screen(at: Vector3) -> Vector2:
	return _cam.unproject_position(at)


func _ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 420)
	_shape(plane, _mat(2, GRASS_A, GRASS_B), Vector3(0, -0.04, -60), 0.0, null, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Light part of the way (`k`) from one of the village's times of day to another.
func set_light(from: String, to: String, k: float) -> void:
	var a: Dictionary = LIGHTS[from]
	var b: Dictionary = LIGHTS[to]
	_sun.light_color = (a["sun"] as Color).lerp(b["sun"], k)
	_sun.light_energy = lerpf(a["energy"], b["energy"], k)
	_sun.look_at_from_position((a["pos"] as Vector3).lerp(b["pos"], k), Vector3.ZERO)
	_env.ambient_light_color = (a["ambient"] as Color).lerp(b["ambient"], k)
	_env.ambient_light_energy = lerpf(a["amb_e"], b["amb_e"], k)
	_env.fog_light_color = (a["fog"] as Color).lerp(b["fog"], k)
	_sky_mat.sky_top_color = (a["sky_top"] as Color).lerp(b["sky_top"], k)
	_sky_mat.sky_horizon_color = (a["sky_hor"] as Color).lerp(b["sky_hor"], k)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color
	_sky_mat.ground_bottom_color = _env.fog_light_color
	for lamp in _lamp_lights:
		lamp.light_energy = lerpf(a["lamp"], b["lamp"], k)
		lamp.visible = lamp.light_energy > 0.0


## Pip in the set, `tall` metres high.
func _add_pip(tall := 1.15) -> void:
	_pip = PIP_MODEL.instantiate() as Node3D
	add_child(_pip)
	var hull := ShaderMaterial.new()
	hull.shader = PIP_HULL
	hull.set_shader_parameter("thickness", 0.022)
	for mi: MeshInstance3D in _pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = PIP_TOON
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
	_pip.scale = Vector3.ONE * 0.26 * tall / 1.15
	PipFace.wake(_pip)
	pip_does("pip_idle")


func pip_does(clip: String) -> void:
	_pip_anim.play(clip, 0.2)
	_pip_anim.speed_scale = PipLoops.beat(clip)


func pip() -> Node3D:
	return _pip


# --- The village --------------------------------------------------------------------------------------------------

const STAGE_AT := Vector3(0.0, 0.0, -6.2)
const STAGE_SIZE := Vector3(5.0, 5.0, 0.8)   # width, depth, height
const SEAT := Vector3(1.0, 0.0, 2.7)

func _village() -> void:
	_cyl(24.0, 0.06, _mat(3, DIRT_A, DIRT_B), Vector3(0, -0.03, -1.0), null, false, 48)
	_cyl(11.5, 0.06, _mat(1, COBBLE_A, COBBLE_B), Vector3(0, -0.01, -4.2), null, false, 48)
	var stand := Bandstand.STANDS[0].duplicate()
	Bandstand.build(self, stand, STAGE_SIZE, STAGE_AT, 0.0)
	# the houses round the green: file, x, z, height, turned to face the middle
	for h: Array in [["inn", -9.5, -14.5, 7.4], ["single", 8.8, -15.0, 6.4], ["shop", -14.6, -6.6, 5.6], ["shop", 14.8, -7.4, 5.8],
			["single", -20.0, -19.0, 6.6], ["stilt", 19.0, -21.0, 6.6], ["inn", 1.5, -29.0, 7.6], ["single", -9.0, -33.0, 6.2], ["shop", 13.0, -34.0, 5.8],
			["stilt", -24.0, -36.0, 6.6], ["single", 27.0, -37.0, 6.4]]:
		var at := Vector3(h[1], 0.0, h[2])
		_piece(H + String(h[0]) + ".glb", at, rad_to_deg(atan2(-at.x, 2.0 - at.z)), 0.0, h[3], Color.WHITE, 0.05)
	for l: Array in [[-4.3, -9.6], [4.3, -9.6], [-7.4, -3.4], [7.4, -3.4], [-8.6, 2.2], [8.8, 1.4]]:
		_lamp(Vector3(l[0], 0.0, l[1]))
	_build_bunting()
	for s: Array in [[-8.6, -8.0, 45.0, "stall-red"], [8.9, -8.2, -45.0, "stall-green"]]:
		_piece(T + String(s[3]) + ".glb", Vector3(s[0], 0.0, s[1]), float(s[2]) + 90.0, 2.7, 0.0, Color.WHITE, 0.04)
		var turn := Basis(Vector3.UP, deg_to_rad(s[2]))
		for k in 2:
			_piece(PROPS + ["apple_basket", "fruit_stack", "ice_cream_tub", "apple_basket"][k + (2 if s[0] > 0.0 else 0)] + ".glb",
					Vector3(s[0], 0.0, s[1]) + turn * Vector3(-0.55 + 1.1 * k, 1.0, 0.4), s[2], 0.0, 0.5, Color.WHITE, 0.02)
	_trees(70, 24.0, 75.0, 0.0)
	for i in 16:
		var a := PI + PI * i / 15.0
		_piece(T + "hedge.glb", Vector3(cos(a) * 12.7, 0.0, -1.0 + sin(a) * 12.4), rad_to_deg(-a), 1.6, 0.0, Color.WHITE, 0.03)
	_hills()
	for c: Array in BAND:
		var player := _someone(c, STAGE_AT + Vector3((c[0] as Vector2).x, STAGE_SIZE.z, (c[0] as Vector2).y), 0.0)
		player.instrument = c[4]
		player.action = "idle"
	var leader := _someone([Vector2.ZERO, "fennick", "", 1.1], STAGE_AT + Vector3(0.0, STAGE_SIZE.z, 1.0), 0.0)
	_crowd.append({"node": leader, "mood": "leader", "at": 0, "left": 0.0})
	for i in CROWD.size():
		var c: Array = CROWD[i]
		var at := Vector3((c[0] as Vector2).x, 0.0, (c[0] as Vector2).y)
		var to := Vector3(0.0, 0.0, -2.6) - at
		var who := _someone(c, at, atan2(to.x, to.z))
		if c[1] == "mistle":
			who.lift = 0.5
		_crowd.append({"node": who, "mood": c[4], "at": i, "left": _rng.randf() * 2.0})
	_piece("res://assets/props_cc0/polyhaven/painted_wooden_stool/painted_wooden_stool.gltf", SEAT, 25.0, 0.0, 0.5, Color.WHITE, 0.02)
	_blob(SEAT, 0.35)
	_add_pip()
	_pip.position = Vector3(-10.5, 0.0, 3.6)
	_from = Vector3(0.0, 3.1, 11.2)
	_look = Vector3(0.0, 0.7, -2.2)
	_push = Vector3(0.0, -0.6, -2.0)
	_push_seconds = 45.0
	set_light("golden", "dusk", 0.0)


func _someone(c: Array, at: Vector3, turn: float) -> KitCreature:
	var who := KitCreature.new()
	who.creature = c[1]
	who.skin = c[2]
	who.height = c[3]
	who.action = "idle"
	who.walking = true
	who.position = at
	who.rotation.y = turn
	add_child(who)
	_blob(at, float(c[3]) * 0.5)
	return who


## The next thing on somebody's list, begun with a little blend. A creature that can't do it just stays as it is.
func _next_turn(c: Dictionary) -> void:
	var who := c["node"] as KitCreature
	var list: Array = MOODS[c["mood"]]
	c["at"] = int(c["at"]) + 1
	var turn: Array = list[int(c["at"]) % list.size()]
	c["left"] = float(turn[1]) * _rng.randf_range(0.8, 1.3)
	if not who.can_dance():
		return
	if String(turn[0]).begins_with("dance"):
		who.dance(SharedClips.DANCES.keys().find(turn[0]), KitBand.beat, BPM)
	else:
		who.play_clip(turn[0])
		c["left"] = maxf(float(c["left"]), who.clip_length())
	_go_round(who)


## Keeps a one-shot clip going round until the next turn.
func _go_round(who: KitCreature) -> void:
	for player: AnimationPlayer in who.find_children("*", "AnimationPlayer", true, false):
		if player.current_animation != "":
			player.get_animation(player.current_animation).loop_mode = Animation.LOOP_LINEAR


## Pip comes along the front of the crowd to the stool they saved.
func take_the_seat() -> void:
	var walk := create_tween()
	var to := SEAT + Vector3(-0.55, 0.0, 0.25)
	_pip.rotation.y = atan2(to.x - _pip.position.x, to.z - _pip.position.z)
	pip_does("pip_walk")
	walk.tween_property(_pip, "position", to, 5.2)
	walk.tween_callback(pip_does.bind("pip_idle"))
	walk.tween_property(_pip, "rotation:y", PI - 0.5, 0.4)
	walk.tween_callback(_greet)


## Everybody turns to him and waves, one after another, except the one who is stamping and hasn't noticed anybody.
func _greet() -> void:
	for i in _crowd.size():
		var c := _crowd[i]
		if c["mood"] == "grump":
			continue
		var who := c["node"] as KitCreature
		var to := _pip.position - who.position
		c["left"] = 7.0 + i * 0.15
		var turn := create_tween()
		turn.tween_interval(i * 0.13)
		turn.tween_property(who, "rotation:y", who.rotation.y + angle_difference(who.rotation.y, atan2(to.x, to.z)), 0.5)
		if who.can_dance():
			turn.tween_callback(func() -> void:
				who.play_clip("wave")
				_go_round(who))


# --- The road -----------------------------------------------------------------------------------------------------

func _road() -> void:
	var strip := PlaneMesh.new()
	strip.size = Vector2(4.4, 170.0)
	strip.subdivide_depth = 20
	_shape(strip, _mat(3, DIRT_A, DIRT_B), Vector3(0, 0.0, -72.0), 0.0, null, false)
	# the marsh on both sides, black water with the sky in it
	for w: Array in [[-13.0, -10.0, 17.0, 34.0], [15.0, -16.0, 21.0, 40.0], [-20.0, -52.0, 30.0, 40.0], [21.0, -62.0, 32.0, 44.0]]:
		var pool := PlaneMesh.new()
		pool.size = Vector2(w[2], w[3])
		_shape(pool, _mat(6, Color("1d2a52"), Color("7a6a9c")), Vector3(w[0], -0.015, w[1]), 0.0, null, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clumps: Array[ArrayMesh] = []
	for k in 3:
		var clump := Node3D.new()
		for i in 7:
			var rush := KitForms.bulrush(_rng.randf_range(0.75, 1.5), i % 2 == 0, 0.0)
			rush.position = Vector3(_rng.randf_range(-0.45, 0.45), 0.0, _rng.randf_range(-0.3, 0.3))
			rush.rotation = Vector3(0.0, _rng.randf() * TAU, 0.0)
			clump.add_child(rush)
		clumps.append(KitForms.baked(clump))
	for i in 46:   # rushes along the edges
		var stand := MeshInstance3D.new()
		stand.mesh = clumps[i % 3]
		stand.position = Vector3((-1.0 if i % 2 == 0 else 1.0) * _rng.randf_range(3.6, 6.4), 0.0, 5.5 - i * 1.5)
		stand.rotation.y = _rng.randf() * TAU
		stand.scale = Vector3(0.65, 1.0, 0.65) * _rng.randf_range(0.8, 1.3)
		add_child(stand)
	for i in POSTS:
		var side := -1.0 if i % 2 == 0 else 1.0
		_road_lamp(Vector3(side * 2.75, 0.0, 1.2 - i * 4.4))
	for h: Array in [["stilt", -15.0, -24.0, 30.0], ["hut", 16.0, -30.0, -40.0], ["stilt", 20.0, -46.0, -30.0], ["hut", -21.0, -44.0, 40.0], ["stilt", -13.0, -62.0, 20.0], ["single", 13.5, -66.0, -20.0]]:
		_piece(H + String(h[0]) + ".glb", Vector3(h[1], 0.0, h[2]), h[3], 0.0, 5.6, Color.WHITE, 0.05)
		var glow := _halo(Color(1.0, 0.68, 0.32), 5.0)
		glow.position = Vector3(h[1], 2.6, h[2]) + Vector3(-signf(h[1]) * 1.6, 0.0, 2.6)
		glow.modulate.a = 0.0
		add_child(glow)
		_windows.append(glow)
	_trees(80, 20.0, 95.0, 9.0)
	_hills()
	_stars()
	_marsh_lights()
	if TaleSky.sea_answer() != "":   # the town he is off to, as she had it
		var sea := TaleSky.tidesend(26.0)
		sea.position = Vector3(20.0, -1.0, -128.0)
		add_child(sea)
	_add_pip()
	firefly = Firefly3D.new()
	firefly.follow_story = false
	firefly.embodied = true
	add_child(firefly)
	walk_to(0.06)
	_from = Vector3(0.35, 1.75, 9.6)
	_look = Vector3(0.0, 1.55, -6.0)
	_push = Vector3(-0.3, 0.25, -3.0)
	_push_seconds = 34.0
	set_light("bluehour", "bluehour", 0.0)


func _road_lamp(at: Vector3) -> void:
	_piece(T + "lantern.glb", at, 0.0, 0.0, 3.1, Color(1.0, 0.95, 0.85), 0.03)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("3a3040")
	paint.emission_enabled = true
	paint.emission = Color("ffae4e")
	paint.emission_energy_multiplier = 0.0
	_cyl(0.46, 0.5, paint, at + Vector3(0, 2.65, 0), null, false, 8)
	var light := OmniLight3D.new()
	light.position = at + Vector3(-signf(at.x) * 1.1, 2.1, 0.3)
	light.omni_range = 8.5
	light.light_color = Color("ffb25c")
	light.light_energy = 0.0
	add_child(light)
	var halo := _halo(Color(1.0, 0.66, 0.28), 3.4)
	halo.position = at + Vector3(0, 2.85, 0)
	halo.modulate.a = 0.0
	add_child(halo)
	_road_lamps.append({"light": light, "bulb": paint, "halo": halo})


## How lit lamp `i` is: 0 out, 1 burning (a touch over as it catches). Nearest first.
func light_lamp(amount: float, i: int) -> void:
	var lamp := _road_lamps[i]
	(lamp["light"] as OmniLight3D).light_energy = 3.6 * maxf(amount, 0.0)
	(lamp["bulb"] as StandardMaterial3D).emission_energy_multiplier = 0.95 * maxf(amount, 0.0)
	(lamp["halo"] as Sprite3D).modulate.a = 0.62 * clampf(amount, 0.0, 1.0)


func light_windows(amount: float) -> void:
	for w in _windows:
		(w as Sprite3D).modulate.a = 0.55 * amount


## Pip and Firefly `far` down the road: 0 at our feet, 1 nearly out of sight.
func walk_to(far: float) -> void:
	_pip.position = Vector3(sin(far * 9.0) * 0.25, 0.0, lerpf(ROAD_NEAR, ROAD_FAR, far))
	firefly.position = _pip.position + Vector3(0.75 + sin(_t * 1.7) * 0.12, 1.35 + sin(_t * 2.9) * 0.1, 0.1)


## Which way he faces: away down the road, or back to us.
func face(away: bool) -> void:
	_pip.rotation.y = PI if away else 0.0


func show_walkers(on: bool) -> void:
	_pip.visible = on
	firefly.visible = on


func _halo(colour: Color, wide: float) -> Sprite3D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.16, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(colour.lightened(0.5), 0.9), Color(colour, 0.5), Color(colour, 0.14), Color(colour, 0.0)])
	var soft := GradientTexture2D.new()
	soft.gradient = grad
	soft.width = 128
	soft.height = 128
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var s := Sprite3D.new()
	s.texture = soft
	s.pixel_size = wide / 128.0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


# --- Both ---------------------------------------------------------------------------------------------------------

## Trees behind and at the sides, from `near` metres out to `far`. `lane` metres each side of the middle stay clear.
func _trees(n: int, near: float, far: float, lane: float) -> void:
	for i in n:
		var a := _rng.randf_range(PI * 0.98, PI * 2.02)
		var r := _rng.randf_range(near, far)
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var size := _rng.randf_range(5.0, 8.5)
		if absf(at.x) < lane:
			continue
		_piece(T + ["tree-high-round", "tree", "tree-crooked"][_rng.randi() % 3] + ".glb", at, _rng.randf() * 360.0, 0.0, size,
				Color.WHITE.lerp(Color(0.95, 1.0, 0.5), 0.6 + _rng.randf() * 0.4), 0.06)


func _hills() -> void:
	for i in 9:
		var cone := CylinderMesh.new()
		cone.top_radius = 6.0
		cone.bottom_radius = 38.0
		cone.height = _rng.randf_range(12.0, 22.0)
		cone.radial_segments = 14
		_shape(cone, _mat(0, Color("5f8f9a"), Color.WHITE, 1.0, 0.1), Vector3(-130 + i * 32.0, cone.height / 2.0 - 2.0, -165 - _rng.randf() * 30.0),
				0.0, null, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _stars() -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = dot
	many.instance_count = 240
	for i in many.instance_count:
		var at := Vector3(_rng.randf_range(-190.0, 190.0), _rng.randf_range(24.0, 135.0), -230.0)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI / 4.0).scaled(Vector3.ONE * _rng.randf_range(0.25, 0.75)), at))
	var sky := MultiMeshInstance3D.new()
	sky.multimesh = many
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.disable_fog = true
	white.albedo_color = Color(1.0, 0.97, 0.88)
	sky.material_override = white
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	var ball := SphereMesh.new()
	ball.radius = 9.0
	ball.height = 18.0
	var moon := _shape(ball, white, Vector3(-126.0, 70.0, -225.0), 0.0, null, false)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := _halo(Color(0.75, 0.8, 1.0), 74.0)
	ring.position = moon.position + Vector3(0, 0, 2)
	ring.modulate.a = 0.4
	add_child(ring)


## Small lights wandering over the reeds.
func _marsh_lights() -> void:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13.0, 0.8, 26.0)
	p.position = Vector3(0.0, 1.1, -20.0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.45
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	dot.radial_segments = 6
	dot.rings = 3
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(1.0, 0.93, 0.55)
	dot.material = lit
	p.mesh = dot
	add_child(p)
