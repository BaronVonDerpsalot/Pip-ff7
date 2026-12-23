class_name PlatformerLevel
extends RefCounted
## One level of the platformer minigame (docs/research/platformer-minigame.md), read from a JSON file.
## The file is a character grid, top row first, one character per cell, plus a manifest:
##   {"format": 1, "meta": {"id", "title", "name" (ours, if the title doesn't fit), "author", "licence", "source", "version"}, "rows": ["....", ...]}
## and "checkpoints": [[column, y up from the bottom row], ...], left to right: solid ground he comes back to after a
## tumble. tools/platformer/fit_levels.py writes them.
## "secret": [column, y] is where the level's hidden ice cream is, and "left_room" how many columns there are before
## the level seems to begin: the camera keeps them out of sight until he goes left. fit_levels.py writes those too.
## Cell characters (anything else counts as empty):
##   #  solid block          =  one-way platform (stand on it, jump up through it)
##   ^  spikes               c  coin
##   w  walker (patrols)     F  goal flag
##   S  where Pip starts        h  false wall (looks solid, walk through it)
## Levels in data/platformer/levels/ are the shipped ones; every level's author and licence stay in its meta,
## and lines/credits.txt lists them (tools/supertux_import.py makes both for converted SuperTux levels).

const FORMAT := 1
const SOLID := "#"
const ONE_WAY := "="
const SPIKES := "^"
const COIN := "c"
const WALKER := "w"
const GOAL := "F"
const START := "S"
const FALSE_WALL := "h"

var meta: Dictionary = {}
var width := 0
var height := 0
## Rows top to bottom, each exactly `width` characters.
var rows: Array[String] = []
var checkpoints: Array[Vector2i] = []
var secret := Vector2i(-1, -1)
var left_room := 0


## Reads a level file. Returns null (and pushes an error) if it can't be read.
static func load_file(path: String) -> PlatformerLevel:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("PlatformerLevel: can't read %s" % path)
		return null
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("PlatformerLevel: %s isn't a JSON object" % path)
		return null
	return from_dict(data as Dictionary)


static func from_dict(data: Dictionary) -> PlatformerLevel:
	var level := PlatformerLevel.new()
	level.meta = data.get("meta", {})
	var raw: Array = data.get("rows", [])
	for row: Variant in raw:
		level.width = maxi(level.width, str(row).length())
	level.height = raw.size()
	for row: Variant in raw:
		level.rows.append(str(row).rpad(level.width, "."))
	for spot: Array in data.get("checkpoints", []):
		level.checkpoints.append(Vector2i(int(spot[0]), int(spot[1])))
	var hidden: Array = data.get("secret", [])
	if hidden.size() == 2:
		level.secret = Vector2i(int(hidden[0]), int(hidden[1]))
	level.left_room = int(data.get("left_room", 0))
	return level


## The character at a cell, with y counted up from the bottom row (the way the world is laid out).
## Beyond the sides is a wall, beyond the top is air and beyond the bottom is a pit.
func at(cx: int, cy: int) -> String:
	if cx < 0 or cx >= width:
		return SOLID
	if cy < 0 or cy >= height:
		return "."
	return rows[height - 1 - cy][cx]


func is_solid(cx: int, cy: int) -> bool:
	return at(cx, cy) == SOLID


## Every cell holding this character, as Vector2i(column, y up from the bottom).
func cells(ch: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for r in height:
		var row := rows[r]
		for c in width:
			if row[c] == ch:
				found.append(Vector2i(c, height - 1 - r))
	return found


## Where Pip starts: the S cell, or the first column's standing spot if there is none.
func start_cell() -> Vector2i:
	var starts := cells(START)
	if not starts.is_empty():
		return starts[0]
	for cy in range(height - 1, -1, -1):
		if is_solid(0, cy):
			return Vector2i(0, cy + 1)
	return Vector2i(0, 1)
