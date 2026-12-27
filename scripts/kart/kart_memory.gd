class_name KartMemory
extends RefCounted
## What the kart racers remember from one race to the next (THE-357): who won last, how often Pip hit each of them, and his
## best lap. Kept in a file of its own while The Divide is only reached from the debug menu. When the race joins the story
## this belongs in the save (GameState), so that a new game starts with no grudges.

static var path := "user://kart_race.json"

var champion := ""          ## the id of whoever won last; "pip"
var side := ""              ## who Pip raced for last: "archduke", "duchess", or nobody yet
var flags := ""             ## the side whose colours are up
var told := ""              ## the side Pip was on when Morris last explained himself
var races := 0
var wins := 0
var hits := {}              ## rival id -> how often Pip hit it in the last race
var best_lap := 0.0
var trick := true           ## the held drift, as he last chose it


static func recall() -> KartMemory:
	var m := KartMemory.new()
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if raw is Dictionary:
		var d := raw as Dictionary
		m.champion = String(d.get("champion", ""))
		m.side = String(d.get("side", ""))
		m.flags = String(d.get("flags", ""))
		m.told = String(d.get("told", ""))
		m.races = int(d.get("races", 0))
		m.wins = int(d.get("wins", 0))
		m.hits = d.get("hits", {})
		m.best_lap = float(d.get("best_lap", 0.0))
		m.trick = bool(d.get("trick", true))
	return m


func keep() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"champion": champion, "side": side, "flags": flags, "told": told, "races": races, "wins": wins, "hits": hits, "best_lap": best_lap, "trick": trick}))
