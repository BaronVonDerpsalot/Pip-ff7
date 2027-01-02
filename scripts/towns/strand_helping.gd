class_name StrandHelping
extends Node3D
## People in trouble on the Strand (THE-494, docs/recipes/in-trouble.md): Mr Bunting, whose deckchair has shut on him; Mr Wadley, a goose with nothing on, who
## has lost his towel under the sand; and Dot, who has found her X and lost her spade. What is kept is StrandQuest's (`unfolded`, `towel`, `dried`, `treasure`).

const BUNTING := {"creature": "rabbit_gent_bright", "height": 1.05}
const WADLEY := {"creature": "goose", "height": 0.9}
const DOT := {"creature": "tortoise", "height": 0.95}
const CHAIR := Vector2(216, 112)
const CHAIR_TURN := -0.35                ## the way it faces: out to sea, and a little towards the road
const TOWEL := Vector2(226, 144)         ## under here, dry only with the sea out
const SHALLOWS := 230.0                  ## Mr Wadley keeps to this x, and goes in and out with the sea
const AFLOAT_IN := 0.42                  ## in this much water
const DRY := Vector2(229, 115)           ## and stands here once he is decent
const X := Vector2(330, 98)
const DOT_BY := Vector2(333.4, 96.6)     ## where she gets out of the way to
const PAYS := {"chair": 15, "towel": 25, "x": 30}
const RED := Color("c8553d")
const PALE := Color("f6ead0")
const BLUE := Color("3f7f9c")
const WOODEN := Color("a8794c")
const RAIL := 1.5                        ## metres of a deckchair's side

var quest: StrandQuest
var town: Node3D
var folk: StrandFolk
var ground: TownGround
var pulls := 0                           ## how often he has pulled the chair
var _chair := Node3D.new()
var _frames: Array[Node3D] = []
var _seat := Node3D.new()                ## the canvas, made anew for each shape
var _cloth: Node3D                       ## over the chair, once he has been away
var _marks := Node3D.new()               ## Dot's X
var _his: Node3D                         ## Mr Wadley's towel, round his neck
var _z := 126.0
var _in_sea := true
var _t := 0.0


func _init(for_quest: StrandQuest) -> void:
	quest = for_quest
	town = quest.town
	folk = quest.folk
	ground = quest.ground
	name = "StrandHelping"


func _ready() -> void:
	_build_chair()
	_build_x()
	_dress_wadley()
	_give_map()
	quest.dig.bury("towel", TOWEL, BeachDig.Hole.new(26, [14.0]), _rolled_towel(), 0.9, 0.3)
	quest.dig.bury("x", X, BeachDig.Hole.new(34, [12.0], [22.0]), _chest(), 1.0, 0.0)
	folk.trouble.add("bunting", "st_bunting_shouts", _heard.bind("st_bunting"), func() -> bool: return quest.unfolded, "", false)
	folk.trouble.add("wadley", "st_wadley_shouts", _heard.bind("st_wadley"), func() -> bool: return quest.dried, "strand_towel", false)
	folk.trouble.add("dot", "st_dot_shouts", _heard.bind("st_dot"), func() -> bool: return quest.treasure, "strand_x", false)


func _heard(id: String) -> bool:
	return folk.heard.has(id)


## Everything as the story has it.
func show_all() -> void:
	shape("flat" if quest.unfolded else "shut")
	_cloth.visible = quest.unfolded
	if quest.unfolded:
		_put(folk.who("bunting"), folk._on(CHAIR + Vector2(1.9, 0.6)), 0.2)
	if quest.towel or quest.dried:
		quest.dig.emptied("towel")
	_in_sea = not quest.dried
	_his.visible = quest.dried
	if quest.dried:
		_put(folk.who("wadley"), folk._on(DRY), 0.3)
	if quest.treasure:
		quest.dig.emptied("x", true)
	_x_shown()
	if _heard("st_dot"):
		_put(folk.who("dot"), folk._on(DOT_BY), TownFolk._towards(DOT_BY, X))


## The dig is hers to give: until she has stepped off it there is only the X.
func _x_shown() -> void:
	var open := _heard("st_dot") or quest.treasure
	quest.dig.spots["x"]["shut"] = not open
	(quest.dig.spots["x"]["node"] as Node3D).visible = open and (quest.treasure or (quest.dig.spots["x"]["hole"] as BeachDig.Hole).depth > 0.0 or quest.dig.active == "x")
	_marks.visible = not (quest.dig.spots["x"]["node"] as Node3D).visible


