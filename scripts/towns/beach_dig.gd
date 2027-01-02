class_name BeachDig
extends Node3D
## Digging on a beach at low tide (docs/recipes/strand.md): Pip at the edge of a hole on the real sand, his paws going left and right in turn. Wet sand slides back
## while he rests, faster as the sea gets near; baked sand has to be farted through; and some things pull back, and have to be let. The
## town says what is buried where (`spots`), and hears how each dig ends.

signal ended(id: String, how: String)     ## "out", "tide" (the sea got there first) or "left" (he walked away)

const REACH := 2.4
const IDLE := 0.45           ## seconds without a paw before the sand starts to go
const SLUMP := 1.1           ## digs a second that slide back in,
const SEA := 4.0             ## and this many more with the sea at the edge
const EASY := 0.35
const TUG := 1.5             ## seconds a thing pulls for
const TUGGED := 1.6          ## digs lost to each paw while it does
const SAND := Color("c9a874")
const WET := Color("8a6c48")
const DEEP := Color("4a3627")


## The digging itself, with nothing to look at, so that it can be checked.
class Hole:
	var need := 24.0
	var depth := 0.0
	var crusts: Array[float] = []      ## baked layers still there, shallowest first
	var tugs: Array[float] = []        ## and where the thing will pull back
	var tug := 0.0
	var easy := false
	var power := 1.0                   ## how much of a dig one paw does
	var _last := 0
	var _rest := 0.0

	func _init(how_deep: float, baked: Array = [], pulls: Array = []) -> void:
		need = how_deep
		crusts.assign(baked)
		tugs.assign(pulls)

	func baked() -> bool:
		return not crusts.is_empty() and depth >= crusts[0]

	func out() -> bool:
		return depth >= need

	## One go with one paw, -1 left, 1 right: "dug", "same" (the other one's turn), "baked", "tugged" or "out".
	func paw(side: int) -> String:
		if baked():
			return "baked"
		if tug > 0.0:
			depth = maxf(depth - TUGGED * (0.5 if easy else 1.0), 0.0)
			return "tugged"
		if side == _last:
			return "same"
		_last = side
		_rest = 0.0
		depth += power
		if not crusts.is_empty():
			depth = minf(depth, crusts[0])
		if not tugs.is_empty() and depth >= tugs[0]:
			tugs.pop_front()
			tug = TUG
		return "out" if out() else "dug"

	## `sea`: 0 far off, 1 at the edge of the hole.
	func wait(delta: float, sea: float) -> void:
		tug = maxf(tug - delta, 0.0)
		_rest += delta
		if _rest > IDLE and tug <= 0.0 and not baked():
			depth = maxf(depth - (SLUMP + SEA * sea) * (EASY if easy else 1.0) * delta, 0.0)

	func fart() -> bool:
		if not baked():
			return false
		crusts.pop_front()
		_rest = 0.0
		return true


var town: Node3D
var folk: TownFolk
var ground: TownGround
var spots := {}              ## id -> {at (Vector2), hole (Hole), node, thing, sink, heap, dark, gone}
var active := ""             ## the one he is digging
var _bar: ProgressBar
var _say: Label
var _ui := CanvasLayer.new()
var _spray: Array[CPUParticles3D] = []
var _noise := AudioStreamPlayer.new()
var _bob := 0.0
var _roll := 0.0
var _pressed := false        ## let go of Talk first, or the press that began it would end it
var _last_word := ""


func _init(for_town: Node3D, with_folk: TownFolk) -> void:
	town = for_town
	folk = with_folk
	ground = town.get("ground")
	name = "BeachDig"


func _ready() -> void:
	_ui.layer = 11
	_ui.visible = false
	add_child(_ui)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -260
	box.offset_right = 260
	box.offset_top = -150
	box.offset_bottom = -50
	box.add_theme_constant_override("separation", 10)
	_ui.add_child(box)
	_say = Label.new()
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.add_theme_font_size_override("font_size", 30)
	_say.add_theme_color_override("font_color", Color("fff6d8"))
	_say.add_theme_color_override("font_outline_color", Color("4a3520"))
	_say.add_theme_constant_override("outline_size", 10)
	box.add_child(_say)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(520, 22)
	for part: Array in [["background", Color("4a3627")], ["fill", Color("e9bf6c")]]:
		var s := StyleBoxFlat.new()
		s.bg_color = part[1]
		s.border_color = Color("fff6d8")
		s.set_border_width_all(3 if part[0] == "background" else 0)
		s.set_corner_radius_all(10)
		_bar.add_theme_stylebox_override(part[0], s)
	box.add_child(_bar)
	for i in 2:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = 14
		p.lifetime = 0.6
		p.explosiveness = 0.95
		p.spread = 22.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 3.6
		p.gravity = Vector3(0, -9.0, 0)
		p.scale_amount_min = 0.5
		var grain := SphereMesh.new()
		grain.radius = 0.055
		grain.height = 0.11
		grain.radial_segments = 6
		grain.rings = 3
		p.mesh = grain
		p.material_override = BeachThings.shade(SAND)
		add_child(p)
		_spray.append(p)
	_noise.volume_db = -6.0
	_noise.stream = preload("res://assets/audio/pokes/rustle.ogg")
	add_child(_noise)


