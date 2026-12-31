class_name SneakLevels
extends RefCounted
## The levels of the Cypress Banks sneak test (THE-405, scripts/minigames/sneak_test.gd): numbers only, so a layout can be changed
## without touching the rules. Metres; x runs left to right, z toward the camera.
##
## Every level is three walks stepped up the bank, the front one lowest, joined by stairs at the ends. A walk is TIER_Z deep.
## Keys of a level:
##   stairs   x of the stair up from the first walk, and from the second
##   houses   [walk, x, what is said through the door]: hiding places, tucked under the walk above (or behind the top one)
##   balconies [walk, x]: a dead end that sticks out in front of the second or third walk
##   crates   [x, z]: in the way, and a person can't see through one
##   bells    [x, z, wide, deep]: a board that rings; it does what a fart does
##   lights   {path, speed, hold (seconds at each point), r}: goes to the end of its path and back
##   guards   {path, speed, hold, face (radians, for one who stands still; 0 is the camera), half (radians they see either side), skin}
##   loot     [x, z]
##   start, goal, drop (where he is put down when he is carried down to this level)
##   bot      how the autopilot gets through: [x, z] is somewhere safe to wait, ["fart", level] and ["pass", x, z] (don't stop there)

## Front and back edge of each walk, and how high it is.
const TIER_Z := [[4.5, 8.0], [-1.5, 2.0], [-7.5, -4.0]]
const TIER_Y := [0.0, 2.4, 4.8]
const HALF := 12.0          ## the walks run from -HALF to HALF
const STAIR := 1.0          ## half a stair's width
const DOOR := 0.65          ## half a doorway's width
const NOOK := 1.2           ## how far in he can go

const LEVELS: Array[Dictionary] = [
	{
		"name": "The first level up",
		"hint": "Stay out of the light. Step into a doorway and nobody can see you.",
		"stairs": [10.0, -10.0],
		"houses": [[0, -5.0, "Evening. Mind the mat."], [0, 2.5, "Shut the door, there's a draught."], [1, 4.0, "Is he shining that thing again?"],
				[1, -4.0, "Stay as long as you like, love."], [2, -2.0, "I'm not here either."]],
		"balconies": [[1, 0.0]],
		"crates": [],
		"bells": [],
		"lights": [{"path": [[-3.0, 6.2], [7.5, 6.2]], "speed": 2.6, "hold": 1.0, "r": 1.7},
				{"path": [[7.0, 0.2], [0.0, 2.4], [-7.5, 0.2]], "speed": 2.8, "hold": 0.9, "r": 1.7},
				{"path": [[-5.5, -5.8], [6.5, -5.8]], "speed": 3.2, "hold": 0.8, "r": 1.7}],
		"guards": [],
		"loot": [[0.0, 3.6], [-11.3, -4.8]],
		"start": [-11.0, 6.2], "goal": [11.2, -5.8], "drop": [10.0, 0.2],
		"bot": [[-5.0, 3.6], [2.5, 3.6], [10.0, 3.0], [10.0, 0.2], [4.0, -2.4], [-4.0, -2.4], [-10.0, 0.2], [-10.0, -2.5], [-2.0, -8.4], [11.2, -5.8]],
	},
	{
		"name": "The noisy level",
		"hint": "Everyone goes to look at a noise. So fart, hide, and let them. A longer hold carries further. The boards with bells are noisy too.",
		"stairs": [10.0, -10.0],
		"houses": [[0, -5.5, "Was that you? Lovely."], [1, 5.0, "Watch the boards, they've got bells on."], [1, -3.5, "He counts them, you know. The boards."],
				[2, -4.5, "In you come. Wipe your feet."], [2, 4.0, "Nobody here but us frogs."]],
		"balconies": [[2, 0.0]],
		"crates": [[4.6, 7.4]],
		"bells": [[7.0, -0.6, 1.4, 1.8], [0.8, 1.1, 1.4, 1.8], [-6.5, -0.6, 1.4, 1.8]],
		"lights": [{"path": [[6.5, 0.2], [-7.0, 0.2]], "speed": 3.0, "hold": 0.9, "r": 1.6}],
		"guards": [{"path": [[1.5, 6.2]], "speed": 2.3, "hold": 0.0, "face": -PI / 2, "half": 0.9, "skin": "bulratha"},
				{"path": [[-6.0, -5.8], [7.5, -5.8]], "speed": 2.3, "hold": 1.6, "skin": "toad_grump"}],
		"loot": [[0.8, 1.5], [0.0, -2.4]],
		"start": [-11.0, 6.2], "goal": [11.2, -5.8], "drop": [10.0, 0.2],
		"bot": [["pass", -7.5, 6.2], ["fart", 2], [-5.5, 3.6], [10.0, 3.0], [10.0, 0.2], [5.0, -2.4], [-3.5, -2.4], [-10.0, 0.2], [-10.0, -2.5], [-4.5, -8.4], [4.0, -8.4],
				[11.2, -5.8]],
	},
	{
		"name": "Croaksworth's landing",
		"hint": "He is sitting right in front of it, and he isn't going to move for nothing.",
		"stairs": [10.0, -10.0],
		"houses": [[0, -4.5, "Oh, it's you. In, in."], [0, 4.0, "Two of them tonight. He's nervous."], [1, 3.0, "Bells again. All night, bells."],
				[1, -4.5, "Nearly there, pet."], [2, -5.0, "He sits there every night. Never says why."], [2, 3.0, "Go on, then. Give him a good one."]],
		"balconies": [[1, -0.5], [2, -1.0]],
		"crates": [[7.4, 7.2]],
		"bells": [[6.6, 0.9, 1.4, 1.8], [-0.6, -0.7, 1.4, 1.8], [-7.2, 0.9, 1.4, 1.8]],
		"lights": [{"path": [[-7.0, 0.2], [7.0, 0.2]], "speed": 3.6, "hold": 0.8, "r": 1.6},
				{"path": [[6.0, -5.8], [-7.0, -5.8]], "speed": 3.4, "hold": 1.0, "r": 1.6}],
		"guards": [{"path": [[-7.5, 5.6], [0.5, 5.6]], "speed": 2.4, "hold": 1.4, "skin": "bulratha"},
				{"path": [[8.0, 6.6], [1.0, 6.6]], "speed": 2.4, "hold": 1.4, "skin": "toad_grump"},
				{"path": [[9.0, -5.8]], "speed": 2.3, "hold": 0.0, "face": -PI / 2, "half": 0.9, "skin": "croaksworth"}],
		"loot": [[-0.5, 3.6], [-1.0, -2.4], [-0.6, -1.1]],
		"start": [-11.0, 6.2], "goal": [11.2, -5.8], "drop": [10.0, 0.2],
		"bot": [[-4.5, 3.6], [4.0, 3.6], [10.0, 3.0], [10.0, 0.2], [3.0, -2.4], [-4.5, -2.4], [-10.0, 0.2], [-10.0, -2.5], [-5.0, -8.4], ["pass", 0.5, -5.8], ["fart", 2],
				[3.0, -8.4], [11.2, -5.8]],
	},
]

