class_name SwampWood
extends Node3D
## The Swamp Wood (THE-444, docs/plans/tidesend-wilds.md): a great dark wood in the wild between the Reach and Cypress Banks, walked
## from its east side by winding ways under towering trees. Things with jar lamps live in it and only move while nobody is looking
## (LampCarrier). One that touches him starts a fight; beating it, or farting on it from behind, only puts it out of it for a while.
## In order: the first clearing, the stump where the wood cheats, a camp, three dark posts, the bog, a second camp, and the old one,
## whose falling frees them all and leaves the jar lamp Pip wears on his back. Firefly burns down in here and rests at the camps; press
## Talk and she holds a spot ahead of him, where her light keeps them still. Stands in the wild (wilds.gd), and only stirs while he is near.
## Check: scratch/swamp_wood/check.tscn.

const TREE := preload("res://scripts/towns/swamp_tree.gdshader")
const BOUNDS := Rect2(398.0, 568.0, 232.0, 136.0)   ## in the wild's own metres
const WIDE := 2.4            ## half the width of a way
const CELL := 1.0            ## of the grid that says where he can't go
## The clearings: middle and radius.
const ROOMS := {
	"gate": Vector3(622, 660, 5), "first": Vector3(590, 652, 11), "stump": Vector3(556, 668, 10), "camp1": Vector3(520, 645, 9),
	"posts": Vector3(486, 668, 16), "bog": Vector3(470, 622, 13), "camp2": Vector3(437, 640, 9), "secret": Vector3(503, 590, 8),
	"old": Vector3(420, 600, 18),
}
## The ways between them, point by point.
const WAYS: Array = [
	[Vector2(634, 660), Vector2(622, 660), Vector2(612, 648), Vector2(602, 659), Vector2(590, 652)],
	[Vector2(590, 652), Vector2(580, 638), Vector2(569, 647), Vector2(573, 663), Vector2(556, 668)],
	[Vector2(556, 668), Vector2(545, 657), Vector2(534, 652), Vector2(520, 645)],        # behind the stump's roots
	[Vector2(556, 668), Vector2(557, 652), Vector2(548, 640)],                           # three ways that go nowhere
	[Vector2(556, 668), Vector2(543, 676), Vector2(537, 689)],
	[Vector2(556, 668), Vector2(561, 682), Vector2(574, 691)],
	[Vector2(520, 645), Vector2(507, 636), Vector2(497, 647), Vector2(506, 660), Vector2(486, 668)],
	[Vector2(486, 668), Vector2(481, 649), Vector2(494, 636), Vector2(483, 627), Vector2(470, 622)],
	[Vector2(470, 622), Vector2(485, 610), Vector2(478, 596), Vector2(491, 586), Vector2(503, 590)],
	[Vector2(470, 622), Vector2(456, 611), Vector2(449, 627), Vector2(437, 640)],
	[Vector2(437, 640), Vector2(423, 649), Vector2(408, 633), Vector2(421, 619), Vector2(420, 600)],
]
## Walls across the ways: id -> [where, which way the way runs there, the flag that opens it, what it is].
## "sinks" opens by itself when its puzzle is done. "shy" roots curl up only while Firefly's light is on them. A "heavy" one Pip heaves up
## with both hands, his back to whatever is behind him. They teach her two tricks, in that order, and the bog asks for the second again.
const GATES := {
	"shy": [Vector2(571.0, 655.0), Vector2(4, 16), "wood_shy", "shy"],
	"stump": [Vector2(539.5, 654.5), Vector2(-11, -5), "wood_stump", "sinks"],
	"heavy": [Vector2(502.0, 641.5), Vector2(-10, 11), "wood_heavy", "heavy"],
	"posts": [Vector2(481.5, 652.0), Vector2(-5, -19), "wood_posts", "sinks"],
	"bog": [Vector2(459.6, 613.8), Vector2(-14, -11), "wood_bog", "heavy"],
}
const LINES := "res://lines/wood.txt"
const SHY_OF := 5.0          ## metres from her at which the shy roots curl up
const HEAVE := 6.0           ## seconds to get a heavy one up,
const HEAVE_FROM := 2.8      ## how near he has to stand,
const LOG := Vector2(8.0, 0.62)     ## a heavy one is a log, this long and this thick from its middle. One end stays on the ground:
const LOG_HELD := 12.5       ## degrees it is up when he has it over his head,
const LOG_LEANS := 104.0     ## and stood on that end, leaning on LOG_TREE
const LOG_TREE := 6.9        ## metres to the side of the way
const HURRY := 1.4           ## and how much faster they come while his hands are full
const TEACHER := Vector2(509.7, 635.3)   ## the one that stands behind him at the first heavy one
const TEACHER_ROOM := Vector3(506, 638, 9)
const POSTS: Array[Vector2] = [Vector2(478, 661), Vector2(495, 664), Vector2(487, 678)]
const STUMP_EXITS: Array[Vector2] = [Vector2(550, 643), Vector2(539, 686), Vector2(569, 688)]   ## where each dead end gives him back
const STUMP_LAMPS: Array[Vector2] = [Vector2(556.8, 657), Vector2(546, 674), Vector2(560.5, 678.5)]
const STUMP_NEEDED := 3
const NOTE_AT := Vector2(499, 661.5)   ## what somebody left on the way in to the posts
const NOTE := "A note: \"Their lamps will light the posts, mine won't. I turned my back, let one creep right up to a post, then looked at it. Up it went. There are three posts.\""
const STUMP_NOTE := "Scratched on the stump: \"Two lamps are held. Go the way of the one that swings. Three times running.\""
## The camps, and the way from each fire to the trees that Pip sits with his back to.
const CAMPS := {"camp1": Vector2(-9, 13), "camp2": Vector2(11, 13)}
const PRIZE_AT := Vector2(420, 590)
const CHEST_AT := Vector2(505, 588)
## The way out by the old one's clearing, uphill to the Root road and Cypress Banks: trees until he is beaten, and then they move apart.
const OUT: Array[Vector2] = [Vector2(405, 599), Vector2(394, 597.5), Vector2(372, 596)]
const OUT_WIDE := 2.8        ## half the width of it
## Who lives where: room -> where each stands. The old one is on its own.
const LIVES := {"first": [Vector2(-5, -4)], "posts": [Vector2(-12, 0), Vector2(10, 7)], "bog": [Vector2(-8, -3), Vector2(6, -8), Vector2(9, 5)],
		"old": [Vector2(0, -6)]}
const ROAMERS := 16          ## lamps out among the trees, which come out through the trunks when his back is turned
const HUNTS_FROM := 14.0     ## metres from Pip a roamer starts for him,
const LEASH := 16.0          ## and how far from its own place it will go

const CREEP := 1.5           ## metres a second. It was 0.8, and the user wanted them faster (2027-01-02)
const TOUCH := 0.8
const SEES := 0.2            ## how far round he can see: the dot of his facing and the way to it (about 78 degrees each side)
const BEHIND := -0.4         ## what a fart reaches: within 66 degrees of straight behind
const REACH := 3.0           ## metres a tap of a fart reaches, times its size
const FARTED_DOWN := 25.0    ## seconds out of it after a fart,
const BEATEN_DOWN := 90.0    ## and after losing a fight
const OLD_NEEDS := 3         ## rounds to fell the old one: two big farts let go as he grabs, and then a fight. A lost race is a fight too
## The old one's rounds (_old_tick). Looked at, he hides behind his jar and nothing touches him. With Pip's back to him he takes a run-up and
## comes, and opens the jar to grab: that is when a big one has to be let go. Two rings round Pip show it, his closing on a fixed one.
const OLD_RUN_UP := 8.0      ## metres he starts from,
const OLD_PACE := [1.9, 2.5]      ## how fast he comes, by round,
const OLD_OPENS := [3.9, 3.6]     ## how near he opens the jar,
const OLD_GRAB := [1.7, 2.3]      ## and how fast he comes from there
const OLD_TOUCH := 1.5
const OLD_SHUTS := 1.5       ## seconds he sulks behind it after one let go too soon
const OLD_RAGE := 3.4        ## the last round: how fast he comes, hiding from nobody, and faster every second
const HER_LASTS := 210.0     ## seconds of Firefly by his side
const HER_AHEAD := 100.0     ## and out on her own
const HER_LIGHT := 4.5       ## metres her light holds them, at her brightest
const SEND := 7.0            ## how far ahead she goes
const PITCH := 30.0

var host: Node3D             ## the wild (grey_town.gd): Pip, his camera, his clips and Firefly
var carriers: Array[LampCarrier] = []
var old_one: LampCarrier
var inside := false
var strength := 1.0          ## Firefly's
var sent := Vector2.INF      ## where she is holding, INF by his side
var stump_right := 0         ## right ways taken in a row
var stump_lamp := 1          ## which of the three is swaying
var lit_posts := [false, false, false]
var old_hurt := 0
var fights := 0
var old_way := "hides"       ## what the old one is up to: hides, backs (taking his run-up), comes, open, shuts, rages
var _old_t := 0.0            ## seconds he has been at it
var _old_stop := 0.0         ## seconds left of a feint
var _old_feint := 0.0        ## how near the next one is
var _caught := false         ## the fart on its way out was let go with the jar open
var _reach_ring: MeshInstance3D    ## how near he opens the jar, and how near he is
var _his_ring: MeshInstance3D
var _mark: MeshInstance3D    ## points at whoever or whatever the words on the screen mean
var hunters := 2             ## roamers that may be after him at once
var quick := false           ## for the probe: no black between places, and no fights opened
var _open_at := PackedFloat32Array()   ## per cell, metres inside open ground (negative: outside it)
var _nx := 0
var _gates := {}             ## id -> {node, shape, open, up (0 shut, 1 out of the way), side (which side of it he is)}
var teacher: LampCarrier     ## never fights until the first heavy root is up: it only makes him let go
var camps := {}              ## id -> WoodCamp
var finale: WoodFinale
var heaving := ""            ## the gate he has his hands under
var _out_shapes: Array[CollisionShape3D] = []
var _out_trees: Array = []   ## [MultiMesh, which one, where it stands shut, which way it goes and how far]
var _post_flames: Array[Node3D] = []
var _stump_lamps: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _roamers: Array[Dictionary] = []
var _lights: Array[OmniLight3D] = []
var _her_light := OmniLight3D.new()
var her_lamp := FireflyLight.new()   ## her real light: shadows and beams
var _her_ring: MeshInstance3D
var _paints: Array[ShaderMaterial] = []
var _mist: Array[Node3D] = []
var _prize: Node3D
var _chest: Node3D
var _dark := 0.0             ## 0 day, 1 deep in the wood
var _day := {}               ## the wild's own light, to put back
var _fart: TownFart
var _cloud := FluidFartCloud.new()
var _sounds := PipSounds.new()
var _thump := AudioStreamPlayer.new()
var _farting := false
var _busy := false           ## a fight, or being carried somewhere
var _black: ColorRect
var _kept_autosave := true
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var scene_dark := -1.0       ## a scene that has the camera says how dark it is; below 0, the wood does