# --- What is buried --------------------------------------------------------------------------------------------------------------------

## Something to dig up. `thing`: what comes up, its origin at its foot; `sink`: how far down it starts, `peep`: how much of it shows before he has begun.
func bury(id: String, at: Vector2, hole: Hole, thing: Node3D, sink := 1.1, peep := 0.3) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, ground.height(at), at.y)
	add_child(node)
	var heap := MeshInstance3D.new()
	heap.mesh = _rim()
	heap.material_override = BeachThings.shade(SAND.darkened(0.16))   # turned over and still damp, so that it shows on the beach
	node.add_child(heap)
	var dark := MeshInstance3D.new()
	var flat := CylinderMesh.new()
	flat.top_radius = 0.86
	flat.bottom_radius = 0.86
	flat.height = 0.02
	flat.radial_segments = 22
	flat.rings = 1
	dark.mesh = flat
	dark.material_override = _plain(DEEP)
	dark.position.y = 0.03
	node.add_child(dark)
	var crust := MeshInstance3D.new()
	var lid := CylinderMesh.new()
	lid.top_radius = 0.78
	lid.bottom_radius = 0.84
	lid.height = 0.10
	lid.radial_segments = 7
	lid.rings = 1
	crust.mesh = lid
	crust.material_override = BeachThings.shade(Color("e3cfa0"))
	crust.position.y = 0.16
	node.add_child(crust)
	node.add_child(thing)
	spots[id] = {"at": at, "hole": hole, "node": node, "thing": thing, "sink": sink, "peep": peep, "heap": heap, "dark": dark, "crust": crust, "gone": false}   # and "shut": not to be dug yet
	show_hole(id)


static func _plain(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	return m


static var _ring: ArrayMesh
## The sand thrown up round a hole, one metre high.
static func _rim() -> ArrayMesh:
	if _ring != null:
		return _ring
	var line: Array[Vector2] = [Vector2(0.55, 0.0), Vector2(0.8, 0.62), Vector2(1.0, 1.0), Vector2(1.25, 0.7), Vector2(1.6, 0.2), Vector2(1.9, -0.15)]
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var at := func(i: int, k: int) -> Vector3:
		var a := TAU * (i % n) / n
		var lump := 1.0 + 0.09 * sin(a * 3.0 + 1.0) + 0.06 * sin(a * 7.0)
		return Vector3(cos(a) * line[k].x * lump, line[k].y * lump, sin(a) * line[k].x * lump)
	for i in n:
		for k in line.size() - 1:
			for v: Vector3 in [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k), at.call(i + 1, k), at.call(i, k + 1), at.call(i + 1, k + 1)]:
				t.set_smooth_group(0)
				t.add_vertex(v)
	t.index()
	t.generate_normals()
	_ring = t.commit()
	return _ring


## How a hole looks, as deep as it is.
func show_hole(id: String) -> void:
	var s: Dictionary = spots[id]
	var h: Hole = s["hole"]
	var part := 1.0 if s["gone"] else clampf(h.depth / h.need, 0.0, 1.0)
	(s["heap"] as Node3D).scale = Vector3(lerpf(0.62, 1.0, part), lerpf(0.36, 0.5, part), lerpf(0.62, 1.0, part))
	(s["dark"] as Node3D).scale = Vector3(1, 1, 1) * lerpf(0.5, 1.0, part)
	(s["dark"] as Node3D).visible = part > 0.05
	(s["crust"] as Node3D).visible = not s["gone"] and h.baked()
	var thing: Node3D = s["thing"]
	if not s["gone"]:
		thing.position.y = lerpf(-float(s["sink"]) + float(s["peep"]), 0.05, part) - (0.14 * sin(h.tug / TUG * PI) if h.tug > 0.0 else 0.0)


## Dot's spade (StrandHelping), once he has it.
static func power_now() -> float:
	return 1.5 if GameState.has_item("dots_spade") else 1.0


## It is up, and he has it: the hole stays.
func emptied(id: String, keep := false) -> void:
	var s: Dictionary = spots[id]
	s["gone"] = true
	(s["thing"] as Node3D).visible = keep
	(s["thing"] as Node3D).position.y = 0.05
	show_hole(id)


func near(pip: Vector3) -> String:
	for id: String in spots:
		var s: Dictionary = spots[id]
		if not s["gone"] and not s.get("shut", false) and Vector2(pip.x, pip.z).distance_to(s["at"]) < REACH and dry(id):
			return id
	return ""


