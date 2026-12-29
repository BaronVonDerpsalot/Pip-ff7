class_name MonarchsRec
extends Node3D
## Monarch's Rec (THE-301): the village rec ground past the Old Willow, which is nearly all deep mud, with two ping pong tables
## sunk into it. Two villagers play on one: the ball crosses in real arcs and bounces, somebody misses in the end, it plops
## into the mud and they start another. The other table has gone down at one corner and nobody has picked the bats up.
## Placed by "t": "muddy_rec" (district_3d.gd, `_place`). The mud slows Pip (`slow_at`), squelches under him (PipSounds,
## "mud") and keeps the holes his feet make for a while.

const MUD := preload("res://scripts/rec_mud.gdshader")
const PUDDLE := preload("res://scripts/rec_puddle.gdshader")
const SLOW := 0.52              ## Pip's pace in the deep of it
const RADIUS := 12.6            ## metres, before the edge wanders
const WATER_Y := 0.1            ## metres above the square where the puddles stand
const CELL := 0.5
const STEP_M := 0.5             ## metres between the holes Pip's feet leave
const STEPS := 20               ## as long as the shaders' lists
const STEP_LASTS := 24.0
const AWAKE_M := 45.0           ## further from the camera than this nobody plays

const TABLE := Vector3(2.9, 0.82, 1.6)   ## long, high, wide
const NET_H := 0.17
const PLAY_AT := Vector2(-3.4, -2.6)     ## the table in use, and the one that has sunk
const PLAY_YAW := 7.0
const SUNK_AT := Vector2(4.6, 2.2)
const SUNK_YAW := -28.0
const SIGN_AT := Vector2(1.2, 13.3)
const REACH := 0.62             ## how far behind the table's end a player stands
const BAT_Y := 1.12
const BALL_R := 0.055
const FLY_S := 0.52             ## bat to bounce, and bounce to bat
const RISE_S := 0.34
const SWING_LEAD := 0.34        ## the swing starts this long before the bat meets the ball

const GREEN := Color("2f7a55")
const LINE := Color("f3efe0")
const WOOD := Color("7a5638")
const DARK := Color("4f3726")

var _host: Node3D
var _c := Vector2.ZERO
var _middle_y := 0.0
var _noise := FastNoiseLite.new()
var _edge := FastNoiseLite.new()
var _mud_mat: ShaderMaterial
var _puddle_mat: ShaderMaterial
var _steps: Array[Vector4] = []
var _last_step := Vector2.INF
var _left := false

var _table: Node3D
var _ball: MeshInstance3D
var _bats: Array[Node3D] = []
var _players: Array[Dictionary] = []   # their entries in the chunk's people, left end first
var _anims: Array[AnimationPlayer] = []
var _hands: Array = []                 # [Skeleton3D, bone] of each bat hand
var _z := [0.0, 0.0]                   # where each stands along the table's end, and where the ball will come
var _want_z := [0.0, 0.0]
var _rng := RandomNumberGenerator.new()
var _state := "wait"                   # wait, fly, rise, lost
var _t := 0.0
var _to := 0                           # who the ball is going to
var _left_in_rally := 4
var _swung := false
var _from := Vector3.ZERO
var _bounce := Vector3.ZERO
var _meet := Vector3.ZERO
var rallies := 0                       ## for the probe
var hits := 0


func _init() -> void:
	_noise.seed = 301
	_noise.frequency = 0.17
	_noise.fractal_octaves = 3
	_edge.seed = 77
	_edge.frequency = 0.9


## Builds it round `at` (metres). `host` is the district; bodies and blockers are handed to it like any other placement's.
func setup(host: Node3D, at: Vector2, seed_: int) -> void:
	name = "MonarchsRec"
	_stand_at(host, at)
	_rng.seed = seed_
	_build_mud()
	_table = _build_table(PLAY_AT, PLAY_YAW, Vector3(0.0, 0.0, 1.6), 0.0)
	var sunk := _build_table(SUNK_AT, SUNK_YAW, Vector3(5.0, 0.0, -9.0), -0.2)
	_bat(sunk, Color("b8402f")).transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0.5, 0.0)), Vector3(0.7, TABLE.y + 0.03, 0.35))
	_bat(sunk, Color("35597f")).transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0, -1.1, 0.0)), Vector3(-0.8, TABLE.y + 0.03, -0.3))
	_build_sign()
	_build_planks()
	_build_lost_balls()
	_build_players()