var stood := false        ## all of it is up

static func attach(to: Node3D) -> SwampWood:
	var w := SwampWood.new()
	w.name = "SwampWood"
	w.host = to
	to.add_child(w)
	return w


func _ready() -> void:
	_rng.seed = 444
	add_child(_cloud)
	add_child(_sounds)
	_thump.volume_db = -5.0
	add_child(_thump)
	TownEffects.wood = true
	_fart = TownFart.give(self)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_black)
	add_child(her_lamp)
	old_hurt = int(GameState.get_flag("wood_old_hurt", 0))
	var on := is_processing()
	var moves := is_physics_processing()
	set_process(false)   # not while it is still going up, a step a frame (wilds.gd waits for `stood`)
	set_physics_process(false)
	await host._apart(_survey)
	for step: Callable in [_wall, _plant, _litter, _furnish, _people, _lamps]:
		await step.call()
		await host._breath()
		if not is_inside_tree():
			return
	set_process(on)
	set_physics_process(moves)
	if GameState.get_flag("wood_free"):
		_part_trees(1.0)
	finale = WoodFinale.new(self)
	finale.position = ground_at(Vector2(ROOMS["old"].x, ROOMS["old"].y))
	add_child(finale)
	stood = true


func _exit_tree() -> void:
	TownEffects.wood = false
	_leave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_leave()


# --- Where he can go ----------------------------------------------------------------------------------------------------

## Metres inside the open ground, negative outside it: the clearings and the ways.
func open_by(p: Vector2) -> float:
	var best := -100.0
	for r: Vector3 in ROOMS.values():
		best = maxf(best, r.z - p.distance_to(Vector2(r.x, r.y)))
	for way: Array in WAYS:
		for i in way.size() - 1:
			best = maxf(best, WIDE - p.distance_to(Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1])))
	return best


## Metres from the middle of the way out.
static func off_the_way_out(p: Vector2) -> float:
	return minf(p.distance_to(Geometry2D.get_closest_point_to_segment(p, OUT[0], OUT[1])), p.distance_to(Geometry2D.get_closest_point_to_segment(p, OUT[1], OUT[2])))


func _survey() -> void:
	_nx = int(BOUNDS.size.x / CELL)
	var nz := int(BOUNDS.size.y / CELL)
	_open_at.resize(_nx * nz)
	_open_at.fill(-100.0)
	var mark := func(box: Rect2, by: Callable) -> void:
		var from := ((box.position - BOUNDS.position) / CELL).floor()
		var to := ((box.end - BOUNDS.position) / CELL).ceil()
		for z in range(maxi(0, int(from.y)), mini(nz, int(to.y))):
			for x in range(maxi(0, int(from.x)), mini(_nx, int(to.x))):
				var i := z * _nx + x
				_open_at[i] = maxf(_open_at[i], by.call(BOUNDS.position + Vector2(x + 0.5, z + 0.5) * CELL))
	for r: Vector3 in ROOMS.values():
		var mid := Vector2(r.x, r.y)
		mark.call(Rect2(mid, Vector2.ZERO).grow(r.z + 5.0), func(p: Vector2) -> float: return r.z - p.distance_to(mid))
	for way: Array in WAYS:
		for i in way.size() - 1:
			var a: Vector2 = way[i]
			var b: Vector2 = way[i + 1]
			mark.call(Rect2(a, Vector2.ZERO).expand(b).grow(WIDE + 5.0), func(p: Vector2) -> float: return WIDE - p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))


func _cell(x: int, z: int) -> float:
	if x < 0 or z < 0 or x >= _nx or z * _nx + x >= _open_at.size():
		return -100.0
	return _open_at[z * _nx + x]


func ground_at(p: Vector2) -> Vector3:
	return Vector3(p.x, host.ground.height(p), p.y)


## An unseen wall round all the open ground, with thorns along it so that it shows. Only Pip feels it, so the camera isn't shoved about.
func _wall() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = TownWalker.EDGE
	add_child(body)
	var thorns: Array[Transform3D] = []
	for z in _open_at.size() / _nx:
		await host._breath()
		var run := -1
		for x in _nx + 1:
			var edge := false
			if x < _nx and _cell(x, z) < 0.0:
				for dz in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						edge = edge or _cell(x + dx, z + dz) >= 0.0
			var at := BOUNDS.position + Vector2(x + 0.5, z + 0.5) * CELL
			if edge and off_the_way_out(at) < OUT_WIDE:   # a piece of its own, to be taken away
				edge = false
				var bar := CollisionShape3D.new()
				bar.shape = BoxShape3D.new()
				(bar.shape as BoxShape3D).size = Vector3(CELL, 8.0, CELL)
				bar.position = ground_at(at) + Vector3.UP * 2.0
				body.add_child(bar)
				_out_shapes.append(bar)
			if edge and run < 0:
				run = x
			elif not edge and run >= 0:
				var mid := BOUNDS.position + Vector2((run + x) * 0.5, z + 0.5) * CELL
				var shape := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3((x - run) * CELL, 8.0, CELL)
				shape.shape = box
				shape.position = ground_at(mid) + Vector3.UP * 2.0
				body.add_child(shape)
				run = -1
			if edge and (x + z * 3) % 2 == 0:
				var p := BOUNDS.position + Vector2(x + 0.5, z + 0.5) * CELL + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
				var size := _rng.randf_range(0.6, 1.3)
				thorns.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).rotated(Vector3.RIGHT, _rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * size), ground_at(p) + Vector3.UP * 0.35 * size))
	# along both sides of the way out, as far as the wood goes
	var ahead := (OUT[1] - OUT[0]).normalized()
	for side: float in [-1.0, 1.0]:
		var mid := (OUT[0] + OUT[1]) * 0.5 + ahead.orthogonal() * side * (OUT_WIDE + 0.5)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.8, 12.0, OUT[0].distance_to(OUT[1]) + 2.0)
		shape.shape = box
		shape.position = ground_at(mid) + Vector3.UP * 2.0
		shape.rotation.y = atan2(ahead.x, ahead.y)
		body.add_child(shape)
	await _many(_fronds(7, 0.16, 1.15, 0.85), thorns, _bark(Color(0.15, 0.21, 0.12)), false, 130.0)


## A clump of blades leaning every way out of one root: thorns at the edge, ferns underfoot.
func _fronds(count: int, thick: float, long: float, splay: float) -> ArrayMesh:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = thick
	blade.height = long
	blade.radial_segments = 4
	blade.rings = 0
	var build := SurfaceTool.new()
	for i in count:
		var lean := splay * (0.35 + 0.65 * float(i % 3) / 2.0)
		var turn := Basis(Vector3.UP, TAU * i / count) * Basis(Vector3.RIGHT, lean)
		build.append_from(blade, 0, Transform3D(turn, turn * Vector3(0.0, long * 0.5, 0.0) - Vector3(0.0, 0.35, 0.0)))
	return build.commit()


## Ferns and small pale toadstools over the open ground, thick at the edges and thin down the middle of the ways.
func _litter() -> void:
	var ferns: Array[Transform3D] = []
	var stalks: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	var z := BOUNDS.position.y
	while z < BOUNDS.end.y:
		var x := BOUNDS.position.x
		while x < BOUNDS.end.x:
			var p := Vector2(x, z) + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
			x += 2.6
			var by := open_by(p)
			if by < 0.2 or _rng.randf() > (0.75 if by < 3.0 else 0.2):
				continue
			var size := _rng.randf_range(0.35, 0.75)
			ferns.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), ground_at(p) + Vector3.UP * 0.22 * size))
			if _rng.randf() < 0.16 and by < 3.0:
				for i in _rng.randi_range(2, 4):
					var q := p + Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6))
					var h := _rng.randf_range(0.14, 0.34)
					stalks.append(Transform3D(Basis().scaled(Vector3(1.0, h, 1.0)), ground_at(q) + Vector3.UP * h * 0.5))
					caps.append(Transform3D(Basis().scaled(Vector3.ONE * (0.5 + h * 2.0)), ground_at(q) + Vector3.UP * h))
		z += 2.4
		await host._breath()
	var stalk := _rod(0.035, 1.0, 5)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.02
	cap.bottom_radius = 0.14
	cap.height = 0.1
	cap.radial_segments = 8
	cap.rings = 0
	await _many(_fronds(6, 0.09, 1.0, 1.25), ferns, _bark(Color(0.24, 0.33, 0.19)), false, 90.0)
	await _many(stalk, stalks, _flat(Color(0.62, 0.66, 0.55)), false, 90.0)
	await _many(cap, caps, _flat(Color(0.5, 0.85, 0.74), true), false, 90.0)


