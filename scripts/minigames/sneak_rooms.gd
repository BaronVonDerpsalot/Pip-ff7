class_name SneakRooms
extends RefCounted
## The places of the second sneak test, the break-in (THE-407, scripts/minigames/sneak_house.gd): numbers only.
## Metres; x left to right, z toward the camera. Lights, guards, bells, loot and hint are as in SneakLevels. The rest:
##   view     the place's own camera: from, at, fov
##   floors   [x, z, wide, deep]: from their left and far corner
##   walls    [x, z, wide, deep, high]: only seen, except that nobody walks off a floor
##   things   [x, z, wide, deep, high], by their middle: in the way, and nobody sees through them
##   closets  [x, z, what is said if somebody is already in it, or ""]
##   hatches  {at, to (place), land, stuck (true: opens from this side only once it has been used from the other)}
##            frees: the place whose stuck lid this one opens for good
##   doors    {at, to, land}
##   box      where a box lies, or missing
##   bots     ways through for the autopilot, by name: safe stops ([x, z, x, z]: go round by the first), and ["use"], ["whistle"], ["pebble", x, z], ["fart", level], ["wait", seconds]

enum {BANK, DRAIN, KITCHEN, STUDY}

const PLACES: Array[Dictionary] = [
	{
		"name": "Outside", "inside": false, "door_in_wall": true,
		"hint": "There's more than one way in.",
		"view": {"from": Vector3(0, 16.0, 19.5), "at": Vector3(0, 0.4, -0.2), "fov": 38.0},
		"floors": [[-12.0, -4.5, 24.0, 12.0]],
		"walls": [[-6.5, -5.4, 11.4, 0.8, 3.4], [6.9, -5.4, 11.0, 0.8, 3.4], [0.3, -5.6, 2.4, 0.5, 3.4]],
		"things": [[-6.0, 1.0, 1.6, 2.4, 1.3], [-1.5, 4.2, 2.6, 1.2, 1.3], [7.6, 1.4, 1.6, 2.6, 1.3]],
		"closets": [],
		"hatches": [{"at": [9.6, 4.6], "to": DRAIN, "land": [9.0, 1.1], "stuck": false}],
		"doors": [{"at": [0.3, -4.4], "to": KITCHEN, "land": [-6.0, 3.4]}],
		"box": [-10.6, -2.4],
		"lights": [{"path": [[-3.5, 0.4], [3.0, 0.4], [3.0, 4.2]], "speed": 3.0, "hold": 0.8, "r": 1.7}],
		"guards": [{"path": [[0.3, -3.0]], "speed": 2.3, "hold": 0.0, "face": 0.0, "half": 0.9, "skin": "bulratha"},
				{"path": [[-3.6, 6.4], [6.0, 6.4]], "speed": 2.3, "hold": 1.4, "skin": "toad_grump"}],
		"bells": [], "loot": [[11.2, -3.6]],
		"start": [-11.0, 5.6],
		"bots": {
			"door": [[-7.6, -3.8], [-4.4, -3.8], ["pebble", -3.2, 2.0], [0.3, -4.4]],
			"drain": [[-7.5, 3.4], [-1.5, 3.2], [5.0, 3.0, 5.4, -0.9], [9.6, 4.6], ["use"]],
		},
	},
	{
		"name": "The drain", "inside": true,
		"hint": "Nobody comes down here. The lids clank, mind.",
		"view": {"from": Vector3(0, 13.0, 13.5), "at": Vector3(0, 0.0, 0.4), "fov": 42.0},
		"floors": [[-11.5, -1.0, 23.0, 2.6], [-1.0, 1.4, 2.0, 5.0]],
		"walls": [[0.0, -1.4, 23.8, 0.6, 2.2]],
		"things": [],
		"closets": [],
		"hatches": [{"at": [9.0, -0.4], "to": BANK, "land": [9.6, 5.8], "stuck": false}, {"at": [-4.0, -0.4], "to": KITCHEN, "land": [-7.4, -1.2], "stuck": false},
				{"at": [-10.0, -0.4], "to": STUDY, "land": [-9.4, -1.4], "stuck": true}],
		"doors": [], "lights": [], "guards": [], "bells": [], "loot": [[0.0, 5.8]],
		"start": [9.0, 1.1],
		"bots": {"drain": [[-4.0, 0.0], ["use"]], "short": [[-10.0, 0.0], ["use"]]},
	},
	{
		"name": "The kitchen", "inside": true,
		"hint": "Closets are safe, but all you can see is through the slats.",
		"view": {"from": Vector3(0, 13.0, 14.5), "at": Vector3(0, 0.4, -0.5), "fov": 40.0},
		"floors": [[-9.0, -5.0, 18.0, 9.6]],
		"walls": [[0.0, -5.4, 18.8, 0.6, 3.0], [-9.4, -0.2, 0.6, 9.8, 3.0], [9.4, -3.2, 0.6, 3.6, 3.0], [9.4, 2.6, 0.6, 4.2, 3.0]],
		"things": [[0.0, 0.2, 6.0, 1.8, 1.0], [5.6, 3.4, 1.8, 1.2, 1.2]],
		"closets": [[-3.0, -4.7, ""], [1.8, -4.7, ""], [5.0, -4.7, "Occupied."]],
		"hatches": [{"at": [-7.4, -2.4], "to": DRAIN, "land": [-4.0, 1.0], "stuck": false}],
		"doors": [{"at": [8.7, -0.5], "to": STUDY, "land": [-9.2, 2.6]}, {"at": [-6.0, 4.5], "to": BANK, "land": [-2.4, -3.8]}],
		"box": [-8.2, 0.8],
		"lights": [],
		"guards": [{"path": [[4.6, 1.9], [-5.0, 1.9], [-5.0, -2.4], [4.6, -2.4]], "speed": 2.2, "hold": 1.0, "skin": "toad_grump"},
				{"path": [[7.6, -0.5]], "speed": 2.2, "hold": 0.0, "face": -PI / 2, "half": 0.9, "skin": "bulratha"}],
		"bells": [], "loot": [[0.0, -4.4], [8.0, 3.9]],
		"start": [-6.0, 3.4],
		"bots": {
			"door": [["wait", 0.2], [-7.6, -3.6], [-3.0, -4.2], ["use"], ["wait", 0.5], ["leave"], [1.8, -4.2], ["use"], ["wait", 0.5], ["leave"], ["pebble", 5.6, 1.8], [8.7, -0.5]],
			"drain": [[-3.0, -4.2], ["use"], ["wait", 0.5], ["leave"], [1.8, -4.2], ["use"], ["wait", 0.5], ["leave"], ["pebble", 5.6, 1.8], [8.7, -0.5]],
		},
	},
	{
		"name": "The study", "inside": true,
		"hint": "The floor is as nervous as he is.",
		"view": {"from": Vector3(0, 13.5, 15.0), "at": Vector3(0, 0.3, -0.6), "fov": 42.0},
		"floors": [[-10.5, -4.5, 21.0, 9.0]],
		"walls": [[0.0, -4.9, 21.8, 0.6, 3.0], [-10.9, -1.8, 0.6, 5.4, 3.0], [10.9, 0.0, 0.6, 9.4, 3.0]],
		"things": [[-5.2, 1.6, 1.0, 3.2, 1.6], [-0.4, -1.6, 1.0, 3.0, 1.6], [3.6, 2.4, 1.0, 3.0, 1.6]],
		"closets": [[-3.0, -4.2, ""], [1.8, -4.2, ""]],
		"hatches": [{"at": [-9.4, -2.6], "to": DRAIN, "land": [-10.0, 1.0], "stuck": false, "frees": DRAIN}],
		"doors": [{"at": [-10.3, 2.6], "to": KITCHEN, "land": [7.2, 1.4]}],
		"lights": [],
		"guards": [{"path": [[1.6, 3.4], [-2.6, 3.4], [-2.6, -0.4], [-7.0, -0.4]], "speed": 2.3, "hold": 1.0, "skin": "toad_grump"},
				{"path": [[7.6, 0.2]], "speed": 2.2, "hold": 0.0, "face": -PI / 2, "half": 0.9, "skin": "croaksworth"}],
		"bells": [[-7.4, 1.8, 1.4, 1.6], [-2.8, 1.4, 1.4, 1.6], [1.6, 0.6, 1.6, 1.8]], "loot": [[6.4, 3.8], [-2.8, 1.4]],
		"start": [-9.2, 2.6], "goal": [9.6, 0.2],
		"bots": {
			"door": [[-9.4, -1.2], [-3.0, -3.6], ["use"], ["wait", 0.5], ["leave"], [1.8, -3.6], ["use"], ["wait", 0.5], ["leave"], ["pebble", 3.0, 0.4], ["use"], ["wait", 1.5], ["leave"], [9.6, 0.2]],
			"short": [[-3.0, -3.6], ["use"], ["wait", 0.5], ["leave"], [1.8, -3.6], ["use"], ["wait", 0.5], ["leave"], ["pebble", 3.0, 0.4], ["use"], ["wait", 1.5], ["leave"], [9.6, 0.2]],
		},
	},
]

## The coal cellar he is locked in when he is caught. As SneakLevels.CELL, and: bars (the wall with the door in it can be seen and
## thrown through), coal [x, z, wide] and grate, the way out through the floor.
const CELL := {
	"name": "The coal cellar",
	"hint": "Locked in. There's a grating in the floor, but he'd hear it. Unless he was busy: pebbles go through bars.",
	"floor": Rect2(-5.0, -3.0, 13.0, 6.0),
	"room": Rect2(-5.0, -3.0, 6.0, 6.0),
	"door": Rect2(0.9, -0.8, 0.2, 1.6),
	"step": [1.8, 0.0],
	"bars": true, "coal": [[-4.0, -2.0, 1.7], [-2.6, -2.4, 1.1], [-4.3, -0.6, 0.9]], "tubs": [], "grate": [-3.2, 1.9],
	"lights": [], "loot": [], "bells": [], "crates": [], "houses": [], "doors": [], "hatches": [], "closets": [],
	"guards": [{"path": [[3.6, 0.0]], "speed": 2.3, "hold": 0.0, "face": -PI / 2, "half": 0.9, "skin": "bulratha"}],
	"start": [-1.6, 0.2], "goal": [7.2, -2.2],
}
