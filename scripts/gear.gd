class_name Gear
extends RefCounted
## What Pip takes into a fight (THE-384, docs/recipes/gear.md): something to bonk with, which raises his Bonk; clothes, which raise
## his Toughness; and one odd thing, which does something other than raise a number. Which one he is using in each of those three is a
## GameState flag, so a save keeps it. What he is seen in is PipWear's business, so he can use one hat and show another. The numbers
## are all in data/battle/scaling.json ("gear"), where the simulator reads them too; names and prices are items in lines/menu.cfg.

const SLOTS: Array[String] = ["bonk", "clothes", "odd"]
const FLAG := "gear_"        ## + the slot: the item's id, "" for nothing

static var _numbers := {}


static func numbers(id: String) -> Dictionary:
	if _numbers.is_empty():
		var file: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/battle/scaling.json"))
		_numbers = (file as Dictionary).get("gear", {}) if file is Dictionary else {}
	return _numbers.get(id, {})


## The slot an item goes in, "" for anything that isn't gear.
static func slot_of(id: String) -> String:
	return String(numbers(id).get("slot", ""))


## What he is using there, "" for nothing. The battle lab's fights are without any, as the run's things aren't the lab's.
static func used(slot: String) -> String:
	if Combat.lab:
		return ""
	var id := String(GameState.get_flag(FLAG + slot, ""))
	return id if id != "" and GameState.has_item(id) else ""


static func use(id: String) -> void:
	GameState.set_flag(FLAG + slot_of(id), id)


static func stop(slot: String) -> void:
	GameState.clear_flag(FLAG + slot)


## What he has to choose from for a slot, in the file's order.
static func owned(slot: String) -> Array[String]:
	var out: Array[String] = []
	numbers("")
	for id: String in _numbers:
		if slot_of(id) == slot and GameState.has_item(id):
			out.append(id)
	return out


static func any_owned() -> bool:
	return SLOTS.any(func(slot: String) -> bool: return not owned(slot).is_empty())


static func bonk() -> int:
	return int(numbers(used("bonk")).get("bonk", 0))


static func toughness() -> int:
	return int(numbers(used("clothes")).get("tough", 0))


## A foe's blow after his clothes have had some of it. Toughness 20 would halve it; it never comes to nothing.
static func cut(dmg: float) -> float:
	return maxf(dmg * 20.0 / (20.0 + toughness()), 1.0) if dmg > 0.0 else dmg


## Whether the odd thing keeps that status off him.
static func wards(status: String) -> bool:
	return status in (numbers(used("odd")).get("wards", []) as Array)


## Pip's Bonk as the menus say it: the middle of a blow, before any luck.
static func bonk_shown(with := "?") -> int:
	var extra := bonk() if with == "?" else int(numbers(with).get("bonk", 0))
	return (Combat.ATTACK["dmg"].x + Combat.ATTACK["dmg"].y) / 2 + Combat.level_bonk() + extra