func _bark(colour: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TREE
	m.set_shader_parameter("paint", colour)
	_paints.append(m)
	return m


## Many of one thing, in squares of 24 m so that what is behind the camera isn't drawn.
func _many(mesh: Mesh, at: Array[Transform3D], paint: Material, shade: bool, seen := 0.0) -> void:
	var squares := {}
	for t in at:
		squares.get_or_add(Vector2i(int(t.origin.x / 24.0), int(t.origin.z / 24.0)), []).append(t)
	for list: Array in squares.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_end = seen   # small things, not drawn from across the country
		mi.material_override = paint
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		await host._breath()


## Towering trees everywhere that isn't open, their heads far above the camera.
func _plant() -> void:
	var trunks: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var roots: Array[Transform3D] = []
	var boughs: Array[Transform3D] = []
	var out: Array = []
	for id: String in GATES:
		if GATES[id][3] == "heavy":   # one for each log to end up against
			var p := _log_tree(id, _log_side(id))
			trunks.append(Transform3D(Basis().scaled(Vector3(1.3, 16.0, 1.3)), ground_at(p) + Vector3.UP * 7.7))
			roots.append(Transform3D(Basis().scaled(Vector3.ONE * 1.1), ground_at(p) + Vector3.UP * 0.4))
			her_lamp.trunk(p, 0.52 * 1.3)
	var step := 3.4
	var z := BOUNDS.position.y
	while z < BOUNDS.end.y:
		var x := BOUNDS.position.x
		while x < BOUNDS.end.x:
			var p := Vector2(x, z) + Vector2(_rng.randf_range(-1.1, 1.1), _rng.randf_range(-1.1, 1.1))
			x += step
			var girth := _rng.randf_range(0.7, 1.5)
			var tall := _rng.randf_range(11.0, 19.0)
			var by := open_by(p)
			if by > -0.9 * girth:
				continue
			var foot := ground_at(p) + Vector3.DOWN * 0.3
			var lean := Basis(Vector3.UP, _rng.randf() * TAU).rotated(Vector3.FORWARD, _rng.randf_range(-0.07, 0.07))
			if off_the_way_out(p) < OUT_WIDE + 1.2 * girth and p.x > OUT[1].x - 6.0:   # one of those that will move
				out.append([p, foot, girth, tall, lean])
				continue
			trunks.append(Transform3D(lean.scaled(Vector3(girth, tall, girth)), foot + Vector3.UP * tall * 0.5))
			her_lamp.trunk(p, 0.52 * girth)
			roots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * girth), foot + Vector3.UP * 0.6 * girth))
			if by > -6.0:   # boughs only where they can be seen from the ways
				for i in _rng.randi_range(0, 2):
					var long := _rng.randf_range(1.6, 3.4) * girth
					var turn := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(0.9, 1.35))
					boughs.append(Transform3D(turn * Basis().scaled(Vector3(girth, long, girth)), foot + Vector3.UP * _rng.randf_range(3.5, 8.0) + turn * Vector3(0.0, long * 0.5, 0.0)))
			if _rng.randf() < 0.55:
				heads.append(Transform3D(lean.scaled(Vector3(girth, 1.0, girth) * _rng.randf_range(0.8, 1.2)), foot + Vector3.UP * (tall * 0.92)))
		z += step * 0.9
	var trunk := CylinderMesh.new()
	trunk.bottom_radius = 0.55
	trunk.top_radius = 0.22
	trunk.height = 1.0
	trunk.radial_segments = 7
	trunk.rings = 0
	var head := CylinderMesh.new()
	head.bottom_radius = 2.8
	head.top_radius = 0.0
	head.height = 5.5
	head.radial_segments = 7
	head.rings = 0
	var root := CylinderMesh.new()
	root.bottom_radius = 1.15
	root.top_radius = 0.36
	root.height = 1.4
	root.radial_segments = 5
	root.rings = 0
	var bough := CylinderMesh.new()
	bough.bottom_radius = 0.16
	bough.top_radius = 0.02
	bough.height = 1.0
	bough.radial_segments = 4
	bough.rings = 0
	var bark := _bark(Color(0.24, 0.2, 0.17))
	await _many(trunk, trunks, bark, true)
	await _many(root, roots, bark, false)
	await _many(bough, boughs, bark, false)
	var leaves := _bark(Color(0.11, 0.19, 0.14))
	await _many(head, heads, leaves, false)
	_plant_the_way_out(out, [trunk, root, head], [bark, bark, leaves])


## The trees across the way out. Few fall there by themselves, so there is always a close row of them as well.
func _plant_the_way_out(found: Array, meshes: Array, paints: Array) -> void:
	var ahead := (OUT[1] - OUT[0]).normalized()
	var start := OUT[0] + ahead * 4.0
	for i in 6:
		var p := start + ahead * (1.6 * (i % 2)) + ahead.orthogonal() * (i - 2.5) * 1.15
		found.append([p, ground_at(p) + Vector3.DOWN * 0.3, 0.85 + 0.12 * (i % 3), 13.0 + 1.5 * (i % 4), Basis(Vector3.UP, i * 1.3)])
	for m in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[m]
		mm.instance_count = found.size()
		for i in found.size():
			var foot: Vector3 = found[i][1]
			var girth: float = found[i][2]
			var tall: float = found[i][3]
			var t: Transform3D = [Transform3D((found[i][4] as Basis).scaled(Vector3(girth, tall, girth)), foot + Vector3.UP * tall * 0.5),
					Transform3D(Basis().scaled(Vector3.ONE * girth), foot + Vector3.UP * 0.6 * girth),
					Transform3D(Basis().scaled(Vector3(girth, 1.0, girth)), foot + Vector3.UP * tall * 0.92)][m]
			mm.set_instance_transform(i, t)
			var across := ((found[i][0] as Vector2) - OUT[0]).dot(ahead.orthogonal())
			var side := 1.0 if across >= 0.0 else -1.0
			var go := ahead.orthogonal() * side * maxf(0.0, OUT_WIDE + 1.0 + 0.7 * girth - absf(across))
			_out_trees.append([mm, i, t, foot, Vector3(go.x, 0.0, go.y)])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = paints[m]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(ground_at(OUT[1]) - Vector3(16, 6, 16), Vector3(36, 36, 32))
		add_child(mi)


## `k` 0 is shut, 1 is out of the way. They go leaning away from it, and stand up straight again.
func _part_trees(k: float) -> void:
	for one: Array in _out_trees:
		var go: Vector3 = one[4]
		var foot: Vector3 = one[3]
		var lean := Basis()
		if go.length() > 0.01:
			lean = Basis(Vector3.UP.cross(go).normalized(), 0.2 * sin(PI * k) + 0.02 * sin(k * 40.0) * sin(PI * k))
		var t: Transform3D = one[2]
		var at := foot + go * k
		at.y = ground_at(Vector2(at.x, at.z)).y - 0.3
		(one[0] as MultiMesh).set_instance_transform(one[1], Transform3D(lean * t.basis, at + lean * (t.origin - foot)))
	if k >= 1.0:
		for shape in _out_shapes:
			shape.set_deferred("disabled", true)