# --- Mud ------------------------------------------------------------------------------------------------------

## The mud's top at a point of the rec (its own metres), above the square's ground. Negative past its edge.
func mud_height(p: Vector2) -> float:
	var a := p.angle()
	var edge := RADIUS + _edge.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0) * 2.2
	var inside := smoothstep(edge, edge - 1.8, p.length())
	return lerpf(-0.08, maxf(0.04, 0.135 + _noise.get_noise_2d(p.x, p.y) * 0.24), inside)


## How far the lawn stands above the middle of the square at `p`: it climbs a little towards the street, and the mud goes with it.
func _lift(p: Vector2) -> float:
	if p.length() < RADIUS * 0.5:
		return 0.0
	return maxf(0.0, _host._ground_y(_c.x + p.x, _c.y + p.y) - _middle_y)


## How much of his pace Pip keeps at `p` (world metres): 1 on firm ground.
func slow_at(p: Vector2) -> float:
	return lerpf(1.0, SLOW, smoothstep(RADIUS + 0.6, RADIUS - 1.4, p.distance_to(_c)))


func is_mud(p: Vector2) -> bool:
	return slow_at(p) < 0.8


## The tops and normals of the mud laid at `_laid_at`: worked out once, while the town's cover is up (`warm`). Over 150 ms if left to the visit.
static var _tops := PackedFloat32Array()
static var _normals := PackedVector3Array()
static var _laid_at := Vector2.INF


## Works the mud out ahead of the visit, for a rec that will be set up at `at`.
static func warm(host: Node3D, at: Vector2) -> void:
	if at == _laid_at:
		return
	var rec := MonarchsRec.new()
	rec._stand_at(host, at)
	_tops.clear()
	_normals.clear()
	var n := int(ceilf((RADIUS + 2.5) / CELL))
	for iz in n * 2 + 1:
		for ix in n * 2 + 1:
			var p := Vector2(ix - n, iz - n) * CELL
			_tops.append(rec.mud_height(p) + rec._lift(p))
			_normals.append(Vector3(rec.mud_height(p - Vector2(0.2, 0)) - rec.mud_height(p + Vector2(0.2, 0)), 0.4,
					rec.mud_height(p - Vector2(0, 0.2)) - rec.mud_height(p + Vector2(0, 0.2))).normalized())
	rec.free()
	_laid_at = at


func _stand_at(host: Node3D, at: Vector2) -> void:
	_host = host
	_c = at
	_middle_y = host.call("_ground_y", at.x, at.y)


