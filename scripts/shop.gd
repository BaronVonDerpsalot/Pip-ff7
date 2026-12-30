class_name Shop
extends RefCounted
## Buying things with pebbles (THE-382): what a shop has ([shop.<who>] in lines/menu.cfg), and what happens when Pip pays. ShopView is what it
## looks like. Things to eat can be bought again and again; there is one of each thing to wear.

const MOST := 9                      ## of anything he eats


static func about(who: String, key: String, fallback: Variant = null) -> Variant:
	return Inventory.data().get_value("shop." + who, key, fallback)


static func stock(who: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(about(who, "stock", []))
	return out


static func price(id: String) -> int:
	return int(Inventory.item(id, "price", 0))


static func to_wear(id: String) -> bool:
	return PipWear.place_of(id) != ""


## One is all there is, and he has it; or he can't carry more.
static func has_all(id: String) -> bool:
	return GameState.item_count(id) >= (1 if to_wear(id) or Gear.slot_of(id) != "" else MOST)


## Cheap enough to be the one thing `who` gives him.
static func could_be_a_gift(who: String, id: String) -> bool:
	return price(id) <= int(about(who, "gift", 0)) and not has_all(id)


## He takes it, puts it on if it goes on, and uses it if it is gear. "sold", or why not: "have", "short", "dear" (not for nothing).
static func buy(who: String, id: String, gift := false) -> String:
	if has_all(id):
		return "have"
	if gift:
		if not could_be_a_gift(who, id):
			return "dear"
	elif GameState.pebbles < price(id):
		return "short"
	else:
		GameState.pebbles -= price(id)
	GameState.add_item(id)
	if Gear.slot_of(id) != "":
		Gear.use(id)
	if to_wear(id):
		PipWear.put_on(id)
	return "sold"


## Somebody pays Pip.
static func pay(pebbles: int) -> void:
	Inventory.ensure_started()   # what he starts with goes in first, or it would be added on top later
	GameState.pebbles += pebbles
	QuestLog.refresh()
