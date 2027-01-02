extends Node
## How long the road is between districts at each tide, by each way out.
func _ready() -> void:
	for t: String in ["low", "mid", "high"]:
		var l := float(TownGround.LEVELS[t])
		for a: String in ["divide", "strand", "quay", "reach", "market", "sluice", "cypress", "sunken"]:
			var row := ""
			for b: String in ["divide", "strand", "quay", "reach", "market", "sluice", "cypress", "sunken"]:
				if a == b: continue
				var e := WildRoads.exits_towards(a, b, l)
				if e.is_empty():
					row += "%s NONE  " % b
					continue
				var p := WildRoads._way((WildRoads._exits[a] as Dictionary)[e[0]], b)
				row += "%s %s %d  " % [b, e[0], int(WildRoads._long(p))]
			print("row ", t, " ", a, ": ", row)
	get_tree().quit()