func _build_mud() -> void:
	warm(_host, _c)
	var n := int(ceilf((RADIUS + 2.5) / CELL))
	var side := n * 2 + 1
	var verts := PackedVector3Array()
	var index := PackedInt32Array()
	for iz in side:
		for ix in side:
			var p := Vector2(ix - n, iz - n) * CELL
			verts.append(Vector3(p.x, _tops[iz * side + ix], p.y))
	for iz in side - 1:
		for ix in side - 1:
			var k := iz * side + ix
			if maxf(maxf(verts[k].y, verts[k + 1].y), maxf(verts[k + side].y, verts[k + side + 1].y)) < -0.07:
				continue
			index.append_array([k, k + 1, k + side, k + 1, k + side + 1, k + side])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mud_mat = ShaderMaterial.new()
	_mud_mat.shader = MUD
	_mud_mat.set_shader_parameter("water_y", WATER_Y)
	var mud: MeshInstance3D = _host._shape(mesh, _mud_mat, Vector3.ZERO, 0.0, self, false)
	mud.name = "Mud"
	mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the water stops where the mud is still above it, so its own edge never shows
	var rim := PackedVector3Array([Vector3(0, WATER_Y, 0)])
	var ups := PackedVector3Array([Vector3.UP])
	var fan := PackedInt32Array()
	const SIDES := 64
	for i in SIDES:
		var dir := Vector2.from_angle(TAU * i / SIDES)
		var r := RADIUS + 1.5
		while r > 2.0 and mud_height(dir * r) < WATER_Y + 0.015:
			r -= 0.1
		rim.append(Vector3(dir.x * r, WATER_Y, dir.y * r))
		ups.append(Vector3.UP)
		fan.append_array([0, 1 + i, 1 + (i + 1) % SIDES])
	arrays[Mesh.ARRAY_VERTEX] = rim
	arrays[Mesh.ARRAY_NORMAL] = ups
	arrays[Mesh.ARRAY_INDEX] = fan
	var sheet := ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_puddle_mat = ShaderMaterial.new()
	_puddle_mat.shader = PUDDLE
	var water: MeshInstance3D = _host._shape(sheet, _puddle_mat, Vector3.ZERO, 0.0, self, false)
	water.name = "Puddles"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A conversation or a scene has Pip.
func _pip_is_busy() -> bool:
	return _host._story != null and _host._story.busy


## Pip's feet: a hole and a splat every half metre, and the old ones closing up.
func _tread(delta: float) -> void:
	var pip: Node3D = _host.pip_node()
	if pip == null:
		return
	var at := Vector2(pip.global_position.x, pip.global_position.z)
	var changed := not _steps.is_empty()
	var held := _pip_is_busy()   # he may want to look at one for a while (`rec_definition`)
	for i in range(_steps.size() - 1, -1, -1):
		if not held or _steps[i].z < 2.0:   # by 2 s its ring on the water has gone
			_steps[i].z += delta
		if _steps[i].z > STEP_LASTS:
			_steps.remove_at(i)
	if is_mud(at):
		if _last_step == Vector2.INF:
			_last_step = at
		var gone := at - _last_step
		if gone.length() > STEP_M:
			_left = not _left
			var foot := at - _c + gone.normalized().orthogonal() * (0.13 if _left else -0.13)
			_steps.append(Vector4(foot.x, foot.y, 0.0, gone.angle()))
			if _steps.size() > STEPS:
				_steps.pop_front()
			_splat(Vector3(foot.x, maxf(mud_height(foot), WATER_Y), foot.y), 7)
			_last_step = at
			changed = true
	else:
		_last_step = Vector2.INF
	if changed:
		var list := PackedVector4Array(_steps)
		var count := list.size()
		list.resize(STEPS)
		for m: ShaderMaterial in [_mud_mat, _puddle_mat]:
			m.set_shader_parameter("steps", list)
			m.set_shader_parameter("step_count", count)


## The print Pip has just stepped out of, in world metres: "footprint" in a cutscene. Vector3.INF if there is none.
func footprint() -> Vector3:
	if _steps.size() < 3:
		return Vector3.INF
	var s := _steps[-3]
	return global_position + Vector3(s.x, mud_height(Vector2(s.x, s.y)), s.y)


func _splat(at: Vector3, amount: int) -> void:
	var drops := CPUParticles3D.new()
	drops.one_shot = true
	drops.emitting = false
	drops.amount = amount
	drops.lifetime = 0.55
	drops.explosiveness = 1.0
	drops.direction = Vector3.UP
	drops.spread = 48.0
	drops.initial_velocity_min = 1.2
	drops.initial_velocity_max = 2.5
	drops.gravity = Vector3(0, -9.0, 0)
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.2
	var blob := SphereMesh.new()
	blob.radius = 0.035
	blob.height = 0.07
	blob.radial_segments = 6
	blob.rings = 3
	blob.material = _host._mat(0, Color("4a2f1c"))
	drops.mesh = blob
	drops.position = at
	add_child(drops)
	drops.finished.connect(drops.queue_free)
	drops.emitting = true


# --- Things ---------------------------------------------------------------------------------------------------

