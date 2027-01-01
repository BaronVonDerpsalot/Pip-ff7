extends Node
## Miss Tuffet's hats: buys one, checks what it did, and takes pictures (scratch: run by hand).
##   xvfb-run ... res://scratch/strand/hats.tscn -- <dir>

var town: Node3D
var dir := ""
var fails := 0


func _ready() -> void:
	dir = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	GameState.set_flag("firefly_joined", true)
	town = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	_go.call_deferred()


func ok(good: bool, what: String) -> void:
	fails += 0 if good else 1
	print("%s  %s" % ["ok  " if good else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func snap(named: String) -> void:
	if dir == "":
		return
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(dir + "/" + named + ".jpg", 0.85)
	RenderingServer.render_loop_enabled = false


func _go() -> void:
	var folk: StrandFolk = town.folk
	var stall: GearStall = folk.hat_stall
	folk.heard["st_arrive"] = 1
	folk.heard["st_signs"] = 1
	town.set_tide("low", true)
	Inventory.ensure_started()
	GameState.pebbles = 100
	var buyer := stall.transform * GearStall.BUYER
	ok(folk.ground.can_walk(Vector2(buyer.x, buyer.z)), "there is room to stand at the hats")
	var her := (folk.who("tuffet")["pos"] as Vector3)
	ok(her.distance_to(stall.transform * GearStall.BESIDE) < 0.4, "Miss Tuffet stands beside them (%.2f)" % her.distance_to(stall.transform * GearStall.BESIDE))
	for item in Shop.stock("tuffet"):
		ok(DialogueBox.load_conversation("tuffet_" + item, StrandFolk.LINES).size() > 0 and stall._goods.has(item) and Shop.to_wear(item), item + " has a line and a place")
	stall.browse()
	await _frames(90)
	var view: ShopView = stall.view
	ok(view != null, "the shelf opens")
	await snap("1_fish")
	view.look_at_next(1)
	await _frames(70)
	await snap("2_sandcastle")
	view.look_at_next(1)
	await _frames(70)
	await snap("3_chair")
	view.pick()
	await _frames(20)
	ok(GameState.pebbles == 10 and PipWear.on("head") == "chair_hat", "the chair is bought and worn")
	view.look_at_next(1)
	view.pick()
	ok(GameState.pebbles == 10 and not GameState.has_item("fish_hat"), "no selling without the pebbles")
	view.leave()
	await _frames(120)
	await snap("4_after")
	print("PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit(1 if fails else 0)
