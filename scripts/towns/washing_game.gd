class_name WashingGame
extends Node3D
## Get the Washing In (THE-368): a washing line on every floor of the Leaning Fifteen, one stair, and the wind getting up. It is worst at the top, so
## a gust comes for each floor's washing in turn, highest first, and Pip works his way down (wind in place of a tide: the user, 2027-01-01,
## "Wind threatening to blow her washing away works logically"). He runs along to grab what hangs there, and a fart gives him a push. Played on the building itself, from the side, with the street cleared (DivideQuest owns it).

signal over(got: int, of: int)       ## `got` is -1 when he left before the end

const BLOCK := "tenement"
const FLOORS := 5
const PER_FLOOR := 5
const RUN := 3.3                     ## metres a second
const PUSH := 7.5                    ## with a fart behind him
const PUSH_TIME := 0.55
const REST := 2.2                    ## seconds before the next push
const REACH := 0.55
const TAKEN_AT: Array[float] = [53.0, 43.0, 33.0, 23.0, 13.0]   ## seconds until a gust has each floor's washing
const BUILDS := 4.0                  ## seconds a gust is seen and heard coming
const FALLS := 1.2                   ## and dying down
const BREEZE := 0.10                 ## what there is of it the rest of the time
const AGAINST := 0.35                ## how much of his speed a full gust takes when he runs into it, and
const ALONG := 0.25                  ## how much it gives him the other way
const EASY := 1.4                    ## times as long, in easy mode
const LEFT_END: Array[float] = [-1.9, -3.9, -3.9, -2.4, -2.8]  ## a bath on the fourth floor and a telescope on the fifth
const HANGS := 1.95                  ## the line, over the boards
const OUT := 0.85                    ## and outside the rail, in the sun
const ROOM := 12.5                   ## metres from the building to the camera
const CLOTHS: Array[Color] = [Color("e8402f"), Color("fffaf0"), Color("ffc42e"), Color("fffaf0"), Color("3fa9d6"), Color("ff8fb0"), Color("fffaf0")]

var town: Node3D
var folk: DivideFolk
var got := 0
var lost := 0
var clock := 0.0
var going := false
var floor_at := 0
var x := 0.0
var push := 0.0
var rest := 0.0
var decks: Array[Array] = []         ## [the end by the stair, the far end] of each floor, in the building's own metres
var stairs: Array[PackedVector3Array] = []   ## from each floor to the next
var washing: Array[Dictionary] = []  ## {floor, x, node}
var _climb := -1.0                   ## metres along a stair, -1 on a deck
var _stair := 0
var _up := true
var _node: Node3D
var _look: Node3D
var _anim: AnimationPlayer
var _gait := ""
var _pip_was := Vector3.ZERO
var _fov_was := 46.0
var _count: Label
var _sound := AudioStreamPlayer.new()
var _wind := AudioStreamPlayer.new()
var _eye_y := -1.0
var _firefly: Node3D
var _gusts: Array[Dictionary] = []   ## one a floor: {"streaks", "leaves"}
var _leave: CanvasLayer
var _done := false


func _init(for_town: Node3D, with_folk: DivideFolk) -> void:
	town = for_town
	folk = with_folk
	name = "WashingGame"
	process_priority = 5   # after the town


func _ready() -> void:
	_node = folk._blocks[BLOCK]["node"]
	var home := _node.global_transform.affine_inverse()
	_read_the_building(folk._blocks[BLOCK]["trail"], home)
	_look = (town.get("pip") as TownWalker).look
	_anim = town.get("_anim")
	_pip_was = (town.get("pip") as TownWalker).position
	_fov_was = (town.get("cam") as Camera3D).fov
	_hang_it_up()
	_make_the_wind()
	for a: AudioStreamPlayer in [_sound, _wind]:
		a.bus = GameSettings.bus("Effects")
		add_child(a)
	_wind.stream = preload("res://assets/audio/places/wind.ogg").duplicate()
	(_wind.stream as AudioStreamOggVorbis).loop = true
	floor_at = FLOORS - 1
	x = decks[floor_at][0].x
	town.set("held", true)
	town.call("race_day", true)
	town.call("say", "")
	_build_words()
	if not folk.quick:
		MinigameLink.start_here(get_tree(), "divide_washing", _left)
		_leave = MinigameLink.leave_button(self)
		_wind.volume_db = -30.0
		_wind.play()
		_frame()
	going = true