func dry(id: String) -> bool:
	return ground.level < (spots[id]["node"] as Node3D).position.y + 0.02


## 0 with the sea right out, 1 with it at the edge of the hole.
func sea_at(id: String) -> float:
	if (spots[id]["node"] as Node3D).position.y > float(TownGround.LEVELS["high"]):
		return 0.0   # it never comes up this far
	var low := float(TownGround.LEVELS["low"])
	return clampf((ground.level - low) / maxf((spots[id]["node"] as Node3D).position.y - low, 0.05), 0.0, 1.0)


# --- Digging it -----------------------------------------------------------------------------------------------------------------------

func begin(id: String) -> void:
	active = id
	_pressed = true
	_last_word = ""
	folk.talking = true
	folk.hush()
	var s: Dictionary = spots[id]
	var hole: Vector3 = (s["node"] as Node3D).position
	(s["hole"] as Hole).easy = MinigameAssist.easy()
	(s["hole"] as Hole).power = power_now()
	var pip: TownWalker = town.get("pip")
	# at the side he came from, along the beach, so that the sea is in the picture behind him
	var side := -1.0 if pip.position.x < hole.x else 1.0
	for go: float in [side, -side]:
		var p := Vector2(hole.x + go * 1.45, hole.z - 0.1)
		if ground.can_walk(p):
			pip.put(Vector3(p.x, ground.stand(p, pip.position.y), p.y))
			side = go
			break
	pip.look.position.y = 0.0
	pip.look.rotation.y = -side * PI * 0.5
	var back := -4.0 if ground.house_at(Vector2(hole.x, hole.z - 4.0), 2.0) < 0 else 4.4   # from the land, unless something stands there
	folk.view = [hole + Vector3(-side * 1.9, 2.5, back), hole + Vector3(side * 0.35, 0.35, 0)]
	folk.firefly_at = hole + Vector3(-side * 1.5, 1.15, 0.5)
	_ui.visible = not folk.quick


func _physics_process(delta: float) -> void:
	if active == "" or bool(town.get("asleep")):
		return
	var s: Dictionary = spots[active]
	var h: Hole = s["hole"]
	var pip: TownWalker = town.get("pip")
	h.wait(delta, sea_at(active))
	_bob = move_toward(_bob, 0.0, delta * 5.0)
	_roll = move_toward(_roll, 0.0, delta * 1.2)
	pip.look.rotation.x = 0.42 + 0.16 * _bob
	pip.look.rotation.z = _roll
	if _pressed:
		_pressed = Input.is_action_pressed("talk")
	elif Input.is_action_just_pressed("talk"):
		_finish("left")
		return
	if not dry(active):
		h.depth *= 0.5
		_finish("tide")
		return
	if Input.is_action_just_pressed("move_left"):
		paw(-1)
	elif Input.is_action_just_pressed("move_right"):
		paw(1)
	elif Input.is_action_just_pressed("fart"):
		fart()
	if active != "":
		show_hole(active)
		_bar.value = h.depth / h.need * 100.0
		_say.text = "Baked hard. Fart on it!" if h.baked() else "It's pulling back. Let it!" if h.tug > 0.0 else _last_word if _last_word != "" else "The sea's coming!" if sea_at(active) > 0.1 else "Left paw, right paw"


func paw(side: int) -> void:
	var s: Dictionary = spots[active]
	var did := (s["hole"] as Hole).paw(side)
	_last_word = "The other paw!" if did == "same" else ""
	if did in ["baked", "same"]:
		_bob = 0.3
		return
	_bob = 1.0
	_roll = 0.13 * side
	var pip: TownWalker = town.get("pip")
	var p := _spray[0 if side < 0 else 1]
	var ahead := Vector3(sin(pip.look.rotation.y), 0, cos(pip.look.rotation.y))
	p.position = pip.position + ahead * 0.7 + Vector3(0, 0.25, 0) + ahead.cross(Vector3.UP) * 0.2 * side
	p.direction = -ahead * 0.7 + Vector3.UP
	p.restart()
	_noise.pitch_scale = randf_range(0.75, 1.15)
	_noise.play()
	Feel.rumble(&"tick")
	if did == "out":
		_finish("out")


func fart() -> void:
	var h: Hole = spots[active]["hole"]
	folk.puff(1.0 if h.baked() else 0.5)
	if h.fart():
		_bob = 1.0
		for p in _spray:
			p.position = (spots[active]["node"] as Node3D).position + Vector3(0, 0.3, 0)
			p.direction = Vector3.UP
			p.restart()


func _finish(how: String) -> void:
	var id := active
	active = ""
	_ui.visible = false
	var pip: TownWalker = town.get("pip")
	pip.look.rotation.x = 0.0
	pip.look.rotation.z = 0.0
	if not spots[id]["gone"]:
		show_hole(id)
	folk.firefly_at = Vector3.INF
	folk.view = []
	folk.talking = false
	ended.emit(id, how)
