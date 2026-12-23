class_name DayClock
extends RefCounted
## Wickwater's day (THE-289): the light between morning and golden, mixed from two neighbours of the village's LIGHTS
## (market_square_3d.gd). How far the day has got comes from StorySpine.day_progress(); dusk and later are held by chapters.

## The looks the day passes through, evenly spaced from 0 to 1.
const STOPS: Array[String] = ["morning", "day", "afternoon", "golden"]
## Where the plain "day" look sits.
const NOON := 1.0 / 3.0


## The light `at` (0 morning, 1 golden), in the same shape as an entry of LIGHTS.
static func look(lights: Dictionary, at: float) -> Dictionary:
	var x := clampf(at, 0.0, 1.0) * (STOPS.size() - 1)
	var i := mini(int(x + 0.0001), STOPS.size() - 2)
	var k := clampf(x - i, 0.0, 1.0)
	var a: Dictionary = lights[STOPS[i]]
	var b: Dictionary = lights[STOPS[i + 1]]
	var out := {}
	for key: String in a:
		out[key] = lerp(a[key], b[key], k)
	return out
