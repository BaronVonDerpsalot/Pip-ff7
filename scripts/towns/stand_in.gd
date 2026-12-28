extends "res://scripts/towns/strand_road.gd"
## A plain grey district at the far end of the Strand road (THE-378), until Spawnbury's Strand is drawn. Throw it away then: this file, its scene, its
## two maps, and its lines in data/town_maps/joins.json.


func _map_id() -> String:
	return "stand_in"


func _called() -> String:
	return "A plain stand-in for the next district"
