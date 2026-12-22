extends Node3D
## Christmas, the villagers, and the blood (THE-179). The room is dressed from boxes and balls; the villagers are the
## game's own creatures in hats, each landing on him on a beat; the blood is after Kill Bill, and mostly for show.

const Maker := preload("maker.gd")
const RED := Color(0.9, 0.12, 0.2)
const GREEN := Color(0.1, 0.55, 0.32)
const GOLD := Color(1.0, 0.82, 0.3)
const BLOOD := Color(0.86, 0.03, 0.1)
const LIGHTS: Array[Color] = [RED, GOLD, Color(0.3, 0.9, 0.5), Color(0.35, 0.65, 1.0), Color(1.0, 0.45, 0.75)]
## Who comes, in order: creature, skin, height. Every one of them has been wronged.
const CAST := [
	["squirrel", "", 0.95], ["frog", "", 0.95], ["rabbit", "", 1.0], ["squirrel", "nutley", 0.95], ["goose", "", 1.05],
	["frog", "bulratha", 1.15], ["beetle", "", 0.9], ["newt", "", 1.0], ["squirrel", "pellicott", 0.95], ["badger", "", 1.25],
	["frog", "croaksworth", 1.05], ["fennick", "", 1.1], ["goat", "", 1.25], ["old_mole", "", 1.05], ["frog", "spawnbury", 1.0],
	["owl", "", 1.15], ["stilt_licker", "", 1.4], ["squirrel", "twitch", 0.95], ["hargreaves", "", 1.2], ["donkey", "", 1.35],
	["fitchwell", "", 1.1], ["shellingham", "", 1.1], ["lodgemoor", "", 1.2], ["mushroom_king", "", 1.3], ["frog", "toad_grump", 1.2],
	["teeterlow", "", 1.5], ["ox", "", 1.6], ["snail", "", 1.1],
]
const PATIENT := 12  # this many land every other beat, then the queue loses patience and it's every beat

var stomps := 0
var _villagers: Array[KitCreature] = []
var _bulbs: Array[MeshInstance3D] = []
var _bulb_mats: Array[StandardMaterial3D] = []
var _stream: CPUParticles3D
var _burst: CPUParticles3D
var _pool: MeshInstance3D
var _pool_size := 0.0


static func hat(size: float) -> Node3D:
	var root := Node3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.012 * size
	cone.bottom_radius = 0.17 * size
	cone.height = 0.34 * size
	var rim := TorusMesh.new()
	rim.inner_radius = 0.12 * size
	rim.outer_radius = 0.2 * size
	for part: Array in [[cone, RED, 0.17], [rim, Color.WHITE, 0.0]]:
		var m := MeshInstance3D.new()
		m.mesh = part[0]
		m.position.y = float(part[2]) * size
		m.material_override = Maker.paint(part[1], 0.007)
		root.add_child(m)
	var bobble := _ball(0.055 * size, Color.WHITE)
	bobble.position.y = 0.35 * size
	root.add_child(bobble)
	return root


