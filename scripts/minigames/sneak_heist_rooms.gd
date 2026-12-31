class_name SneakHeistRooms
extends RefCounted
## The places of the third sneak test, the heist (THE-415, scripts/minigames/sneak_heist.gd): numbers only. As in SneakRooms, and:
##   view      may have `follow`: how far either way the camera goes along with Pip, in metres
##   closets   [x, z, what is said if somebody is in it, look ("cupboard", "portrait" or "armour"), the one it is joined to behind the wall, or -1]
##   pegs      [x, z] of each maid's cap
##   tray      where the tea tray stands
##   tubs      [x, z] of soapy water, which washes a smell off
##   pipes     {at (the mouth), to (place), out (where it comes out)}
##   boards    [x, z, wide, deep], by their middle: squeaky floor
##   newts     {path}: there and back
##   gossip    what the staff say to each other while he is near and hasn't been noticed, in order
##   guards    may have `who`: "butler" (each trick once, and no disguise), "nervous" (faints at a fart, screaming), "master"
##             (Croaksworth); and `kind`, `tall`
##   bots      also ["slip"], along behind the wall to the joined portrait

enum {LAUNDRY, KITCHEN, GALLERY, STUDY}

## The study's floor for the dance, in tiles of TILE metres from the middle of the room: what stands on it, the desk, and where they begin.
const TILE := 1.5
const DANCE_HALF := Vector2i(5, 2)
const DESK := Vector2i(5, -2)
const DANCE_FROM := Vector2i(-3, 1)
const FURNITURE: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(3, -2), Vector2i(3, -1), Vector2i(5, 1)]