func _put(n: Dictionary, at: Vector3, turn: float) -> void:
	quest._stand(n, at, turn)
	(n["stops"] as Array)[0]["at"] = at
	n["path"] = PackedVector3Array([at])


func _process(delta: float) -> void:
	_t += delta
	var pip: Vector3 = (town.get("pip") as Node3D).position
	if _in_sea:
		_float()
	if quest.unfolded and not _cloth.visible and pip.distance_to(_chair.position) > 24.0:
		_cloth.visible = true
	for p in folk.trouble.people:
		if p["id"] == "dot" and p.has("worn") and not p.has("lowered"):   # her neck is a good deal lower than her head says
			p["lowered"] = true
			for piece: Node3D in p["worn"]:
				((piece.get_child(0) if piece is BoneAttachment3D else piece) as Node3D).global_position += Vector3.DOWN * 0.24
	if quest.dig.active == "x" and _marks.visible or quest.dig.active == "" and not folk.talking:
		_x_shown()


## Mr Wadley goes where there is enough sea to sit in.
func _float() -> void:
	var n := folk.who("wadley")
	var deep := ground.level - AFLOAT_IN
	for i in 400:
		var h := ground.height(Vector2(SHALLOWS, _z))
		if absf(h - deep) < 0.02:
			break
		_z = clampf(_z + (0.1 if h > deep else -0.1), 110.0, 186.0)
	var at := Vector3(SHALLOWS, ground.level - 0.2 + 0.035 * sin(_t * 1.7), _z)
	(n["body"] as Node3D).position = at
	(n["body"] as Node3D).rotation.z = 0.05 * sin(_t * 1.3)
	n["pos"] = at
	(n["stops"] as Array)[0]["at"] = at
	n["path"] = PackedVector3Array([at])


# --- For StrandQuest ----------------------------------------------------------------------------------------------------------------------

func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _heard("st_wadley") and not quest.dried:
		if quest.towel:
			out.append({"at": (folk.who("wadley")["body"] as Node3D).position, "id": "wadley", "quest": "strand_towel", "kind": "talk"})
		else:
			out.append({"at": quest.dig.spots["towel"]["node"].position, "id": "towel", "quest": "strand_towel", "kind": "item", "lift": 1.8})
	if _heard("st_dot") and not quest.treasure:
		out.append({"at": quest.dig.spots["x"]["node"].position, "id": "x", "quest": "strand_x", "kind": "step", "lift": 1.8})
	return out


func near(pip: Vector3) -> String:
	return "chair" if _heard("st_bunting") and not quest.unfolded and Vector2(pip.x, pip.z).distance_to(CHAIR) < 2.6 else ""


func offer() -> String:
	return "pull the chair"


## Somebody he would rather talk to than dig here?
func somebody_nearer(id: String, pip: Vector3) -> bool:
	var n := folk.near(pip, true)
	return id == "x" and not n.is_empty() and (n["pos"] as Vector3).distance_to(pip) < Vector2(pip.x, pip.z).distance_to(X)


## True if it has said something.
func talk(id: String) -> bool:
	match id:
		"bunting":
			if quest.unfolded:
				await folk.play(folk.next_talk("st_bunting_ok"))
			else:
				_look_at_chair()
				await folk.play("st_bunting" if not _heard("st_bunting") else "st_bunting_again")
		"wadley":
			if quest.dried:
				await folk.play(folk.next_talk("st_wadley_ok"))
				return true
			if quest.towel:
				if not _heard("st_wadley"):
					await folk.play("st_wadley")
				await _dressed()
				return true
			await folk.play("st_wadley" if not _heard("st_wadley") else "st_wadley_again")
			QuestLog.start("strand_towel")
		"dot":
			if quest.treasure:
				await folk.play(folk.next_talk("st_dot_ok"))
			elif _heard("st_dot"):
				await folk.play("st_dot_again")
			else:
				if not folk.quick:   # over his shoulder, to see the map
					var he: Vector3 = (town.get("pip") as Node3D).position
					var her: Vector3 = folk.who("dot")["pos"]
					var back := ((he - her) * Vector3(1, 0, 1)).normalized()
					folk.view = [he + back * 1.7 + back.cross(Vector3.UP) * 1.5 + Vector3.UP * 1.5, her + Vector3.UP * 0.7]
				await folk.play("st_dot")
				await quest.fade(1.0, 0.3)
				_put(folk.who("dot"), folk._on(DOT_BY), TownFolk._towards(DOT_BY, X))
				var pip: TownWalker = town.get("pip")
				if pip.position.distance_to(folk._on(DOT_BY)) < 1.3:
					pip.put(folk._on(X + Vector2(-1.9, 0.3)))
				_x_shown()
				await quest.fade(0.0, 0.3)
		_:
			return false
	return true


