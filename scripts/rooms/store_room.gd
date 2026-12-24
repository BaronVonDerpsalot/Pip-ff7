extends Room3D
## The Storeroom: Lost Property. A heap to rummage in, one daft thing at a time, which he keeps in a pile of his own; and a
## board of pegs, one for each thing he can find in the other rooms (LostThings). When every peg is full the newt lets him
## open the last box.

const HEAP := Vector3(2.35, 0, -1.45)
const HEAP_WIDE := 1.5
const DESK := Vector3(-2.75, 0, -1.5)
const BOX := Vector3(0.05, 0, -2.35)
const PILE := Vector3(3.2, 0, 1.45)
const RUMMAGED := "room_heap"
const BOX_OPEN := "room_box_open"
## What comes out of the heap, in order: [model in the kit's props, how tall, conversation]. The floor is under all of it.
const FINDS: Array[Array] = [
	["twig", 0.5, "heap_twig"], ["curly_wig", 0.34, "heap_wig"], ["dead_stump", 0.5, "heap_stump"],
	["ice_lolly", 0.42, "heap_lolly"], ["boater_hat", 0.22, "heap_hat"], ["sword", 0.85, "heap_sword"],
	["bead_necklace", 0.34, "heap_beads"], ["log_drum", 0.5, "heap_log"], ["hand_cart", 0.75, "heap_cart"], ["", 0.0, "heap_floor"],
]

var _keeper: KitCreature
var _heap: Node3D
var _hung := {}             # id -> the thing on its peg
var _lid: Node3D
var _boxed: KitCreature
var _sneeze := 0.0


func _init() -> void:
	size = Vector2(8.6, 6.0)
	ambient = Color(0.6, 0.55, 0.55)
	ambient_strength = 0.65
	if not GameState.get_flag("room_store_met"):
		arrival = "store_hello"
		arrival_shot = {"at": Vector3(-0.9, 2.1, 3.7), "look": Vector3(-1.9, 1.05, -1.2), "fov": 38.0}


func _furnish() -> void:
	shell(Color("c9b892"), Color("6f5138"), Color("94714e"))
	_pegs()
	_make_heap()
	_desk()
	_box()
	model("res://assets/new_models/crate.glb", 0.8, Vector3(-3.75, 0, 0.5), 8.0)
	model("res://assets/new_models/crate.glb", 0.6, Vector3(-3.7, 0.8, 0.5), -16.0, false)
	model("res://assets/new_models/barrel.glb", 0.95, Vector3(-3.6, 0, 1.6))
	round_rug(Vector3(-0.3, 0, 0.35), 1.25, [Color("7f8f5a"), Color("d9c08a"), Color("a8663c")])
	lamp(Vector3(-1.4, 2.8, 0.2), Color(1.0, 0.8, 0.52), 2.0, 6.5, true)
	lamp(Vector3(2.2, 2.6, 0.4), Color(1.0, 0.72, 0.45), 1.4, 5.0)
	GameState.set_flag("lost_home_count", LostThings.count_home())   # for a save from before there was a quest
	for i in rummaged():
		_onto_pile(i, _find_model(i))
	spots.append({"at": HEAP + Vector3(-0.2, 0, 1.6), "r": 1.15, "words": _heap_words, "call": _rummage})
	spots.append({"at": DESK + Vector3(0.2, 0, 1.15), "r": 1.05, "words": _desk_words, "call": _at_desk})
	spots.append({"at": BOX + Vector3(0, 0, 0.95), "r": 0.8, "words": _box_words, "call": _at_box})


# --- The heap ---

static func rummaged() -> int:
	return clampi(int(GameState.get_flag(RUMMAGED, 0)), 0, FINDS.size())


func _arrive() -> void:
	await super()
	GameState.set_flag("room_store_met")


func _heap_words() -> String:
	return "have a rummage" if rummaged() < FINDS.size() else "admire the floor"