## The decks and the stair, out of the building's own climbing trail.
func _read_the_building(trail: PackedVector3Array, home: Transform3D) -> void:
	var climb := PackedVector3Array()
	for i in trail.size():
		var p := home * trail[i]
		if i > 0:
			var q := home * trail[i - 1]
			if absf(p.x - q.x) > 5.0:   # along a deck
				if p.x < q.x and i > 3:   # out from the stair's head
					climb.append(q)
					stairs.append(climb)
					decks.append([q, p])
					climb = PackedVector3Array()
				elif decks.is_empty():
					decks.append([p, q])
			if decks.size() == FLOORS:
				return
		if not decks.is_empty() and p.x > 4.0:
			climb.append(p)


func _spot(f: int, at_x: float) -> Vector3:
	var a: Vector3 = decks[f][0]
	var b: Vector3 = decks[f][1]
	return a.lerp(b, inverse_lerp(a.x, b.x, at_x))


func _hang_it_up() -> void:
	for f in FLOORS:
		var left := LEFT_END[f] + 0.5
		var right: float = decks[f][0].x - 1.2
		var mid := _spot(f, (left + right) * 0.5) + Vector3(0, HANGS + 0.02, OUT)
		var rope: Node3D = folk._box(Vector3(right - left + 0.8, 0.03, 0.03), Color("cbb58c"), _node.global_transform * mid, Vector3(0, _node.global_rotation.y, 0), self)
		rope.set("visibility_range_end", 0.0)
		for i in PER_FLOOR:
			var at := lerpf(left, right, i / float(PER_FLOOR - 1))
			var hook := Node3D.new()
			add_child(hook)
			hook.global_transform = _node.global_transform * Transform3D(Basis.IDENTITY, _spot(f, at) + Vector3(0, HANGS, OUT))
			washing.append({"floor": f, "x": at, "node": hook, "mats": _cloth(hook, f * PER_FLOOR + i), "bend": 0.0})


## Shirts, towels and odd socks, soft enough to stream out in the wind. Returns their materials, whose `bend` is how far out.
func _cloth(hook: Node3D, i: int) -> Array[ShaderMaterial]:
	var colour := CLOTHS[i % CLOTHS.size()]
	var bits: Array[Array] = []
	match i % 3:
		0: bits = [[Vector3(0.46, 0.62, 0.05), Vector3(0, -0.33, 0)], [Vector3(0.86, 0.2, 0.05), Vector3(0, -0.14, 0)]]
		1: bits = [[Vector3(0.62, 0.72, 0.04), Vector3(0, -0.37, 0)], [Vector3(0.63, 0.09, 0.05), Vector3(0, -0.6, 0)]]
		2: bits = [[Vector3(0.16, 0.5, 0.05), Vector3(-0.16, -0.26, 0)], [Vector3(0.28, 0.14, 0.05), Vector3(-0.1, -0.46, 0)], [Vector3(0.16, 0.5, 0.05), Vector3(0.18, -0.26, 0)], [Vector3(0.28, 0.14, 0.05), Vector3(0.24, -0.46, 0)]]
	var mats: Array[ShaderMaterial] = []
	for k in bits.size():
		var size: Vector3 = bits[k][0]
		var box := BoxMesh.new()
		box.size = size
		box.subdivide_height = 7
		box.subdivide_width = 3
		var bit := MeshInstance3D.new()
		bit.mesh = box
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.custom_aabb = AABB(Vector3(-1.2, -1.2, -0.6), Vector3(2.4, 2.4, 1.2))
		hook.add_child(bit)
		var fill := ShaderMaterial.new()   # unshaded: this side of the building is in the shade all morning, and these are what he's after
		fill.shader = _shader("cull_back", "")
		var ink := ShaderMaterial.new()
		ink.shader = _shader("cull_front", "h += NORMAL * 0.018;")
		fill.next_pass = ink
		fill.set_shader_parameter("colour", colour.darkened(0.18) if i % 3 == 1 and k == 1 else colour)
		ink.set_shader_parameter("colour", Color(0.13, 0.09, 0.08))
		for m: ShaderMaterial in [fill, ink]:
			m.set_shader_parameter("hangs", bits[k][1])
			m.set_shader_parameter("own", i * 1.7)
			mats.append(m)
		bit.material_override = fill
	return mats


