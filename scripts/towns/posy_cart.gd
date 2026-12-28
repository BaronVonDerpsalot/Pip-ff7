class_name PosyCart
extends Node3D
## Posy Pockett's travelling shop (THE-382, docs/recipes/posy-shop.md): a cart sunk in the mud with her on its roof, Pip farting it out, and the
## shelf he can look along afterwards. How far it has got is only which of her talks have been heard (posy_out, posy_picked), so whatever
## keeps those keeps this. Another town can have her by calling `plot`, making one of these, and standing her at `stops()`.

const LINES := "res://lines/posy.txt"
const WHO := {"creature": "hedgehog", "height": 1.0}
const FOLDER := "res://assets/houses/posy/"
const SUNK := Transform3D(Basis(Vector3(0, 0, 1), 0.13), Vector3(0, -0.98, 0))
const ROOF := Vector3(-0.35, 1.36, 0.0)      ## where she stands while it is
const BESIDE := Vector3(1.95, 0, 1.15)       ## and once it isn't
const BUYER := Vector3(0.15, 0, 1.75)        ## where Pip stands to look along the shelf
const SHOUT_FROM := 17.0                     ## metres
const SHOUT_SECS := 2.6
const SHOUT_GAP := 1.6
## What is out on show: item -> [where, how big, turned by]. Things to wear are as big as they are on Pip, times this.
const SHELF := {
	"tea_cosy": [Vector3(0.0, 0.91, 0.72), 0.17, 0.3], "saucepan_hat": [Vector3(0.52, 0.91, 0.74), 0.16, -0.5], "bow_tie": [Vector3(1.05, 1.02, 0.72), 0.2, 0.0],
	"duck_hat": [Vector3(0.28, 1.18, -0.33), 0.15, 0.4], "magnificent_hat": [Vector3(0.62, 1.5, -0.38), 0.16, 0.0],
	"ice_lolly": [Vector3(0.75, 1.18, -0.33), 0.24, 0.2], "ice_cream": [Vector3(1.0, 1.24, -0.33), 0.26, 0.0],
}

var folk: TownFolk
var view: ShopView
var _cart: Node3D
var _mud: MeshInstance3D
var _goods := {}
var _line: Label3D
var _shout := 0
var _shout_t := 0.0
var _chat := 0
var _sound := AudioStreamPlayer3D.new()


## Makes room for it: call it before the houses are made solid.
static func plot(ground: TownGround, at: Vector2, face: Vector2) -> void:
	ground._add_house(at, 3.0, 1.5, (face - at).angle() + PI * 0.5, 2.3, "")


func _init(for_folk: TownFolk, at: Vector2, face: Vector2) -> void:
	name = "PosyCart"
	folk = for_folk
	position = Vector3(at.x, folk.ground.stand(at, -INF), at.y)
	rotation.y = atan2(face.x - at.x, face.y - at.y)


func _ready() -> void:
	_cart = TadKit.make("cart", 0.012, FOLDER)
	add_child(_cart)
	for id: String in SHELF:
		var s: Array = SHELF[id]
		var thing := TadKit.make(String(Inventory.item(id, "model", id)), 0.006 / float(s[1]), FOLDER)
		var mid := (thing.get_child(0) as MeshInstance3D).mesh.get_aabb()
		for part: Node3D in thing.get_children():   # they were made to go on Pip: stand each on its own foot
			part.position = -Vector3(mid.get_center().x, mid.position.y, mid.get_center().z)
		thing.position = s[0]
		thing.scale = Vector3.ONE * float(s[1])
		thing.rotation.y = s[2]
		_cart.add_child(thing)
		_goods[id] = thing
	_name_board()
	_make_mud()
	_line = folk.react._make_label()
	add_child(_sound)
	stand()


## Is it out of the mud?
func out() -> bool:
	return folk.heard.has("posy_out")


func stops() -> Array[Dictionary]:
	var up := not out()
	var at := to_global_at(ROOF if up else BESIDE)
	return [{"at": at, "turn": rotation.y + (0.0 if up else -0.35), "clip": "wave" if up else TownFolk.STAND, "secs": 30.0}]


func to_global_at(local: Vector3) -> Vector3:
	return transform * local


## Everything where it is now, she included.
func stand() -> void:
	_cart.transform = Transform3D.IDENTITY if out() else SUNK
	_mud.scale = Vector3.ONE * (0.72 if out() else 1.0)
	stock_shelf()
	var n := folk.who("posy")
	if n.is_empty():
		return
	var s := stops()
	n["stops"] = s
	n["stop"] = 0
	n["turn"] = s[0]["turn"]
	n["clip"] = s[0]["clip"]
	n["pos"] = s[0]["at"]
	n["until"] = INF
	(n["body"] as Node3D).position = s[0]["at"]
	(n["body"] as Node3D).rotation.y = s[0]["turn"]
	n["reach"] = 0.7 if out() else 0.9
	n["over"] = 2.4


