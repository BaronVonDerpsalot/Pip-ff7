class_name TownQuest
extends Node3D
## What TownGuide asks of a town's main quest, so that any town can have the strip, the marks and the trail (docs/recipes/divide-quest.md). A town's quest
## extends this one (divide_quest.gd, strand_quest.gd) and answers for itself.

var done := false                    ## it is over, and what is left to do here is in lines/quests.txt


## The town's id: its save (GameState.towns) and `town:` in lines/quests.txt go by it.
func town_id() -> String:
	return ""


## The main quest's id in lines/quests.txt.
func main_id() -> String:
	return ""


## Is there still something in it, after it is done, that comes before the side quests?
func goes_on() -> bool:
	return false


## What to do next, for the strip under the map.
func next_step() -> String:
	return ""


## Where each quest under way is sending him: {at, id, quest, kind ("give" | "step" | "item" | "talk" | "trouble"), hunt, lift}.
func targets() -> Array[Dictionary]:
	return []


## What the map says at a mark that is no quest's.
func place_words(_id: String) -> String:
	return ""


## Who the map names: id to name.
func people() -> Dictionary:
	return {}


# --- For the test player that wanders (tools/wanderer, docs/recipes/tidesend-days.md) -----------------------------------------------------

## Everything a player can do here that the story might notice. They are tried in any order, whether or not it is time.
func acts() -> Array[String]:
	return []


## Tries one, as a player would, with the talks gone through at once (`folk.quick`).
func act(_what: String) -> void:
	pass
