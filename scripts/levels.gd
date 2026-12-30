class_name Levels
extends RefCounted
## Levels as small treats (docs/recipes/levels.md): quests, races and minigames give experience as well as fights, and each of the
## first levels brings something to see: a longer bonk, a new fart cloud, or room for one more lolly. The numbers are all in
## data/battle/scaling.json ("pip" and "level_up"), where the simulator reads them too.

static var _file := {}


static func _data(block: String) -> Dictionary:
	if _file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/battle/scaling.json"))
		_file = parsed if parsed is Dictionary else {}
	return _file.get(block, {})


## What one level past the first adds: "hp_per_level", "fp_per_level", "bonk_per_level", and "light_per_level" for Firefly.
static func per(key: String) -> int:
	return int(_data("firefly" if key == "light_per_level" else "pip").get(key, 0))


## The treats Pip has by `level`, one {"kind", ...} for each level that brought one.
static func treats(level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: Dictionary = _data("level_up").get("treats", {})
	for lv in range(2, level + 1):
		if all.has(str(lv)):
			out.append(all[str(lv)])
	return out


static func _count(kind: String, level: int) -> int:
	return treats(level).filter(func(t: Dictionary) -> bool: return t["kind"] == kind).size()


## What the level itself brought, in words.
static func treat_words(level: int) -> String:
	var t: Dictionary = (_data("level_up").get("treats", {}) as Dictionary).get(str(level), {})
	return String(t.get("words", ""))


## How many headbutts a Bonk is.
static func bonks() -> int:
	return 1 + _count("combo", Combat.level())


## What each headbutt after the first is worth, as a share of the first.
static func extra_bonk() -> float:
	return float(_data("level_up").get("extra_bonk", 0.2))


## How many of one treat he can buy and carry.
static func lolly_room() -> int:
	return int(_data("level_up").get("lollies", 3)) + _count("lolly", Combat.level())


## The newest colour Toot comes in, or an alpha of 0 for the one he was born with.
static func toot_colour() -> Color:
	var out := Color(0, 0, 0, 0)
	for t in treats(Combat.level()):
		if t["kind"] == "colour":
			out = Color(String(t["colour"]))
	return out


## Something other than a fight taught him a thing or two: `source` is a key of level_up.shares, the share of the way from this
## level to the next that it is worth. Says so if that was a level.
static func earn(source: String) -> void:
	var share := float((_data("level_up").get("shares", {}) as Dictionary).get(source, 0.0))
	if share <= 0.0 or Combat.lab or Combat.level() >= Combat.LEVEL_CAP:
		return
	var old := Combat.level()
	Combat.add_rewards(roundi(Combat.exp_for(old) * share), 0)
	for lv in range(old + 1, Combat.level() + 1):
		var words := treat_words(lv)
		QuestToast.say("Level %d!" % lv, words if words != "" else "Pip feels sturdier.")


## The same, the first time only: `flag` marks that it has been had.
static func earn_once(source: String, flag: String) -> void:
	if GameState.get_flag(flag):
		return
	GameState.set_flag(flag)
	earn(source)