static var _shaders := {}

## Everything is turned about the peg, and the further down the cloth the more it ripples.
static func _shader(cull: String, more: String) -> Shader:
	if not _shaders.has(cull):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, shadows_disabled, %s;
uniform vec3 colour : source_color;
uniform vec3 hangs;
uniform float own;
uniform float bend;   // 0 hanging down, 1 straight out
void vertex() {
	vec3 h = VERTEX + hangs;
	%s
	float down = max(-h.y, 0.0);
	float turn = -1.45 * bend + (0.05 + 0.42 * bend) * down * sin(TIME * mix(2.0, 15.0, bend) - down * 7.0 + own);
	h.z += 0.16 * bend * down * sin(TIME * 11.0 - down * 9.0 + own * 2.0);
	VERTEX = vec3(h.x * cos(turn) - h.y * sin(turn), h.x * sin(turn) + h.y * cos(turn), h.z);
}
void fragment() { ALBEDO = colour; }
""" % [cull, more]
		_shaders[cull] = sh
	return _shaders[cull]


## Streaks along each floor, and leaves in them.
func _make_the_wind() -> void:
	_firefly = DriftLight.glow(3.0, Color("ffcf70"))   # flying beside him, so that he can be found in all that wood
	add_child(_firefly)
	if folk.quick:
		return
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float gust;
uniform float own;
void fragment() {
	float seen = 0.0;
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		float y = 0.14 + 0.18 * k + 0.035 * sin(UV.x * (5.0 + k) + TIME * 1.3 + k * 2.1 + own);
		float at = fract(UV.x * 0.8 + TIME * (0.75 + 0.13 * k) + k * 0.37 + own);
		float along = smoothstep(0.0, 0.12, at) * smoothstep(0.55, 0.12, at);
		seen = max(seen, along * smoothstep(0.016, 0.004, abs(UV.y - y)));
	}
	ALBEDO = vec3(1.0, 0.99, 0.94);
	ALPHA = seen * gust * 0.85 * smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
}
"""
	for f in FLOORS:
		var left := LEFT_END[f] - 2.5
		var right: float = decks[f][0].x + 1.0
		var mid := Vector3((left + right) * 0.5, _spot(f, 0.0).y + HANGS * 0.62, decks[f][0].z + OUT + 0.45)
		var quad := QuadMesh.new()
		quad.size = Vector2(right - left, 2.3)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("own", f * 0.41)
		var streaks := MeshInstance3D.new()
		streaks.mesh = quad
		streaks.material_override = m
		streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streaks.visible = false
		add_child(streaks)
		streaks.global_transform = _node.global_transform * Transform3D(Basis.IDENTITY, mid)
		_gusts.append({"streaks": streaks, "leaves": _leaves(_node.global_transform * Transform3D(Basis.IDENTITY, Vector3(right, mid.y, mid.z)), right - left)})


func _leaves(at: Transform3D, far: float) -> CPUParticles3D:
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.27, 0.13)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	leaf.material = m
	var p := CPUParticles3D.new()
	p.mesh = leaf
	p.amount = 22
	p.emitting = false
	p.local_coords = true
	p.lifetime = far / 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 1.0, 0.25)
	p.direction = Vector3.LEFT
	p.spread = 7.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 9.0
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.particle_flag_rotate_y = true
	var shades := Gradient.new()
	shades.set_color(0, Color("c8742c"))
	shades.set_color(1, Color("8a9a3a"))
	p.color_initial_ramp = shades
	add_child(p)
	p.global_transform = at
	return p


## How hard it is blowing along a floor, 0 to 1.
func gust(f: int) -> float:
	var t := clock / slack() - TAKEN_AT[f]
	if t < -BUILDS or t > FALLS:
		return BREEZE
	if t > 0.0:
		return lerpf(1.0, BREEZE, t / FALLS)
	var u := 1.0 + t / BUILDS
	return BREEZE + (1.0 - BREEZE) * (0.55 * u + 0.45 * u * u * u)   # it gets up, and then it goes for it