func _make_heap() -> void:
	var bits_ := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cloth := ["b5504a", "e8c99a", "6d8f8a", "d9a23c", "7a5a86", "5f7f4f", "c98a6a", "4f6f96"]
	KitForms.ball(bits_, 1.2, KitForms.paint(Color("8a6d58"), INK_LINE), Vector3(0, 0.15, 0), Vector3(1.05, 0.95, 0.85))
	for i in 95:
		var up := pow(rng.randf(), 0.8)
		var a := rng.randf() * TAU
		var out := sqrt(1.0 - up * up * 0.92) * HEAP_WIDE * rng.randf_range(0.82, 1.0)
		var at := Vector3(sin(a) * out, up * 1.25, cos(a) * out * 0.8)
		var paint := KitForms.paint(Color(cloth[i % cloth.size()]), 0.014)
		var turn := Vector3(rng.randf_range(-0.7, 0.7), rng.randf() * TAU, rng.randf_range(-0.7, 0.7))
		match i % 6:
			0:   # a book
				var mesh := BoxMesh.new()
				mesh.size = Vector3(0.34, 0.09, 0.26)
				KitForms.add(bits_, mesh, paint, at, turn)
			1:   # a folded blanket
				KitForms.ball(bits_, 0.3, paint, at, Vector3(1.2, 0.4, 0.9)).rotation = turn
			2:   # a pot
				KitForms.tube(bits_, 0.12, 0.17, 0.22, paint, at, turn)
			3:   # a ball of wool
				KitForms.ball(bits_, 0.16, paint, at)
			4:   # a hoop
				KitForms.ring(bits_, 0.13, 0.19, paint, at, turn)
			5:   # an umbrella, shut
				KitForms.tube(bits_, 0.07, 0.015, 0.75, paint, at, turn, 8)
	_heap = Node3D.new()
	_heap.position = HEAP
	add_child(_heap)
	var one := MeshInstance3D.new()
	one.mesh = KitForms.baked(bits_)
	_heap.add_child(one)
	_heap.scale = Vector3.ONE * _heap_size()
	blockers.append({"c": Vector2(HEAP.x, HEAP.z), "r": 1.15})
	if rummaged() >= FINDS.size():
		_heap.visible = false
		blockers.pop_back()


func _heap_size() -> float:
	return lerpf(1.0, 0.45, rummaged() / float(FINDS.size()))


func _find_model(i: int) -> Node3D:
	if FINDS[i][0] == "":
		return null
	return KitForms.model("res://assets/creatures/props/%s.glb" % FINDS[i][0], FINDS[i][1], 0.012)


## His own pile, by the door, with a sign on it.
func _onto_pile(i: int, thing: Node3D) -> void:
	if thing == null:
		return
	if thing.get_parent() == null:
		add_child(thing)
	var a := i * 2.4
	var out := 0.16 + 0.09 * i
	thing.position = PILE + Vector3(sin(a) * out, 0.02 * i, cos(a) * out * 0.7)
	thing.rotation = Vector3(0, a, 0.25 * sin(i * 1.7))
	if i == 0:
		box(Vector3(0.05, 0.75, 0.05), KitForms.paint(Color("7a5236"), 0.012), PILE + Vector3(-0.75, 0, 0.1), 0.0, self)
		box(Vector3(0.62, 0.3, 0.04), KitForms.paint(Color("f3dfb8"), 0.012), PILE + Vector3(-0.75, 0.62, 0.13), 0.0, self)
		words_on("MINE", PILE + Vector3(-0.75, 0.77, 0.16), 0.0028)


func _rummage() -> void:
	var i := rummaged()
	if i >= FINDS.size():
		say("heap_after")
		return
	busy = true
	captive = true
	hint("")
	put(HEAP + Vector3(-0.35, 0.12, 1.15 * _heap_size() + 0.05), PI - 0.2)
	clip("pip_run", 1.6)
	shot = {"at": Vector3(1.2, 2.5, 4.6), "look": HEAP + Vector3(-0.3, 0.7, 0.5), "fov": 36.0}
	var dive := create_tween()   # in he goes, head first, legs still running
	dive.tween_property(pip, "rotation:x", 1.15, 0.25).set_trans(Tween.TRANS_BACK)
	for k in 5:
		await wait(0.26)
		play("res://assets/audio/stack/move.ogg", -4.0, randf_range(0.7, 1.2))
		_throw(k + i)
		_heap.rotation.z = 0.05 * (1 if k % 2 == 0 else -1)
	_heap.rotation.z = 0.0
	pip.rotation.x = 0.0
	put(HEAP + Vector3(-0.35, 0, 1.75), 0.2)
	clip("pip_idle")
	GameState.set_flag(RUMMAGED, i + 1)
	create_tween().tween_property(_heap, "scale", Vector3.ONE * _heap_size(), 0.3)
	var thing := _find_model(i)
	if thing != null:
		add_child(thing)
		thing.position = HEAP + Vector3(-0.3, 0.7, 0.9)
		await show_off(thing)
	else:
		create_tween().tween_property(_heap, "scale", Vector3.ONE * 0.01, 0.4)
		await wait(0.45)
		_heap.visible = false
		blockers = blockers.filter(func(b: Dictionary) -> bool: return b.get("c") != Vector2(HEAP.x, HEAP.z))
		GameState.pebbles += 20
		play("res://assets/audio/stack/clear_4.ogg", -4.0)
		burst(HEAP + Vector3(0, 0.1, 0), Color("ffe49a"), 50, 3.0, 0.05)
	await say(FINDS[i][2])
	if thing != null:
		var tw := create_tween()
		tw.tween_property(thing, "position", PILE + Vector3(0, 1.0, 0), 0.35)
		await tw.finished
		_onto_pile(i, thing)
		play("res://assets/audio/stack/land.ogg", -6.0)
	shot = {}
	captive = false