## What he hasn't bought and isn't trying on. The treats never run out.
func stock_shelf() -> void:
	for id: String in _goods:
		(_goods[id] as Node3D).visible = not Shop.to_wear(id) or (not Shop.has_all(id) and not PipWear.trying.values().has(id))


# --- Calling out to him --------------------------------------------------------------------------------------------------------------------

## She shouts as he comes near, each thing once, and gives up until he comes by again.
func _process(delta: float) -> void:
	var off := folk._pip.global_position.distance_to(global_position)
	if off > SHOUT_FROM * 1.4:
		_shout = 0
		_shout_t = 0.0
	var all := _shouts()
	if out() or folk.talking or folk.away or folk.quick or off > SHOUT_FROM or _shout >= all.size() or not folk.visible or bool(folk.town.get("held")):
		_line.visible = false
		return
	_shout_t += delta
	_line.visible = _shout_t < SHOUT_SECS
	if _shout_t > SHOUT_SECS + SHOUT_GAP:
		_shout_t = 0.0
		_shout += 1
		return
	var n := folk.who("posy")
	_line.text = all[_shout]
	_line.global_position = (n["body"] as Node3D).global_position + Vector3.UP * (NpcReact._tall(n["body"]) + 0.6)


static var _all_shouts := PackedStringArray()

static func _shouts() -> PackedStringArray:
	if _all_shouts.is_empty():
		for l in DialogueBox.load_conversation("posy_shouts", LINES):
			_all_shouts.append(l["text"])
	return _all_shouts


# --- Talking to her ------------------------------------------------------------------------------------------------------------------------

func next_talk() -> String:
	if not out():
		return "posy_stuck_again" if folk.heard.has("posy_stuck") else "posy_stuck"
	if not folk.heard.has("posy_picked"):
		return "posy_owes"
	return "posy_hello_%d" % (1 + _hellos() % 3)


func _hellos() -> int:
	return int(folk.heard.get("posy_hello_1", 0)) + int(folk.heard.get("posy_hello_2", 0)) + int(folk.heard.get("posy_hello_3", 0))


func talk() -> void:
	var id := next_talk()
	if id == "posy_owes":
		await folk.play(id)
		await _gift()
	elif not out():
		await folk.play(id)
	elif await folk.ask(id, "Look along the shelf", "Have a chat"):
		await browse()
	else:
		await folk.play(small_talk())


func small_talk() -> String:
	var all: Array[String] = ["posy_1", "posy_2", "posy_3", "posy_4", "posy_5"]
	if folk.ground.freed:
		all.insert(0, "posy_after")
	for id in all:   # each once before any comes round again
		if not folk.heard.has(id):
			return id
	_chat += 1
	return all[_chat % all.size()]


# --- Out it comes ---------------------------------------------------------------------------------------------------------------------------

## He has just let one go beside it.
func blow_out() -> void:
	var n := folk.who("posy")
	folk.talking = true
	folk.hush()
	n["faces"] = folk._pip
	folk._turn_pip(global_position)
	folk.puffed = true
	if not folk.heard.has("posy_stuck"):
		if not folk.quick:
			folk.frame_two(n["pos"], n)
		await folk.play("posy_stranger")
		folk.puffed = false   # and again, now that he has said sorry
	_see(Vector3(-2.6, 1.7, 7.2), Vector3(0.1, 1.0, 0))
	var act := func(i: int, _t: String) -> void:
		match i:
			0: _go_up(n)
			1: _see(Vector3(-2.4, 0.9, 5.4), Vector3(0.0, 3.1, 0))
			2: _come_down(n)
			3: folk._close_on(n, 1.5)
			4: _see(Vector3(-2.6, 1.7, 6.4), Vector3(0.3, 1.0, 0.4))
	await folk.play("posy_out", act)
	folk.puffed = false
	stand()
	await _gift()
	n.erase("faces")
	folk.view = []
	folk.talking = false


func _see(eye: Vector3, at: Vector3) -> void:
	folk.view = [to_global_at(eye), to_global_at(at)] as Array[Vector3]