## The old one is beaten: Pip is turned to see it, and the trees let him out.
func _open_the_way_out() -> void:
	if quick:
		_part_trees(1.0)
		return
	host.still_for = 3.4
	_noise("res://assets/audio/rooms/creak.ogg", 0.55)
	Feel.rumble(&"fart", 1.0)
	var t := create_tween()
	t.tween_method(_part_trees, 0.0, 1.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_read("The Lamplighter's Jar is his! And the trees are moving apart. There's the way out.")
	await t.finished
	if is_inside_tree():
		Feel.rumble(&"fart", 0.6)


# --- What is in it ------------------------------------------------------------------------------------------------------

func _flat(colour: Color, unlit := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	if unlit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _part(to: Node3D, mesh: Mesh, paint: Material, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.position = at
	mi.rotation = turn
	to.add_child(mi)
	return mi


func _rod(r: float, h: float, sides := 7) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r * 0.8
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	c.rings = 0
	return c


func _spot(at: Vector2) -> Node3D:
	var n := Node3D.new()
	n.position = ground_at(at)
	add_child(n)
	return n


func _furnish() -> void:
	var wood := _flat(Color(0.28, 0.2, 0.14))
	var pale := _flat(Color(0.78, 0.82, 0.74))
	# the gates
	for id: String in GATES:
		var g: Array = GATES[id]
		var node := _spot(g[0])
		node.rotation.y = atan2((g[1] as Vector2).x, (g[1] as Vector2).y)
		if g[3] == "heavy":
			var to := _log_side(id) * LOG.x * 0.5
			var hinge := Node3D.new()   # the end that stays on the ground
			hinge.name = "Hinge"
			hinge.position = Vector3(to, 0.5, 0)
			node.add_child(hinge)
			var bark := _flat(Color(0.33, 0.24, 0.17))
			_part(hinge, _rod(LOG.y, LOG.x, 9), bark, Vector3(-to, 0, 0), Vector3(0, 0, PI / 2.0))
			for i in 6:   # stubs of branches
				_part(hinge, _rod(0.16, 1.5, 5), wood, Vector3((i - 2.5) * 1.15 - to, 0.45, 0.1), Vector3((i % 3 - 1) * 0.5, 0, (i % 2 * 2 - 1) * 0.5))
		else:
			var paint := _flat(Color(0.56, 0.42, 0.52)) if g[3] == "shy" else wood
			for i in 9:
				_part(node, _rod(0.22, 3.2), paint, Vector3((i - 4) * 0.75, 1.1, sin(i * 2.7) * 0.25), Vector3(0, 0, (i % 2 * 2 - 1) * 0.35))
		var body := StaticBody3D.new()
		body.collision_layer = TownWalker.EDGE
		body.position = node.position
		body.rotation = node.rotation
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(WIDE * 2.0 + 3.0, 6.0, 0.8)
		shape.shape = box
		shape.position.y = 2.0
		body.add_child(shape)
		add_child(body)
		_gates[id] = {"node": node, "shape": shape, "open": false, "up": 0.0, "side": 0.0, "foot": node.position}
		if GameState.get_flag(g[2]) or GameState.get_flag("wood_free") or _past(id):
			_open_gate(id, true)
	# the stump, and the three lamps that argue about the way
	var stump := _spot(Vector2(556, 668))
	_part(stump, _rod(1.1, 0.9, 10), wood, Vector3(0, 0.45, 0))
	var body := StaticBody3D.new()
	var post := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 1.0
	round_.height = 2.0
	post.shape = round_
	post.position = stump.position + Vector3.UP
	body.add_child(post)
	add_child(body)
	for p in STUMP_LAMPS:
		var at := _spot(p)
		_part(at, _rod(0.09, 2.8), wood, Vector3(0, 1.4, 0))
		var hang := Node3D.new()
		hang.position.y = 2.75
		at.add_child(hang)
		_part(hang, _rod(0.02, 0.7, 4), wood, Vector3(0, -0.35, 0))
		_part(hang, _rod(0.18, 0.4), _flat(LampCarrier.FLAME, true), Vector3(0, -0.85, 0))
		var halo := LampCarrier.glow(LampCarrier.FLAME, 1.6)
		halo.position.y = -0.85
		hang.add_child(halo)
		_stump_lamps.append(hang)
		var hand := Node3D.new()
		hand.position = Vector3(0, -0.85, 0)
		hang.add_child(hand)
		for side: float in [-1.0, 1.0]:
			_part(hand, _rod(0.05, 0.5, 5), pale, Vector3(0.24 * side, -0.05, 0), Vector3(0, 0, 1.2 * side))
		_hands.append(hand)
	stump_lamp = _rng.randi() % 3
	# the dark posts
	for i in POSTS.size():
		var at := _spot(POSTS[i])
		_part(at, _rod(0.18, 2.0), wood, Vector3(0, 1.0, 0))
		_part(at, _rod(0.26, 0.5), _flat(Color(0.14, 0.15, 0.16)), Vector3(0, 2.2, 0))
		for y: float in [0.7, 1.15, 1.6]:   # pale rags and a dying ember, so that an unlit one can still be found
			_part(at, _rod(0.22, 0.14), _flat(Color(0.8, 0.8, 0.7), true), Vector3(0, y, 0))
		var ember := LampCarrier.glow(Color(0.75, 0.3, 0.12), 1.3)
		ember.position.y = 2.6
		at.add_child(ember)
		var flame := Node3D.new()
		flame.position.y = 2.2
		flame.visible = false
		at.add_child(flame)
		_part(flame, _rod(0.28, 0.52), _flat(LampCarrier.FLAME, true), Vector3.ZERO)
		flame.add_child(LampCarrier.glow(LampCarrier.FLAME, 2.2))
		_post_flames.append(flame)
		if GameState.get_flag("wood_posts"):
			lit_posts[i] = true
			flame.visible = true
	var note := _spot(NOTE_AT)
	_part(note, _rod(0.45, 0.55, 8), wood, Vector3(0, 0.27, 0))
	var sheet := BoxMesh.new()
	sheet.size = Vector3(0.6, 0.04, 0.46)
	_part(note, sheet, _flat(Color(0.95, 0.92, 0.75), true), Vector3(0, 0.58, 0), Vector3(0, 0.5, 0))
	var seen := LampCarrier.glow(LampCarrier.LAMPLIGHTER, 1.4)
	seen.position.y = 0.9
	note.add_child(seen)
	for id: String in CAMPS:
		var r: Vector3 = ROOMS[id]
		var camp := WoodCamp.new(self, CAMPS[id])
		camp.position = ground_at(Vector2(r.x, r.y))
		add_child(camp)
		camps[id] = camp
	# the hidden chest, and the prize
	_chest = _spot(CHEST_AT)
	var lid := BoxMesh.new()
	lid.size = Vector3(1.0, 0.6, 0.65)
	_part(_chest, lid, wood, Vector3(0, 0.3, 0))
	_part(_chest, _rod(0.33, 1.0), _flat(Color(0.6, 0.48, 0.2)), Vector3(0, 0.6, 0), Vector3(0, 0, PI / 2.0))
	_chest.visible = not GameState.get_flag("wood_chest")
	_prize = _spot(PRIZE_AT)
	var jar := PipWear.model_of("jar_lamp")
	jar.scale = Vector3.ONE * 0.6
	jar.position.y = 0.2
	_prize.add_child(jar)
	var halo := LampCarrier.glow(LampCarrier.LAMPLIGHTER, 3.0)
	halo.position.y = 1.4
	_prize.add_child(halo)
	_prize.visible = GameState.get_flag("wood_free") and not GameState.has_item("jar_lamp")
	# low mist lying in the bog and the old one's clearing
	var wisp := GradientTexture2D.new()
	wisp.fill = GradientTexture2D.FILL_RADIAL
	wisp.fill_from = Vector2(0.5, 0.5)
	wisp.fill_to = Vector2(0.5, 0.0)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.6, 0.72, 0.7, 0.2), Color(0.6, 0.72, 0.7, 0.0)])
	wisp.gradient = fade
	for room: String in ["bog", "old", "posts"]:
		var r: Vector3 = ROOMS[room]
		for i in 7:
			var card := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(9, 9)
			quad.orientation = PlaneMesh.FACE_Y
			card.mesh = quad
			var m := _flat(Color.WHITE, true)
			m.albedo_texture = wisp
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			card.material_override = m
			card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			card.position = ground_at(Vector2(r.x, r.y) + Vector2.from_angle(i * 2.4) * r.z * 0.6 * fposmod(i * 0.37, 1.0)) + Vector3.UP * (0.25 + 0.05 * i)
			add_child(card)
			_mist.append(card)


## Has he been further in than this already, in a save from before it was there?
func _past(id: String) -> bool:
	match id:
		"shy": return GameState.get_flag("wood_stump") == true
		"heavy": return GameState.get_flag("wood_posts") == true
	return false


func _people() -> void:
	for room: String in LIVES:
		var r: Vector3 = ROOMS[room]
		for off: Vector2 in LIVES[room]:
			var big := room == "old"
			var c := LampCarrier.new((WoodFinale.SMALL if GameState.get_flag("wood_free") else WoodFinale.TALL) if big else 2.2, big)
			c.home = Vector2(r.x, r.y) + off
			c.at = c.home
			c.room = r
			c.freed = GameState.get_flag("wood_free")
			c.position = ground_at(c.at)
			c.rotation.y = PI * 0.5   # towards the way in
			add_child(c)
			c.pose(1.0, false)
			carriers.append(c)
			if big:
				old_one = c
				c.crack(old_hurt)
				c.clears(true)
	teacher = LampCarrier.new(2.2)
	teacher.home = TEACHER
	teacher.at = TEACHER
	teacher.room = TEACHER_ROOM
	teacher.freed = GameState.get_flag("wood_free")
	teacher.position = ground_at(TEACHER)
	add_child(teacher)
	teacher.pose(1.0, false)
	carriers.append(teacher)
	# lamps out among the trees
	var tries := 0
	while _roamers.size() < ROAMERS and tries < 2000:
		tries += 1
		var p := BOUNDS.position + Vector2(_rng.randf(), _rng.randf()) * BOUNDS.size
		var by := open_by(p)
		if by > -3.0 or by < -9.0:
			continue
		var c := LampCarrier.new(2.0)
		c.at = p
		c.home = p
		c.position = ground_at(p)
		c.freed = GameState.get_flag("wood_free")
		add_child(c)
		_roamers.append({"c": c, "turn": _rng.randf() * TAU})


## Four real lamps, handed to whichever flames are nearest him, and one for Firefly out on her own.
func _lamps() -> void:
	for i in 4:
		var l := OmniLight3D.new()
		l.light_color = LampCarrier.FLAME
		l.omni_range = 10.0
		l.light_energy = 2.0
		l.visible = false
		add_child(l)
		_lights.append(l)
	_her_light.light_color = Color(1.0, 0.92, 0.6)
	_her_light.light_energy = 2.4
	_her_light.visible = false
	add_child(_her_light)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.96
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 3
	var gold := _flat(Color(1.0, 0.86, 0.4, 0.5), true)
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_her_ring = _part(self, ring, gold, Vector3.ZERO)
	_her_ring.visible = false
	for i in 2:
		var paint := _flat(Color(0.5, 1.0, 0.45, 0.9), true)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.no_depth_test = true
		var round_him := _part(self, ring.duplicate() as TorusMesh, paint, Vector3.ZERO)
		(round_him.mesh as TorusMesh).inner_radius = 0.95 if i == 0 else 0.97
		round_him.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		round_him.visible = false
		if i == 0:
			_reach_ring = round_him
		else:
			_his_ring = round_him
	var arrow := CylinderMesh.new()
	arrow.top_radius = 0.3
	arrow.bottom_radius = 0.0
	arrow.height = 0.6
	arrow.radial_segments = 4
	arrow.rings = 0
	_mark = _part(self, arrow, _flat(Color(1.0, 0.84, 0.3), true), Vector3.ZERO)
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false


# --- The day in there ---------------------------------------------------------------------------------------------------

func _sun() -> DirectionalLight3D:
	return host.get_child(0) as DirectionalLight3D


func _air() -> Environment:
	return (host.get_child(1) as WorldEnvironment).environment


## 0 the wild's own day, 1 deep dusk.
func _dim(to: float) -> void:
	var sun := _sun()
	var air := _air()
	if sun == null or air == null:
		return
	if _day.is_empty():
		if to <= 0.0:
			return
		_day = {"sun": sun.light_energy, "colour": sun.light_color, "ambient": air.ambient_light_color, "energy": air.ambient_light_energy,
				"sky": air.background_color, "fog": air.fog_light_color, "thick": air.fog_density, "shadows": sun.shadow_enabled}
	_dark = to
	sun.light_energy = lerpf(_day["sun"], 0.16, to)
	sun.shadow_enabled = _day["shadows"] and to < 0.85   # hardly there by then, and the whole wood was drawn again to make them
	sun.light_color = (_day["colour"] as Color).lerp(Color(0.55, 0.68, 0.95), to)
	air.ambient_light_color = (_day["ambient"] as Color).lerp(Color(0.36, 0.45, 0.62), to)
	air.ambient_light_energy = lerpf(_day["energy"], 0.5, to)
	air.background_color = (_day["sky"] as Color).lerp(Color(0.07, 0.1, 0.14), to)
	air.fog_light_color = (_day["fog"] as Color).lerp(Color(0.09, 0.13, 0.17), to)
	air.fog_density = lerpf(_day["thick"], 0.018, to if TownEffects.on["wood_mist"] else 0.0)
	if to <= 0.0:
		_day = {}


