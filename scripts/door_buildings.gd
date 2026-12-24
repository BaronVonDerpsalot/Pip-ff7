class_name DoorBuildings
extends RefCounted
## The themed building behind each door Pip can go in by, so it shows from outside which houses have an inside. A door with no
## model here keeps the plain violet frame. Sizes are in the model's own units, read off scratch/doors/front.gd (middle of the
## footprint, on the ground; +Z is the front): `x` the doorway's middle, `w` and `h` its size, `z` the front of its frame.
## `solid`: the model's doorway is painted or boarded over, so the dark inside is a plate just in front of it.

const DIR := "res://assets/houses/doors/"
## Door text (RoomHost.ROOMS) -> model, building width in metres, and the doorway.
const BUILDINGS := {
	"Sweet shop door": {"file": "sweet_shop", "wide": 7.6, "x": 0.008, "w": 0.215, "h": 0.335, "z": 0.2},
	"Storeroom door": {"file": "store", "wide": 7.0, "x": -0.042, "w": 0.26, "h": 0.38, "z": 0.35, "solid": true},
	"Lantern Workshop door": {"file": "lantern", "wide": 7.0, "x": 0.135, "w": 0.198, "h": 0.254, "z": 0.19},
	"Fortune teller's nook, the moth": {"file": "moth", "wide": 6.4, "x": 0.006, "w": 0.273, "h": 0.42, "z": 0.37, "solid": true},
	"Beached cabin door": {"file": "cabin", "wide": 6.6, "x": 0.048, "w": 0.216, "h": 0.368, "z": 0.372, "solid": true},
	"Backstage Tent door": {"file": "tent", "wide": 7.2, "x": 0, "w": 0.252, "h": 0.326, "z": 0.324},
	"Counting House door": {"file": "counting", "wide": 7.0, "x": 0, "w": 0.213, "h": 0.3, "z": 0.27},
	"Minutes Room door": {"file": "minutes", "wide": 6.8, "x": 0.084, "w": 0.216, "h": 0.285, "z": 0.37},
	"Boiler Room door": {"file": "boiler", "wide": 6.6, "x": -0.006, "w": 0.27, "h": 0.315, "z": 0.385},
	"Visitor's Room door": {"file": "cat_room", "wide": 5.6, "x": 0.005, "w": 0.267, "h": 0.362, "z": 0.443},
	"Guest Corridor door": {"file": "guest", "wide": 9.0, "x": -0.003, "w": 0.19, "h": 0.18, "z": 0.152},
}
const STEP_BACK := 0.6    # metres from where Pip stands to press, back to the door
const OPEN := -1.9        # radians: the leaf swings out and to the left


static func of(door: String) -> Dictionary:
	var b: Dictionary = BUILDINGS.get(door, {})
	if b.is_empty() or not ResourceLoader.exists(path(b)):
		return {}
	return b


static func path(b: Dictionary) -> String:
	return DIR + String(b["file"]) + ".glb"


## The middle of the building's footprint, for a door at `at` (where Pip stands) facing `yaw`. `scale`: metres a model unit.
static func middle(b: Dictionary, at: Vector2, yaw: float, scale: float) -> Vector2:
	var front := Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
	var side := Vector2(front.y, -front.x)
	return at - front * (STEP_BACK + float(b["z"]) * scale) - side * float(b["x"]) * scale