const PLACES: Array[Dictionary] = [
	{
		"name": "The laundry", "inside": true,
		"hint": "There's a cap on that peg. Nobody ever looks twice at a maid.",
		"view": {"from": Vector3(0, 13.5, 14.5), "at": Vector3(0, 0.3, -0.4), "fov": 40.0, "follow": 4.0},
		"floors": [[-13.0, -6.0, 26.0, 12.0]],
		"walls": [[0.0, -6.4, 26.8, 0.6, 3.0], [-13.4, 0.0, 0.6, 12.4, 3.0], [13.4, -3.6, 0.6, 5.2, 3.0], [13.4, 3.6, 0.6, 5.2, 3.0]],
		"things": [[-5.0, 1.4, 0.4, 4.4, 1.9], [0.2, -0.6, 0.4, 4.4, 1.9], [5.4, 1.6, 0.4, 4.4, 1.9]],
		"closets": [[-2.4, -5.7, "", "cupboard", -1], [8.2, -5.7, "", "cupboard", -1]],
		"hatches": [{"at": [11.6, -4.9], "to": GALLERY, "land": [20.6, -2.6], "stuck": true}],
		"doors": [{"at": [12.4, 0.0], "to": KITCHEN, "land": [-12.8, 4.4]}],
		"pegs": [[-7.2, -5.3]], "tubs": [[10.4, 4.6]],
		"pipes": [{"at": [3.0, -5.3], "to": KITCHEN, "out": [-6.0, -5.2]}],
		"lights": [],
		"guards": [{"path": [[-2.4, 4.2], [-2.4, -3.4]], "speed": 1.9, "hold": 1.6, "skin": "bulratha"},
				{"path": [[8.6, 4.0], [2.8, 4.0], [2.8, -3.2], [8.6, -3.2]], "speed": 2.0, "hold": 1.2, "skin": "toad_grump"}],
		"gossip": ["He's in there dancing again.", "By himself?", "He's got his arms out like there's somebody in them.", "There's never somebody in them."],
		"bells": [], "loot": [[-11.6, -4.8], [5.4, 5.0]],
		"start": [-11.6, 4.6],
		"bots": {"maid": [[-9.4, 0.6], [-7.2, -4.7], ["use"], [-6.2, 4.6], [12.4, 0.0]]},
	},
	{
		"name": "The kitchen", "inside": true,
		"hint": "Nowhere to hide in here. Up close, a maid needs a tray.",
		"view": {"from": Vector3(0, 14.5, 15.5), "at": Vector3(0, 0.3, -0.4), "fov": 41.0, "follow": 5.0},
		"floors": [[-15.0, -7.0, 30.0, 14.0]],
		"walls": [[0.0, -7.4, 30.8, 0.6, 3.0], [-15.4, -1.6, 0.6, 10.4, 3.0], [15.4, 2.2, 0.6, 10.0, 3.0]],
		"things": [[-1.0, 0.0, 11.0, 2.2, 1.0], [8.6, 3.4, 2.4, 2.4, 1.0], [2.0, -6.5, 7.0, 1.0, 1.3]],
		"closets": [], "hatches": [],
		"doors": [{"at": [-14.4, 4.4], "to": LAUNDRY, "land": [10.8, 0.0]}, {"at": [14.4, -4.4], "to": GALLERY, "land": [-20.8, 2.6]}],
		"pegs": [], "tray": [-12.0, -5.8], "tubs": [],
		"pipes": [{"at": [9.6, -6.3], "to": GALLERY, "out": [-9.0, 3.6]}],
		"lights": [],
		"guards": [{"path": [[-9.0, 2.6], [6.0, 2.6]], "speed": 2.2, "hold": 1.0, "skin": "toad_grump"},
				{"path": [[4.6, -3.0], [-8.4, -3.0]], "speed": 2.0, "hold": 1.4, "skin": "bulratha"},
				{"path": [[-5.0, 5.4], [5.2, 5.4]], "speed": 1.8, "hold": 2.0, "skin": "spawnbury"},
				{"path": [[10.6, -1.0], [10.6, -5.0]], "speed": 1.7, "hold": 2.2, "skin": "toad_grump", "who": "nervous", "tall": 1.25}],
		"gossip": ["What's he keep in that desk, d'you reckon?", "Gold.", "You don't sniff gold.", "He sniffs it?", "Every Sunday."],
		"bells": [], "loot": [[13.6, 5.8], [-3.4, -6.2]],
		"start": [-12.8, 4.4],
		"bots": {"maid": [[-12.6, -4.6], ["use"], ["tea", 14.4, -4.4]]},
	},
	{
		"name": "The long gallery", "inside": true,
		"hint": "That's the butler. You'll fool him once with anything. Only once.",
		"view": {"from": Vector3(0, 12.5, 14.0), "at": Vector3(0, 0.5, -0.4), "fov": 41.0, "follow": 13.0},
		"floors": [[-23.0, -5.0, 46.0, 10.0]],
		"walls": [[0.0, -5.4, 46.8, 0.6, 3.4], [-23.4, -2.0, 0.6, 6.4, 3.4], [23.4, -1.6, 0.6, 7.0, 3.4]],
		"things": [[-15.4, 1.6, 1.2, 1.2, 1.3], [-3.0, 1.4, 1.2, 1.2, 1.3], [8.6, 1.4, 1.2, 1.2, 1.3]],
		"closets": [[-17.0, -4.8, "", "portrait", 1], [-6.0, -4.8, "", "portrait", 0], [-11.4, -4.8, "", "armour", -1], [0.4, -4.8, "Do you mind?", "armour", -1],
				[4.6, -4.8, "", "portrait", 5], [14.6, -4.8, "", "portrait", 4], [10.0, -4.8, "", "armour", -1]],
		"hatches": [{"at": [20.6, -4.0], "to": LAUNDRY, "land": [11.0, -3.4], "stuck": false, "frees": LAUNDRY}],
		"doors": [{"at": [-22.4, 2.6], "to": KITCHEN, "land": [12.8, -4.4]}, {"at": [22.4, 3.4], "to": STUDY, "land": [-6.8, 3.2]}],
		"pegs": [[-13.8, -4.3]], "tubs": [[-20.6, -4.0]],
		"pipes": [{"at": [-19.0, 4.4], "to": GALLERY, "out": [2.6, 4.2]}],
		"boards": [[-9.0, -0.6, 1.6, 5.0], [2.2, 0.6, 2.0, 5.2], [12.4, -0.6, 1.6, 5.0]],
		"newts": [{"path": [[-1.0, 3.8], [7.0, 3.8], [7.0, -1.8]]}],
		"lights": [],
		"guards": [{"path": [[-13.0, 0.4], [14.6, 0.4]], "speed": 2.5, "hold": 1.6, "skin": "", "kind": "frog_slim", "tall": 1.8, "who": "butler"},
				{"path": [[-3.0, -2.2], [6.6, -2.2]], "speed": 1.8, "hold": 1.8, "skin": "spawnbury", "who": "nervous", "tall": 1.25},
				{"path": [[18.6, 0.4]], "speed": 2.2, "hold": 0.0, "face": -PI / 2, "half": 1.1, "skin": "bulratha"}],
		"gossip": ["It isn't gold. Gold doesn't smell of ponds.", "He had me iron one once.", "One WHAT?", "I've said too much. It was very creased."],
		"bells": [], "loot": [[2.2, 1.4], [21.6, -1.6], [-22.0, -1.0]],
		"start": [-20.8, 2.6],
		"bots": {"maid": [[-17.0, -4.0], ["use"], ["slip"], ["wait", 0.3], ["leave"], [4.6, -4.0], ["use"], ["slip"], ["wait", 0.3], ["leave"], [14.6, 3.8], [22.4, 3.4]]},
	},
	{
		"name": "The study", "inside": true,
		"hint": "He hasn't got anybody to practise with. Look like a maid.",
		"view": {"from": Vector3(0, 12.5, 13.6), "at": Vector3(0, 0.0, 1.2), "fov": 40.0},
		"floors": [[-8.6, -3.9, 17.2, 7.8]],
		"walls": [[0.0, -4.3, 18.0, 0.6, 3.2], [-9.0, -1.4, 0.6, 5.4, 3.2], [9.0, 0.0, 0.6, 8.2, 3.2]],
		"things": [],   # SneakHeist puts the furniture in from the tiles above
		"closets": [], "hatches": [],
		"doors": [{"at": [-8.2, 3.2], "to": GALLERY, "land": [20.8, 3.4]}],
		"pegs": [], "tubs": [],
		"pipes": [], "lights": [],
		"guards": [{"path": [[2.6, 1.0]], "speed": 2.2, "hold": 0.0, "face": -PI / 2, "half": 0.9, "skin": "croaksworth", "who": "master"}],
		"gossip": [], "bells": [], "loot": [],
		"start": [-7.0, 3.2],
		"bots": {"maid": [["wait", 0.4], [0.6, 0.0]]},
	},
]