## Something has come up out of the sand.
func dug(id: String) -> void:
	quest._look_at_hole(id)
	if id == "towel":
		quest.towel = true
		await quest._scene("st_towel_found")
		quest.dig.emptied("towel")
		quest.keep()
	elif id == "x":
		quest.treasure = true
		quest.dig.emptied("x", true)
		folk.talking = true
		await folk.play("st_treasure", func(_i: int, text: String) -> void:
			if text.begins_with("That's MY") and not folk.quick:   # the two of them and the chest
				var mid := folk._on(X + Vector2(0.9, -0.4))
				folk.view = [mid + Vector3(0.9, 2.1, -5.4), mid + Vector3(0, 0.45, 0)])
		await folk.play("st_treasure_share")
		folk.view = []
		folk.talking = false
		_give("dots_spade", "Dot's spade. Pip digs half as fast again.")
		folk.paid(PAYS["x"])
		quest.keep()


func _give(item: String, words: String) -> void:
	if not GameState.has_item(item):
		GameState.add_item(item)
		if PipWear.place_of(item) != "":
			PipWear.put_on(item)
		if not folk.quick and words != "":
			town.call("say", words)


# --- Mr Wadley's towel ----------------------------------------------------------------------------------------------------------------------

## Out he comes, with Pip's back to him.
func _dressed() -> void:
	var n := folk.who("wadley")
	var body: Node3D = n["body"]
	var pip: TownWalker = town.get("pip")
	quest._busy = true
	quest.dried = true
	_in_sea = false
	body.rotation.z = 0.0
	var up := Vector3(body.position.x, 0, pip.position.z - 0.5)
	if absf(pip.position.x - up.x) < 1.5:
		up.x = pip.position.x + 1.5
	up.y = ground.stand(Vector2(up.x, up.z), pip.position.y)
	await folk.play("st_wadley_towel", func(_i: int, text: String) -> void:
		if text.begins_with("(Pip turns"):
			pip.look.rotation.y = PI
		elif text.begins_with("(There's a lot of splashing") and not folk.quick:
			quest._play("res://assets/audio/pokes/rustle.ogg")
			var go := create_tween()
			go.tween_property(body, "position", up, 1.1).set_trans(Tween.TRANS_SINE)
			go.tween_callback(func() -> void:
				_his.visible = true
				n["pos"] = up
				folk.look_between(pip.position, up, 1.2)))
	_give("towel_cape", "")
	pip.look.rotation.y = 0.0
	if not folk.quick:
		var eye := pip.position
		folk.view = [eye + Vector3(1.9 if up.x < eye.x else -1.9, 1.5, -2.3), eye + Vector3(0, 0.75, 0)]   # from behind him, where capes are
	await folk.play("st_wadley_cape")
	await quest.fade(1.0, 0.35)
	_his.visible = true
	_put(n, folk._on(DRY), 0.3)
	n.erase("faces")
	folk.view = []
	await quest.fade(0.0, 0.4)
	quest._busy = false
	folk.paid(PAYS["towel"])
	quest.keep()


# --- Mr Bunting's deckchair -------------------------------------------------------------------------------------------------------------------

## One pull. It has its own ideas, and the last of them is Pip.
func pull() -> void:
	if folk.talking:
		return
	folk.talking = true
	quest._busy = true
	folk.hush()
	pulls += 1
	folk._turn_pip(_chair.position)
	_look_at_chair()
	await _clack({1: "over", 2: "tall", 3: "got_pip"}[pulls])
	if pulls < 3:
		await folk.play("st_chair_%d" % pulls)
	else:
		await _lets_go()
	folk.view = []
	folk.talking = false
	quest._busy = false
	quest.keep()


