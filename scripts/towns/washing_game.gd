class_name WashingGame
extends Node3D
## Get the Washing In (THE-368): a washing line on every floor of the Leaning Fifteen, one stair, and the tide coming in: it floods the street, and a
## wave runs up the building for each floor's washing in turn, lowest first. The town stays where it is (THE-434). Pip runs along
## to grab what hangs there, and a fart gives him a push. Played on the building itself, from the side, with the street cleared (DivideQuest owns it).

signal over(got: int, of: int)       ## `got` is -1 when he left before the end

const BLOCK := "tenement"
const FLOORS := 5
const PER_FLOOR := 5
const RUN := 3.3                     ## metres a second
const PUSH := 7.5                    ## with a fart behind him
const PUSH_TIME := 0.55
const REST := 2.2                    ## seconds before the next push
const REACH := 0.55
const TAKEN_AT: Array[float] = [13.0, 23.0, 33.0, 43.0, 53.0]   ## seconds until a wave has each floor's washing
const BUILDS := 3.0                  ## seconds a wave is seen coming
const FALLS := 0.9                   ## and going back down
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
var _bell := AudioStreamPlayer.new()
var _eye_y := -1.0
var _firefly: Node3D
var _sea := MeshInstance3D.new()    ## the town's own water has a hole in it wherever there is land
var _waves: Array[MeshInstance3D] = []  ## one a floor, out of sight till it is its turn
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
	_let_the_sea_in()
	for a: AudioStreamPlayer in [_sound, _bell]:
		add_child(a)
	_bell.stream = preload("res://assets/audio/places/tide_bell.ogg")
	x = decks[0][1].x + 1.0
	town.set("held", true)
	town.call("race_day", true)
	town.call("say", "")
	_build_words()
	if not folk.quick:
		MinigameLink.start_here(get_tree(), "divide_washing", _left)
		_leave = MinigameLink.leave_button(self)
		_bell.play()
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
			_cloth(hook, f * PER_FLOOR + i)
			washing.append({"floor": f, "x": at, "node": hook})


## Shirts, towels and odd socks.
func _cloth(hook: Node3D, i: int) -> void:
	var colour := CLOTHS[i % CLOTHS.size()]
	var bits: Array[Array] = []
	match i % 3:
		0: bits = [[Vector3(0.46, 0.62, 0.05), Vector3(0, -0.33, 0)], [Vector3(0.86, 0.2, 0.05), Vector3(0, -0.14, 0)]]
		1: bits = [[Vector3(0.62, 0.72, 0.04), Vector3(0, -0.37, 0)], [Vector3(0.63, 0.09, 0.05), Vector3(0, -0.6, 0)]]
		2: bits = [[Vector3(0.16, 0.5, 0.05), Vector3(-0.16, -0.26, 0)], [Vector3(0.28, 0.14, 0.05), Vector3(-0.1, -0.46, 0)], [Vector3(0.16, 0.5, 0.05), Vector3(0.18, -0.26, 0)], [Vector3(0.28, 0.14, 0.05), Vector3(0.24, -0.46, 0)]]
	for k in bits.size():
		var bit: MeshInstance3D = folk._box(bits[k][0], colour.darkened(0.18) if i % 3 == 1 and k == 1 else colour, bits[k][1], Vector3.ZERO, hook)
		bit.visibility_range_end = 0.0
		var bright := StandardMaterial3D.new()   # this side of the building is in the shade all morning, and these are what he's after
		bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bright.albedo_color = (bit.material_override as ShaderMaterial).get_shader_parameter("base_colour")
		bright.next_pass = bit.material_override.next_pass
		bit.material_override = bright