## A table standing in the mud. `lean` is its tilt in degrees and `sink` how far it has gone down.
func _build_table(at: Vector2, yaw: float, lean: Vector3, sink: float) -> Node3D:
	var t := Node3D.new()
	t.position = Vector3(at.x, sink, at.y)
	t.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(lean * PI / 180.0)
	add_child(t)
	var top: Material = _host._mat(0, GREEN)
	var white: Material = _host._mat(0, LINE)
	var wood: Material = _host._mat(7, WOOD)
	var dark: Material = _host._mat(7, DARK)
	_host._box(Vector3(TABLE.x, 0.07, TABLE.z), top, Vector3(0, TABLE.y - 0.07, 0), 0.0, t)
	_host._box(Vector3(TABLE.x - 0.3, 0.1, TABLE.z - 0.3), wood, Vector3(0, TABLE.y - 0.17, 0), 0.0, t, false)
	for s: float in [-1.0, 1.0]:   # the white edge, and the line down the middle
		_host._box(Vector3(TABLE.x, 0.008, 0.055), white, Vector3(0, TABLE.y, s * (TABLE.z / 2.0 - 0.0275)), 0.0, t, false)
		_host._box(Vector3(0.055, 0.008, TABLE.z - 0.11), white, Vector3(s * (TABLE.x / 2.0 - 0.0275), TABLE.y, 0), 0.0, t, false)
		for e: float in [-1.0, 1.0]:
			_host._box(Vector3(0.11, TABLE.y + 0.3, 0.11), dark, Vector3(s * (TABLE.x / 2.0 - 0.32), -0.4, e * (TABLE.z / 2.0 - 0.24)), 0.0, t)
		_host._cyl(0.045, NET_H + 0.1, dark, Vector3(0, TABLE.y - 0.05, s * (TABLE.z / 2.0 + 0.06)), t, true, 8)
	_host._box(Vector3(TABLE.x - 0.11, 0.008, 0.03), white, Vector3(0, TABLE.y, 0), 0.0, t, false)
	_build_net(t, white)
	var size := Vector2(TABLE.x / 2.0 + 0.25, TABLE.z / 2.0 + 0.25)
	_host._blockers.append({"c": _c + at, "hx": size.x, "hz": size.y, "yaw": yaw, "top": TABLE.y + 0.2})
	return t


## A string net: a tape along the top that sags, and cords down from it.
func _build_net(t: Node3D, white: Material) -> void:
	var wide := TABLE.z + 0.12
	const PARTS := 6
	var last := Vector3(0, TABLE.y + NET_H, -wide / 2.0)
	for i in range(1, PARTS + 1):
		var u := float(i) / PARTS
		var next := Vector3(0, TABLE.y + NET_H - sin(u * PI) * 0.045, (u - 0.5) * wide)
		var tape: MeshInstance3D = _host._box(Vector3(0.025, 0.035, last.distance_to(next) + 0.01), white, Vector3.ZERO, 0.0, t, false)
		tape.position = (last + next) / 2.0
		tape.rotation.x = -atan2(next.y - last.y, next.z - last.z)
		last = next
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := func(a: Vector3, b: Vector3, side: Vector3) -> void:
		for q: Vector3 in [a - side, b - side, b + side, a - side, b + side, a + side]:
			st.set_normal(Vector3.RIGHT)
			st.add_vertex(q)
	for i in 15:
		var u := (i + 0.5) / 15.0
		bar.call(Vector3(0, TABLE.y, (u - 0.5) * wide), Vector3(0, TABLE.y + NET_H - sin(u * PI) * 0.045, (u - 0.5) * wide), Vector3(0, 0, 0.006))
	for i in 2:
		var y := TABLE.y + 0.05 + 0.045 * i
		bar.call(Vector3(0, y, -wide / 2.0), Vector3(0, y, wide / 2.0), Vector3(0, 0.006, 0))
	var cord := StandardMaterial3D.new()
	cord.albedo_color = LINE
	cord.cull_mode = BaseMaterial3D.CULL_DISABLED
	var net: MeshInstance3D = _host._shape(st.commit(), cord, Vector3.ZERO, 0.0, t, false)
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A bat: the handle's end is its origin, and the blade is up its y, facing z.
func _bat(parent: Node, rubber: Color) -> Node3D:
	var b := Node3D.new()
	parent.add_child(b)
	_host._box(Vector3(0.05, 0.16, 0.04), _host._mat(0, Color("c79a63")), Vector3(0, -0.05, 0), 0.0, b, false)
	var blade: MeshInstance3D = _host._cyl(0.3, 0.035, _host._mat(0, rubber), Vector3.ZERO, b, true, 18)
	blade.rotation.x = PI / 2.0
	blade.position = Vector3(0, 0.23, 0)
	return b