func _look_at_chair() -> void:
	if not folk.quick:   # from the sea, so that it is their faces, with Pip at the side of it
		(town.get("pip") as TownWalker).put(folk._on(CHAIR + Vector2(-1.75, 0.5)))
		folk._turn_pip(_chair.position)
		folk.view = [_chair.position + Vector3(-0.5, 1.75, 5.3), _chair.position + Vector3(-0.1, 0.75, 0.0)]


## It shakes, and then it is something else.
func _clack(to: String) -> void:
	if folk.quick:
		shape(to)
		return
	for i in 3:
		quest._play("res://assets/audio/pokes/slam.ogg")
		var go := create_tween()
		go.tween_property(_chair, "rotation:z", 0.14 if i % 2 == 0 else -0.14, 0.07)
		go.tween_property(_chair, "rotation:z", 0.0, 0.09)
		await go.finished
	shape(to)


func _lets_go() -> void:
	var pip: TownWalker = town.get("pip")
	var stood := pip.position
	var rest: PipRestPose = town.get("_rest_pose")
	if not folk.quick:
		pip.position = _chair.position + Vector3(0, 0.42, 0)
		pip.look.rotation.y = CHAIR_TURN
		rest.seat = 0.0
		rest.perch = 1.0
	folk.puffed = false
	await folk.play("st_chair_3", func(_i: int, text: String) -> void:
		if text.begins_with("(Pip leans"):
			pip.look.rotation.x = -0.35
		elif text.begins_with("(The chair opens"):
			pip.look.rotation.x = 0.0
			rest.perch = 0.0
			pip.position = stood
			quest.unfolded = true
			quest._play("res://assets/audio/pokes/boing.ogg")
			shape("flat"))
	quest.unfolded = true
	pip.look.rotation.x = 0.0
	rest.perch = 0.0
	pip.position = stood
	shape("flat")
	_look_at_chair()
	folk._turn_pip(folk.who("bunting")["pos"])
	await folk.play("st_bunting_thanks", func(_i: int, text: String) -> void:
		if text.begins_with("That's for your head"):
			_give("knotted_hanky", ""))
	_give("knotted_hanky", "")
	folk.paid(PAYS["chair"])


## The chair, and whoever is in it: "shut" on Mr Bunting, "over" on its head, "tall" as in the shop, "got_pip", "flat".
func shape(to: String) -> void:
	# each frame: how high its middle is, how far forward, how it tips. The canvas: a line of (forward, up) through it
	var f: Array = {
		"shut": [[0.62, -0.34, -0.42], [0.62, 0.34, 0.42], [Vector2(-0.62, 1.22), Vector2(-0.34, 0.5), Vector2(-0.1, 0.2), Vector2(0.14, 0.2), Vector2(0.36, 0.5), Vector2(0.62, 1.22)]],
		"over": [[0.72, -0.34, 0.42], [0.72, 0.34, -0.42], [Vector2(-0.62, 0.12), Vector2(-0.4, 0.72), Vector2(-0.14, 1.02), Vector2(0.14, 1.02), Vector2(0.4, 0.72), Vector2(0.62, 0.12)]],
		"tall": [[0.72, -0.26, 0.34], [0.72, 0.26, -0.34], [Vector2(-0.48, 0.2), Vector2(-0.2, 1.0), Vector2(0.0, 1.45), Vector2(0.2, 1.0), Vector2(0.48, 0.2)]],
		"got_pip": [[0.62, -0.34, -0.42], [0.62, 0.34, 0.42], [Vector2(-0.62, 1.22), Vector2(-0.34, 0.5), Vector2(-0.1, 0.2), Vector2(0.14, 0.2), Vector2(0.36, 0.5), Vector2(0.62, 1.22)]],
		"flat": [[0.14, -0.62, PI * 0.5], [0.14, 0.74, PI * 0.5], [Vector2(-1.3, 0.2), Vector2(-0.6, 0.15), Vector2(0.1, 0.19), Vector2(0.8, 0.15), Vector2(1.45, 0.2)]],
	}[to]
	for i in 2:
		_frames[i].position = Vector3(0, f[i][0], f[i][1])
		_frames[i].rotation.x = f[i][2]
	_canvas(f[2])
	var n := folk.who("bunting")
	var body: Node3D = n["body"]
	var at := _chair.position
	match to:
		"shut":
			_seated(n, at + Vector3(0, 0.8, 0), 0.0, "sit_floor")
		"over":
			_seated(n, at + Vector3(0, 1.72, 0), PI, "sit_floor")
		"tall":
			_seated(n, at + Vector3(0, 1.42, 0), 0.0, "sit_floor")
		"got_pip", "flat":
			_seated(n, folk._on(CHAIR + Vector2(1.9, 0.6)), 0.0, TownFolk.STAND)
	body.rotation.y = n["turn"]