func _let_the_sea_in() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	_sea.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = sin(world.x * 1.9 + TIME * 1.1 + sin(world.z * 3.1 - TIME * 0.7) * 1.4);
	float b = sin(world.z * 5.2 - TIME * 0.9 + sin(world.x * 0.7 + TIME * 0.5) * 1.6);
	float crest = smoothstep(1.55, 1.75, a + b);
	ALBEDO = mix(vec3(0.20, 0.33, 0.31), vec3(0.80, 0.85, 0.72), crest * 0.45);
	ALPHA = 0.84;
}
"""
	_sea.material_override = m
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sea)
	_firefly = DriftLight.glow(3.0, Color("ffcf70"))   # flying beside him, so that he can be found in all that wood
	add_child(_firefly)
	_sea.position = _node.global_transform * Vector3(0, water(), 0)
	_make_the_waves()


## A hump of water as long as each floor's line, which swells up the front of the building.
func _make_the_waves() -> void:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
varying vec2 at;
varying float high;
void vertex() {
	at = UV;
	float hump = pow(sin(UV.y * PI), 1.5) * smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	high = hump;
	float tall = max(length(MODEL_MATRIX[1].xyz), 0.6);   // the sheet is stretched to its height: the ripples stay their own size
	float chop = 0.14 * sin(UV.x * 23.0 + TIME * 5.0) + 0.07 * sin(UV.x * 51.0 - TIME * 8.0);
	VERTEX.y += hump * (1.0 + chop / tall);
}
void fragment() {
	float foam = smoothstep(0.93, 0.995, high + 0.035 * sin(at.x * 61.0 + TIME * 4.0) + 0.02 * sin(at.x * 147.0 - TIME * 3.0));
	ALBEDO = mix(vec3(0.20, 0.36, 0.35), vec3(0.90, 0.94, 0.87), foam);
	ALPHA = mix(0.5, 0.85, foam) * smoothstep(0.0, 0.1, high);
}
"""
	for f in FLOORS:
		var left := LEFT_END[f] - 0.6
		var right: float = decks[f][0].x
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(right - left, 1.6)
		sheet.subdivide_width = 60
		sheet.subdivide_depth = 16
		var wave := MeshInstance3D.new()
		wave.mesh = sheet
		wave.material_override = m
		wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.custom_aabb = AABB(Vector3(-20, -1, -2), Vector3(40, 30, 4))
		wave.visible = false
		add_child(wave)
		wave.global_transform = _node.global_transform * Transform3D(Basis.IDENTITY, Vector3((left + right) * 0.5, water(), decks[f][0].z + OUT + 0.55))
		_waves.append(wave)


## How far up its floor a wave is, 0 to 1.
func swell(f: int) -> float:
	var t := clock / slack() - TAKEN_AT[f]
	if t < -BUILDS or t > FALLS:
		return 0.0
	if t > 0.0:
		return 1.0 - t / FALLS
	var u := 1.0 + t / BUILDS
	return 0.35 * u + 0.65 * u * u * u * u   # it gathers, and then it goes for it


func _show_waves() -> void:
	var sea := water()
	for f in FLOORS:
		var h := swell(f)
		var wave := _waves[f]
		wave.visible = h > 0.0
		if not wave.visible:
			continue
		var top: float = maxf(decks[f][0].y, decks[f][1].y) + HANGS - 0.45   # to the washing's middle
		var at := _node.global_transform.affine_inverse() * wave.global_position
		at.y = sea
		wave.global_position = _node.global_transform * at
		wave.scale.y = maxf(0.01, (top - sea) * h)


func _build_words() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_count = town.call("_words", layer, 46, Rect2(1380, 30, 500, 70))
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var how: Label = town.call("_words", layer, 36, Rect2(260, 900, 1400, 110))
	how.text = "Run along to grab the washing. Up and down take the stairs. Fart for a push."
	var t := how.create_tween()
	t.tween_interval(6.0)
	t.tween_property(how, "modulate:a", 0.0, 0.8)
	_tell()


func _tell() -> void:
	_count.text = "%d of %d in" % [got, washing.size() + got + lost]


func slack() -> float:
	return EASY if MinigameAssist.easy() else 1.0


## How high the sea stands, in the building's own metres: the street floods as the tide comes in, and no further.
func water() -> float:
	var top: float = minf(decks[0][0].y, decks[0][1].y) - 0.3
	return lerpf(-0.4, maxf(top, -0.4), clampf(clock / slack() / TAKEN_AT[FLOORS - 1], 0.0, 1.0))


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
	_tide_takes()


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


func _tide_takes() -> void:
	var gone := false
	for w: Dictionary in washing.duplicate():
		if clock / slack() >= TAKEN_AT[w["floor"]]:
			washing.erase(w)
			lost += 1
			gone = true
			_fly_off(w["node"], Vector3(-1.5 + 0.8 * (lost % 5), 0.2, 6.0), 2.4)
	if gone:
		_tell()
		_play("res://assets/audio/skim/plop.ogg", 0.6)
	if washing.is_empty():
		_done = true


func _fly_off(node: Node3D, by: Vector3, secs: float) -> void:
	if folk.quick:
		node.queue_free()
		return
	var t := node.create_tween().set_parallel()
	t.tween_property(node, "position", node.position + _node.global_basis * by, secs)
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
	var t := Time.get_ticks_msec() / 1000.0
	for w in washing:
		(w["node"] as Node3D).rotation.x = 0.10 * sin(t * 2.0 + float(w["x"]))
	_sea.position.y = (_node.global_transform * Vector3(0, water(), 0)).y + 0.05 * sin(t * 2.2)
	_show_waves()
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