func _leave() -> void:
	if not inside:
		return
	inside = false
	SaveGame.autosave_enabled = _kept_autosave
	_dim(0.0)
	sent = Vector2.INF
	_her_light.visible = false
	_her_ring.visible = false
	_rest_old()
	_mark.visible = false
	her_lamp.rest()
	if host.firefly != null:
		host.firefly.lamp = 1.0


func _arrive() -> void:
	inside = true
	host._pitch = deg_to_rad(PITCH)
	GameState.set_flag(Combat.FIREFLY_FLAG, true)
	_kept_autosave = SaveGame.autosave_enabled
	_save()
	SaveGame.autosave_enabled = false
	host.say("The Swamp Wood.")


func _save() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path.ends_with("tidesend.tscn"):
		var was := SaveGame.autosave_enabled
		SaveGame.autosave_enabled = true
		SaveGame.autosave(scene)
		SaveGame.autosave_enabled = was


# --- Playing it ---------------------------------------------------------------------------------------------------------

func _pip() -> Vector2:
	return Vector2(host.pip.position.x, host.pip.position.z)


func _ahead() -> Vector2:
	var y: float = host.pip.look.rotation.y
	return Vector2(sin(y), cos(y))


## Is anybody holding whatever is at `at` still? Pip by facing it, Firefly by her light once she is out ahead.
func watched(at: Vector2) -> bool:
	if _ahead().dot((at - _pip()).normalized()) > SEES:
		return true
	return sent != Vector2.INF and at.distance_to(sent) < her_reach()


func her_reach() -> float:
	return HER_LIGHT * (0.45 + 0.55 * strength) if strength > 0.0 else 0.0


func _process(delta: float) -> void:
	_t += delta
	var resting := _resting()
	var about: bool = host.pip != null and (not host.held or resting != null or scene_dark >= 0.0) and host.can_process()
	var deep := -1.0   # metres inside the wood's square
	if about:
		var p := _pip()
		deep = minf(minf(p.x - BOUNDS.position.x, BOUNDS.end.x - p.x), minf(p.y - BOUNDS.position.y, BOUNDS.end.y - p.y))
	_fart.tick(delta, deep > 0.0 and not _farting and not _busy)
	if deep > 0.0 and not inside:
		_arrive()
	elif deep < -3.0 and inside:
		_leave()
	if scene_dark >= 0.0:
		_dim(scene_dark)
	elif inside or _dark > 0.0:
		_dim(move_toward(_dark, clampf((deep + 2.0) / 16.0, 0.0, 1.0) if TownEffects.on["wood_dusk"] and not GameState.get_flag("wood_free") else 0.0, delta * 1.5))
	if not inside:
		for l in _lights:
			l.visible = false
		return
	host._cam_help.looked()   # it mustn't swing round by itself while he is trying to turn his back
	var mid: Vector3 = get_viewport().get_camera_3d().global_transform.affine_inverse() * (host.pip.look.global_position + Vector3.UP * 0.6)
	for m in _paints:
		m.set_shader_parameter("clear", mid)
	for card in _mist:
		card.visible = TownEffects.on["wood_mist"]
	_light_nearest()
	_her_lamp_tick(delta)
	_stump_tick()
	_prize_tick()


## Her real light goes wherever she really is, so the shadows swing as she flies, and comes up as the day goes out.
func _her_lamp_tick(delta: float) -> void:
	var her: Firefly3D = host.firefly
	if her == null:
		return
	if _resting() is WoodCamp:   # the fire has the shadows, and she has put hers down
		her_lamp.rest()
		return
	var dark := _dark if TownEffects.on["wood_firefly"] and her.visible else 0.0
	var at := to_local(her.global_position)
	her_lamp.shine(at, host.ground.height(Vector2(at.x, at.z)), strength, dark, delta)
	her.lamp = 1.0 - dark


func _light_nearest() -> void:
	var pip := _pip()
	var flames: Array = []
	for c in carriers:
		flames.append(c)
	for r in _roamers:
		if r["c"].visible:
			flames.append(r["c"])
	flames.sort_custom(func(a: LampCarrier, b: LampCarrier) -> bool: return a.at.distance_squared_to(pip) < b.at.distance_squared_to(pip))
	for i in _lights.size():
		_lights[i].visible = TownEffects.on["wood_lamps"] and i < flames.size()
		_lights[i].shadow_enabled = i == 0 and not TownEffects.on["wood_firefly"]   # one light with shadows at a time, and she has it
		if i < flames.size():
			var c := flames[i] as LampCarrier
			_lights[i].global_position = c.flame_at.global_position + Vector3.UP * 0.2
			_lights[i].light_color = LampCarrier.FLAME.lerp(LampCarrier.HOT, c.hot)
			_lights[i].light_energy = 0.4 if c.down > 0.0 else 2.0
			_lights[i].omni_range = 16.0 if c.big else 10.0
	# the three at the stump: one sways, the others are held
	for i in _stump_lamps.size():
		var sways := i == stump_lamp
		_stump_lamps[i].rotation.z = sin(_t * 2.3) * 0.34 if sways else 0.0
		_hands[i].visible = not sways and not GameState.get_flag("wood_stump")


## Where Firefly should be, in the wild's own metres, and Vector3.INF for where she always is (wilds.gd).
func her_place() -> Vector3:
	var resting := _resting()
	if resting != null:
		return resting.her_at
	if not inside or sent == Vector2.INF:
		return Vector3.INF
	return ground_at(sent) + Vector3.UP * 1.3


func _her_tick(delta: float) -> void:
	var free: bool = GameState.get_flag("wood_free") == true
	if not free:
		var had := strength
		strength = maxf(0.0, strength - delta / (HER_AHEAD if sent != Vector2.INF else HER_LASTS))
		if had > 0.5 and strength <= 0.5:
			host.say("Firefly's light is drawing in. She could do with a fart.")
		elif had > 0.25 and strength <= 0.25:
			host.say("Firefly is guttering. Fart next to her, or find a camp.")
	if sent != Vector2.INF and (strength <= 0.0 or sent.distance_to(_pip()) > 18.0):
		sent = Vector2.INF
		host.say("She comes back." if strength > 0.0 else "Firefly is nearly out. Fart next to her, or find a camp.")
	if host.firefly != null:
		host.firefly.glow = lerpf(FireflyFollower.GLOW_REST * 0.2, FireflyFollower.GLOW_FLARE if sent != Vector2.INF else FireflyFollower.GLOW_REST, strength) * her_lamp.beat + her_lamp.flare
	var out := sent != Vector2.INF
	_her_light.visible = out and not TownEffects.on["wood_firefly"]
	_her_ring.visible = out
	if out:
		_her_light.position = ground_at(sent) + Vector3.UP * 1.8
		_her_light.omni_range = her_reach() + 2.0
		_her_ring.position = ground_at(sent) + Vector3.UP * 0.12
		_her_ring.scale = Vector3(her_reach(), 1.0, her_reach())


func _physics_process(delta: float) -> void:
	if not inside or _busy:
		if _mark.visible or _his_ring.visible:
			_mark.visible = false
			_rest_old()
		return
	_her_tick(delta)
	var pip := _pip()
	var free: bool = GameState.get_flag("wood_free") == true
	if not quick and not free and not GameState.get_flag("wood_old") and _in_old():
		_meet_old()
		return
	_gates_tick(delta, pip, free)
	if _busy:   # somebody has started talking
		return
	_coach(pip)
	if not free and _old_tick(delta, pip):
		return
	for c in carriers:
		if c.big and not free:
			continue
		var seen := watched(c.at)
		if c.down > 0.0:
			c.down = maxf(0.0, c.down - delta)
		var here := pip.distance_to(Vector2(c.room.x, c.room.y)) < c.room.z + 2.0
		if c.down <= 0.0 and not seen and here and not free:
			var step := c.at.move_toward(pip, CREEP * (1.25 if strength <= 0.0 else 1.0) * (HURRY if heaving != "" else 1.0) * delta)
			for other in carriers:
				if other != c and step.distance_to(other.at) < 0.9 and step.distance_to(other.at) < c.at.distance_to(other.at):
					step = c.at + (c.at - other.at).normalized().orthogonal() * CREEP * delta
			var mid := Vector2(c.room.x, c.room.y)
			c.at = mid + (step - mid).limit_length(c.room.z)
			c.rotation.y = lerp_angle(c.rotation.y, atan2(pip.x - c.at.x, pip.y - c.at.y), minf(1.0, delta * 6.0))
			if c.at.distance_to(pip) < TOUCH:
				_touched(c)
				return
		c.position = ground_at(c.at)
		c.near = clampf(1.0 - c.at.distance_to(pip) / 9.0, 0.0, 1.0)
		c.pose(delta, seen and not free)
		_posts_tick(c)
	_roamers_tick(delta, pip, free)


## One step of the old one, and true if it came to a fight. See OLD_RUN_UP.
func _old_tick(delta: float, pip: Vector2) -> bool:
	var c := old_one
	var round_ := clampi(old_hurt, 0, 1)
	var far := c.at.distance_to(pip)
	var seen := watched(c.at)
	if c.down > 0.0:
		c.down = maxf(0.0, c.down - delta)
		_old_goes("hides")
	elif pip.distance_to(Vector2(c.room.x, c.room.y)) > c.room.z + 2.0:
		_old_goes("hides")
	elif _farting:   # whatever he was doing when it was let go is what it finds him doing
		pass
	elif _last_round():
		_old_goes("rages")
		_old_step(pip, (OLD_RAGE + 0.5 * _old_t) * delta)
	elif old_way == "shuts":
		if _old_t < 0.4:
			_old_step(pip, -7.0 * delta)
		elif _old_t > OLD_SHUTS:
			_old_goes("hides")
	elif seen:
		_old_goes("hides")
	elif old_way == "hides":
		_old_goes("backs")
	elif old_way == "backs":
		var was := c.at
		if far < OLD_RUN_UP:
			_old_step(pip, -6.0 * delta)
		if far >= OLD_RUN_UP or c.at.distance_to(was) < 3.0 * delta or _old_t > 2.0:   # far enough, or there are trees behind him
			_old_goes("comes")
			_old_feint = _rng.randf_range(4.6, 6.4)
	elif old_way == "comes":
		if _old_stop > 0.0:
			_old_stop -= delta
		else:
			_old_step(pip, OLD_PACE[round_] * delta)
			if round_ > 0 and far < _old_feint:   # the second time he stops short, to have it let go too soon
				_old_stop = _rng.randf_range(0.5, 1.1)
				_old_feint = 0.0
		if c.at.distance_to(pip) < OLD_OPENS[round_]:
			_old_goes("open")
			_fart._shout("NOW!", Color(0.5, 1.0, 0.45), 64)
			_noise("res://assets/audio/pokes/ting.ogg", 1.2)
			Feel.rumble(&"fart", 0.7)
	elif old_way == "open":
		_old_step(pip, OLD_GRAB[round_] * delta)
	_old_t += delta
	c.hot = move_toward(c.hot, 1.0 if old_way in ["open", "rages"] else 0.45 if old_way == "comes" else 0.0, delta * 4.0)
	c.position = ground_at(c.at)
	c.near = clampf(1.0 - c.at.distance_to(pip) / 9.0, 0.0, 1.0)
	c.pose(delta, old_way in ["hides", "shuts"])
	_old_rings(pip)
	if old_way in ["open", "rages"] and not _farting and c.at.distance_to(pip) < OLD_TOUCH:
		_touched(c)
		return true
	return false