## Something he doesn't want, over his shoulder.
func _throw(k: int) -> void:
	var paint := KitForms.paint(Color(["b5504a", "e8c99a", "6d8f8a", "d9a23c", "7a5a86"][k % 5]), 0.014)
	var bit: MeshInstance3D
	if k % 2 == 0:
		bit = KitForms.ball(self, 0.14, paint, pip.position + Vector3(0, 0.6, 0), Vector3(1.2, 0.6, 1))
	else:
		bit = KitForms.tube(self, 0.09, 0.13, 0.2, paint, pip.position + Vector3(0, 0.6, 0))
	var from := bit.position
	var to := HEAP + Vector3(randf_range(-2.4, -0.6), 0.1, randf_range(1.2, 2.6))
	var tw := bit.create_tween()
	tw.tween_method(func(t: float) -> void:
		bit.position = from.lerp(to, t) + Vector3(0, sin(PI * t) * 1.4, 0)
		bit.rotation = Vector3(t * 7.0, t * 4.0, 0), 0.0, 1.0, 0.65)
	tw.tween_property(bit, "scale", Vector3.ZERO, 0.25).set_delay(0.5)
	tw.tween_callback(bit.queue_free)


# --- The pegs and the newt ---

func _peg_at(id: String) -> Vector3:
	var all := LostThings.THINGS.keys()
	var i := all.find(id)
	var across := ceili(all.size() / 2.0)
	var row := i / across
	return Vector3(0.05 + (i % across - (across - 1) / 2.0) * 0.74, 2.44 - row * 0.83, -size.y / 2.0 + 0.2)


func _pegs() -> void:
	var across := ceili(LostThings.THINGS.size() / 2.0)
	var back := KitForms.paint(Color("7a5236"), INK_LINE)
	box(Vector3(across * 0.74 + 0.35, 1.85, 0.06), back, Vector3(0.05, 1.18, -size.y / 2.0 + 0.06))
	var brass := KitForms.paint(Color("d9a23c"), 0.01)
	for id: String in LostThings.THINGS:
		var at := _peg_at(id)
		box(Vector3(0.6, 0.05, 0.24), KitForms.paint(Color("a87850"), 0.012), at + Vector3(0, -0.12, 0.02))
		KitForms.ball(_set, 0.028, brass, at + Vector3(0, 0.34, -0.05))
		box(Vector3(0.54, 0.23, 0.03), KitForms.paint(Color("f6ead2"), 0.008), at + Vector3(0, -0.38, 0.03))
		words_on(LostThings.THINGS[id]["tag"], at + Vector3(0, -0.265, 0.055), 0.00135)
		if LostThings.home(id):
			_hang(id)


func _hang(id: String) -> Node3D:
	var thing := LostThings.make(id)
	thing.position = _peg_at(id) + Vector3(0, -0.07, 0.03)
	add_child(thing)
	_hung[id] = thing
	return thing


func _desk() -> void:
	furniture("desk", DESK, 0.0, 1.1)
	furniture("books", DESK + Vector3(-0.5, 0.92, 0.0), 20.0, 1.0, false)
	model("res://assets/creatures/props/clipboard.glb", 0.36, DESK + Vector3(0.45, 0.92, 0.1), -20.0, false)
	_keeper = creature("newt", "", 1.15, DESK + Vector3(0, 0.42, -0.72), 8.0, "idle_2")


func _desk_words() -> String:
	var n := LostThings.on_him().size()
	return "talk to the newt" if n == 0 else ("hand something in" if n == 1 else "hand in %d things" % n)