## Its sign, on a post that leans like the one on the marsh.
func _build_sign() -> void:
	var post := Node3D.new()
	post.position = Vector3(SIGN_AT.x, 0, SIGN_AT.y)
	post.rotation = Vector3(-0.04, -0.12, -0.09)
	add_child(post)
	var wood: Material = _host._mat(7, WOOD)
	_host._box(Vector3(0.2, 3.0, 0.16), _host._mat(7, DARK), Vector3(0, -0.3, 0), 0.0, post)
	_host._box(Vector3(2.7, 0.62, 0.1), wood, Vector3(0, 2.02, 0.13), 0.0, post)
	var small: MeshInstance3D = _host._box(Vector3(2.1, 0.36, 0.08), wood, Vector3(0.06, 1.52, 0.13), 0.0, post)
	small.rotation.z = 0.05
	for row: Array in [["MONARCH'S REC", 2.33, 0.0, 88, 0.0045], ["Keep off the grass", 1.7, 0.05, 64, 0.0036]]:
		var l := Label3D.new()
		l.text = row[0]
		l.font = UIStyle.board_font()
		l.font_size = row[3]
		l.pixel_size = row[4]
		l.outline_size = 14
		l.modulate = Color(0.95, 0.80, 0.45)
		l.outline_modulate = Color(0.18, 0.10, 0.06)
		l.position = Vector3(0.0 if row[2] == 0.0 else 0.06, row[1], 0.2)
		l.rotation.z = row[2]
		l.shaded = false
		post.add_child(l)
	_host._blockers.append({"c": _c + SIGN_AT, "r": 0.4})


## Boards somebody laid in from the way in, before giving up.
func _build_planks() -> void:
	var wood: Material = _host._mat(7, Color("8f6a47"))
	for i in 5:
		var p := Vector2(-3.3, 13.0).lerp(Vector2(-1.2, 6.4), i / 4.0) + Vector2(_rng.randf_range(-0.25, 0.25), 0)
		var plank: MeshInstance3D = _host._box(Vector3(2.0, 0.07, 0.42), wood, Vector3.ZERO, 0.0, self)
		plank.position = Vector3(p.x, maxf(mud_height(p), 0.06) + _lift(p) + 0.03 - i * 0.012, p.y)
		plank.rotation = Vector3(_rng.randf_range(-0.06, 0.06), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.09, 0.09))


func _build_lost_balls() -> void:
	var white: Material = _host._mat(0, Color("fbf7ea"), Color.WHITE, 1.0, 0.1)
	for i in 11:
		var p := PLAY_AT + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.6, 6.0)
		if p.length() < RADIUS - 1.5:
			_ball_mesh(white).position = Vector3(p.x, maxf(mud_height(p), WATER_Y) + 0.012, p.y)