func _old_goes(way: String) -> void:
	if old_way != way:
		old_way = way
		_old_t = 0.0
		_old_stop = 0.0


## Towards Pip, or away from him, inside his clearing.
func _old_step(pip: Vector2, by: float) -> void:
	var c := old_one
	var mid := Vector2(c.room.x, c.room.y)
	c.at = mid + (c.at + c.at.direction_to(pip) * by - mid).limit_length(c.room.z - 1.0)
	c.rotation.y = atan2(pip.x - c.at.x, pip.y - c.at.y)


func _old_rings(pip: Vector2) -> void:
	var on := old_way in ["backs", "comes", "open"]
	_reach_ring.visible = on
	_his_ring.visible = on
	if not on:
		return
	var at := ground_at(pip) + Vector3.UP * 0.12
	var near: float = OLD_OPENS[clampi(old_hurt, 0, 1)]
	_reach_ring.position = at
	_reach_ring.scale = Vector3(near, 1.0, near)
	_his_ring.position = at
	var far := minf(old_one.at.distance_to(pip), OLD_RUN_UP + 2.0)
	_his_ring.scale = Vector3(far, 1.0, far)
	var open := old_way == "open"
	(_his_ring.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.3, 0.12, 0.95) if open else Color(1.0, 0.72, 0.25, 0.9)
	(_reach_ring.material_override as StandardMaterial3D).albedo_color = Color(0.55, 1.0, 0.45, 1.0 if open else 0.55)


func _rest_old() -> void:
	_old_goes("hides")
	_reach_ring.visible = false
	_his_ring.visible = false


## Two rounds down he has stopped hiding, and only a fight will do.
func _last_round() -> bool:
	return old_hurt >= OLD_NEEDS - 1


## What to do next, up for as long as it's true, where a trick is being learnt: the first log, and the old one.
func _coach(pip: Vector2) -> void:
	var words := ""
	var at := Vector3.INF
	var always := false
	var g: Dictionary = _gates["heavy"]
	if GameState.get_flag("wood_free"):
		if not GameState.get_flag("wood_out"):   # an arrow over the way out, until he has been that way
			if pip.distance_to(OUT[1]) < 4.0:
				GameState.set_flag("wood_out")
			elif _in_old():
				at = ground_at(OUT[0].lerp(OUT[1], 0.4)) + Vector3.UP * 3.0
	elif _in_old():
		always = true
		words = _old_words(pip)
	elif not g["open"] and GameState.get_flag("wood_told_heavy") and _learning(pip):
		if heaving == "heavy":
			words = "Up it goes! Stand still and keep lifting."
		elif sent != Vector2.INF and teacher.at.distance_to(sent) < her_reach():
			words = "2 of 2: Firefly is watching it. Now go to the log and press Talk to lift."
			at = ground_at(GATES["heavy"][0]) + Vector3.UP * 2.4
		else:
			words = "That's the one. Press Talk to send Firefly to watch it." if _lamp_ahead() == teacher \
					else "1 of 2: There's a creature with a lamp behind Pip. Turn round and face it."
			at = teacher.position + Vector3.UP * 3.1
	_mark.visible = at != Vector3.INF
	if _mark.visible:
		_mark.position = at + Vector3.UP * 0.18 * sin(_t * 4.0)
		_mark.rotation.y = _t * 1.5
		_mark.scale = Vector3.ONE * clampf(_mark.global_position.distance_to(get_viewport().get_camera_3d().global_position) / 9.0, 0.3, 1.2)
	if words != "" and (always or host._said_t <= 0.3 or host._said.text == ""):   # anything else that was said gets its time first
		host.say(words)
		host._said_t = 0.3


func _old_words(pip: Vector2) -> String:
	if old_one.down > 0.0:
		return ""   # Firefly is saying something
	match old_way:
		"rages": return "He's stopped hiding. He's coming for Pip!"
		"shuts": return "He shut his jar! Let go of a big one just as he grabs."
		"backs": return "That's it. Keep Pip's back to him, and he'll give chase."
		"comes": return "He's chasing you! Hold Fart. Let go when his ring reaches the green one."
		"open": return "NOW! Let it go!"
	if sent != Vector2.INF and old_one.at.distance_to(sent) < her_reach() and _ahead().dot((old_one.at - pip).normalized()) <= SEES:
		return "He won't chase while Firefly is shining on him. Press Talk to call her back."
	return "He hides when Pip looks at him. Turn Pip's back, and he'll chase."


## The ones among the trees are no more solid than smoke, so the nearest couple come through the trunks for him. One that is looked at
## while still in among them carries on to open ground before it stops, so that none is left stood inside a tree. The camps are safe.
func _roamers_tick(delta: float, pip: Vector2, free: bool) -> void:
	var at_camp: bool = ["camp1", "camp2"].any(func(id: String) -> bool:
		var r: Vector3 = ROOMS[id]
		return pip.distance_to(Vector2(r.x, r.y)) < r.z)
	var near := _roamers.filter(func(r: Dictionary) -> bool:
		var c: LampCarrier = r["c"]
		return c.down <= 0.0 and c.at.distance_to(pip) < HUNTS_FROM and c.home.distance_to(pip) < LEASH)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["c"] as LampCarrier).at.distance_squared_to(pip) < (b["c"] as LampCarrier).at.distance_squared_to(pip))
	near = near.slice(0, 0 if free or at_camp or _in_old() or heaving != "" or _learning(pip) else hunters)
	var out := _dark_now()
	for r in _roamers:
		var c: LampCarrier = r["c"]
		c.visible = not out
		var seen := watched(c.at) and not free
		var hunting := near.has(r)
		if c.down > 0.0:
			c.down = maxf(0.0, c.down - delta)
		else:
			var to := c.at
			if hunting and (not seen or open_by(c.at) < 0.5):
				to = c.at.move_toward(pip, CREEP * delta)
			elif not hunting and not seen:
				r["turn"] += delta * 0.18
				to = c.at.move_toward(c.home + Vector2.from_angle(r["turn"]) * 1.6, CREEP * delta)
			if to != c.at:
				c.at = to
				c.rotation.y = lerp_angle(c.rotation.y, atan2(pip.x - to.x, pip.y - to.y), minf(1.0, delta * 6.0))
			if hunting and open_by(c.at) > 0.0 and c.at.distance_to(pip) < TOUCH:
				_touched(c)
				return
		c.position = ground_at(c.at)
		c.near = clampf(1.0 - c.at.distance_to(pip) / 9.0, 0.0, 1.0) if hunting else 0.0
		c.pose(delta, seen and (not hunting or open_by(c.at) >= 0.5))
		_posts_tick(c)


func _posts_tick(c: LampCarrier) -> void:
	var r: Vector3 = ROOMS["posts"]   # only with him there to see it, or the ones that wander among the trees light them by themselves
	if c.down > 0.0 or c.big or _pip().distance_to(Vector2(r.x, r.y)) > r.z + 2.0:
		return
	for i in POSTS.size():
		if not lit_posts[i] and c.at.distance_to(POSTS[i]) < 2.6:
			lit_posts[i] = true
			_post_flames[i].visible = true
			var left: int = lit_posts.count(false)
			if left == 0:
				GameState.set_flag("wood_posts")
				_open_gate("posts")
				host.say("All three alight. Something heavy moves out of the way.")
			else:
				host.say("A post takes the light. %d to go." % left)


## At the first heavy root there is the one behind him and nobody else.
func _learning(pip: Vector2) -> bool:
	return not _gates["heavy"]["open"] and pip.distance_to(Vector2(TEACHER_ROOM.x, TEACHER_ROOM.y)) < TEACHER_ROOM.z + 3.0


func _gates_tick(delta: float, pip: Vector2, free: bool) -> void:
	for id: String in _gates:
		var g: Dictionary = _gates[id]
		var kind: String = GATES[id][3]
		if g["open"] or kind == "sinks":
			continue
		if free:
			_open_gate(id)
			continue
		var at: Vector2 = GATES[id][0]
		var far := pip.distance_to(at)
		if far < 5.5 and id in ["shy", "heavy"] and not GameState.get_flag("wood_told_" + id):
			_tell(id)
			return
		if kind == "shy":
			_shy_tick(id, g, pip, far, delta)
		elif heaving == id:
			_heave_tick(id, g, delta)
		elif g["up"] > 0.0:
			_lift(id, g, maxf(0.0, g["up"] - delta * 3.0))
			if g["up"] <= 0.0 and kind == "heavy":
				_noise("res://assets/audio/pokes/slam.ogg", 0.9)
				Feel.rumble(&"fart", 0.5)