func _seated(n: Dictionary, at: Vector3, roll: float, clip: String) -> void:
	_put(n, at, CHAIR_TURN)
	(n["body"] as Node3D).rotation.z = roll
	n["clip"] = clip
	n["on"] = ""


func _build_chair() -> void:
	var at := folk._on(CHAIR)
	_chair.position = at
	_chair.rotation.y = CHAIR_TURN
	add_child(_chair)
	for i in 2:
		var f := Node3D.new()
		var wide := 0.46 + 0.05 * i
		for s: float in [-1.0, 1.0]:
			folk._box(Vector3(0.07, RAIL, 0.07), WOODEN, Vector3(s * wide, 0, 0), Vector3.ZERO, f)
		for y: float in [-0.68, 0.68]:
			folk._box(Vector3(wide * 2.0, 0.07, 0.07), WOODEN, Vector3(0, y, 0), Vector3.ZERO, f)
		_chair.add_child(f)
		_frames.append(f)
	_chair.add_child(_seat)
	_cloth = Node3D.new()   # its blanket, for the night
	folk._box(Vector3(1.25, 0.05, 1.7), BLUE, Vector3(0, 0.27, 0.1), Vector3(0, 0.12, 0), _cloth)
	for s: float in [-1.0, 1.0]:
		folk._box(Vector3(0.05, 0.24, 1.7), BLUE, Vector3(s * 0.63, 0.15, 0.1 - s * 0.07), Vector3(0, 0.12, 0), _cloth)
	for z: float in [-0.45, 0.1, 0.65]:
		folk._box(Vector3(1.27, 0.055, 0.13), PALE, Vector3(0, 0.272, z), Vector3(0, 0.12, 0), _cloth)
	_cloth.visible = false
	_chair.add_child(_cloth)


## Five stripes of canvas along `line`, seen from both sides.
func _canvas(line: Array) -> void:
	for c in _seat.get_children():
		c.queue_free()
	var bend := Curve2D.new()
	for i in line.size():
		var along: Vector2 = ((line[mini(i + 1, line.size() - 1)] as Vector2) - (line[maxi(i - 1, 0)] as Vector2)) * 0.18
		bend.add_point(line[i], -along, along)
	var pts := bend.tessellate(3, 6.0)
	for k in 5:
		var x0 := -0.42 + k * 0.168
		_seat.add_child(ribbon(pts, x0, x0 + 0.168, RED if k % 2 == 0 else PALE))


## A strip `x0` to `x1` wide along a line of (forward, up), a finger thick.
static func ribbon(pts: PackedVector2Array, x0: float, x1: float, colour: Color, thick := 0.025) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		for i in pts.size() - 1:
			var off := (pts[i + 1] - pts[i]).orthogonal().normalized() * thick * 0.5 * side
			var a := pts[i] + off
			var b := pts[i + 1] + off
			var quad: Array[Vector3] = [Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x)]
			if side > 0.0:
				quad.reverse()
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(quad[v])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = BeachThings.shade(colour)
	mi.visibility_range_end = 60.0 * Quality.reach()
	return mi


# --- Other things made by script ---------------------------------------------------------------------------------------------------------------

func _build_x() -> void:
	_marks.position = Vector3(X.x, ground.height(X) + 0.015, X.y)
	for turn: float in [PI * 0.25, -PI * 0.25]:
		for i in 7:   # in short lengths, so that it lies on the sand whichever way that slopes
			var at := Vector2(0, -1.2 + i * 0.4).rotated(-turn)
			quest._bit(_slab(Vector3(0.26, 0.02, 0.42)), BeachDig.WET, Vector3(at.x, ground.height(X + at) - ground.height(X), at.y), Vector3(0, turn, 0), _marks).material_override = BeachDig._plain(Color("a98251"))   # drawn, not laid
	add_child(_marks)


