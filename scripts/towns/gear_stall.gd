class_name GearStall
extends Node3D
## A specialist shop in a town (THE-384, docs/recipes/gear.md): a stall with its keeper beside it and the things out on its counter. Who
## keeps it and what is on the shelf is [shop.<id>] in lines/menu.cfg and `KEEPERS`; what they say is that shop's `lines`; the screen is ShopView.
## A keeper with no `model` brings their own stand (Miss Tuffet's hat poles, on the Strand).

const LINES := "res://lines/gear.txt"
const FOLDER := "res://assets/houses/posy/"
## Who keeps each: their model, the stall's, and where each thing stands on it: item -> [where, how big, turned by].
const KEEPERS := {
	"biff": {"who": {"creature": "beetle_bright", "height": 1.0}, "model": "bonk_stall", "shelf": {
		"wet_fish": [Vector3(-0.8, 0.93, 0.5), 0.27, 0.9], "frying_pan": [Vector3(0.05, 0.93, 0.5), 0.27, 0.9], "wooden_sword": [Vector3(0.85, 0.93, 0.5), 0.25, 1.0]}},
	"tuck": {"who": {"creature": "rabbit_bright", "height": 1.1}, "model": "outfit_stall", "shelf": {
		"muffler": [Vector3(-0.95, 0.93, 0.5), 0.2, 0.0], "colander": [Vector3(-0.3, 0.93, 0.5), 0.19, 0.2], "coal_scuttle": [Vector3(0.4, 0.93, 0.5), 0.18, -0.3],
		"nose_peg": [Vector3(0.92, 0.93, 0.55), 0.22, 0.2], "swim_goggles": [Vector3(1.15, 0.93, 0.4), 0.2, -0.2]}},
	"tuffet": {"model": "", "shelf": {
		"fish_hat": [Vector3(-0.5, 1.03, 0.0), 0.2, 0.2], "sandcastle_hat": [Vector3(0.0, 1.03, 0.0), 0.2, 0.0], "chair_hat": [Vector3(0.5, 1.03, 0.0), 0.2, -0.3]}},
}
const BESIDE := Vector3(-1.95, 0, 0.35)      ## where the keeper stands
const BUYER := Vector3(0.1, 0, 1.75)         ## where Pip stands to look along the shelf

const EYE := -2.0        ## the camera's place along the stall: far enough over that the keeper stands clear of the list

var id := ""
var folk: TownFolk
var view: ShopView
var _goods := {}


static func plot(ground: TownGround, at: Vector2, face: Vector2) -> void:
	ground._add_house(at, 2.9, 1.3, (face - at).angle() + PI * 0.5, 2.4, "")


func _init(of: String, for_folk: TownFolk, at: Vector2, face: Vector2) -> void:
	id = of
	name = "GearStall" + of.capitalize()
	folk = for_folk
	position = Vector3(at.x, folk.ground.stand(at, -INF), at.y)
	rotation.y = atan2(face.x - at.x, face.y - at.y)


func _ready() -> void:
	var own := String(KEEPERS[id]["model"]) != ""
	if own:
		add_child(TadKit.make(KEEPERS[id]["model"], 0.012, FOLDER))
	var shelf: Dictionary = KEEPERS[id]["shelf"]
	for item: String in shelf:
		var s: Array = shelf[item]
		var thing := TadKit.make(String(Inventory.item(item, "model", item)), 0.006 / float(s[1]), FOLDER)
		var mid := (thing.get_child(0) as MeshInstance3D).mesh.get_aabb()
		for part: Node3D in thing.get_children():   # they were made to go on Pip: stand each on its own foot
			part.position = -Vector3(mid.get_center().x, mid.position.y, mid.get_center().z)
		thing.position = s[0]
		thing.scale = Vector3.ONE * float(s[1])
		thing.rotation.y = s[2]
		add_child(thing)
		_goods[item] = thing
	var board := Label3D.new()
	board.text = String(Shop.about(id, "name", "")).to_upper()
	board.font_size = 64
	board.pixel_size = 0.0016
	board.outline_size = 0
	board.modulate = Color("4a2c20")
	board.position = Vector3(0, 2.36, 0.25)
	UIStyle.paint_sign(board, "shop")
	if not own:
		board.position = Vector3(0, 1.9, 0)
		board.outline_size = 12
		board.outline_modulate = Color("efe2bd")
	add_child(board)
	stock_shelf()


func stops() -> Array[Dictionary]:
	return [{"at": transform * BESIDE, "turn": rotation.y + 0.25, "clip": TownFolk.STAND, "secs": 30.0}]


## What he hasn't bought and isn't trying on.
func stock_shelf() -> void:
	for item: String in _goods:
		(_goods[item] as Node3D).visible = not Shop.has_all(item) and not PipWear.trying.values().has(item)


func next_talk() -> String:
	var hellos := int(folk.heard.get(id + "_hello", 0)) + int(folk.heard.get(id + "_again", 0))
	return id + ("_hello" if hellos == 0 else "_again")


func talk() -> void:
	if await folk.ask(next_talk(), "Look along the shelf", "Not now"):
		await browse()


## He stands at the counter and looks along it. True if anything is his that wasn't.
func browse() -> bool:
	if folk.quick:
		return false
	var pip := folk.town.get("pip") as TownWalker
	var at := transform * BUYER
	pip.put(Vector3(at.x, folk.ground.stand(Vector2(at.x, at.z), pip.position.y), at.z))
	var turn := rotation.y - 0.12
	folk._pip.rotation.y = turn
	folk.view = [transform * Vector3(EYE, 1.55, 6.0), transform * Vector3(EYE, 0.8, 1.2)] as Array[Vector3]
	folk.alone = true   # Firefly keeps from between him and the camera
	view = ShopView.new(id)
	var spin: Array[Tween] = [null]
	view.looked.connect(func(item: String) -> void:
		stock_shelf()
		if spin[0] != null:
			spin[0].kill()
		folk._pip.rotation.y = turn
		if Shop.to_wear(item) or Gear.slot_of(item) == "bonk":   # so that he is seen from all round
			spin[0] = folk._pip.create_tween()
			spin[0].tween_property(folk._pip, "rotation:y", turn + TAU, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT))
	view.bought.connect(func(_item: String) -> void: stock_shelf())
	add_child(view)
	await view.closed
	var spent := view.spent
	view.queue_free()
	view = null
	if spin[0] != null:
		spin[0].kill()
	folk._pip.rotation.y = turn
	await get_tree().process_frame   # the view lets go of what he was trying on
	stock_shelf()
	folk.alone = false
	folk.view = []
	if not spent:
		await folk.play(id + "_bye")
	return spent