## Curled up while her light is on them, and for good once he has been through.
func _shy_tick(id: String, g: Dictionary, pip: Vector2, far: float, delta: float) -> void:
	var lit := sent != Vector2.INF and sent.distance_to(GATES[id][0]) < SHY_OF
	var side := signf((pip - (GATES[id][0] as Vector2)).dot(GATES[id][1]))
	if g["up"] <= 0.0:
		g["side"] = side
		if lit:
			host.say("The roots curl up. They'll stay that way while she's there.")
	elif g["up"] >= 1.0 and side != g["side"] and far > 1.2:
		GameState.set_flag(GATES[id][2])
		_open_gate(id)
		host.say("Through. Talk calls her back. She burns down faster out there.")
		return
	_lift(id, g, move_toward(g["up"], 1.0 if lit or (g["up"] > 0.0 and far < 1.6) else 0.0, delta * 1.2))


func _lift(id: String, g: Dictionary, to: float) -> void:
	g["up"] = to
	(g["shape"] as CollisionShape3D).set_deferred("disabled", to >= 0.9)
	if GATES[id][3] == "heavy":
		_tilt(id, LOG_HELD * to)
	else:
		(g["node"] as Node3D).position = (g["foot"] as Vector3) + Vector3.UP * to * ROOTS_GO


## How far roots go into the ground to be out of the way.
const ROOTS_GO := -3.4


## Which side of the way a log's foot is on, and the tree it ends up against: the one with more wood to it.
func _log_side(id: String) -> float:
	var side := func(s: float) -> float: return open_by(_log_tree(id, s))
	return 1.0 if side.call(1.0) < side.call(-1.0) else -1.0


func _log_tree(id: String, side: float) -> Vector2:
	var way := (GATES[id][1] as Vector2).normalized()
	return (GATES[id][0] as Vector2) + Vector2(way.y, -way.x) * side * LOG_TREE


func _tilt(id: String, degrees: float) -> void:
	((_gates[id]["node"] as Node3D).get_node("Hinge") as Node3D).rotation.z = -_log_side(id) * deg_to_rad(degrees)


func _heave(id: String) -> void:
	heaving = id
	_gates[id]["side"] = -1.0 if (_pip() - (GATES[id][0] as Vector2)).dot(GATES[id][1]) < 0.0 else 1.0
	_under(id, 0.0)
	_noise("res://assets/audio/rooms/creak.ogg", 0.8)


## Where he stands to it, nearer its loose end: up against it, and under it once it's up.
func _under(id: String, up: float) -> void:
	var way := (GATES[id][1] as Vector2).normalized()
	var at := (GATES[id][0] as Vector2) - Vector2(way.y, -way.x) * _log_side(id) * 1.2 + way * float(_gates[id]["side"]) * lerpf(1.1, 0.15, smoothstep(0.35, 1.0, up))
	host.pip.put(ground_at(at))
	var ahead := -way * float(_gates[id]["side"])
	host.pip.look.rotation.y = atan2(ahead.x, ahead.y)


func _arms_up(how: float) -> void:
	var face := PipFace.of(host.pip.look)
	if face != null:
		face._pose.lift = how
		face.mood = &"strain" if how > 0.0 else &"neutral"


func _noise(path: String, pitch: float) -> void:
	_thump.stream = load(path)
	_thump.pitch_scale = pitch
	_thump.play()


## Both hands full: he can't look round or send her anywhere. Moving lets go of it.
func _heave_tick(id: String, g: Dictionary, delta: float) -> void:
	if Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.5:
		_let_go()
		return
	if _farting:
		return
	host.still_for = 0.1
	if host._gait != "pip_creep":
		host._gait = "pip_creep"
		host._anim.play("pip_creep")
	host._anim.speed_scale = 0.7
	var was: float = g["up"]
	_lift(id, g, minf(1.0, was + delta / HEAVE))
	_under(id, g["up"])
	_arms_up(smoothstep(0.0, 0.3, g["up"]))
	if int(was * 6.0) != int(g["up"] * 6.0):
		Feel.rumble(&"fart", 0.2 + 0.3 * g["up"])
	if g["up"] < 1.0:
		return
	_let_go()
	GameState.set_flag(GATES[id][2])
	_open_gate(id)
	if id != "heavy" or quick:
		host.say("Up it goes, and it stays there.")
		return
	_busy = true   # he watches it go over, and then they talk about it
	host.still_for = 1.6
	await get_tree().create_timer(1.5, true, true).timeout
	if is_inside_tree():
		_tell("heavy_up")


func _let_go() -> void:
	if heaving != "":
		_arms_up(0.0)
		if _gates[heaving]["up"] < 1.0:   # out from under it, before it comes down
			_under(heaving, 0.0)
	heaving = ""


## Firefly explains a trick, where it is first needed. What to press follows, for as long as it takes to read.
func _tell(id: String) -> void:
	GameState.set_flag("wood_told_" + id)
	if quick:
		return
	_busy = true
	host._gait = "pip_idle"
	host._anim.speed_scale = 1.0
	host._anim.play("pip_idle")
	host.still_for = 0.2
	var box := DialogueBox.open(get_tree(), "wood_" + id, false, LINES)
	while is_instance_valid(box) and box.is_inside_tree():   # nothing else stops him walking off in the middle of it
		host.still_for = 0.2   # and long enough that the press that shuts the box doesn't send her off as well
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	_busy = false
	match id:
		"shy": _read("Face the roots. Talk sends Firefly ahead, the way Pip is looking.")
		"heavy": host.say("")   # _coach has it from here