func _show_wind(delta: float) -> void:
	var most := 0.0
	for f in FLOORS:
		var g := gust(f)
		most = maxf(most, g)
		var blows := g > BREEZE + 0.02
		var streaks: MeshInstance3D = _gusts[f]["streaks"]
		streaks.visible = blows
		(streaks.material_override as ShaderMaterial).set_shader_parameter("gust", smoothstep(BREEZE, 0.6, g))
		(_gusts[f]["leaves"] as CPUParticles3D).emitting = blows
	for w in washing:
		w["bend"] = lerpf(w["bend"], gust(w["floor"]), minf(1.0, delta * 5.0))
		for m: ShaderMaterial in w["mats"]:
			m.set_shader_parameter("bend", w["bend"])
	_wind.volume_db = lerpf(_wind.volume_db, lerpf(-24.0, -3.0, most), minf(1.0, delta * 4.0))
	_wind.pitch_scale = lerpf(0.9, 1.25, most)


func _build_words() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_count = town.call("_words", layer, 46, Rect2(1380, 30, 500, 70))
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var how: Label = town.call("_words", layer, 36, Rect2(260, 900, 1400, 110))
	how.text = "Run along to grab the washing, from the top down. Up and down take the stairs. Fart for a push."
	var t := how.create_tween()
	t.tween_interval(6.0)
	t.tween_property(how, "modulate:a", 0.0, 0.8)
	_tell()


func _tell() -> void:
	_count.text = "%d of %d in" % [got, washing.size() + got + lost]


func slack() -> float:
	return EASY if MinigameAssist.easy() else 1.0


func _physics_process(delta: float) -> void:
	if not going or folk.quick:
		return
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	play(stick, Input.is_action_just_pressed("fart"), delta)
	_show(delta)
	if _done:
		_finish()


## One step of the game itself. `stick`: right and down are positive.
func play(stick: Vector2, fart: bool, delta: float) -> void:
	if _done:
		return
	clock += delta
	push = maxf(0.0, push - delta)
	rest = maxf(0.0, rest - delta)
	if fart and rest <= 0.0:
		push = PUSH_TIME
		rest = REST
		if not folk.quick:
			folk.puff(0.7)
	var speed := PUSH if push > 0.0 else RUN
	if _climb >= 0.0:
		_on_the_stair(stick, speed * delta)
	else:
		_on_a_deck(stick, speed * delta)
	_grab()
	_wind_takes()


func _on_a_deck(stick: Vector2, step: float) -> void:
	var by_stair: bool = x > decks[floor_at][0].x - 1.6
	if absf(stick.y) > 0.5 and absf(stick.y) >= absf(stick.x):
		var up := stick.y < 0.0
		if (up and floor_at == FLOORS - 1) or (not up and floor_at == 0):
			return
		if not by_stair or x < decks[floor_at][0].x - 0.05:   # along to the stair first
			x = minf(x + step, decks[floor_at][0].x)
			return
		_take(up)
		return
	if absf(stick.x) > 0.2:
		var g := gust(floor_at)
		step *= 1.0 - AGAINST * g if stick.x > 0.0 else 1.0 + ALONG * g
		x = clampf(x + signf(stick.x) * step, LEFT_END[floor_at], decks[floor_at][0].x)


func _take(up: bool) -> void:
	_up = up
	_stair = floor_at if up else floor_at - 1
	_climb = 0.0 if up else _long(stairs[_stair])


static func _long(path: PackedVector3Array) -> float:
	var all := 0.0
	for i in range(1, path.size()):
		all += path[i].distance_to(path[i - 1])
	return all


## He keeps going the way he set off, unless he is told to turn round.
func _on_the_stair(stick: Vector2, step: float) -> void:
	if absf(stick.y) > 0.5:
		_up = stick.y < 0.0
	_climb += step * 1.15 * (1.0 if _up else -1.0)
	var long := _long(stairs[_stair])
	if _climb >= long or _climb <= 0.0:
		floor_at = _stair + 1 if _climb >= long else _stair
		_climb = -1.0
		x = decks[floor_at][0].x


func _at() -> Vector3:
	if _climb < 0.0:
		return _spot(floor_at, x)
	var left := _climb
	var path := stairs[_stair]
	for i in range(1, path.size()):
		var d := path[i].distance_to(path[i - 1])
		if left <= d:
			return path[i - 1].lerp(path[i], left / maxf(d, 0.001))
		left -= d
	return path[-1]


