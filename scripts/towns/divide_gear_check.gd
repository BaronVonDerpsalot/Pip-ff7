class_name DivideGearCheck
extends RefCounted
## `-- --check=shop`'s second half (THE-384): the two stalls, what gear does to the numbers, and being seen in one thing while using another.


static func run(town: Node3D, ok: Callable) -> void:
	var folk: DivideFolk = town.get("folk")
	var ground := folk.ground
	var before := GameState.to_dict()
	GameState.reset()
	Inventory.ensure_started()
	folk.quick = false
	for id: String in DivideFolk.STALLS:
		var stall: GearStall = folk.stalls[id]
		var buyer := stall.transform * GearStall.BUYER
		var spot := Vector2(stall.position.x, stall.position.z)
		ok.call(ground.can_walk(Vector2(buyer.x, buyer.z)) and absf(ground.stand(Vector2(buyer.x, buyer.z), -INF) - stall.position.y) < 0.35, "%s: there is level room at the counter" % id)
		var near := ground.houses.filter(func(h: Dictionary) -> bool: return (h["c"] as Vector2).distance_to(spot) > 0.1 and (h["c"] as Vector2).distance_to(spot) < 1.6 + Vector2(h["w"], h["d"]).length() * 0.5)
		ok.call(near.is_empty(), "%s: no house is in the stall (%d)" % [id, near.size()])
		ok.call(DialogueBox.load_conversation(id + "_hello", GearStall.LINES).size() > 0 and Shop.stock(id).size() == GearStall.KEEPERS[id]["shelf"].size(), "%s has something to say, and everything on sale is on the counter" % id)
		for item in Shop.stock(id):
			ok.call(Gear.slot_of(item) != "" and Shop.price(item) >= 40 and DialogueBox.load_conversation("%s_%s" % [id, item], GearStall.LINES).size() > 0, "%s: %s has a slot, a price and a line" % [id, item])
	ok.call(not Gear.any_owned() and Gear.bonk() == 0 and Gear.toughness() == 0, "a new game has no gear")
	GameState.pebbles = 100
	ok.call(Shop.buy("biff", "wooden_sword") == "short" and Shop.buy("biff", "wet_fish") == "sold" and GameState.pebbles == 60 and Gear.held() == "wet_fish" and Gear.bonk() == 8, "a fish is bought, and held")
	ok.call(Shop.buy("biff", "wet_fish") == "have", "one fish is all there is")
	GameState.pebbles = 600
	Shop.buy("biff", "wooden_sword")
	Shop.buy("tuck", "colander")
	Shop.buy("tuck", "nose_peg")
	ok.call(Gear.bonk() == 8 and Gear.toughness() == 4 and PipWear.on("head") == "colander" and Gear.wards("stinky") and Gear.wards("murky"), "one stall's things give the same, and the peg counts by being his")
	ok.call(Gear.cut(24.0) == 20.0 and Gear.cut(0.0) == 0.0 and Gear.cut(1.0) == 1.0, "Toughness 4 makes 24 into 20, and no blow into nothing")
	ok.call(PipWear.on("hand") == "", "the sword is not in his hand about town")
	PipWear.armed += 1
	ok.call(PipWear.on("hand") == "wooden_sword", "and is in a fight")
	PipWear.armed -= 1
	GameState.add_item("duck_hat")
	PipWear.put_on("duck_hat")
	ok.call(PipWear.on("head") == "duck_hat" and Gear.toughness() == 4, "he keeps the numbers and shows another hat")
	var kept: Dictionary = str_to_var(var_to_str(GameState.to_dict()))
	GameState.reset()
	ok.call(Gear.bonk() == 0 and Gear.toughness() == 0, "a new game starts with none of it")
	GameState.from_dict(kept)
	PipWear.put_on("wet_fish")
	kept = str_to_var(var_to_str(GameState.to_dict()))
	GameState.from_dict(kept)
	ok.call(Gear.held() == "wet_fish" and Gear.bonk() == 8, "the fish can be his look")
	ok.call(Gear.bonk() == 8 and Gear.toughness() == 4 and Gear.wards("stinky") and PipWear.on("head") == "duck_hat", "it all comes back with a save")
	ok.call(not Inventory.held_items().has("wooden_sword"), "gear keeps off the Items page")
	PauseMenu.open(GameMenu.Page.GEAR)
	await town.get_tree().process_frame
	await town.get_tree().process_frame
	ok.call(PauseMenu.command_names().has("Gear") and PauseMenu._rows.size() == 3, "the menu has a Gear page with three rows")
	PauseMenu._sel = 0
	var had := Gear.held()
	PauseMenu._change_gear()
	await town.get_tree().process_frame
	ok.call(Gear.held() != had and Gear.bonk() == 8 and PipWear.on("head") == "duck_hat", "changing what he holds changes no number")
	PauseMenu.close()
	GameState.from_dict(before)
	folk.quick = true
