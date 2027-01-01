class_name Gear
extends RefCounted
## What Pip takes into a fight (THE-384, docs/recipes/gear.md): something to bonk with, which raises his Bonk; clothes, which raise
## his Toughness; and odd things, which keep a status off. Owning is enough: the best he has found counts by itself, and what he is
## seen in is any of his things (PipWear, the user, 2027-01-01). Everything of one kind from one stall gives the same, so the step up
## is from district to district. The numbers are all in data/battle/scaling.json ("gear"), where the simulator reads them too; names
## and prices are items in lines/menu.cfg.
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


## The one that counts there: the best he owns, "" for nothing. The battle lab's fights are without any, as the run's things aren't the lab's.
static func best(slot: String) -> String:
	if Combat.lab:
		return ""
	var out := ""
	for id in owned(slot):
		if out == "" or _worth(id) > _worth(out):
			out = id
	return out


static func _worth(id: String) -> int:
	return int(numbers(id).get("bonk", 0)) + int(numbers(id).get("tough", 0))


## What is in his hand in a fight: the one chosen on the Gear page or bought last. A save from before that choice has the one it used.
static func held() -> String:
	if Combat.lab:
		return ""
	for flag: String in [PipWear.FLAG + "hand", FLAG + "bonk"]:
		var id := String(GameState.get_flag(flag, ""))
		if id != "" and GameState.has_item(id):
			return id
	return best("bonk")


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
	return int(numbers(best("bonk")).get("bonk", 0))


static func toughness() -> int:
	return int(numbers(best("clothes")).get("tough", 0))


## A foe's blow after his clothes have had some of it. Toughness 20 would halve it; it never comes to nothing.
static func cut(dmg: float) -> float:
	return maxf(dmg * 20.0 / (20.0 + toughness()), 1.0) if dmg > 0.0 else dmg


## The odd thing of his that keeps that status off him, "" for none.
static func warder(status: String) -> String:
	if Combat.lab:
		return ""
	for id in owned("odd"):
		if status in (numbers(id).get("wards", []) as Array):
			return id
	return ""


static func wards(status: String) -> bool:
	return warder(status) != ""


## Pip's Bonk as the menus say it: the middle of a blow, before any luck.
static func bonk_shown(with := "?") -> int:
	var extra := bonk() if with == "?" else maxi(bonk(), int(numbers(with).get("bonk", 0)))
	return (Combat.ATTACK["dmg"].x + Combat.ATTACK["dmg"].y) / 2 + Combat.level_bonk() + extra