static func _ball(r: float, colour: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	var m := MeshInstance3D.new()
	m.mesh = s
	m.material_override = Maker.paint(colour, 0.007)
	return m


func _ready() -> void:
	_build_tree(Vector3(-1.75, 0.0, -2.1))
	for gift: Array in [[Vector3(-1.1, 0.17, -1.9), 0.34, RED, GOLD], [Vector3(-2.35, 0.13, -1.75), 0.26, GREEN, Color.WHITE],
			[Vector3(-1.5, 0.11, -1.35), 0.22, Color(0.35, 0.55, 0.95), RED]]:
		_build_gift(gift[0], gift[1], gift[2], gift[3])
	for c in LIGHTS:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = c
		_bulb_mats.append(mat)
	for i in 34:  # strung along the wall, sagging between nails
		var z := -3.3 + i * 0.2
		_bulb(Vector3(-0.05, 2.62 - 0.22 * absf(sin(z * PI / 1.7)), z), i, 0.036)
	var wreath := TorusMesh.new()
	wreath.inner_radius = 0.14
	wreath.outer_radius = 0.26
	var ring := MeshInstance3D.new()
	ring.mesh = wreath
	ring.material_override = Maker.paint(GREEN)
	ring.rotation.z = PI / 2
	ring.position = Vector3(-0.06, 1.85, -1.25)
	add_child(ring)
	for i in 6:
		_bulb(ring.position + Vector3(-0.07, 0.2 * sin(i * TAU / 6), 0.2 * cos(i * TAU / 6)), i, 0.026)
	_snow()
	_stream = _spurt(300, 1.25, 8.0)
	_burst = _spurt(70, 0.9, 40.0)
	_burst.one_shot = true
	_burst.explosiveness = 0.9
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.012
	_pool = MeshInstance3D.new()
	_pool.mesh = disc
	_pool.material_override = Maker.paint(BLOOD, 0.0)
	_pool.visible = false
	add_child(_pool)


func _build_tree(at: Vector3) -> void:
	for i in 4:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.72 - i * 0.14
		cone.height = 0.75
		var m := MeshInstance3D.new()
		m.mesh = cone
		m.position = at + Vector3(0.0, 0.6 + i * 0.42, 0.0)
		m.material_override = Maker.paint(GREEN.darkened(0.1 * (3 - i)))
		add_child(m)
		for j in 7:
			var r := 0.66 - i * 0.14
			var a := j * TAU / 7 + i
			var bauble := _ball(0.05, LIGHTS[(i + j) % LIGHTS.size()])
			bauble.position = at + Vector3(cos(a) * r, 0.3 + i * 0.42, sin(a) * r)
			add_child(bauble)
	var star := _ball(0.11, GOLD)
	star.position = at + Vector3(0.0, 2.28, 0.0)
	star.scale = Vector3(1.0, 1.25, 1.0)
	add_child(star)


func _build_gift(at: Vector3, size: float, paper: Color, ribbon: Color) -> void:
	for part: Array in [[Vector3.ONE, paper], [Vector3(1.03, 1.03, 0.2), ribbon], [Vector3(0.2, 1.03, 1.03), ribbon]]:
		var box := BoxMesh.new()
		box.size = (part[0] as Vector3) * size
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = at
		m.rotation.y = at.x * 2.0
		m.material_override = Maker.paint(part[1], 0.006)
		add_child(m)


func _bulb(at: Vector3, i: int, r: float) -> void:
	var b := _ball(r, Color.WHITE)
	b.material_override = _bulb_mats[i % _bulb_mats.size()]
	b.position = at
	add_child(b)
	_bulbs.append(b)


func _snow() -> void:
	var p := CPUParticles3D.new()
	var flake := SphereMesh.new()
	flake.radius = 0.018
	flake.height = 0.036
	flake.radial_segments = 8
	flake.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material = mat
	p.mesh = flake
	p.amount = 420
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.0, 0.1, 4.0)
	p.position = Vector3(-3.0, 4.0, 0.0)
	p.direction = Vector3.DOWN
	p.spread = 12.0
	p.gravity = Vector3(0.05, -0.05, 0.0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.1
	add_child(p)


func _spurt(amount: int, life: float, spread: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.034
	drop.height = 0.085
	drop.radial_segments = 10
	drop.rings = 5
	drop.material = Maker.paint(BLOOD, 0.008)
	p.mesh = drop
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = 4.2
	p.initial_velocity_max = 5.6
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.9
	p.local_coords = false
	add_child(p)
	return p


## The fountain. `power` 0 is off; it jumps with the beat like something with a pulse, which is the last anyone sees of that.
func fountain(at: Vector3, towards: Vector3, power: float) -> void:
	_stream.emitting = power > 0.02
	_stream.global_position = at
	_stream.direction = towards
	_stream.initial_velocity_min = 5.4 * power
	_stream.initial_velocity_max = 6.6 * power


func splash(at: Vector3, amount: int) -> void:
	_burst.global_position = at
	_burst.amount = amount
	_burst.restart()


func pool(at: Vector3, grow: float) -> void:
	_pool.visible = true
	_pool.position = Vector3(at.x, 0.012, at.z)
	_pool_size += grow
	_pool.scale = Vector3(0.62, 1.0, 1.0) * sqrt(_pool_size)


func twinkle(beat: float) -> void:
	for i in _bulb_mats.size():
		var on := posmod(int(floorf(beat * 2.0)) + i, LIGHTS.size()) < 3
		_bulb_mats[i].albedo_color = LIGHTS[i].lightened(0.25) if on else LIGHTS[i].darkened(0.6)


## Brings the villagers in. They're made one a frame, well before they're wanted, so nothing stalls.
func invite_one() -> void:
	if _villagers.size() >= CAST.size():
		return
	var who: Array = CAST[_villagers.size()]
	var v := KitCreature.new()
	v.creature = who[0]
	v.skin = who[1]
	v.height = who[2]
	v.walking = true
	v.visible = false
	add_child(v)
	var h := hat(1.15)
	h.position = Vector3(0.0, float(who[2]) * 0.93, 0.0)
	v.add_child(h)
	_villagers.append(v)
	v.process_mode = Node.PROCESS_MODE_DISABLED


## When villager `i` lands, in beats from the first landing.
static func landing(i: int) -> float:
	return float(i + mini(i, PATIENT))


## Moves everybody. `since` is beats from the first landing. Returns how flat he is now.
func parade(since: float, body: Vector3) -> float:
	var flat := 0.0
	for i in _villagers.size():
		var v := _villagers[i]
		var t := since - landing(i)
		var here := t > -4.5 and t < 5.0
		v.visible = here
		v.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
		if not here:
			continue
		var y := 0.0
		if t > -1.0 and t < 0.0:
			y = 0.3 * (t + 1.0) + 2.6 * (t + 1.0) * -t
		elif t >= 0.0 and t < 0.45:
			y = 0.3 - 0.12 * sin(t / 0.45 * PI)
			flat = sin(t / 0.45 * PI)
		elif t < 1.1 and t > 0.0:
			var u := (t - 0.45) / 0.65
			y = 0.3 * (1.0 - u) + 1.0 * u * (1.0 - u)
		v.position = Vector3(body.x, y, body.z + t * 1.05)
		v.rotation.y = 0.0
		v.scale = Vector3(1.0 + 0.2 * flat, 1.0 - 0.25 * flat, 1.0 + 0.2 * flat) if t >= 0.0 and t < 0.45 else Vector3.ONE
	return flat
