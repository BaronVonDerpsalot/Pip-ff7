class_name KartMemory
extends RefCounted
## What the kart racers remember from one race to the next (THE-357): who won last, how often Pip hit each of them, and his
## best lap. Kept in the player's save (GameState.towns), so a new game starts with no grudges.

const KEY := "kart"

var champion := ""          ## the id of whoever won last; "pip"
var side := ""              ## who Pip raced for last: "archduke", "duchess", or nobody yet
var flags := ""             ## the side whose colours are up
var told := ""              ## the side Pip was on when Morris last explained himself
var races := 0
var wins := 0
var sided := 0              ## races finished for a cousin: what Tad's lessons wait on
var hits := {}              ## rival id -> how often Pip hit it in the last race
var best_lap := 0.0
var trick := true           ## the held drift, as he last chose it


static func recall() -> KartMemory:
	var m := KartMemory.new()
	var d: Dictionary = GameState.towns.get(KEY, {})
	if not d.is_empty():
		m.champion = String(d.get("champion", ""))
		m.side = String(d.get("side", ""))
		m.flags = String(d.get("flags", ""))
		m.told = String(d.get("told", ""))
		m.races = int(d.get("races", 0))
		m.wins = int(d.get("wins", 0))
		m.sided = int(d.get("sided", 1 if m.side != "" and m.races > 0 else 0))
		m.hits = (d.get("hits", {}) as Dictionary).duplicate()
		m.best_lap = float(d.get("best_lap", 0.0))
		m.trick = bool(d.get("trick", true))
	return m


func keep() -> void:
	GameState.towns[KEY] = {"champion": champion, "side": side, "flags": flags, "told": told, "races": races, "wins": wins, "sided": sided, "hits": hits.duplicate(), "best_lap": best_lap, "trick": trick}
