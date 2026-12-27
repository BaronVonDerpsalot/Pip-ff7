class_name StreetTalk
extends RefCounted
## What a passer-by in a 3D district says as Pip comes near, so that he never hears the same line twice while there is a
## fresh one left (docs/recipes/npc-routines.md, "What passers-by say"). Lines come from three places: the news for this
## point in the story and the anytime lines (lines/street_talk.txt), the villager's own set, and the other crowd voices of
## the barks file. Someone met again within KEEP_S carries on from where they were.

const FILE := "res://lines/street_talk.txt"
const KEEP_S := 25.0     ## someone Pip comes back to within this long is still on the same line
const READ_S := 0.9      ## a line up for less than this (Pip ran by) wasn't heard, so it can come round again...
const GLIMPSE_S := 120.0 ## ...but not for this long: half of a line, over and over, is as dull as all of it
const NEWS_EVERY := 2    ## one passer-by in this many has news, while any is left unheard
const PLACE_EVERY := 3   ## and one in this many talks about the district they are in
## Crowd voices that make sense in any street, by who says them. Each still has to fit (see `_fits`).
const SHARED := {
	"any": ["crowd_h1_market_hagglers", "crowd_h1_light_watchers", "crowd_h1_sweethearts", "crowd_h1_band_fans",
			"crowd_h1_tub_watchers", "bark_boardwalk_lamplighter", "crowd_h1_festival_helpers"],
	"squirrel": ["crowd_h1_squirrel_gossips", "bark_festival_squirrel", "bark_courtyard_gossip_squirrel"],
	"frog": ["bark_net_toad"],
	"child": ["crowd_h1_froglets"],
}
## A goose has very little to say, and none of it is borrowed. A child doesn't talk like the grown-ups.
const LONERS: Array[String] = ["goose", "child"]

static var _sets: Array[Dictionary] = []
## Line -> when it was last said, as a count of lines. Kept between districts and squares, not saved.
static var _said := {}
static var _count := 0
static var _glimpsed := {}   # line -> when somebody last had it ready, in ms

var _barks: Dictionary
var _met := 0


func _init(barks: Dictionary) -> void:
	_barks = barks


static func sets() -> Array[Dictionary]:
	if _sets.is_empty():
		_sets = read(FILE)
	return _sets


## The sets of any file written this way: {id, when, who, in, lines}.
static func read(file: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in FileAccess.get_file_as_string(file).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("== "):
			out.append({"id": line.trim_prefix("== "), "when": [] as Array[String], "who": "any", "in": "", "lines": [] as Array[String]})
		elif line.begins_with("when: "):
			for check in line.trim_prefix("when: ").split("+", false):
				(out[-1]["when"] as Array[String]).append(check.strip_edges())
		elif line.begins_with("who: "):
			out[-1]["who"] = line.trim_prefix("who: ")
		elif line.begins_with("in: "):
			out[-1]["in"] = line.trim_prefix("in: ")
		else:
			(out[-1]["lines"] as Array[String]).append(line)
	return out


## Game time in ms, so a probe that runs faster than the clock hears what a player would.
static func _now() -> int:
	return Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second


static func forget() -> void:
	_said.clear()
	_glimpsed.clear()
	_count = 0


## The line `n` is saying now. `own` is their bark set after the story's swaps.
func line_for(n: Dictionary, own: String) -> String:
	var now := _now()
	if not n.has("saying") or now - int(n["said_at"]) > KEEP_S * 1000.0:
		_next(n, own)
	n["said_at"] = now
	var line: String = n["saying"]
	if now - int(n["said_from"]) > READ_S * 1000.0 and int(_said.get(line, 0)) <= int(n["said_no"]):
		_count += 1
		_said[line] = _count
	return line


## Moves `n` on to something new (after a hello, say).
func move_on(n: Dictionary) -> void:
	n.erase("saying")


func _next(n: Dictionary, own: String) -> void:
	_met += 1
	var mine: Array[String] = []
	if not n.has("folk") or _fits(n, own):
		mine.assign((_barks.get(own, {}) as Dictionary).get("lines", []))
	var line := ""
	if n.has("folk"):   # a passer-by; anyone else keeps to their own set, which belongs to where they stand
		var who: String = n["folk"]
		var alone := LONERS.has(who)
		if _met % NEWS_EVERY == 0 and not alone:
			line = _fresh(_written(who, true))
		var here := _written(who, false, district_of(n.get("sq", "")))
		if line == "" and _met % PLACE_EVERY == 0:
			line = _fresh(here)
		if line == "" and not alone:
			line = _fresh(mine)
		if line == "":
			var shared := _written(who, false) + here
			for key: String in ([who] if alone else ["any", who]):
				for id: String in SHARED.get(key, []):
					if _fits(n, id):
						shared.append_array((_barks.get(id, {}) as Dictionary).get("lines", []))
			line = _fresh(shared)
			mine = shared if alone else mine + shared
	if line == "":
		line = _fresh(mine)
	if line == "":
		line = _oldest(mine)
	_glimpsed[line] = _now()
	n["saying"] = line
	n["said_from"] = _now()
	n["said_no"] = _count


## Whether the passer-by `n` can say the bark set `id`: the right creature ("folk"), the right part of the story ("when",
## checks as in lines/quests.txt) and the right square ("in"). A set with none of these suits anyone, anywhere.
func _fits(n: Dictionary, id: String) -> bool:
	var s: Dictionary = _barks.get(id, {})
	if s.has("folk") and s["folk"] != n["folk"]:
		return false
	if s.has("in") and not (s["in"] as Array).has(n.get("sq", "")):
		return false
	return (s.get("when", []) as Array).all(func(c: String) -> bool: return QuestLog.passes(c))


## The district a square or street of Wickwater is in, as `in:` names it: OC, RR, BG, CH, SB, or LM for the Lantern Market, whose
## squares and streets are plain letters. "" on the roads between districts.
static func district_of(sq: String) -> String:
	sq = sq.trim_prefix("st:")
	if sq == "" or sq.contains(":"):
		return ""
	return sq.get_slice(".", 0) if sq.contains(".") else "LM"


## The lines of the sets that fit `who` and pass now: the news (sets with a `when:`), or the anytime ones; with `place`, the
## anytime ones about that district instead. A goose only has its own.
func _written(who: String, news: bool, place := "") -> Array[String]:
	var out: Array[String] = []
	for s in sets():
		var checks: Array[String] = s["when"]
		if s["in"] != place or checks.is_empty() == news or not (s["who"] == who or (s["who"] == "any" and not LONERS.has(who))):
			continue
		var ok := true
		for check in checks:
			ok = ok and QuestLog.passes(check)
		if ok:
			out.append_array(s["lines"])
	return out


func _fresh(from: Array[String]) -> String:
	var now := _now()
	var left := from.filter(func(l: String) -> bool:
		return not _said.has(l) and (not _glimpsed.has(l) or now - int(_glimpsed[l]) > GLIMPSE_S * 1000.0))
	return "" if left.is_empty() else String(left.pick_random())


func _oldest(from: Array[String]) -> String:
	var best := ""
	for l in from:
		if best == "" or int(_glimpsed.get(l, 0)) < int(_glimpsed.get(best, 0)):
			best = l
	return best