var _fly: Tween
func _go_up(n: Dictionary) -> void:
	if folk.quick:
		return
	var body: Node3D = n["body"]
	n["clip"] = "wave"
	_fly = create_tween()
	for k in 7:   # the mud thinks about it
		_fly.tween_property(_cart, "position:x", 0.05 if k % 2 == 0 else -0.05, 0.13)
	_fly.tween_callback(_play.bind("res://assets/audio/skim/plop.ogg", 0.5, 6.0))
	_fly.tween_callback(_splat)
	_fly.tween_property(_cart, "position", Vector3(0, 3.4, 0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fly.parallel().tween_property(_cart, "rotation", Vector3(0.1, 0, -0.28), 0.9)
	_fly.parallel().tween_property(body, "position", to_global_at(ROOF + Vector3(0, 4.9, 0)), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fly.tween_property(_cart, "position:y", 3.55, 1.0).set_trans(Tween.TRANS_SINE)   # and for longer than it should, it stays there


func _come_down(n: Dictionary) -> void:
	if folk.quick:
		return
	if _fly != null:
		_fly.kill()
	_see(Vector3(-2.6, 1.9, 7.4), Vector3(0.3, 1.2, 0))
	_cart.position = Vector3(0, 3.55, 0)
	var body: Node3D = n["body"]
	var t := create_tween()
	t.tween_property(_cart, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_cart, "rotation", Vector3.ZERO, 0.45)
	t.parallel().tween_property(body, "position", to_global_at(BESIDE), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_play.bind("res://assets/audio/town/whumph.ogg", 0.8, 6.0))
	t.tween_callback(func() -> void: Feel.rumble(&"fart", 0.8))
	t.tween_property(_cart, "position:y", 0.22, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(_cart, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)
	n["clip"] = TownFolk.STAND
	n["stops"] = stops()
	var i := 0
	for id: String in _goods:   # and everything inside comes down after it
		var thing: Node3D = _goods[id]
		var home: Vector3 = SHELF[id][0]
		thing.position = home + Vector3(0, 0.30, 0)
		var d := create_tween()
		d.tween_interval(0.75 + 0.13 * i)
		d.tween_property(thing, "position", home, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		d.tween_callback(_play.bind("res://assets/audio/pokes/ting.ogg", 0.8 + 0.07 * i, -6.0))
		i += 1


## Mud, everywhere, for a moment.
func _splat() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 26:
		var blob := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = rng.randf_range(0.05, 0.17)
		ball.height = ball.radius * 2.0
		ball.radial_segments = 8
		ball.rings = 4
		blob.mesh = ball
		blob.material_override = _mud.material_override
		add_child(blob)
		var way := Vector2.from_angle(rng.randf() * TAU)
		var from := Vector3(way.x * 1.3, 0.1, way.y * 0.8)
		var far := rng.randf_range(1.0, 2.6)
		var high := rng.randf_range(1.0, 2.6)
		blob.position = from
		var t := blob.create_tween()
		t.tween_method(func(f: float) -> void:
			blob.position = from + Vector3(way.x * far * f, high * 4.0 * f * (1.0 - f), way.y * far * f), 0.0, 1.0, rng.randf_range(0.6, 1.0))
		t.tween_property(blob, "scale", Vector3(1.6, 0.2, 1.6), 0.08)
		t.tween_interval(1.5)
		t.tween_property(blob, "scale", Vector3.ONE * 0.02, 0.8)
		t.tween_callback(blob.queue_free)


func _play(file: String, pitch := 1.0, db := 0.0) -> void:
	if not folk.quick:
		_sound.stream = load(file)
		_sound.pitch_scale = pitch
		_sound.volume_db = db
		_sound.play()


# --- The shelf ------------------------------------------------------------------------------------------------------------------------------

## One cheap thing for nothing. If he leaves it, she still owes it to him.
func _gift() -> void:
	if await browse(true):
		await folk.play("posy_picked")


## He stands at the counter and looks along it. True if anything is his that wasn't.
func browse(gift := false) -> bool:
	if folk.quick:
		if gift:
			Shop.buy("posy", "tea_cosy", true)
		return gift
	var pip := folk.town.get("pip") as TownWalker
	var at := to_global_at(BUYER)
	pip.put(Vector3(at.x, folk.ground.stand(Vector2(at.x, at.z), pip.position.y), at.z))
	var turn := rotation.y - 0.12
	folk._pip.rotation.y = turn
	_see(Vector3(-0.95, 1.45, 5.7), Vector3(-0.95, 0.78, 1.3))
	folk.alone = true   # Firefly keeps from between him and the camera
	view = ShopView.new("posy", gift)
	var spin: Array[Tween] = [null]
	view.looked.connect(func(id: String) -> void:
		stock_shelf()
		if spin[0] != null:
			spin[0].kill()
		folk._pip.rotation.y = turn
		if Shop.to_wear(id):   # so that he is seen from all round
			spin[0] = folk._pip.create_tween()
			spin[0].tween_property(folk._pip, "rotation:y", turn + TAU, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT))
	view.bought.connect(func(_id: String) -> void: stock_shelf())
	add_child(view)
	await view.closed
	var spent := view.spent
	if not spent and not gift:
		folk.said.append("posy_bye")
	view.queue_free()
	view = null
	if spin[0] != null:
		spin[0].kill()
	folk._pip.rotation.y = turn
	await get_tree().process_frame   # the view lets go of what he was trying on
	stock_shelf()
	folk.alone = false
	if not spent and not gift:
		await folk.play("posy_bye")
	return spent


# --- Made here --------------------------------------------------------------------------------------------------------------------------------

func _name_board() -> void:
	var l := Label3D.new()
	l.text = "POSY POCKETT'S"
	l.font_size = 64
	l.pixel_size = 0.0026
	l.outline_size = 0
	l.modulate = Color("8a2f22")
	l.position = Vector3(0.42, 2.02, 0.80)
	l.rotation.x = -0.32
	UIStyle.paint_sign(l, "shop")
	_cart.add_child(l)


## A round of wet mud, darker in the middle.
func _make_mud() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 28
	var rim := func(i: int, r: float) -> Vector3:
		var a := TAU * i / N
		var out_ := r * (1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.07 * sin(a * 5.0))
		return Vector3(sin(a) * out_ * 2.75, 0.035 if r < 0.9 else 0.0, cos(a) * out_ * 2.05)
	for i in N:
		for t: Array in [[Vector3(0, 0.05, 0), rim.call(i, 0.7), rim.call(i + 1, 0.7)], [rim.call(i, 0.7), rim.call(i, 1.0), rim.call(i + 1, 1.0)], [rim.call(i, 0.7), rim.call(i + 1, 1.0), rim.call(i + 1, 0.7)]]:
			st.set_normal(Vector3.UP)
			for k: int in [0, 2, 1]:
				st.add_vertex(t[k])
	_mud = MeshInstance3D.new()
	_mud.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("4d3b2a")
	m.roughness = 0.35
	m.metallic_specular = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mud.material_override = m
	_mud.position.y = 0.05
	_mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mud)


# --- Checking it --------------------------------------------------------------------------------------------------------------------------------

## The quest in both orders, the shelf with no pebbles, some and plenty, what a save keeps, and who pays Pip.
func check(ok: Callable) -> void:
	var ground := folk.ground
	var spot := Vector2(position.x, position.z)
	var pip := folk.town.get("pip") as TownWalker
	var before := GameState.to_dict()
	GameState.reset()
	Inventory.ensure_started()
	ok.call(ground.house_at(spot) == ground.houses.size() - 1 or ground.houses[ground.house_at(spot)]["h"] == 2.3, "nobody's house is where the cart is")
	var crowded := PackedStringArray()
	for i in ground.houses.size():
		var h: Dictionary = ground.houses[i]
		if (h["c"] as Vector2).distance_to(spot) > 0.1 and (h["c"] as Vector2).distance_to(spot) < 2.6 + Vector2(h["w"], h["d"]).length() * 0.5:
			crowded.append(str(h["c"]))
	ok.call(crowded.is_empty(), "and none is in its mud. %s" % ", ".join(crowded))
	var buyer := to_global_at(BUYER)
	ok.call(ground.can_walk(Vector2(buyer.x, buyer.z)), "there is room at the counter")
	for met: bool in [true, false]:
		folk.heard.clear()
		folk.said.clear()
		GameState.inventory.erase("tea_cosy")
		PipWear.take_off("head")
		stand()
		var n := folk.who("posy")
		ok.call(not out() and _cart.position.y < -0.5 and n["pos"].y > position.y + 1.0, "it is in the mud, and she is on its roof")
		var by := to_global_at(Vector3(0.6, 0, 1.9))
		pip.put(Vector3(by.x, ground.stand(Vector2(by.x, by.z), -INF), by.z))
		folk.tick(0.1, folk.town.get("cam"), pip.position)
		ok.call(folk.near(pip.position, true).get("id", "") == "posy", "he can talk to her up there")
		folk.quick = true
		if met:
			await folk.talk(n)
		await folk.let_fart()
		ok.call(folk.said.has("posy_out") and folk.said.has("posy_picked") and folk.said.has("posy_stranger") != met and not folk.talking, "a fart has it out, %s: %s" % ["once they have met" if met else "before they have met", ", ".join(folk.said)])
		ok.call(out() and _cart.position == Vector3.ZERO and n["pos"].distance_to(to_global_at(BESIDE)) < 0.1 and PipWear.on("head") == "tea_cosy", "it stands on its wheels, she beside it, and he has something on his head")
		folk.quick = false
	# paying
	GameState.pebbles = 32
	var pebbles := GameState.pebbles
	folk.quick = false   # in a real box: a hello of one line still has to ask him which
	for hello in 3:
		folk.ask("posy_hello_%d" % (hello + 1), "Look along the shelf", "Have a chat")
		await get_tree().process_frame
		var box := get_tree().root.find_children("*", "DialogueBox", true, false)[0] as DialogueBox
		ok.call(box._choices.size() == 2, "hello %d asks whether he wants the shelf or a chat" % (hello + 1))
		box._take_choice()
		await box.tree_exited
	folk.quick = true
	ok.call(Shop.buy("posy", "tea_cosy") == "have" and Shop.buy("posy", "saucepan_hat") == "short" and GameState.pebbles == pebbles, "he can't buy what he has, or what he can't pay for")
	ok.call(Shop.buy("posy", "magnificent_hat", true) == "dear" and not GameState.has_item("magnificent_hat"), "the Magnificent Hat isn't free")
	folk.quick = false
	view = null
	_check_browse.call_deferred(ok)
	await browse()
	for i in 4:
		await get_tree().process_frame
	ok.call(GameState.pebbles == 12 and GameState.item_count("ice_lolly") == 2 and PipWear.trying.is_empty() and PipWear.on("head") == "", "two lollies cost twenty, and what he only tried on stays there")
	# saved and loaded
	GameState.pebbles = 240
	Shop.buy("posy", "bow_tie")
	Shop.buy("posy", "magnificent_hat")
	var kept: Dictionary = str_to_var(var_to_str(GameState.to_dict()))
	GameState.reset()
	ok.call(PipWear.on("head") == "" and PipWear.on("neck") == "", "a new game starts in nothing")
	GameState.from_dict(kept)
	ok.call(PipWear.on("head") == "magnificent_hat" and PipWear.on("neck") == "bow_tie" and GameState.pebbles == 0, "what he wears comes back with a save")
	await get_tree().process_frame
	await get_tree().process_frame
	var worn := folk._pip.find_children("*", "PipWear", true, false).filter(func(w: PipWear) -> bool: return w.get_child_count() > 0)
	ok.call(worn.size() == 2, "and is on him to be seen: %d things" % worn.size())
	ok.call(Inventory.use_item("magnificent_hat") != "" and PipWear.on("head") == "" and Inventory.use_item("tea_cosy") != "" and PipWear.on("head") == "tea_cosy", "the Items page takes one off and puts another on")
	# being paid
	folk.quick = true
	ground.freed = true
	folk.heard.clear()
	GameState.pebbles = 0
	for i in 3:
		for id: String in ["archduke", "duchess"]:
			await folk.talk(folk.who(id))
	ok.call(GameState.pebbles == 121, "the cousins pay once each: %d" % GameState.pebbles)
	for i in 2:
		await folk.call("nettle_says", "dv_nettle_won")
	await folk.call("nettle_says", "dv_nettle_lost")
	ok.call(GameState.pebbles == 146, "Nettle pays twenty the first time and five after: %d" % GameState.pebbles)
	GameState.from_dict(before)


## Along the shelf and back: two lollies, a look at the saucepan, and out.
func _check_browse(ok: Callable) -> void:
	PipWear.take_off("head")
	while view == null or not view.is_inside_tree():
		await get_tree().process_frame
	await get_tree().process_frame
	view.pick()
	view.pick()
	var seen := PackedStringArray()
	for i in view.stock.size():
		view.look_at_next(1)
		seen.append(PipWear.on("head") + PipWear.on("neck"))
	ok.call(seen == PackedStringArray(["", "tea_cosy", "saucepan_hat", "bow_tie", "duck_hat", "magnificent_hat", ""]), "he tries each thing on as he comes to it: %s" % ", ".join(seen))
	for i in 3:
		view.look_at_next(1)
	view.leave()
	await get_tree().process_frame
	while folk.get_tree().root.find_children("*", "DialogueBox", true, false).is_empty():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	for b: DialogueBox in folk.get_tree().root.find_children("*", "DialogueBox", true, false):
		b.finished.emit()
		b.queue_free()