## The wash house he is locked in when he is caught. One room, one door, and the one who caught him on a chair's worth of floor
## outside it. room is what he is locked in; door is the gap in its right-hand wall; step is where they stand to open it.
const CELL := {
	"name": "The wash house",
	"hint": "Locked in. They'll come in to see what a noise was, though. So make one in a corner, and be somewhere else.",
	"floor": Rect2(-5.0, -3.0, 13.0, 6.0),
	"room": Rect2(-5.0, -3.0, 6.0, 6.0),
	"door": Rect2(0.9, -0.8, 0.2, 1.6),
	"step": [1.8, 0.0],
	"tubs": [[-4.2, -2.3, 1.1], [-2.7, -2.4, 0.9], [-0.2, -2.4, 0.8]],
	"lights": [], "loot": [], "bells": [], "crates": [], "houses": [],
	"guards": [{"path": [[3.6, 0.0]], "speed": 2.3, "hold": 0.0, "face": 0.0, "half": 0.9, "skin": "bulratha"}],
	"start": [-2.0, 0.2], "goal": [7.2, -2.2], "drop": [-2.0, 0.2],
	"bot": [],
}


## The walkable pieces of a level: {rect (x and z), front (height at the near edge), back (at the far edge)}.
static func pieces(level: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in 3:
		var z: Array = TIER_Z[t]
		out.append({"rect": Rect2(-HALF, z[0], HALF * 2.0, z[1] - z[0]), "front": TIER_Y[t], "back": TIER_Y[t]})
	for t in 2:
		var back: float = TIER_Z[t + 1][1]
		out.append({"rect": Rect2(float(level.stairs[t]) - STAIR, back, STAIR * 2.0, float(TIER_Z[t][0]) - back),
				"front": TIER_Y[t], "back": TIER_Y[t + 1]})
	for h: Array in level.houses:
		var y: float = TIER_Y[h[0]]
		out.append({"rect": nook(h), "front": y, "back": y})
	for b: Array in level.balconies:
		var y: float = TIER_Y[b[0]]
		out.append({"rect": Rect2(float(b[1]) - 1.0, TIER_Z[b[0]][1], 2.0, 2.1), "front": y, "back": y})
	return out


## Where he is hidden: inside the doorway.
static func nook(house: Array) -> Rect2:
	return Rect2(float(house[1]) - DOOR, float(TIER_Z[house[0]][0]) - NOOK, DOOR * 2.0, NOOK)