func _open_gate(id: String, at_once := false) -> void:
	var g: Dictionary = _gates[id]
	if g["open"]:
		return
	g["open"] = true
	(g["shape"] as CollisionShape3D).set_deferred("disabled", true)
	var node: Node3D = g["node"]
	var down: Vector3 = (g["foot"] as Vector3) + Vector3.UP * ROOTS_GO
	if GATES[id][3] == "heavy":   # one last shove, and it goes over against the tree
		if at_once or quick:
			_tilt(id, LOG_LEANS)
			return
		var t := create_tween()
		t.tween_method(func(d: float) -> void: _tilt(id, d), LOG_HELD * float(g["up"]), LOG_LEANS, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_callback(func() -> void:
			Feel.rumble(&"fart", 1.0)
			_noise("res://assets/audio/pokes/slam.ogg", 0.7))
		t.tween_method(func(d: float) -> void: _tilt(id, d), LOG_LEANS, LOG_LEANS - 4.0, 0.14)
		t.tween_method(func(d: float) -> void: _tilt(id, d), LOG_LEANS - 4.0, LOG_LEANS, 0.16)
		return
	if g["up"] >= 1.0:
		return
	if at_once or quick:
		node.position = down
	else:
		create_tween().tween_property(node, "position", down, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		Feel.rumble(&"fart", 0.4)


## Down a dead end at the stump: back where he started, and the wood keeps count.
func _stump_tick() -> void:
	if _busy or GameState.get_flag("wood_stump"):
		return
	for i in STUMP_EXITS.size():
		if _pip().distance_to(STUMP_EXITS[i]) < 4.0:
			_stump(i)
			return


func _stump(way: int) -> void:
	_busy = true
	host.still_for = 1.2
	stump_right = stump_right + 1 if way == stump_lamp else 0
	await _blink()
	var r: Vector3 = ROOMS["stump"]
	host.place_pip(ground_at(Vector2(r.x + 5.0, r.y - 2.0)), -PI * 0.5)
	host._pitch = deg_to_rad(PITCH)
	stump_lamp = (stump_lamp + 1 + _rng.randi() % 2) % 3
	if stump_right >= STUMP_NEEDED:
		GameState.set_flag("wood_stump")
		_open_gate("stump")
		host.say("The wood gives up. There was a way behind the stump all along.")
	else:
		host.say("The same stump." if stump_right == 0 else "The same stump. But fewer roots. (%d of %d)" % [stump_right, STUMP_NEEDED])
	await _blink(true)
	_busy = false


func _blink(back := false) -> void:
	if quick:
		await get_tree().physics_frame
		return
	var t := create_tween()
	t.tween_property(_black, "color:a", 0.0 if back else 1.0, 0.3)
	await t.finished


## It has him: a fight. Winning only lays it out for a while; running leaves it dazed.
func _touched(c: LampCarrier) -> void:
	var held := heaving
	_let_go()
	if c == teacher and not _gates["heavy"]["open"]:
		Feel.rumble(&"fart", 0.8)
		c.at = c.home
		host.say("It touched him! He drops the log. Send Firefly to watch it first." if held != "" else "A cold hand on his shoulder. He jumps, and so does it.")
		return
	_busy = true
	fights += 1
	host.still_for = 1.0
	Feel.rumble(&"fart", 1.0)
	var result := "won"
	if not quick:
		var gone: Array = [host.pip, c, her_lamp]   # the game is paused in a fight, and her light would hang there over it
		if host.firefly != null:
			gone.append(host.firefly)
		var stand := func(at: Vector2) -> float: return host.ground.stand(at)
		result = await RoadFight.open(get_tree(), "wood_old_one" if c.big else "wood_lamplighter", "", {"ground": stand, "at": _pip(), "hide": gone})
		if not is_inside_tree():
			return
	await after_fight(c, result)
	_busy = false


func after_fight(c: LampCarrier, result: String) -> void:
	if result in ["won", "freed"]:
		if c.big:
			await _hurt_old()
		else:
			c.down = BEATEN_DOWN
	elif result != "lost":
		c.down = 6.0


func _hurt_old() -> void:
	old_hurt += 1
	var c := old_one
	if old_hurt < OLD_NEEDS:
		if quick:
			c.crack(old_hurt)
		else:
			_busy = true
			sent = Vector2.INF
			host.held = true
			await finale.reels(old_hurt)
			if not is_inside_tree():
				return
			host.held = false
			host.still_for = 0.3
			_busy = false
		c.down = 3.5
		c.at = c.home
		c.position = ground_at(c.at)
		c.pose(1.0, false)
		_old_goes("hides")
		GameState.set_flag("wood_old_hurt", old_hurt)
		_read("Firefly: \"%s\"" % ("That's one! He'll be craftier next time." if old_hurt == 1 else "That's two! He's not hiding any more, Pip. Here he comes!"))
		_save()
		return
	if not quick:
		_busy = true
		host.held = true
		c.down = 7.0
		c.pose(1.0, false)
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		await _blink()
		if not is_inside_tree():
			return
		await finale.end()
		if not is_inside_tree():
			return
	_free()
	if quick:
		_open_the_way_out()
		return
	take_jar()
	host.held = false
	host.still_for = 0.6
	var ahead := OUT[1] - OUT[0]
	host._pitch = deg_to_rad(13.0)   # low enough to see where it goes
	host.place_pip(ground_at(OUT[0] - ahead.normalized() * 9.0), atan2(ahead.x, ahead.y))
	_save()
	await _blink(true)
	if not is_inside_tree():
		return
	await _open_the_way_out()
	_busy = false


## The murk is off all of them, for good.
func _free() -> void:
	GameState.flags.erase("wood_old_hurt")
	GameState.set_flag("wood_free")
	var all := carriers.duplicate()
	for r in _roamers:
		all.append(r["c"])
	for c: LampCarrier in all:
		c.freed = true
		c.down = 0.0
		c.pose(1.0, false)
	old_one.scale = Vector3.ONE * WoodFinale.SMALL / old_one.tall
	old_one.at = old_one.home
	old_one.position = ground_at(old_one.at)
	old_one.crack(0)
	old_one.hot = 0.0
	_rest_old()
	old_one.flame_at.visible = false   # Pip has it
	strength = 1.0
	sent = Vector2.INF
	_prize.visible = quick and not GameState.has_item("jar_lamp")


func take_jar() -> void:
	if not GameState.has_item("jar_lamp"):
		GameState.add_item("jar_lamp")
	PipWear.put_on("jar_lamp")


## The first time he comes into the old one's clearing.
func _meet_old() -> void:
	_busy = true
	sent = Vector2.INF
	GameState.set_flag("wood_old")
	host.still_for = 1.0
	await _blink()
	if not is_inside_tree():
		return
	host.held = true
	await finale.meet()
	if not is_inside_tree():
		return
	host.held = false
	host.still_for = 0.6
	await _blink(true)
	_busy = false


## Two rounds down, every lamp goes dark but his and hers.
func _dark_now() -> bool:
	return old_hurt == OLD_NEEDS - 1 and not GameState.get_flag("wood_free") and _in_old()


func _in_old() -> bool:
	var r: Vector3 = ROOMS["old"]
	return _pip().distance_to(Vector2(r.x, r.y)) < r.z


func _prize_tick() -> void:
	var pip := _pip()
	if _prize.visible and pip.distance_to(PRIZE_AT) < 1.8:
		_prize.visible = false
		take_jar()
		_sounds.fart(1.0)
		host.say("The Lamplighter's Jar. He hangs it from a stick over his shoulder.")
		_save()
	if _chest.visible and pip.distance_to(CHEST_AT) < 1.6:
		_chest.visible = false
		GameState.set_flag("wood_chest")
		GameState.pebbles += 120
		GameState.add_item("pond_mint", 3)
		host.say("120 pebbles and three pond mints, and nobody looking.")


## What Talk does here: {id, words}.
func talk_offer() -> Dictionary:
	var pip := _pip()
	for camp: String in ["camp1", "camp2"]:
		var r: Vector3 = ROOMS[camp]
		if pip.distance_to(Vector2(r.x, r.y)) < 3.5:
			return {"id": "camp", "words": "make camp", "camp": camp}
	if pip.distance_to(NOTE_AT) < 2.2:
		return {"id": "note", "words": "read the note"}
	if pip.distance_to(Vector2(ROOMS["stump"].x, ROOMS["stump"].y)) < 3.0 and not GameState.get_flag("wood_stump"):
		return {"id": "scratches", "words": "read the stump"}
	for id: String in _gates:
		var to := (GATES[id][0] as Vector2) - pip
		if GATES[id][3] == "heavy" and not _gates[id]["open"] and to.length() < HEAVE_FROM and _ahead().dot(to.normalized()) > 0.3:
			return {"id": "heave", "words": "lift the log", "gate": id}
	if sent != Vector2.INF:
		return {"id": "call", "words": "call Firefly back"}
	return {"id": "send", "words": "send Firefly ahead"}


func hint() -> String:
	var bright := "bright" if strength > 0.66 else "fading" if strength > 0.25 else "guttering" if strength > 0.0 else "out"
	var posts := ""
	var room: Vector3 = ROOMS["posts"]
	if not GameState.get_flag("wood_posts") and _pip().distance_to(Vector2(room.x, room.y)) < room.z + 2.0:
		posts = "    ·    Posts lit %d of %d" % [lit_posts.count(true), POSTS.size()]
	if not GameState.get_flag("wood_free") and _in_old():
		posts = "    ·    The old one: %d to go" % (OLD_NEEDS - old_hurt)
	if heaving != "":
		return "The Swamp Wood    ·    Both hands full    ·    Move to let go"
	return "The Swamp Wood    ·    Firefly is %s%s    ·    Talk: %s" % [bright, posts, talk_offer()["words"]]


func use() -> void:
	if _busy:
		return
	match talk_offer()["id"]:
		"camp": _camp(talk_offer()["camp"])
		"note": _read(NOTE)
		"scratches": _read(STUMP_NOTE)
		"heave": _heave(talk_offer()["gate"])
		"call": sent = Vector2.INF
		"send":
			if strength <= 0.0:
				host.say("She hasn't got it in her. Fart next to her, or find a camp.")
				return
			var lamp := _lamp_ahead()
			if lamp != null:
				sent = lamp.at.move_toward(_pip(), 1.0)
				return
			var to := _pip()
			for i in 14:   # as far ahead as the open ground goes
				var next := to + _ahead() * (SEND / 14.0)
				if open_by(next) < 0.3:
					break
				to = next
			sent = to


## The nearest of them in front of him, which is what he means when he sends her that way.
func _lamp_ahead() -> LampCarrier:
	var best: LampCarrier = null
	if GameState.get_flag("wood_free"):
		return best
	var pip := _pip()
	var all := carriers.duplicate()
	for r in _roamers:
		all.append(r["c"])
	for c: LampCarrier in all:
		var to := c.at - pip
		if c.down <= 0.0 and open_by(c.at) > -0.5 and to.length() < SEND + 3.0 and _ahead().dot(to.normalized()) > 0.85 \
				and (best == null or to.length() < pip.distance_to(best.at)):
			best = c
	return best


## Longer up than the wild's other words, being longer.
func _read(words: String) -> void:
	host.say(words)
	host._said_t = 10.0


## The scene that is playing, if any.
func _resting() -> WoodScene:
	if finale.playing:
		return finale
	for camp: WoodCamp in camps.values():
		if camp.playing:
			return camp
	return null


## Which scene is due: the first rest says what a camp is for, a later one at the last camp has the horse. After that, and once they
## are all free, nobody says anything.
func _camp_scene(id: String) -> String:
	if GameState.get_flag("wood_free"):
		return ""
	if not GameState.get_flag("wood_camp1"):
		return "wood_camp1"
	return "wood_camp2" if id == "camp2" and not GameState.get_flag("wood_camp2") else ""


func _camp(id: String) -> void:
	_busy = true
	sent = Vector2.INF
	var what := _camp_scene(id)
	host.still_for = 2.0
	await _blink()
	if not is_inside_tree():
		return
	if not quick:
		host.held = true
		await (camps[id] as WoodCamp).rest(what)
		if not is_inside_tree():
			return
		host.held = false
		host.still_for = 0.6
	strength = 1.0
	her_lamp.ate()
	for flag in ["battle_hp", "battle_fp", "battle_light"]:
		GameState.flags.erase(flag)
	for c in carriers:
		c.down = 0.0
		c.at = c.home
		c.position = ground_at(c.at)
	if what != "":
		GameState.set_flag(what)
	_save()
	if what == "wood_camp1":
		_read("Firefly is bright again, and Pip's bruises have gone. A camp does both, as often as he likes.")
	else:
		host.say("Firefly is bright again.")
	await _blink(true)
	_busy = false


# --- Farts --------------------------------------------------------------------------------------------------------------

## For TownFart, which takes this for the district.
func pip_node() -> Node3D:
	return host.pip.look


func let_fart(size := 1.0) -> void:
	if _farting:
		return
	_farting = true
	_caught = old_way == "open"   # it takes a moment to come out, and it's when he let go that counts
	host.still_for = 1.1
	var anim: AnimationPlayer = host._anim
	anim.get_animation("pip_fart").loop_mode = Animation.LOOP_NONE
	anim.speed_scale = 1.0
	anim.play("pip_fart")
	host._gait = "pip_fart"
	await get_tree().create_timer(8.0 / 24.0).timeout
	if not is_inside_tree():
		return
	var ahead := _ahead()
	_cloud.let_go(host.pip.global_position, Vector3(ahead.x, 0.0, ahead.y), size)
	_sounds.fart(size)
	Feel.rumble(&"fart", minf(0.55 * size, 1.0))
	if not _busy:
		hit(size)
	await get_tree().create_timer(0.8).timeout
	_farting = false


## What a fart of `size` does to whatever is behind him, and to Firefly if she is near enough to eat it.
func hit(size: float) -> void:
	var pip := _pip()
	var ahead := _ahead()
	var her := sent if sent != Vector2.INF else pip
	if her.distance_to(pip) < 3.0:
		strength = minf(1.0, strength + 0.15 * size)
		her_lamp.ate()
	if GameState.get_flag("wood_free"):
		return
	for c in carriers:
		var to := c.at - pip
		if c.down > 0.0 or to.length() > (INF if c.big else REACH * size) or ahead.dot(to.normalized()) > BEHIND:
			continue
		if not c.big:
			c.down = FARTED_DOWN
		elif _busy:   # he is still reeling from the last
			pass
		elif _last_round():
			host.say("He doesn't even slow down.")
		elif old_way != "open" and not _caught:
			_old_goes("shuts")
			_noise("res://assets/audio/pokes/pop.ogg", 0.6)
		elif size > 1.0:
			_hurt_old()
		else:
			_old_goes("shuts")
			_fart._shout("Bigger!", Color(1.0, 0.8, 0.4), 48)
