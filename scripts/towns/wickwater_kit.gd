class_name WickwaterKit
extends TownKit
## Wickwater's kit (part 1). The order of `houses` matters: scripts/district_look.gd picks them by number.

const H := "res://assets/houses/wickwater/"


func _init() -> void:
	id = "wickwater"
	barks_path = "res://data/lantern_market/barks.json"
	houses = [H + "single.glb", H + "shop.glb", H + "inn.glb", H + "stilt.glb", TT + "house_a.glb", TT + "house_b.glb", TT + "shop.glb",
			H + "hut.glb", H + "lily.glb", H + "toad.glb", H + "shed.glb", H + "row.glb"]
	# named places that get their own house (THE-190)
	pinned = {
		"RR.e1": [H + "shop.glb", 8.0],    # Corner Store
		"SB.d1": [H + "inn.glb", 9.0],     # Bathhouse Balcony, the inn by the baths
		"E": [H + "single.glb", 7.6],      # Stair Alley
		"OC.h1": [H + "row.glb", 11.5],    # Lantern Avenue
		"OC.a2": [H + "stilt.glb", 8.0],   # Approach Boardwalk
		"RR.f2": [H + "stilt.glb", 8.0],   # Far Boardwalk
		"BG.f2": [H + "stilt.glb", 8.0],   # Lantern Launch
		"SB.c1": [H + "stilt.glb", 8.0],   # Visitors' Landing
	}
	landmarks = {"CH.c": [H + "hall.glb", 17.0], "SB.c": [H + "bath.glb", 15.0], "BG.c": [H + "bandstand.glb", 14.0]}
	building_houses = [H + "single.glb", H + "shop.glb", H + "inn.glb"]
	# stall keepers' barks: ids from the Story Room export (tools/lantern_market/extract_barks.py)
	stall_barks = ["bark_stall_berries", "bark_stall_carver", "bark_stall_cloth", "bark_stall_pots", "bark_stall_rope"]
	street_crowd = ["crowd_h1_market_hagglers", "crowd_h1_froglets", "bark_festival_frog", "crowd_h1_sweethearts", "bark_courtyard_gossip_squirrel"]
	free_house_prefixes = ["RR.", "SB.", "BG.", "CH.", "OC."]
	steam_prefix = "SB."
	bunting_square = "CH.c"
