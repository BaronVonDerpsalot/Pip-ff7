class_name LakeLanterns
extends Node3D
## Paper lanterns on Lantern Lake (THE-319). Pip sets one on the water at Lantern Launch and it drifts out to a place of its own,
## where it stays for the rest of the save. From the festival until the morning after, the village's are out there too, some of
## them still setting off when he comes. How-to: docs/recipes/lake-lanterns.md.
##
## All the lanterns are one draw and their light on the water is another, however many there are: no real lights, no shadows.
## Low keeps his own lanterns and drops the glow and the village's. The bobbing is in the shaders, so only a lantern that is
## on its way out costs anything here.

const ID := "lantern_launch"
const FILE := "res://lines/lake_lanterns.txt"
const FLAG := "lake_lanterns"       ## how many he has launched, in the save
const MOST := 40                    ## the paper runs out here
const VILLAGE := 36
const FEST_FROM := "ch:wk_festival"
const FEST_TO := "ch:wk_road"
const SEEN_FROM := 90.0             ## metres from the water's edge at which they stop being drawn
const ALONG := 0.26                 ## radians round the shore from the skimming jetty to where Pip launches
const TALL := 0.5
const APART := 3.2                  ## metres between two resting places
const SKIM_LANE := 8.0              ## kept clear either side of the line the skimmed stones take
const STAGE_CLEAR := 16.0           ## and round a minigame played beside the lake
const SPEED := 0.75                 ## metres a second as one sets off; it slows all the way out
const VILLAGE_EVERY := 3.0          ## seconds between two of the village's setting off
const VILLAGE_OUT := 14             ## how many are already on their way when he first comes
const LOWER_S := 1.3
const WATCH_S := 5.0                ## how long the camera watches it go
const WATCH_LEAST := 1.5            ## he can walk off after this
const MODEL := "float_lantern"
## How brightly they show in each light, by day only just.
const GLOW := {"morning": 0.35, "day": 0.25, "afternoon": 0.3, "golden": 0.55, "dusk": 0.9, "bluehour": 0.95, "night": 1.0, "murk": 1.0}

var entry: Dictionary               ## what Talk finds (Story3D)
var launch := Vector2.ZERO          ## where a lantern meets the water
var stand := Vector2.ZERO           ## where Pip stands
var rests := PackedVector2Array()   ## his lanterns' places, in the order he fills them
var village_rests := PackedVector2Array()

var _host: Node3D
var _lake: Dictionary
var _own := -1                      # how many of his are laid out now
var _ages := {}                     # his lanterns still on their way: number -> seconds afloat
var _village := false
var _fest_t := VILLAGE_OUT * VILLAGE_EVERY
var _village_from := PackedVector2Array()
var _held := -1.0                   # height over the water of the one in his hands, -1 for none
var _light := "?"
var _low := false
var _body := MultiMeshInstance3D.new()
var _shine := MultiMeshInstance3D.new()
var _body_mat := ShaderMaterial.new()
var _shine_mat := ShaderMaterial.new()
var _size := 1.0
var _keel := 0.0


## Puts the launch on the host's first lake. Null (and no lanterns) in a place without one.
static func attach(host: Node3D) -> LakeLanterns:
	if (host.get("lakes") as Array).is_empty():
		return null
	var l := LakeLanterns.new()
	l.name = "LakeLanterns"
	l._host = host
	l._lake = host.lakes[0]
	host.add_child(l)
	return l


static func launched() -> int:
	return int(GameState.get_flag(FLAG, 0))


static func festival_night() -> bool:
	return GameState.get_flag(FEST_FROM) == true and GameState.get_flag(FEST_TO) != true


func _ready() -> void:
	_find_shore()
	_choose_rests()
	_build()
	entry = {"pos": Vector3(launch.x, _host.LAKE_LEVEL, launch.y), "story": ID, "who": "lanterns", "talker": self, "reach": 1.8,
			"stand": Vector3(stand.x, 0.0, stand.y)}
	_host.standing_npcs.append(entry)
	for at: Vector2 in _waiting():
		_host.standing_blockers.append({"c": at, "r": 0.5})


# --- Where things go ----------------------------------------------------------------------------------------------------------

func _find_shore() -> void:
	var c: Vector2 = _lake["c"]
	var turn := ((_lake["shore"] as Vector2) - c).angle() - ALONG
	var out := Vector2.from_angle(turn)
	var r := float(_lake["r"]) * 0.8
	while r < float(_lake["r"]) * 1.3 and _host._ground_y(c.x + out.x * r, c.y + out.y * r) < _host.LAKE_LEVEL - 0.14:
		r += 0.1
	launch = c + out * r
	while r < float(_lake["r"]) * 1.3 and _host._ground_y(c.x + out.x * r, c.y + out.y * r) < _host.LAKE_LEVEL + 0.03:
		r += 0.1
	stand = c + out * maxf(r, launch.distance_to(c) + 1.0)


