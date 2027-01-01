class_name StrandBarge
extends Node3D
## The party barge on Spawnbury's Strand (docs/plans/strand-story.md): a bought hull with a flat deck he can walk on, sunk a little to one side on the sand,
## and, once her anchor is up, afloat beside the pier. Her own metres: -z is her front, with the little pavilion, +z the back, with the cabin; y 0 is her keel's foot.

const LONG := 40.0
const WIDE := 9.6            ## the model is a narrower boat, drawn out sideways
const KEEL := 0.45           ## metres of her in the sand
const DECK := 3.37           ## over her keel, as the model is made
const RAIL := 0.95
const DRAUGHT := 1.0
const GAP := -7.0            ## where the gangplank comes aboard, on the west side
const WOOD := Color("9a7650")

var ground: TownGround
var body := StaticBody3D.new()
var gangplank := Node3D.new()   ## down to the sand while she is stuck,
var afloat := false
var moored := Transform3D.IDENTITY     ## where she lies once she floats, with y 0
var stuck := Transform3D.IDENTITY
var lamps: Array[MeshInstance3D] = []
var _stuck_feet: Array[CollisionShape3D] = []
var _t := 0.0


func _init(town: TownGround, plot: Dictionary) -> void:
	ground = town
	name = "Barge"
	var c: Vector2 = plot["c"]
	var down := Vector2.DOWN.rotated(plot["a"])   # out to sea
	var bow := ground.height(c - down * LONG * 0.4)
	var stern := ground.height(c + down * LONG * 0.4)
	stuck = Transform3D(Basis.from_euler(Vector3(atan2(bow - stern, LONG * 0.8), -float(plot["a"]), deg_to_rad(2.5))), Vector3(c.x, (bow + stern) * 0.5 - KEEL, c.y))
	transform = stuck
	var hull := BeachThings.make("barge", LONG * 0.64 / 1.9, 0.03, 0.0)
	hull.rotation.y = -PI * 0.5
	hull.scale.z = WIDE / (LONG * 0.34 / 1.9)
	add_child(hull)
	add_child(body)
	var half := Vector2(WIDE, LONG) * 0.5
	slab(Vector3(0, DECK * 0.5, 0), Vector3(WIDE - 0.5, DECK, LONG - 1.0))
	var up := DECK + RAIL * 0.5
	slab(Vector3(half.x - 0.25, up, 0), Vector3(0.5, RAIL, LONG))
	for end: float in [-1.0, 1.0]:
		slab(Vector3(0, up, end * (half.y - 0.4)), Vector3(WIDE, RAIL, 0.8))
	slab(Vector3(-half.x + 0.25, up, (GAP - 1.2 - half.y) * 0.5), Vector3(0.5, RAIL, GAP - 1.2 + half.y))
	slab(Vector3(-half.x + 0.25, up, (GAP + 1.2 + half.y) * 0.5), Vector3(0.5, RAIL, half.y - GAP - 1.2))
	slab(Vector3(0, DECK + 2.2, half.y - 3.6), Vector3(WIDE * 0.72, 4.4, 5.6))   # the cabin
	# a step down inside the rail, and a landing at the top of it that the gangplank comes up to
	_step(self, Vector3(-half.x + 0.95, DECK + RAIL * 0.5, GAP), Vector3(0.9, 0.1, 2.2), 0.75)
	add_child(gangplank)
	var out := -half.x - 0.95
	var land := Vector3(out, DECK + RAIL, GAP)
	_board(gangplank, land + Vector3.DOWN * 0.07, Vector3(2.4, 0.14, 2.4), Vector3.ZERO, true)
	var foot := Vector3(out, -0.15, GAP - 15.5)
	var top := land + Vector3(0, 0, -1.2)
	_board(gangplank, (top + foot) * 0.5 + Vector3.DOWN * 0.08, Vector3(2.0, 0.14, top.distance_to(foot)), Vector3(-atan2(top.y - foot.y, top.z - foot.z), 0, 0), true)
	_fence(Vector3(out - 1.15, DECK + RAIL + 0.45, GAP), Vector3(0.1, 0.9, 2.4))
	_fence(Vector3(out, DECK + RAIL + 0.45, GAP + 1.15), Vector3(2.3, 0.9, 0.1))
	for side: float in [-1.0, 1.0]:   # its rails: he may not step off it sideways from high up
		for k in 4:
			var at := foot.lerp(top, 0.3 + k * 0.2) + Vector3(side * 0.95, 0.42, 0)
			_board(gangplank, at, Vector3(0.09, 0.9, 0.09), Vector3.ZERO, false)
		var bar := _board(gangplank, foot.lerp(top, 0.62) + Vector3(side * 0.95, 0.86, 0), Vector3(0.08, 0.08, top.distance_to(foot) * 0.72), Vector3(-atan2(top.y - foot.y, top.z - foot.z), 0, 0), false)
		var wall := CollisionShape3D.new()
		wall.shape = BoxShape3D.new()
		(wall.shape as BoxShape3D).size = Vector3(0.1, 1.1, top.distance_to(foot) * 0.72)
		wall.transform = bar.transform.translated_local(Vector3(0, -0.4, 0))
		body.add_child(wall)
		_stuck_feet.append(wall)
	_lanterns()
	_table()
	body.add_to_group("climb")   # the tide leaves him be up here