func _slab(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


## Hers since she was six. She holds it up in both hands.
func _give_map() -> void:
	var body: KitCreature = folk.who("dot")["body"]
	if body._skeleton == null:
		return
	var tall := body.height
	var map := Node3D.new()
	map.position = Vector3(0, 0.60, 0.50) * tall
	map.rotation.x = -0.5
	body.add_child(map)
	quest._bit(_slab(Vector3(0.62, 0.44, 0.02)), Color("ead9ab"), Vector3.ZERO, Vector3.ZERO, map)
	for s: float in [1.0, -1.0]:   # both sides the same: it went through
		for turn: float in [0.7, -0.7]:
			quest._bit(_slab(Vector3(0.17, 0.035, 0.01)), RED, Vector3(0.14, 0.06, 0.012 * s), Vector3(0, 0, turn), map)
		for i in 5:
			quest._bit(_slab(Vector3(0.06, 0.028, 0.01)), BLUE, Vector3(-0.24 + i * 0.075, -0.13 + 0.035 * i * (i % 2 + 0.6), 0.012 * s), Vector3(0, 0, 0.4), map)
	var holds := KitHoldArms.new()
	var hands: Array[Node3D] = []
	for s: float in [1.0, -1.0]:
		var at := Node3D.new()
		at.position = Vector3(s * 0.30, -0.06, 0.0)
		map.add_child(at)
		hands.append(at)
	holds.left_target = hands[0]
	holds.right_target = hands[1]
	body._skeleton.add_child(holds)


func _rolled_towel() -> Node3D:
	var n := Node3D.new()
	for i in 6:
		quest._bit(_round(0.2, 0.17), BLUE if i % 2 == 0 else PALE, Vector3(-0.42 + i * 0.168, 0.25, 0), Vector3(0, 0, PI * 0.5), n)
	return n


func _round(r: float, tall: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = tall
	c.radial_segments = 14
	return c


## A chest with its lid up, and a small spade on some pebbles.
func _chest() -> Node3D:
	var n := Node3D.new()
	var wood := Color("8a5a34")
	for s: float in [-1.0, 1.0]:
		quest._bit(_slab(Vector3(1.0, 0.42, 0.06)), wood, Vector3(0, 0.21, s * 0.3), Vector3.ZERO, n)
		quest._bit(_slab(Vector3(0.06, 0.42, 0.6)), wood, Vector3(s * 0.5, 0.21, 0), Vector3.ZERO, n)
		quest._bit(_slab(Vector3(0.1, 0.44, 0.66)), Color("e0b64a"), Vector3(s * 0.36, 0.21, 0), Vector3.ZERO, n)
	quest._bit(_slab(Vector3(1.0, 0.06, 0.6)), wood, Vector3(0, 0.62, 0.42), Vector3(-1.25, 0, 0), n)
	quest._bit(_slab(Vector3(0.9, 0.3, 0.5)), Color("5b4230"), Vector3(0, 0.17, 0), Vector3.ZERO, n)
	for i in 9:
		var ball := SphereMesh.new()
		ball.radius = 0.08
		ball.height = 0.13
		quest._bit(ball, [Color("9fb7c4"), Color("d9c7a2"), Color("c98f6b")][i % 3], Vector3(-0.3 + 0.16 * (i % 5), 0.35, -0.13 + 0.2 * (i % 2)), Vector3.ZERO, n)
	quest._bit(_round(0.025, 0.5), WOODEN, Vector3(0.02, 0.46, 0.02), Vector3(0, 0.3, 1.35), n)
	quest._bit(_slab(Vector3(0.2, 0.24, 0.03)), RED, Vector3(0.32, 0.5, -0.05), Vector3(-1.2, 0.3, 1.35), n)
	return n


## Round a goose's neck, as most towels aren't meant to be worn.
func _dress_wadley() -> void:
	var body: Node3D = folk.who("wadley")["body"]
	_his = Node3D.new()
	body.add_child(_his)
	var tall := float(WADLEY["height"])
	for i in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.07 * tall
		ring.outer_radius = (0.15 + 0.012 * i) * tall
		quest._bit(ring, BLUE if i % 2 == 0 else PALE, Vector3(0, (0.70 - 0.05 * i) * tall, 0.17 * tall), Vector3(0.15, 0, 0), _his)
	for i in 3:
		quest._bit(_slab(Vector3(0.05, 0.2, 0.03) * tall), BLUE if i % 2 == 0 else PALE, Vector3((-0.05 + 0.05 * i) * tall, 0.50 * tall, 0.33 * tall), Vector3(-0.15, 0, 0), _his)
	_his.visible = false


# --- Checking it -------------------------------------------------------------------------------------------------------------------------------

func check(ok: Callable) -> void:
	var pip: TownWalker = town.get("pip")
	var cam: Camera3D = town.get("cam")
	var at := func(p: Vector2) -> void:
		town.call("put_pip", p)
		cam.position = Vector3(p.x, 6, p.y - 5)   # nobody is there to talk to who is too far from it to be drawn
		for i in 20:
			pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
		for i in 4:
			await get_tree().process_frame
	# Mr Bunting
	await at.call(CHAIR + Vector2(-1.6, 1.0))
	ok.call(near(pip.position) == "" and folk.near(pip.position, true).get("id", "") == "bunting", "he can talk to Mr Bunting in his chair: %s" % folk.near(pip.position, true).get("id", ""))
	await folk.talk(folk.who("bunting"))
	ok.call(quest.near(pip.position) == "chair", "and then pull it")
	var had := GameState.pebbles
	for i in 3:
		await quest.use("chair")
	ok.call(quest.unfolded and PipWear.on("head") == "knotted_hanky" and GameState.pebbles - had == PAYS["chair"] and quest.near(pip.position) == "", "three pulls, and he has a hanky on his head")
	# Mr Wadley, at every tide
	for t: String in ["high", "mid", "low"]:
		town.call("set_tide", t, true)
		_float()
		var z := _z - 8.0
		await at.call(Vector2(SHALLOWS, z))
		for i in 240:
			pip.walk(Vector2(0, 1), 3.45, 1.0 / 60.0)
		cam.position = pip.position + Vector3(0, 5, -5)
		for i in 4:
			await get_tree().process_frame
		ok.call(folk.near(pip.position, true).get("id", "") == "wadley", "%s: he can talk to Mr Wadley from the edge, %.1f m off" % [t, pip.position.distance_to(folk.who("wadley")["pos"])])
	await folk.talk(folk.who("wadley"))
	ok.call(QuestLog.is_active("strand_towel") and targets()[0]["id"] == "towel", "Mr Wadley wants his towel")
	await quest._bot("towel", ok)
	await get_tree().process_frame
	ok.call(quest.towel and targets()[0]["id"] == "wadley", "which is under the sand")
	await folk.talk(folk.who("wadley"))
	ok.call(quest.dried and PipWear.on("back") == "towel_cape" and folk.who("wadley")["pos"].y > TownGround.LEVELS["high"], "he's out, and Pip has a cape")
	# Dot
	ok.call(quest.dig.near(Vector3(X.x, 1, X.y)) == "", "nobody digs on Dot's X before she says so")
	await at.call(X + Vector2(-1.5, 0))
	await folk.talk(folk.who("dot"))
	var easy := (quest.dig.spots["x"]["hole"] as BeachDig.Hole)
	await quest._bot("x", ok)
	await get_tree().process_frame
	ok.call(quest.treasure and GameState.has_item("dots_spade") and targets().is_empty() and easy.power == 1.0, "and the treasure is hers, and the spade is his")
	var h := BeachDig.Hole.new(10)
	h.power = BeachDig.power_now()
	h.paw(-1)
	ok.call(h.depth == 1.5, "with it he digs half as fast again")
	for id: String in ["bunting", "wadley", "dot"]:
		for i in 3:
			await folk.talk(folk.who(id))
		ok.call(["_ok", "_ok_1", "_ok_2"].all(func(e: String) -> bool: return folk.heard.has("st_" + id + e)) and not folk.trouble.needs(id), "%s has three things to say after" % id)
	folk.trouble.look()
	show_all()


func acts() -> Array[String]:
	return ["bunting", "chair", "wadley", "towel", "dot", "x"]


func act(what: String) -> void:
	var pip: TownWalker = town.get("pip")
	match what:
		"chair":
			town.call("put_pip", CHAIR + Vector2(-1.6, 1.0))
			if quest.near(pip.position) == "chair":
				await quest.use("chair")
		"towel", "x":
			town.call("put_pip", quest.dig.spots[what]["at"] + Vector2(-1.6, 0))
			if quest.near(pip.position) == what:
				await quest._bot(what, func(_yes: bool, _what: String) -> void: pass)
		_:
			await folk.talk(folk.who(what))