func _ball_mesh(mat: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = BALL_R
	m.height = BALL_R * 2.0
	m.radial_segments = 10
	m.rings = 5
	var ball: MeshInstance3D = _host._shape(m, mat, Vector3.ZERO, 0.0, self, false)
	return ball


# --- The game -------------------------------------------------------------------------------------------------

func _build_players() -> void:
	_ball = _ball_mesh(_host._mat(0, Color("fffdf2"), Color.WHITE, 1.0, 0.35))
	_ball.visible = false
	for i in 2:
		var id: String = ["otter", "frog_slim"][i]
		var path := NewModels.path(id)
		if path == "":
			path = NewModels.WHO + "frog/frog_live.glb"
		var at := _stand(i)
		var pos := Vector3(at.x, 0, at.y)
		var body: Node3D = _host._creature(path, pos, _facing(i), 1.35)
		var blk := {"c": at, "r": 0.5, "mover": true}
		_host._blockers.append(blk)
		var entry := {"pos": pos, "bark": ["bark_rec_otter", "bark_rec_frog"][i], "who": "villager", "body": body, "blk": blk}
		_host._chunk_npc_list.append(entry)
		_players.append(entry)
		_anims.append(body.find_child("AnimationPlayer", true, false) as AnimationPlayer)
		var skel := body.find_children("*", "Skeleton3D", true, false)
		_hands.append([skel[0], (skel[0] as Skeleton3D).find_bone("RightHand")] if not skel.is_empty() else [null, -1])
		_bats.append(_bat(self, [Color("b8402f"), Color("35597f")][i]))


## Which way along the table player `i`'s end is.
func _end(i: int) -> float:
	return -1.0 if i == 0 else 1.0


func _turn() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(PLAY_YAW))


## Where player `i` stands, in world metres.
func _stand(i: int) -> Vector2:
	var p := _turn() * Vector3(_end(i) * (TABLE.x / 2.0 + REACH), 0, _z[i])
	return _c + PLAY_AT + Vector2(p.x, p.z)


func _facing(i: int) -> float:
	return PLAY_YAW + (90.0 if i == 0 else -90.0)


func _process(delta: float) -> void:
	if _host == null or not is_inside_tree():
		return
	_tread(delta)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > AWAKE_M:
		return
	_hold_bats()
	# one of them is saying hello to Pip, or being sick, or he is making a scene: the game waits, and starts again from a serve
	if _pip_is_busy() or _players.any(func(n: Dictionary) -> bool: return n.has("reacting") or not is_instance_valid(n["body"])):
		_ball.visible = false
		_state = "wait"
		_t = -0.8
		return
	_step_across(delta)
	_t += delta
	match _state:
		"wait":
			_ready_stance()
			if _t > 1.3:
				_serve()
		"fly":
			_ball.position = _on_table(_arc(_from, _bounce, _t / FLY_S, 0.26))
			if _t >= FLY_S:
				_tock("table", _ball.position, 1.0)
				_t -= FLY_S
				_state = "rise"
		"rise":
			if _left_in_rally <= 0:   # past the bat and away
				var beyond := Vector3(_end(_to) * (TABLE.x / 2.0 + 2.5), 0.1, _bounce.z * 1.8 + _miss_z())
				_ball.position = _on_table(_arc(_bounce, beyond, _t / 0.75, 0.55))
				if _t >= 0.75:
					_lose()
				return
			_ball.position = _on_table(_arc(_bounce, _meet, _t / RISE_S, 0.05))
			if not _swung and RISE_S - _t < SWING_LEAD:
				_swung = true
				_swing(_to)
			if _t >= RISE_S:
				_hit(_to)
		"lost":
			if _t > 3.0:
				_state = "wait"
				_t = 0.0


func _miss_z() -> float:
	return 0.5 if _bounce.z >= 0.0 else -0.5


## From the table's own metres (x along it, z across, y up from the square) to the rec's, with the table's lean left out:
## it is under two degrees.
func _on_table(p: Vector3) -> Vector3:
	return Vector3(PLAY_AT.x, 0, PLAY_AT.y) + _turn() * p


static func _arc(a: Vector3, b: Vector3, t: float, high: float) -> Vector3:
	var u := clampf(t, 0.0, 1.0)
	return a.lerp(b, u) + Vector3(0, 4.0 * high * u * (1.0 - u), 0)