## Something solid on her that is already in the model.
func slab(at: Vector3, dims: Vector3, turn := Vector3.ZERO) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = dims
	shape.position = at
	shape.rotation = turn
	body.add_child(shape)
	return shape


func _fence(at: Vector3, dims: Vector3) -> void:
	_stuck_feet.append(slab(at, dims))
	_board(gangplank, at, dims, Vector3.ZERO, false)


func _board(on: Node3D, at: Vector3, dims: Vector3, turn: Vector3, solid: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	(mi.mesh as BoxMesh).size = dims
	mi.material_override = BeachThings.shade(WOOD)
	mi.position = at
	mi.rotation = turn
	on.add_child(mi)
	if solid:
		_stuck_feet.append(slab(at, dims, turn))
	return mi


func _step(on: Node3D, at: Vector3, dims: Vector3, slope: float) -> void:
	var long := Vector3(RAIL / sin(slope), dims.y, dims.z)
	_board(on, at, long, Vector3(0, 0, -slope), false)
	slab(at, long, Vector3(0, 0, -slope))


## Laid for a party. All the cups are clean.
func _table() -> void:
	var top := Vector3(2.3, DECK + 0.62, -0.6)
	_board(self, top, Vector3(1.0, 0.08, 7.0), Vector3.ZERO, false)
	slab(top + Vector3.DOWN * 0.3, Vector3(1.0, 0.7, 7.0))
	_plain(BoxMesh.new(), Vector3(1.1, 0.03, 7.1), Color("f3ead2"), top + Vector3.UP * 0.05)
	for z: float in [-3.0, 3.0]:
		_board(self, top + Vector3(0, -0.35, z), Vector3(0.7, 0.6, 0.12), Vector3.ZERO, false)
	for i in 7:
		for side: float in [-1.0, 1.0]:
			var at := top + Vector3(side * 0.34, 0.07, -3.0 + i)
			_plain(CylinderMesh.new(), Vector3(0.24, 0.02, 0.24), Color("fbf7ea"), at)
			_plain(CylinderMesh.new(), Vector3(0.1, 0.11, 0.1), Color("8fb7bd") if i % 2 == 0 else Color("e39a86"), at + Vector3(0, 0.06, 0.2))
	_plain(CylinderMesh.new(), Vector3(0.42, 0.26, 0.42), Color("f0cf8a"), top + Vector3(0, 0.2, 0.5))   # the trifle
	_plain(SphereMesh.new(), Vector3(0.38, 0.16, 0.38), Color("fbf7ea"), top + Vector3(0, 0.35, 0.5))


func _plain(mesh: PrimitiveMesh, dims: Vector3, colour: Color, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = dims
	if mesh is CylinderMesh:
		mi.scale = Vector3(dims.x, dims.y * 0.5, dims.z)
		(mesh as CylinderMesh).radial_segments = 12
		(mesh as CylinderMesh).rings = 1
	elif mesh is SphereMesh:
		(mesh as SphereMesh).radial_segments = 12
		(mesh as SphereMesh).rings = 6
	var m := ShaderMaterial.new()
	m.shader = KitCreature.TOON
	m.set_shader_parameter("use_texture", false)
	m.set_shader_parameter("base_colour", colour)
	mi.material_override = m
	mi.position = at
	mi.visibility_range_end = 60.0
	add_child(mi)


## Paper lanterns along both rails, dull until she floats.
func _lanterns() -> void:
	for i in 14:
		var z := lerpf(-LONG * 0.36, LONG * 0.3, i / 13.0)
		for side: float in [-1.0, 1.0]:
			var ball := MeshInstance3D.new()
			ball.mesh = SphereMesh.new()
			(ball.mesh as SphereMesh).radius = 0.2
			(ball.mesh as SphereMesh).height = 0.44
			(ball.mesh as SphereMesh).radial_segments = 10
			(ball.mesh as SphereMesh).rings = 6
			ball.material_override = BeachThings.shade(Color("cfc6b0"))
			ball.position = Vector3(side * (WIDE * 0.5 - 0.15), DECK + RAIL + 0.3, z)
			if side < 0.0 and absf(z - GAP) < 1.6:
				continue
			add_child(ball)
			lamps.append(ball)


## Lights the first `n` of them.
func light(n: int) -> void:
	for i in lamps.size():
		lamps[i].material_override = BeachThings.glow(Color("ffcf7a")) if i < n else BeachThings.shade(Color("cfc6b0"))


## How she lies, from 0 stuck to 1 at her mooring.
func lie(t: float) -> void:
	var up := maxf(ground.level - DRAUGHT, TownGround.FLATS - 0.25)
	var float_at := Transform3D(stuck.basis.orthonormalized(), Vector3(stuck.origin.x, up, stuck.origin.z))
	if t < 0.35:   # first she comes up level where she is
		var flat := Basis(Vector3.UP, stuck.basis.get_euler().y)
		transform = Transform3D(stuck.basis.slerp(flat, smoothstep(0.0, 1.0, t / 0.35)), stuck.origin.lerp(Vector3(stuck.origin.x, maxf(up, stuck.origin.y), stuck.origin.z), t / 0.35))
		return
	var k := smoothstep(0.35, 1.0, t)
	float_at.basis = Basis(Vector3.UP, stuck.basis.get_euler().y)
	transform = float_at.interpolate_with(Transform3D(moored.basis, Vector3(moored.origin.x, up, moored.origin.z)), k)


## Off the gangplank, which stays behind.
func let_go(on := true) -> void:
	gangplank.visible = not on
	for s in _stuck_feet:
		s.set_deferred("disabled", on)


## Free of the sand and at her mooring, at once.
func set_afloat(on: bool) -> void:
	afloat = on
	let_go(on)
	light(lamps.size() if on else 0)
	if on:
		lie(1.0)
	else:
		transform = stuck


func _process(delta: float) -> void:
	if not afloat:
		return
	_t += delta
	lie(1.0)
	if ground.level > TownGround.FLATS + DRAUGHT - 0.25:
		rotation.z = 0.006 * sin(_t * 0.7)


## A way up the gangplank, along the deck and to the cabin's side, in the world's metres, for --check.
func climb() -> PackedVector3Array:
	var out := -WIDE * 0.5 - 0.95
	var path := PackedVector3Array()
	for at: Vector3 in [Vector3(out, 0, GAP - 17.0), Vector3(out, 0.3, GAP - 14.5), Vector3(out, DECK + RAIL, GAP - 1.0), Vector3(out, DECK + RAIL, GAP), Vector3(-3.0, DECK, GAP), Vector3(-2.0, DECK, 3.0), Vector3(-4.1, DECK, 12.0)]:
		var p := transform * at
		p.y = maxf(p.y, ground.stand(Vector2(p.x, p.z), -INF))
		path.append(p)
	return path
