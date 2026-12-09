class_name FartMoves
extends RefCounted
## The kinds of fart, how much gas each costs and how strong it is. One table for farting on a screen
## (FartPower, by how long the button is held) and for fart moves in a fight (spend `cost` from a GasMeter,
## scale the move by `power`).

enum Level { DUD, TOOT, BLAST, MEGA }

## name, gas cost, power (0..1: puff size, sound, rumble, how far the world reacts), seconds held to reach it.
const INFO := {
	Level.DUD: {"name": "Pfft", "cost": 0.0, "power": 0.0, "hold": 0.0},
	Level.TOOT: {"name": "Toot", "cost": 8.0, "power": 0.35, "hold": 0.0},
	Level.BLAST: {"name": "Blast", "cost": 22.0, "power": 0.7, "hold": 0.45},
	Level.MEGA: {"name": "Mega", "cost": 45.0, "power": 1.0, "hold": 1.2},
}
## The colour each level shows in the charge ring and the gauge.
const COLOUR := {
	Level.DUD: Color(0.6, 0.6, 0.55),
	Level.TOOT: Color(0.62, 0.86, 0.38),
	Level.BLAST: Color(0.98, 0.82, 0.25),
	Level.MEGA: Color(1.0, 0.42, 0.22),
}


static func fart_name(level: int) -> String:
	return INFO[level].name


static func cost(level: int) -> float:
	return INFO[level].cost


static func power(level: int) -> float:
	return INFO[level].power


static func colour(level: int) -> Color:
	return COLOUR[level]


## The level reached by holding the button this long.
static func level_for_hold(seconds: float) -> int:
	if seconds >= INFO[Level.MEGA].hold:
		return Level.MEGA
	if seconds >= INFO[Level.BLAST].hold:
		return Level.BLAST
	return Level.TOOT


## The strongest level the meter can pay for, up to `wanted`; DUD if not even a toot.
static func affordable(wanted: int, meter: GasMeter) -> int:
	var level: int = wanted
	while level > Level.DUD and not meter.can_afford(cost(level)):
		level -= 1
	return level