func _grab() -> void:
	if _climb >= 0.0:
		return
	for w: Dictionary in washing.duplicate():
		if w["floor"] == floor_at and absf(float(w["x"]) - x) < REACH:
			washing.erase(w)
			got += 1
			_tell()
			_play("res://assets/audio/pokes/pop.ogg", 0.8 + 0.03 * got)
			_fly_off(w["node"], Vector3(0, 0.5, 0.5), 0.25)
	if washing.is_empty():
		_done = true


func _wind_takes() -> void:
	var gone := false
	for w: Dictionary in washing.duplicate():
		if clock / slack() >= TAKEN_AT[w["floor"]]:
			washing.erase(w)
			lost += 1
			gone = true
			_fly_off(w["node"], Vector3(-11.0 - 1.3 * (lost % 5), 2.5 + 0.9 * (lost % 3), 2.0), 1.7, true)
	if gone:
		_tell()
		_play("res://assets/audio/places/flutter.ogg", 0.8)
	if washing.is_empty():
		_done = true


func _fly_off(node: Node3D, by: Vector3, secs: float, tumbling := false) -> void:
	if folk.quick:
		node.queue_free()
		return
	var t := node.create_tween().set_parallel()
	t.tween_property(node, "position", node.position + _node.global_basis * by, secs)
	if tumbling:
		t.tween_method(func(k: float) -> void: node.rotation = Vector3(k * 5.0, _node.global_rotation.y, k * 7.0), 0.0, 1.0, secs)
	t.tween_property(node, "scale", Vector3.ONE * 0.05, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.chain().tween_callback(node.queue_free)


func _play(file: String, pitch := 1.0) -> void:
	if folk.quick:
		return
	_sound.stream = load(file)
	_sound.pitch_scale = pitch
	_sound.play()


# --- What it looks like -----------------------------------------------------------------------------------------------------------------

func _show(delta: float) -> void:
	var pip: TownWalker = town.get("pip")
	var to := _node.global_transform * _at()
	var went := Vector2(to.x - pip.position.x, to.z - pip.position.z)
	var moving := went.length() > 0.004
	pip.position = to
	_firefly.position = to + _node.global_basis * Vector3(-0.5, 1.25, -0.35)
	_look.position.y = 0.0
	if moving:
		_look.rotation.y = lerp_angle(_look.rotation.y, atan2(went.x, went.y), minf(1.0, delta * 16.0))
	else:
		_look.rotation.y = lerp_angle(_look.rotation.y, _node.global_rotation.y, minf(1.0, delta * 8.0))
	var gait: Array = PipLoops.gait((PUSH if push > 0.0 else RUN) / KartPip.SIZE, true) if moving else ["pip_idle", 1.0]
	if gait[0] != _gait:
		_gait = gait[0]
		_anim.play(_gait)
	_anim.speed_scale = gait[1]
	_show_wind(delta)
	_frame()


## The whole front of the building, square on.
func _frame() -> void:
	var cam: Camera3D = town.get("cam")
	cam.fov = 46.0
	var want := clampf(_at().y + 1.3, 3.2, 8.6)
	_eye_y = want if _eye_y < 0.0 else lerpf(_eye_y, want, 0.05)
	var at := _node.global_transform * Vector3(2.0, _eye_y, 2.3)
	cam.global_transform = Transform3D(Basis.IDENTITY, _node.global_transform * Vector3(2.0, _eye_y + 0.9, 2.3 + ROOM)).looking_at(at, Vector3.UP)


# --- The end of it -----------------------------------------------------------------------------------------------------------------------

func _finish() -> void:
	going = false
	_anim.play("pip_idle")
	var of := got + lost
	MinigameLink.went("great" if got == of else "won" if got * 2 >= of else "low", got)
	await get_tree().create_timer(1.1).timeout
	if is_inside_tree():
		MinigameLink.leave()


func _left() -> void:
	var finished := _done
	_done = true
	going = false
	put_back()
	over.emit(got if finished else -1, got + lost)


## The street and the water as they were.
func put_back() -> void:
	(town.get("cam") as Camera3D).fov = _fov_was
	town.call("race_day", false)
	town.call("_after_tide")
	(town.get("pip") as TownWalker).put(_pip_was + Vector3.UP * 0.05)
	town.set("_gait", "")
	town.set("held", false)
	town.call("_follow", 1.0, true)


func _exit_tree() -> void:
	if going:
		MinigameLink.drop()
