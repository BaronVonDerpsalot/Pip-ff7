class_name VillagerTracker
extends RefCounted
## Wake the villagers: every swirl-eyed (hypnotised) villager in the game, by area, and which Pip has woken.
## The list is the "== @villagers" block in lines/quests.txt, so the count includes villagers on screens Pip
## hasn't reached yet; a test checks that every hypnotised villager on a screen is on it. Whether one is awake
## comes from the run: the villager's "woken" npc flag, or the older `Villager._woken` key (saves from before
## npc flags). A villager Pip hasn't seen yet shows as "???" in the log.
##
## For a menu: `areas()`, then `entries(area)`, `woken_count(area)` and `total(area)` ("" for the whole game).
## The quest check `wake_all:<area>` uses the same counts.


## Every listed villager, with "woken" and "seen" filled in for this run. One marked "not counted" (on a screen the
## game no longer leads to) is left out until he is awake, so the count can always be finished.
static func entries(area := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v in QuestLog.villager_roster():
		if area != "" and v["area"] != area:
			continue
		var e := v.duplicate()
		e["woken"] = is_woken(v["npc"])
		if not v["counted"] and not e["woken"]:
			continue
		e["seen"] = e["woken"] or QuestLog._truthy(GameState.get_npc_flag(v["npc"], "seen")) \
				or QuestLog._truthy(GameState.get_npc_flag(v["npc"], "met"))
		out.append(e)
	return out


## Areas with at least one listed villager, in the order they're listed.
static func areas() -> Array[String]:
	var out: Array[String] = []
	for v in QuestLog.villager_roster():
		if not out.has(v["area"]):
			out.append(v["area"])
	return out


static func total(area := "") -> int:
	return entries(area).size()


static func woken_count(area := "") -> int:
	var n := 0
	for e in entries(area):
		if e["woken"]:
			n += 1
	return n


static func is_woken(npc: String) -> bool:
	if QuestLog._truthy(GameState.get_npc_flag(npc, "woken")):
		return true
	for v in QuestLog.villager_roster():
		if v["npc"] == npc and Villager._woken.has("%s:%s" % [v["screen"], v["node"]]):
			return true
	return false
