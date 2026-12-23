class_name BinSearch
extends RefCounted
## Searchable rubbish bins in the 3D districts (the in-joke: Pip hates bin diving, the hoarder can't resist).
## The rules, all in GameState flags so a save keeps them:
## - A bin can be searched once: the flag `bin:<id>` (ids come from the placement, `bin:<x>_<z>`).
## - The first bin searched is worth it: a grumble from Pip, but a useful find (FIRST_FINDS), so searching bins is justified.
## - Every bin after that gives naff junk (JUNK, items in lines/menu.cfg, picked from the bin's own id).
## - Every 5 to 10 bins searched Pip complains again, more exasperated each time (`bin_grumble_1` .. `_5` in
##   lines/bins.txt; the last repeats). `bins_searched` counts the bins, `bin_grumbles` the complaints so far and
##   `bin_next_grumble` the count at which the next one is due.
## The words are in lines/bins.txt, one conversation per outcome. How it is wired: docs/recipes/bins.md.

const FILE := "res://lines/bins.txt"
const PREFIX := "bin:"
## Items the first bin gives: id -> count, and pebbles.
const FIRST_FINDS := {"bog_mint": 2}
const FIRST_PEBBLES := 25
## The naff things every other bin gives (each is an item in lines/menu.cfg and a `bin_find_<id>` conversation).
const JUNK: Array[String] = ["old_boot", "fish_bones", "soggy_ticket", "bent_spoon", "odd_glove", "mouldy_crust",
		"cracked_teacup", "tangled_string", "bottle_cap", "chewed_pencil", "ice_cream_spoon", "long_spoon"]
const GRUMBLE_TIERS := 5
## Bins searched between one complaint and the next: GAP_MIN to GAP_MAX, picked by the count so it is repeatable.
const GAP_MIN := 5
const GAP_MAX := 10


static func is_bin(id: String) -> bool:
	return id.begins_with(PREFIX)


static func searched(id: String) -> bool:
	return GameState.get_flag(id, false)


static func total_searched() -> int:
	return int(GameState.get_flag("bins_searched", 0))


## The name the Talk prompt shows for a bin.
static func prompt(id: String) -> String:
	var his := BinDweller.prompt(id)
	if his != "":
		return his
	return "Searched bin" if searched(id) else "Rubbish bin (search)"


## Searches bin `id`. Gives what it holds (items, pebbles) and returns what to show:
## {"status": "first" | "junk" | "again", "item": "<id>", "grumble": 0 for none or the tier, "convs": [conversation ids]}.
static func search(id: String) -> Dictionary:
	Inventory.ensure_started()
	if searched(id):
		return {"status": "again", "item": "", "grumble": 0, "convs": ["bin_again"]}
	GameState.set_flag(id, true)
	var n := total_searched() + 1
	GameState.set_flag("bins_searched", n)
	if n == 1:
		for item: String in FIRST_FINDS:
			GameState.add_item(item, int(FIRST_FINDS[item]))
		GameState.pebbles += FIRST_PEBBLES
		GameState.set_flag("bin_next_grumble", n + gap_after(n))
		return {"status": "first", "item": "bog_mint", "grumble": 0, "convs": ["bin_first"]}
	var item := JUNK[absi(hash(id)) % JUNK.size()]
	GameState.add_item(item)
	var convs: Array[String] = []
	var tier := 0
	if n >= int(GameState.get_flag("bin_next_grumble", 0)):
		tier = mini(int(GameState.get_flag("bin_grumbles", 0)) + 1, GRUMBLE_TIERS)
		GameState.set_flag("bin_grumbles", int(GameState.get_flag("bin_grumbles", 0)) + 1)
		GameState.set_flag("bin_next_grumble", n + gap_after(n))
		convs.append("bin_grumble_%d" % tier)
	convs.append("bin_find_" + item)
	return {"status": "junk", "item": item, "grumble": tier, "convs": convs}


## 5 to 10 bins until the next complaint, decided by how many have been searched so far.
static func gap_after(count: int) -> int:
	return GAP_MIN + absi(hash("grumble%d" % count)) % (GAP_MAX - GAP_MIN + 1)