func _serve() -> void:
	rallies += 1
	_left_in_rally = _rng.randi_range(5, 12)
	_to = _rng.randi_range(0, 1)   # whoever this is serves, so `_hit` sends it to the other
	_meet = Vector3(_end(_to) * (TABLE.x / 2.0 + 0.2), BAT_Y, _z[_to])
	_ball.visible = true
	_swing(_to)
	_hit(_to)


## Player `i` meets the ball and sends it over the net to somewhere on the other half.
func _hit(i: int) -> void:
	hits += 1
	_left_in_rally -= 1
	_from = _meet
	_to = 1 - i
	_bounce = Vector3(_end(_to) * _rng.randf_range(0.55, 1.05), TABLE.y + BALL_R, _rng.randf_range(-0.5, 0.5))
	_meet = Vector3(_end(_to) * (TABLE.x / 2.0 + 0.2), BAT_Y, clampf(_bounce.z * 1.35, -0.65, 0.65))
	_want_z[_to] = _meet.z
	_want_z[i] = 0.0
	_swung = false
	_state = "fly"
	_t = 0.0
	_tock("bat", _on_table(_from), 1.0)


func _lose() -> void:
	_state = "lost"
	_t = 0.0
	var at := _ball.position
	_ball.visible = false
	_splat(Vector3(at.x, WATER_Y, at.z), 14)
	_tock("plop", at, 0.8)
	for i in 2:
		if _anims[i] != null:
			SharedClips.act(_anims[i], "shrug" if i == _to else "cheer")
	_want_z = [0.0, 0.0]


func _swing(i: int) -> void:
	if _anims[i] != null and SharedClips.act(_anims[i], "hook") > 0.0:
		_anims[i].seek(0.0, true)


func _ready_stance() -> void:
	for a in _anims:
		if a != null and not String(a.current_animation).ends_with("/guard"):
			SharedClips.act(a, "guard")


## They shuffle along the table's end to where the ball is coming. Nobody hurries in this.
func _step_across(delta: float) -> void:
	for i in 2:
		_z[i] = move_toward(_z[i], _want_z[i], delta * 1.1)
		var n := _players[i]
		var body := n["body"] as Node3D
		var at := _stand(i)
		body.global_position.x = at.x
		body.global_position.z = at.y
		body.rotation.y = lerp_angle(body.rotation.y, deg_to_rad(_facing(i)), minf(1.0, delta * 6.0))
		n["pos"] = Vector3(at.x, (n["pos"] as Vector3).y, at.y)
		(n["blk"] as Dictionary)["c"] = at
		if body.has_meta("blob") and is_instance_valid(body.get_meta("blob")):
			(body.get_meta("blob") as Node3D).global_position.x = at.x
			(body.get_meta("blob") as Node3D).global_position.z = at.y


## Each bat sits in its player's hand, pointing on from the forearm.
func _hold_bats() -> void:
	for i in 2:
		var skel := _hands[i][0] as Skeleton3D
		var bone: int = _hands[i][1]
		_bats[i].visible = skel != null and bone >= 0 and is_instance_valid(skel)
		if not _bats[i].visible:
			continue
		var hand := skel.global_transform * skel.get_bone_global_pose(bone).origin
		var elbow := skel.global_transform * skel.get_bone_global_pose(skel.get_bone_parent(bone)).origin
		var up := ((hand - elbow).normalized() + Vector3.UP * 0.6).normalized()
		var over := global_basis * (_turn() * Vector3(-_end(i), 0, 0))
		var side := up.cross(over).normalized()
		_bats[i].global_transform = Transform3D(Basis(side, up, side.cross(up)), hand)


const SOUNDS := {"bat": "res://assets/audio/rec/bat.ogg", "table": "res://assets/audio/rec/table.ogg", "plop": "res://assets/audio/skim/plop.ogg"}


func _tock(kind: String, at: Vector3, pitch: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load(SOUNDS[kind]) as AudioStream
	p.pitch_scale = pitch * _rng.randf_range(0.95, 1.06)
	p.volume_db = -4.0
	p.unit_size = 7.0
	p.max_distance = 34.0
	p.bus = GameSettings.bus("Effects")
	p.position = at
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