## The lanterns waiting on the bank: one each side of where he stands.
func _waiting() -> Array[Vector2]:
	var back := (stand - launch).normalized()
	return [stand + back * 0.5 + back.orthogonal() * 1.5, stand + back * 0.9 - back.orthogonal() * 1.6]


## The same places every time, from a fixed seed, so the save only has to hold how many there are.
func _choose_rests() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 319
	var c: Vector2 = _lake["c"]
	var ahead := (c - launch).angle()
	var taken := PackedVector2Array()
	for i in MOST:
		var far := 16.0 + 22.0 * sqrt(float(i) / MOST)
		rests.append(_place(rng, taken, func() -> Vector2:
			return launch + Vector2.from_angle(ahead + rng.randf_range(-1.0, 1.0)) * (far + rng.randf_range(-3.0, 3.0))))
	for i in VILLAGE:
		village_rests.append(_place(rng, taken, func() -> Vector2:
			if i % 2 == 0:   # half of them where he can see them from the launch
				return launch + Vector2.from_angle(ahead + rng.randf_range(-1.1, 1.1)) * rng.randf_range(15.0, 48.0)
			return c + Vector2.from_angle(rng.randf() * TAU) * float(_lake["r"]) * 0.8 * sqrt(rng.randf())))
		var turn := (launch - c).angle() - rng.randf_range(0.12, 0.6)   # further round than Pip, away from the jetty
		_village_from.append(c + Vector2.from_angle(turn) * launch.distance_to(c) * 0.96)


## A free place that `pick` comes up with, and notes it as taken. After enough tries they may lie closer together.
func _place(rng: RandomNumberGenerator, taken: PackedVector2Array, pick: Callable) -> Vector2:
	var at := Vector2.ZERO
	for i in 400:
		at = pick.call()
		var near := APART * (1.0 - i / 800.0)
		if clear_of_games(at) and not Array(taken).any(func(q: Vector2) -> bool: return q.distance_to(at) < near):
			break
	taken.append(at)
	return at


## Whether a lantern may lie there: well in on the water, and out of the way of the skimmed stones and of any game by the lake.
func clear_of_games(p: Vector2) -> bool:
	var c: Vector2 = _lake["c"]
	if p.distance_to(c) > float(_lake["r"]) * 0.82:
		return false
	var shore: Vector2 = _lake["shore"]
	var over := c + (c - shore)
	if Geometry2D.get_closest_point_to_segment(p, shore, over).distance_to(p) < SKIM_LANE:
		return false
	for spot: Dictionary in MinigameSpots.spots():
		if spot.has("stage") and spot.get("host", "") == "place":
			var at: Array = spot["stage"]["at"]
			if Vector2(at[0], at[1]).distance_to(p) < STAGE_CLEAR:
				return false
	return true


# --- What is drawn ------------------------------------------------------------------------------------------------------------

func _build() -> void:
	var scene := (load("res://assets/new_models/%s.glb" % MODEL) as PackedScene).instantiate()
	var part := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := part.mesh
	var skin := mesh.surface_get_material(0) as BaseMaterial3D
	var box := mesh.get_aabb()
	_size = TALL / box.size.y
	_keel = -box.position.y * _size
	_body_mat.shader = preload("res://scripts/lake/lake_lantern.gdshader")
	_body_mat.set_shader_parameter("skin", skin.albedo_texture)
	_shine_mat.shader = preload("res://scripts/lake/lake_lantern_glow.gdshader")
	scene.free()
	for l: Array in [[_body, mesh, _body_mat], [_shine, _glow_mesh(), _shine_mat]]:
		var mi := l[0] as MultiMeshInstance3D
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = l[1]
		mm.instance_count = 2 + MOST + VILLAGE
		mi.multimesh = mm
		mi.material_override = l[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var c: Vector2 = _lake["c"]
		var r := float(_lake["r"]) * 1.1
		mi.custom_aabb = AABB(Vector3(c.x - r, _host.LAKE_LEVEL - 0.5, c.y - r), Vector3(r * 2.0, 3.0, r * 2.0))
		mi.visible = false
		add_child(mi)


## Two cards: one that faces the camera for the halo (UV2.x 0) and one that lies on the water for its light there (1).
func _glow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lies: float in [0.0, 1.0]:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_uv(corner)
			st.set_uv2(Vector2(lies, 0.0))
			st.add_vertex(Vector3(corner.x, 0.0, corner.y))
	return st.commit()


## Lays out every lantern: the two on the bank, then his, then the village's.
func _lay() -> void:
	var left := MOST - _own
	var bank := _waiting()
	for i in 2:
		_put(i, bank[i], 0.0, _host._ground_y(bank[i].x, bank[i].y) - 0.04, 0.6, false)
	var n := 2 if left > 0 else 0
	for i in _own:
		_put_own(i, n + i)
	n += _own
	if _village and not _low:
		for i in VILLAGE:
			_put_village(i, n + i)
		n += VILLAGE
	_body.multimesh.visible_instance_count = n
	_shine.multimesh.visible_instance_count = n


func _put_own(i: int, slot: int) -> void:
	if i == _own - 1 and _held >= 0.0:
		_put(slot, launch, 0.0, _host.LAKE_LEVEL + _held, 1.0, false, i)
		return
	var k := _way(launch, rests[i], _ages.get(i, INF), i)
	_put(slot, Vector2(k.x, k.y), k.z, _host.LAKE_LEVEL, 1.0, false, i)


func _put_village(i: int, slot: int) -> void:
	var k := _way(_village_from[i], village_rests[i], _fest_t - i * VILLAGE_EVERY, i + MOST)
	_put(slot, Vector2(k.x, k.y), k.z, _host.LAKE_LEVEL, 1.0 if _fest_t >= i * VILLAGE_EVERY else 0.0, true, i + MOST)


## Where one is after `age` seconds between two places, and how far along (0 to 1): off at SPEED, slower and slower, wandering a little.
static func _way(from: Vector2, to: Vector2, age: float, seed_: int) -> Vector3:
	var k := 1.0 if is_inf(age) else clampf(age / arrives(from, to), 0.0, 1.0)
	var gone := 1.0 - (1.0 - k) * (1.0 - k)
	var side := (to - from).orthogonal().normalized() * sin(gone * TAU * 0.75 + seed_) * sin(gone * PI) * 1.6
	var p := from.lerp(to, gone) + side
	return Vector3(p.x, p.y, k)


static func arrives(from: Vector2, to: Vector2) -> float:
	return 2.0 * from.distance_to(to) / SPEED


## `loose` is how freely it bobs and wanders (0 on the bank or in his hands), `lit` how brightly it burns; at 0 it isn't there.
func _put(slot: int, p: Vector2, loose: float, y: float, lit: float, village: bool, seed_ := 0) -> void:
	var turn := fposmod(seed_ * 2.399, TAU)
	var size := _size * (1.0 if not village else 0.85 + 0.25 * fposmod(seed_ * 0.618, 1.0)) * (1.0 if lit > 0.0 else 0.0)
	var at := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, y + _keel + 0.04, p.y))
	var own := Color(turn, minf(loose * 6.0, 1.0), lit, 1.0 if village else 0.0)
	for mm: MultiMesh in [_body.multimesh, _shine.multimesh]:
		mm.set_instance_transform(slot, at)
		mm.set_instance_custom_data(slot, own)