func _at_desk() -> void:
	var carried := LostThings.on_him()
	for id: String in carried:
		LostThings.hand_in(id)
		busy = true
		var thing := _hang(id)
		var to := thing.position
		thing.position = pip.position + Vector3(0, 1.1, 0)
		var tw := create_tween()
		tw.tween_property(thing, "position", to, 0.7).set_trans(Tween.TRANS_SINE)
		await tw.finished
		play("res://assets/audio/stack/keep.ogg", -4.0)
		burst(to + Vector3(0, 0.2, 0.1), Color("ffe49a"), 14, 1.6, 0.03)
		GameState.pebbles += 5
		await say("store_in_" + id)
	if LostThings.count_home() == LostThings.THINGS.size():
		await say("store_all" if not GameState.get_flag(BOX_OPEN) else "store_done")
	elif carried.is_empty():
		var out := LostThings.still_out()
		var ask := int(GameState.get_flag("room_store_asked", 0))   # a different peg each time he asks
		GameState.set_flag("room_store_asked", ask + 1)
		await say("store_hint_" + String(out[ask % out.size()]))


# --- The last box ---

func _box() -> void:
	var wood := KitForms.paint(Color("a8663c"), INK_LINE)
	var band := KitForms.paint(Color("5b3a28"), 0.012)
	box(Vector3(1.0, 0.78, 0.7), wood, BOX)
	for sx: float in [-0.4, 0.4]:
		box(Vector3(0.09, 0.79, 0.72), band, BOX + Vector3(sx, 0, 0))
	block(Rect2(BOX.x - 0.5, BOX.z - 0.35, 1.0, 0.7))
	_lid = Node3D.new()
	_lid.position = BOX + Vector3(0, 0.78, -0.35)
	add_child(_lid)
	box(Vector3(1.06, 0.1, 0.76), wood, Vector3(0, 0, 0.36), 0.0, _lid)
	box(Vector3(0.72, 0.3, 0.02), KitForms.paint(Color("f6ead2"), 0.008), BOX + Vector3(0, 0.24, 0.36), 0.0, self)
	words_on("DO NOT OPEN\n(yet)", BOX + Vector3(0, 0.39, 0.385), 0.0017, Color("a02c24"))
	if GameState.get_flag(BOX_OPEN):
		_lid.rotation.x = -1.9
		_boxed = creature("frog", "croaksworth", 0.95, DESK + Vector3(1.55, 0, -0.55), 20.0, "chat")
		shadow_under(_boxed, 0.4)


func _box_words() -> String:
	if GameState.get_flag(BOX_OPEN):
		return "look in the box"
	return "open the last box" if LostThings.count_home() == LostThings.THINGS.size() else "read the box"


func _at_box() -> void:
	if GameState.get_flag(BOX_OPEN):
		say("box_empty")
		return
	if LostThings.count_home() < LostThings.THINGS.size():
		say("box_shut")
		return
	GameState.set_flag(BOX_OPEN)
	busy = true
	shot = {"at": BOX + Vector3(1.6, 2.2, 4.3), "look": BOX + Vector3(0, 0.95, 0), "fov": 32.0}
	put(BOX + Vector3(1.25, 0, 0.75), -2.3)
	await wait(0.7)
	play("res://assets/audio/town/bin_lid_up.ogg", -2.0, 0.7)
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", -1.9, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await wait(0.9)
	puff(BOX + Vector3(0, 0.9, 0), Color(0.9, 0.85, 0.7), 0.5)
	_boxed = creature("frog", "croaksworth", 0.95, BOX + Vector3(0, -0.3, 0), 0.0, "idle")
	var up := create_tween()
	up.tween_property(_boxed, "position:y", 0.12, 0.9).set_trans(Tween.TRANS_SINE)
	await up.finished
	_face.flash(&"surprised", 2.0)
	await say("box_open")
	busy = true
	GameState.pebbles += 50
	_boxed.play_clip("walk")
	_boxed.rotation_degrees.y = -90.0
	var off := create_tween()
	off.tween_property(_boxed, "position", BOX + Vector3(-0.85, 0, 0.1), 0.6)
	off.tween_property(_boxed, "position", DESK + Vector3(1.55, 0, -0.55), 0.8)
	await off.finished
	_boxed.rotation_degrees.y = 20.0
	_boxed.play_clip("chat")
	shadow_under(_boxed, 0.4)
	await say("box_after")
	shot = {}


func _farted() -> void:
	await wait(0.6)
	if _heap.visible:
		_sneeze = 1.0
		float_word("bless you", HEAP + Vector3(0, 1.7 * _heap.scale.y, 0.4))
	else:
		float_word("not on the FLOOR", _keeper.position + Vector3(0, 1.4, 0))


func _step(delta: float) -> void:
	if _sneeze > 0.0:
		_sneeze = maxf(_sneeze - delta * 1.6, 0.0)
		var k := _heap_size()
		_heap.scale = Vector3(k, k * (1.0 + 0.1 * sin(_sneeze * 18.0) * _sneeze), k)