# --- Launching ----------------------------------------------------------------------------------------------------------------

func prompt() -> String:
	return "Paper lanterns (launch one)" if launched() < MOST else "Lantern Launch"


func talk(box_top: bool) -> void:
	var n := launched()
	if n >= MOST or n == 0:
		var box := DialogueBox.open(get_tree(), "lantern_none_left" if n >= MOST else "lantern_first", box_top, FILE)
		if box != null:
			await box.finished
		if n >= MOST:
			return
	var out := (launch - stand).normalized()
	var ahead := stand + out * 5.0
	_host._pip.rotation.y = atan2(out.x, out.y)
	_host.set("cam_scene", {"at": Vector3(ahead.x, _host.LAKE_LEVEL + 1.0, ahead.y), "yaw": atan2(-out.x, -out.y),
			"pitch": deg_to_rad(17.0), "dist": 10.0})
	GameState.set_flag(FLAG, n + 1)
	_held = 0.45
	var tween := create_tween()
	tween.tween_interval(0.5)
	tween.tween_property(self, "_held", 0.0, LOWER_S).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_held = -1.0
	_ages[n] = 0.0
	var t := 0.0
	while t < WATCH_S:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		if t > WATCH_LEAST and Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.3:
			break
	_host.set("cam_scene", {})


func _process(delta: float) -> void:
	var pip: Node3D = _host.pip_node()
	if pip == null:
		return
	var from_edge := Vector2(pip.global_position.x, pip.global_position.z).distance_to(_lake["c"]) - float(_lake["r"])
	var low := Quality.current() == Quality.Tier.LOW
	_body.visible = from_edge < SEEN_FROM
	_shine.visible = _body.visible and not low
	# the ones on their way get there whether or not he is watching
	for i: int in _ages.keys():
		_ages[i] += delta
		if _ages[i] > arrives(launch, rests[i]):
			_ages.erase(i)
			_own = -1   # laid out once more, at rest
	if not _body.visible:
		_own = -1
		return
	var light: String = _host.light_now()
	if light != _light:
		_light = light
		for m: ShaderMaterial in [_body_mat, _shine_mat]:
			m.set_shader_parameter("glow", GLOW.get(light, 0.5))
	var village := festival_night()
	var sailing := village and not low and _fest_t < VILLAGE * VILLAGE_EVERY + 200.0
	if sailing:
		_fest_t += delta
	var n := mini(launched(), MOST)
	if n != _own or village != _village or low != _low:
		_own = n
		_village = village
		_low = low
		_lay()
		return
	var first := 2 if _own < MOST else 0
	for i: int in _ages:
		if i < _own:
			_put_own(i, first + i)
	if _held >= 0.0 and _own > 0:
		_put_own(_own - 1, first + _own - 1)
	if sailing:
		for i in VILLAGE:
			_put_village(i, first + _own + i)
